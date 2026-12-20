"""The picture itself, against the geometry written the obvious way.

The other tests check the arithmetic a routine at a time.  This one stands
the player at a couple of dozen spots in the sector, lets the Z80 draw the
frame, and compares what is lit inside the slit with what a float renderer
says should be: every object culled the same way, every edge cut at the near
plane, hidden by the same rule, and clipped to the window.

A lit pixel must lie within two pixels of an edge that should be there, and
nearly every pixel of every edge that should be there must be lit.
"""
import math
import sys

from harness import build, boot, to_sector, run_to, setw, word, s16
import model
import prims

S = build()
NEAR, FOCAL, VHALF = 256, 128, 213
SPOTS = [(0, -2560, 0), (300, -1500, 6), (-1500, -1800, 56), (0, 0, 16),
         (0, 0, 48), (1700, 500, 30), (-1700, -1200, 60), (-2300, 1500, 40),
         (2500, -2700, 60), (2800, 2000, 37), (-600, 2500, 26), (350, -1250, 4),
         (-1950, -1700, 5), (2150, -300, 20), (3500, 3500, 40), (-3400, -3300, 9),
         (600, -1500, 0), (-1740, -1260, 2), (2400, 150, 44), (1000, -900, 52)]
MACHINES = ((-300, -1500, 3, 1, 2, 1, 3, 8), (500, -700, 8, 1, 1, 2, 15, 28),
            (-700, -300, 3, 2, 2, 2, 4, 48))


def objects(cpc):
    out, a = [], S["OBJS"]
    while True:
        r = cpc.read_ram(a, 12)
        if r[0] == 0xFE:
            return out
        if r[0] != 0xFF:
            out.append(dict(prim=prims.PRIMS[r[0]], kind=r[1],
                            x=s16(r[2] | r[3] << 8), z=s16(r[4] | r[5] << 8),
                            yaw=r[6], hx=r[7], hz=r[8], step=r[9], base=r[11]))
        a += 12


def want(cpc, loose=False):
    """The segments that should be on the screen, already near-clipped.

    Loosely, for judging what is lit: nothing is dropped for being just off
    to one side, since a pixel of rounding decides that either way."""
    cam = (s16(word(cpc, S["CAMX"])), s16(word(cpc, S["CAMY"])),
           s16(word(cpc, S["CAMZ"])))
    yaw = cpc.read_ram(S["MCAM"], 1)[0]
    far = word(cpc, S["VFAR"])
    cx, cy = word(cpc, S["VPCX"]), word(cpc, S["VPCY"])
    segs = []
    for o in objects(cpc):
        if abs(o["x"] - cam[0]) >= far or abs(o["z"] - cam[2]) >= far:
            continue
        ox, _, oz = model.to_camera((o["x"], 0, o["z"]), (cam[0], 0, cam[2]), yaw)
        if oz < -512 - (9 if loose else -9) or oz >= far + (9 if loose else -9):
            continue
        if not loose and abs(ox) >= max(oz, 0) * 0.375 + 400 - 9:
            continue
        p = o["prim"]
        foot = model.footprint(p, o["hx"], o["hz"], (o["yaw"] + yaw) & 63)
        y0 = o["base"] * VHALF - cam[1]
        vs = []
        for corner, lvl in p.verts:
            fx, fz = (0.0, 0.0) if corner == -1 else foot[corner]
            vs.append((ox + fx, y0 + lvl * o["step"] * VHALF, oz + fz))

        def col(c):                     # where a corner of the footprint lands
            fx, fz = foot[c]
            return None if oz + fz < NEAR else cx + FOCAL * (ox + fx) / (oz + fz)

        seen = []
        if len(p.faces) >= 4:
            import gen3d
            for a, b in gen3d.face_tests(p):
                if a == 0xFF:
                    seen.append(y0 + (b // 2) * o["step"] * VHALF < 0)
                elif a == 0xFE:
                    seen.append(y0 + (b // 2) * o["step"] * VHALF > 0)
                else:
                    ca, cb = col(a // 16), col(b // 16)
                    seen.append(ca is None or cb is None or ca < cb - 0.5)
            pairs = gen3d.edge_faces(p)
        for ei, (a, b) in enumerate(p.edges):
            sure = True
            if len(p.faces) >= 4:
                f1, f2 = (pairs[ei][0] - gen3d.FVIS_AT, pairs[ei][1] - gen3d.FVIS_AT)
                if not (seen[f1] or seen[f2]):
                    continue
                # an edge-on face may go either way by a pixel of rounding
                sure = all(_firm(p, f, col, y0, o) for f in (f1, f2)
                           if not seen[f]) or seen[f1] and seen[f2] or True
            A, B = vs[a], vs[b]
            if A[2] < NEAR and B[2] < NEAR:
                continue
            if A[2] < NEAR:
                A, B = B, A
            if B[2] < NEAR:
                t = (A[2] - NEAR) / (A[2] - B[2])
                B = tuple(A[k] + (B[k] - A[k]) * t for k in range(3))
            segs.append(((cx + FOCAL * A[0] / A[2], cy - FOCAL * A[1] / A[2]),
                         (cx + FOCAL * B[0] / B[2], cy - FOCAL * B[1] / B[2]), sure))
    return segs + skyline(cpc, yaw, cy) + fences(cpc, cam, yaw, cx, cy)


SKYX = (32, 41, 55, 67, 80, 93, 105, 119, 127)
SUNAT, SUNUP, FENCE, FENCEH, FENCER = 12, 30, 4096, 426, 213


def skyline(cpc, yaw, cy):
    """The mountains and the sun: heights read off a table at the heading."""
    tab = cpc.read_ram(S["SKYH"], 72)
    h = [tab[((yaw - 4) & 63) + k] for k in range(9)]
    h[0] += ((h[1] - h[0]) * 3) >> 3
    h[8] = h[7] + ((h[8] - h[7]) >> 1)
    out = [((SKYX[i], cy - h[i]), (SKYX[i + 1], cy - h[i + 1]), True)
           for i in range(8) if h[i] or h[i + 1]]
    k = (SUNAT + 3 - yaw) & 63
    if k < 7:
        x, y = SKYX[k + 1], cy - SUNUP
        d = ((x - 4, y), (x, y - 5), (x + 4, y), (x, y + 5))
        out += [(d[i], d[(i + 1) % 4], True) for i in range(4)]
    return out


def fences(cpc, cam, yaw, cx, cy):
    """The fence: a post every two cells and a rail half way up them, for
    whichever sides are within five cells."""
    out = []
    for axis, side in ((0, 1), (0, -1), (1, 1), (1, -1)):
        along, across = (cam[0], cam[2]) if axis == 0 else (cam[2], cam[0])
        off = side * FENCE - across
        if not (0 <= side * off < 5 * 256):
            continue
        k0 = (along + 256) >> 9
        prev = None
        for k in range(k0 - 3, k0 + 4):
            if abs(k) > 8:
                prev = None
                continue
            w = (512 * k, side * FENCE) if axis == 0 else (side * FENCE, 512 * k)
            x, _, z = model.to_camera((w[0], 0, w[1]), (cam[0], 0, cam[2]), yaw)
            if z < NEAR:
                prev = None
                continue
            sx = cx + FOCAL * x / z
            top = cy - FOCAL * (FENCEH - cam[1]) / z
            rail = cy - FOCAL * (FENCER - cam[1]) / z
            out.append(((sx, top), (sx, cy + FOCAL * cam[1] / z), True))
            if prev:
                out.append((prev, (sx, rail), True))
            prev = (sx, rail)
    return out


def _firm(p, f, col, y0, o):
    return True


def clip(a, b, win):
    """Liang and Barsky, in float; None if nothing of it is in the window."""
    x0, y0, x1, y1 = win
    dx, dy = b[0] - a[0], b[1] - a[1]
    t0, t1 = 0.0, 1.0
    for p, q in ((-dx, a[0] - x0), (dx, x1 - a[0]), (-dy, a[1] - y0), (dy, y1 - a[1])):
        if abs(p) < 1e-12:
            if q < 0:
                return None
            continue
        t = q / p
        if p < 0:
            t0 = max(t0, t)
        else:
            t1 = min(t1, t)
    if t0 > t1:
        return None
    return ((a[0] + dx * t0, a[1] + dy * t0), (a[0] + dx * t1, a[1] + dy * t1))


def lit(cpc, win):
    """What the buffer on show has lit inside the window."""
    base = 0x8000 if cpc.read_ram(S["LBASE"], 1)[0] == 0 else 0xC000
    ram = cpc.read_ram(base, 0x4000)
    out = set()
    for y in range(win[1], win[3] + 1):
        row = (y & 7) * 0x800 + (y >> 3) * 80
        for x in range(win[0], win[2] + 1):
            b = ram[row + (x >> 1)]
            if b & (0xAA if x & 1 == 0 else 0x55):
                out.add((x, y))
    return out


def check(cpc, verbose=False):
    win = tuple(word(cpc, S[n]) for n in ("CLIPX0", "CLIPY0", "CLIPX1", "CLIPY1"))
    cx, cy = word(cpc, S["VPCX"]), word(cpc, S["VPCY"])
    got = lit(cpc, win)
    # the horizon and the sights are not the renderer's
    got = {(x, y) for x, y in got
           if y != cy and not (abs(x - cx) <= 8 and abs(y - cy) <= 8)}

    def raster(segs, w):
        out = set()
        for a, b, _ in segs:
            c = clip(a, b, w)
            if c is None:
                continue
            (xa, ya), (xb, yb) = c
            n = int(max(abs(xb - xa), abs(yb - ya))) + 1
            for i in range(n + 1):
                x, y = xa + (xb - xa) * i / n, ya + (yb - ya) * i / n
                out.add((int(round(x)), int(round(y))))
        return {(x, y) for x, y in out
                if y != cy and not (abs(x - cx) <= 8 and abs(y - cy) <= 8)}

    # what may be lit: a window two pixels generous.  What must be: one mean.
    may = raster(want(cpc, True), (win[0] - 2, win[1] - 2, win[2] + 2, win[3] + 2))
    should = raster(want(cpc), (win[0] + 1, win[1] + 1, win[2] - 1, win[3] - 1))

    def near(p, s, r=2):
        return any((p[0] + i, p[1] + j) in s
                   for i in range(-r, r + 1) for j in range(-r, r + 1))

    stray = [p for p in got if not near(p, may)]
    missing = [p for p in should if not near(p, got)]
    return len(got), len(should), stray, missing


def frames(cpc, n):
    for _ in range(n):
        run_to(cpc, S["FLIPREQ"])
        run_to(cpc, S["GLOOP"])


if __name__ == "__main__":
    import shots
    verbose = "-v" in sys.argv
    cpc = boot()
    to_sector(cpc, S)
    bad = 0
    print("\nthe frame against the float renderer, %d spots" % len(SPOTS))
    for i, (x, z, yaw) in enumerate(SPOTS):
        shots.place(cpc, S, x, z, yaw)
        shots.hold_enemies(cpc, S, MACHINES)
        frames(cpc, 2)
        ng, ns, stray, missing = check(cpc)
        ok = len(stray) <= max(2, ng // 50) and len(missing) <= max(3, ns // 25)
        print("  at %6d,%6d facing %2d   %4d lit %4d wanted   %3d stray %3d missing   %s"
              % (x, z, yaw, ng, ns, len(stray), len(missing), "ok" if ok else "FAIL"))
        if not ok:
            bad += 1
            if verbose:
                print("     stray", sorted(stray)[:12])
                print("     missing", sorted(missing)[:12])
            cpc.screenshot("%s/t_scene_%d.png" % (shots.BUILD, i), scale=1, aspect=True)
    # A frame is drawn while the other buffer is on show, and the two are
    # swapped at the flyback.  If the swap were ever early or late, a still
    # scene photographed at odd moments would not always be the same picture.
    from PIL import ImageChops
    shots.place(cpc, S, 0, 0, 48)
    cpc.run_frames(20)
    ref, torn = None, 0
    for k in range(40):
        cpc.run_frames(1)
        cpc.run_us(137 * k % 19000)
        im = cpc.image().crop((60, 40, 620, 180))
        if ref is None:
            ref = im
        elif ImageChops.difference(ref, im).getbbox() is not None:
            torn += 1
    print("  a still scene, photographed at 40 odd moments         %s"
          % ("ok" if not torn else "FAIL  %d differ" % torn))
    if bad or torn:
        print("FAILED at %d spots" % (bad + torn))
        sys.exit(1)
    print("the picture agrees with the geometry")
