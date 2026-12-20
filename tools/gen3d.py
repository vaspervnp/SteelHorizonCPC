#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Write src/gen_tab3d.inc -- every answer the frame is not allowed to work out.

The Z80 cannot multiply and cannot divide, and a 3D frame is nothing but
multiplies and divides.  So all of them are worked out here, once, and the
frame only reads and adds.  What is written down:

    SC      64 headings x (cos, sin), scaled by 255.           256 B
    RSC     the same, already multiplied by a radius of 1..8
            half-cells -- ONE PAGE PER RADIUS, so the index is
            (page = radius, offset = heading*4) and costs nothing.  2048 B
    NRM     how far to shift a depth right to land it in 256..511   256 B
    RCPM    for a depth so normalised, the mantissa of FOCAL/z ...   256 B
    RCPS    ... and the shift that goes with it.  Those three turn
            the perspective divide into one multiply, and because
            the depth is normalised first the error is the same
            0.2% a hand's breadth from the camera as it is at the
            far wall.                                                256 B
    QSQL    quarter squares, f(n) = n*n/4, low byte ...              512 B
    QSQH    ... and high byte.  a*b = f(a+b) - f(a-b): a signed
            8x8 multiply out of two reads.                           512 B
    PRIM*   the primitives themselves: which corner and which
            height every vertex sits at, and what joins to what.

Run: python3 tools/gen3d.py            (build.sh does)
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prims                                                   # noqa: E402

ANG = prims.ANG                 # 64 headings
CELL = 256                      # one world cell, 8.8
HALF = CELL // 2                # one half-cell: the unit every primitive uses
RMAX = 8                        # radii 1..8 half-cells get their own page
NEAR = 256                      # nothing nearer than one cell is drawn

MODES = {                       # screen, the focal length that fits it, and
    0: dict(w=160, h=200, cx=80, cy=100, focal=128, vhalf=213),
    1: dict(w=320, h=200, cx=160, cy=100, focal=256, vhalf=128),
}
# ... how tall half a cell is.  A mode 0 pixel is five thirds as wide as it is
# tall, so rather than carry a second reciprocal table for the vertical, the
# world's y axis is simply stored five thirds larger: 213 units to the half
# cell instead of 128.  One focal length then serves both directions.


SCMAX = 255                     # cos(0) is 1.0, and 256 does not fit a byte


def sc(a):
    """cos and sin of heading a.  Heading 0 looks down +z."""
    t = 2.0 * math.pi * a / ANG
    return math.cos(t), math.sin(t)


def s16(v):
    v = int(round(v))
    if not -32768 <= v <= 32767:
        raise ValueError("does not fit in 16 bits: %d" % v)
    return v & 0xFFFF


def words(f, label, vals, per=8, comment=None):
    if comment:
        f.write("; %s\n" % comment)
    f.write("%s\n" % label)
    for i in range(0, len(vals), per):
        f.write("    defw " + ",".join("#%04X" % v for v in vals[i:i + per]) + "\n")


def bytes_(f, label, vals, per=16, comment=None):
    if comment:
        f.write("; %s\n" % comment)
    f.write("%s\n" % label)
    for i in range(0, len(vals), per):
        f.write("    defb " + ",".join("#%02X" % (v & 0xFF) for v in vals[i:i + per]) + "\n")


def gen_sc():
    """cos and sin scaled by 255, not 256.

    One short of a full turn, and on purpose: the multiply takes an unsigned
    BYTE, and cos(0)*256 is the one value in the table that would not fit in
    one.  Scaling the lot by 255/256 shrinks the world by four parts in a
    thousand -- a change of focal length nobody can see -- and buys a routine
    with no special case in it at all.
    """
    out = []
    for a in range(ANG):
        c, s = sc(a)
        out += [s16(c * SCMAX), s16(s * SCMAX)]
    return out


def gen_rsc():
    """radius*cos, radius*sin.  Radius r means r half-cells."""
    pages = []
    for r in range(1, RMAX + 1):
        page = []
        for a in range(ANG):
            c, s = sc(a)
            page += [s16(r * HALF * c), s16(r * HALF * s)]
        assert len(page) * 2 == 256, len(page)
        pages.append(page)
    return pages


def gen_recip(focal):
    """FOCAL/z as a nine-bit mantissa and a shift: x*FOCAL/z = (x*(256+f)) >> s.

    The depth is normalised into 256..511 first -- NRM[high byte of z] says by
    how much.  Nine bits, not eight, and the leading one is implied in both
    directions: the index is the low byte of the normalised depth, and the
    mantissa is 256+f.  So one 256-entry table still serves every depth out
    to the horizon, the depth itself is pinned to 0.34% instead of 0.78%, and
    x*(256+f) is still (x<<8) plus one multiply.

    Below one cell the table is never read; it is filled with the value for
    one cell so that a missing clip shows up as a huge shape, not nonsense.
    """
    frac, sh = [], []
    for i in range(256):
        q = focal * CELL / float(256 + i)        # index i stands for depth 256+i
        s = 0
        while q < 256:
            q *= 2
            s += 1
        while q >= 512:
            q /= 2.0
            s -= 1
        f = int(round(q)) - 256
        if f > 255:                       # q rounded up to exactly 512
            f, s = (f + 256) // 2 - 256, s - 1
        frac.append(f)
        sh.append((s + 8) & 0xFF)
    return frac, sh


def gen_norm():
    """NRM[h] = how far right to shift a depth whose high byte is h.

    One less than the bits h needs, which is exactly the shift that lands the
    depth in 256..511.  h = 0 is inside the near plane and is clipped away
    before this is read.
    """
    return [max(h.bit_length() - 1, 0) for h in range(256)]


def gen_qsq():
    lo, hi = [], []
    for n in range(512):
        q = (n * n) // 4
        lo.append(q & 0xFF)
        hi.append((q >> 8) & 0xFF)
    return lo, hi


CORNSZ = 16                     # one corner record in the renderer's scratch
AXIS = 8                        # the slot the middle of the footprint uses
FVIS_AT = 80                    # where the face flags sit in the vertex page
ALWAYS = 15                     # the face that is never hidden


def _foot_unit(p):
    """The footprint of a primitive at heading 0, in half-cells."""
    if p.foot == "quad":
        return [(-1.0, 1.0), (1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]
    n = int(p.foot[4:])
    out = []
    for ph in prims.ngon_phase(n):
        u = 2.0 * math.pi * ph / ANG
        out.append((math.sin(u), math.cos(u)))
    return out


def face_tests(p):
    """How to tell, per face, whether it is turned towards the camera.

    The camera only yaws, so a vertical edge stays vertical on the screen and
    a face is seen from outside exactly when two of its corners appear in a
    known order, left to right: one sixteen-bit compare of two screen columns
    that were worked out anyway.  A flat face is seen from above or below,
    which is the sign of one height.  Each test is two bytes:

        (i, j)       corner records: seen when column(i) < column(j)
        (#FF, h)     faces up, at height h: seen when the camera is above it
        (#FE, h)     faces down: seen when the camera is below it

    A sloping face is treated as the wall it stands on, which is wrong only
    for a camera above the slope and inside the footprint.
    """
    foot = _foot_unit(p)

    def pt(v):
        corner, y = p.verts[v]
        fx, fz = (0.0, 0.0) if corner == -1 else foot[corner]
        return (fx, float(y), fz)

    cen = [sum(pt(v)[k] for v in range(len(p.verts))) / len(p.verts)
           for k in range(3)]
    out = []
    for face in p.faces:
        a, b, c = pt(face[0]), pt(face[1]), pt(face[2])
        e1 = [b[k] - a[k] for k in range(3)]
        e2 = [c[k] - a[k] for k in range(3)]
        n = [e1[1] * e2[2] - e1[2] * e2[1],
             e1[2] * e2[0] - e1[0] * e2[2],
             e1[0] * e2[1] - e1[1] * e2[0]]
        fc = [sum(pt(v)[k] for v in face) / len(face) for k in range(3)]
        if sum(n[k] * (fc[k] - cen[k]) for k in range(3)) < 0:
            n = [-x for x in n]                 # outward, whatever the winding
        if abs(n[0]) < 1e-9 and abs(n[2]) < 1e-9:
            h = p.verts[face[0]][1]
            out.append((0xFF if n[1] > 0 else 0xFE, h * 2))
            continue
        ln = math.hypot(n[0], n[2])
        vx, vz = -n[0] / ln, -n[2] / ln         # the way a viewer looks at it
        rx, rz = vz, -vx                        # and that viewer's right
        corners = sorted(set(p.verts[v][0] for v in face if p.verts[v][0] >= 0))
        best = None
        for i in corners:
            for j in corners:
                d = (foot[j][0] - foot[i][0]) * rx + (foot[j][1] - foot[i][1]) * rz
                if best is None or d > best[0]:
                    best = (d, i, j)
        assert best[0] > 1e-6, (p.name, face)
        out.append((best[1] * CORNSZ, best[2] * CORNSZ))
    return out


def edge_faces(p):
    """The two faces that meet at each edge, as offsets into the vertex page."""
    if len(p.faces) < 4:                        # a panel has no inside
        return [(FVIS_AT + ALWAYS, FVIS_AT + ALWAYS)] * len(p.edges)
    out = []
    for a, b in p.edges:
        own = []
        for fi, face in enumerate(p.faces):
            n = len(face)
            if any({face[k], face[(k + 1) % n]} == {a, b} for k in range(n)):
                own.append(fi)
        assert len(own) == 2, (p.name, (a, b), own)
        out.append((FVIS_AT + own[0], FVIS_AT + own[1]))
    return out


def gen_prims(f):
    f.write("\n; ---- the primitives ------------------------------------------\n")
    f.write("; Each one: a vertex list, an edge list and a list of face tests.\n")
    f.write("; A vertex is (corner record, height): the offset of the corner's\n")
    f.write("; record in the renderer's scratch -- %d is the axis, the middle of\n" % (AXIS * CORNSZ))
    f.write("; the footprint -- and twice the height in half-cells, which is the\n")
    f.write("; offset into the three heights the renderer works out.\n")
    f.write("; An edge is (vertex, vertex, face, face): the faces are offsets\n")
    f.write("; into the vertex page, and the edge is drawn if either is seen.\n\n")
    for i, p in enumerate(prims.PRIMS):
        f.write("P_%-8s equ %d\n" % (p.name, i))
    f.write("\nNPRIM       equ %d\n" % len(prims.PRIMS))
    f.write("V3D_CORNSZ  equ %d\n" % CORNSZ)
    f.write("V3D_AXIS    equ %d\n" % (AXIS * CORNSZ))
    f.write("V3D_FVIS    equ %d\n" % FVIS_AT)
    f.write("V3D_ALWAYS  equ %d\n\n" % (FVIS_AT + ALWAYS))
    for p in prims.PRIMS:
        n = p.name
        vs = []
        for corner, y in p.verts:
            vs += [(AXIS if corner == -1 else corner) * CORNSZ, y * 2]
        bytes_(f, "PV_%s" % n, vs, 16,
               "%s: %d vertices, (corner record, height)" % (n, len(p.verts)))
        es = []
        for (a, b), (f1, f2) in zip(p.edges, edge_faces(p)):
            es += [a, b, f1, f2]
        bytes_(f, "PE_%s" % n, es + [0xFF], 16,
               "%s: %d edges, (vertex, vertex, face, face), #FF ends"
               % (n, len(p.edges)))
        ts = []
        if len(p.faces) >= 4:
            for a, b in face_tests(p):
                ts += [a, b]
        bytes_(f, "PT_%s" % n, ts + [0xFD], 16,
               "%s: %d face tests, #FD ends" % (n, len(ts) // 2))
        f.write("\n")
    # the footprint of each primitive, and the phases of the n-gon ones
    kinds, phases, order = [], [], []
    for p in prims.PRIMS:
        if p.foot == "quad":
            kinds.append(0)
            order.append(0)
        else:
            n = int(p.foot[4:])
            kinds.append(n)
            order.append(len(phases))
            phases += prims.ngon_phase(n)
    bytes_(f, "PFOOT", kinds, 16,
           "footprint: 0 = rectangle (+-A +-B), n = regular n-gon")
    bytes_(f, "PPHASE_AT", order, 16, "where that n-gon's phases start")
    bytes_(f, "PPHASE", phases, 16,
           "heading offset of each n-gon vertex; add to the heading and mask 63")
    f.write("\n")
    for p in prims.PRIMS:
        f.write("PVN_%-8s equ %d\n" % (p.name, len(p.verts)))
    f.write("\n")
    bytes_(f, "PVNTAB", [len(p.verts) for p in prims.PRIMS], 16,
           "how many vertices each primitive has")
    f.write("PVTAB\n")
    for p in prims.PRIMS:
        f.write("    defw PV_%s\n" % p.name)
    f.write("PETAB\n")
    for p in prims.PRIMS:
        f.write("    defw PE_%s\n" % p.name)
    f.write("PTTAB\n")
    for p in prims.PRIMS:
        f.write("    defw PT_%s\n" % p.name)


def main():
    mode = int(os.environ.get("V3D_MODE", "0"))
    M = MODES[mode]
    out = os.path.join(os.path.dirname(HERE), "src", "gen_tab3d.inc")
    rsc = gen_rsc()
    rm, rs = gen_recip(M["focal"])
    ql, qh = gen_qsq()
    with open(out, "w") as f:
        f.write("; gen_tab3d.inc -- WRITTEN BY tools/gen3d.py, DO NOT EDIT\n")
        f.write("; MODE %d, %dx%d, centre (%d,%d), focal %d\n" %
                (mode, M["w"], M["h"], M["cx"], M["cy"], M["focal"]))
        f.write("; %d headings of %.3f degrees; one cell = %d units (8.8)\n\n"
                % (ANG, 360.0 / ANG, CELL))
        f.write("V3D_ANG     equ %d\n" % ANG)
        f.write("V3D_CELL    equ %d\n" % CELL)
        f.write("V3D_HALF    equ %d\n" % HALF)
        f.write("V3D_VHALF   equ %d\n" % M["vhalf"])
        f.write("V3D_W       equ %d\n" % M["w"])
        f.write("V3D_H       equ %d\n" % M["h"])
        f.write("V3D_CX      equ %d\n" % M["cx"])
        f.write("V3D_CY      equ %d\n" % M["cy"])
        f.write("V3D_FOCAL   equ %d\n" % M["focal"])
        f.write("V3D_RMAX    equ %d\n" % RMAX)
        f.write("V3D_NEAR    equ %d\n\n" % NEAR)
        f.write("; n half-cells of height, in units\n")
        f.write("VH")
        for n in range(16):
            f.write("\n    defw %d" % (n * M["vhalf"]))
        f.write("\n\n")
        f.write("    align 256\n")
        words(f, "SC", gen_sc(), 4,
              "cos,sin of each heading, 8.8 signed.  Index: heading*4.")
        f.write("\n")
        f.write("; RSC: the same turned by a radius of 1..8 half-cells, one page each,\n")
        f.write("; so the page IS the radius and the offset IS heading*4.\n")
        f.write("    align 256\n")
        f.write("RSC\n")
        for r, page in enumerate(rsc, 1):
            f.write("RSC%d ; radius %d half-cells = %d units\n" % (r, r, r * HALF))
            for i in range(0, len(page), 4):
                f.write("    defw " + ",".join("#%04X" % v for v in page[i:i + 4]) + "\n")
        f.write("\n    align 256\n")
        bytes_(f, "NRM", gen_norm(), 16,
               "shift that normalises a depth: index with the HIGH byte of z")
        f.write("\n    align 256\n")
        bytes_(f, "RCPF", rm, 16,
               "FOCAL/z: mantissa is 256+this; index is the LOW byte of z>>NRM")
        f.write("\n    align 256\n")
        bytes_(f, "RCPS", rs, 16,
               "and its shift; add NRM's back: sx = CX + ((x*(256+f))>>s)")
        f.write("\n    align 256\n")
        bytes_(f, "QSQL", ql, 16, "quarter squares n*n/4, low byte")
        f.write("\n    align 256\n")
        bytes_(f, "QSQH", qh, 16, "and high byte")
        gen_prims(f)
    size = os.path.getsize(out)
    print("src/gen_tab3d.inc written, %d lines" % sum(1 for _ in open(out)))
    tables = [("SC", 256), ("RSC", 2048), ("NRM", 256), ("RCPF", 256),
              ("RCPS", 256), ("QSQL", 512), ("QSQH", 512)]
    tot = sum(s for _, s in tables)
    for n, s in tables:
        print("  %-6s %5d B" % (n, s))
    print("  %-6s %5d B of table" % ("", tot))


if __name__ == "__main__":
    main()
