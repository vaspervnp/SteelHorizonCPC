#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Mark the tables against the float answer.

It reads the .inc that was actually written -- not the generator's variables --
so a formatting slip counts as a failure too.  Then it walks the whole integer
path the Z80 walks, for every primitive at every heading over a grid of camera
and object placements, and reports the worst error in pixels.

    python3 tools/t_tables.py
"""
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import model                                                   # noqa: E402
import prims                                                   # noqa: E402
from gen3d import ANG, CELL, HALF, MODES, NEAR, RMAX          # noqa: E402

INC = os.path.join(os.path.dirname(HERE), "src", "gen_tab3d.inc")
MODE = int(os.environ.get("V3D_MODE", "0"))
M = MODES[MODE]


def read_inc(path):
    """Lay the include down the way the assembler would: one flat image plus
    label offsets, with `align 256` honoured.  Reading through the image is
    what makes RSC's one-page-per-radius claim testable."""
    img, labels, cur = bytearray(), {}, None
    lab = re.compile(r"^([A-Za-z_][A-Za-z0-9_]*)\s*$")
    equ = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*\s+equ\s", re.I)
    for line in open(path):
        line = line.split(";")[0]
        s = line.strip()
        if not s or equ.match(s):
            continue
        if s.lower().startswith("align"):
            n = int(s.split()[1])
            while len(img) % n:
                img.append(0)
            continue
        m = lab.match(s)
        if m and not line.startswith(" "):
            labels[m.group(1)] = len(img)
            continue
        for kind in ("defw", "defb"):
            if s.lower().startswith(kind):
                raw = [v.strip() for v in s[4:].split(",")]
                if not all(v.startswith("#") for v in raw):
                    break                       # defw of a label, not data
                for v in (int(r.lstrip("#"), 16) for r in raw):
                    if kind == "defw":
                        img += bytes((v & 0xFF, (v >> 8) & 0xFF))
                    else:
                        img.append(v & 0xFF)
                break
    return img, labels


IMG, LAB = read_inc(INC)


class _Tab:
    def __init__(self, name):
        self.at = LAB[name]

    def __getitem__(self, i):
        return IMG[self.at + i]


class _Tabs:
    def __getitem__(self, name):
        return _Tab(name)


T = _Tabs()
FAIL = []


def check(name, ok, detail=""):
    print("  %-34s %s%s" % (name, "ok" if ok else "FAILED", detail))
    if not ok:
        FAIL.append(name)


def w(tab, i):
    """signed word i of a table"""
    v = T[tab][i * 2] | (T[tab][i * 2 + 1] << 8)
    return v - 65536 if v >= 32768 else v


def qmul(a, b):
    """exactly what the Z80 does: a*b for two unsigned bytes, out of QSQ."""
    def f(n):
        return T["QSQL"][n] | (T["QSQH"][n] << 8)
    return f(a + b) - f(abs(a - b))


def smul16x8(x, m):
    """signed 16-bit x times unsigned byte m, built from the byte multiply."""
    neg = x < 0
    x = abs(x)
    r = (qmul(x >> 8, m) << 8) + qmul(x & 0xFF, m)
    return -r if neg else r


def asr(v, s):
    """SRA: an arithmetic shift rounds towards minus infinity, and the
    rounding constant added before it only works if this one does too."""
    return v >> s


# ---------------------------------------------------------------- the tables
print("tables, MODE %d" % MODE)

bad = max(abs(qmul(a, b) - a * b) for a in range(0, 256, 3) for b in range(256))
check("quarter squares, a*b exact", bad == 0, "  worst %d" % bad)

e = 0.0
for a in range(ANG):
    t = 2 * math.pi * a / ANG
    e = max(e, abs(w("SC", a * 2) - math.cos(t) * 255),
            abs(w("SC", a * 2 + 1) - math.sin(t) * 255))
check("SC cos/sin, scaled by 255", e <= 0.5, "  worst %.2f of 255" % e)
check("no |SC| needs nine bits",
      max(abs(w("SC", i)) for i in range(128)) <= 255)

e = 0.0
for r in range(1, RMAX + 1):
    base = (r - 1) * 64
    for a in range(ANG):
        t = 2 * math.pi * a / ANG
        e = max(e, abs(w("RSC", (base + a) * 2) - r * HALF * math.cos(t)),
                abs(w("RSC", (base + a) * 2 + 1) - r * HALF * math.sin(t)))
check("RSC radius x cos/sin", e <= 0.5, "  worst %.2f units" % e)
pages = all(LAB["RSC%d" % r] == LAB["RSC"] + (r - 1) * 256
            for r in range(1, RMAX + 1)) and LAB["RSC"] % 256 == 0
check("RSC is one page per radius", pages,
      "  radius %d is at RSC+%d" % (RMAX, LAB["RSC%d" % RMAX] - LAB["RSC"]))
check("the paged tables start on a page",
      all(LAB[t] % 256 == 0 for t in ("SC", "RSC", "NRM", "RCPF", "RCPS", "QSQL", "QSQH")))

def divide(x, z):
    """The perspective divide, integers only, exactly as the Z80 has it."""
    k = T["NRM"][z >> 8]
    i = (z >> k) & 0xFF                            # low byte of the 9-bit depth
    s = T["RCPS"][i] + k
    p = (x << 8) + smul16x8(x, T["RCPF"][i])       # x * (256 + f)
    return asr(p + (1 << (s - 1)), s)              # shift, rounding to nearest


check("NRM normalises every depth",
      all(256 <= (z >> T["NRM"][z >> 8]) <= 511 for z in range(NEAR, 32768)))
worst, where = 0.0, None
for z in list(range(NEAR, 1024)) + list(range(1024, 32768, 7)):
    for x in (-4096, -1000, -256, -17, 17, 256, 1000, 4096):
        want = M["focal"] * x / float(z)
        if abs(want) > M["cx"]:         # off the screen; the clipper's problem
            continue
        e = abs(divide(x, z) - want)
        if e > worst:
            worst, where = e, (x, z)
check("RCPF/RCPS perspective divide", worst < 1.5,
      "  worst %.2f px at x=%d z=%d" % ((worst,) + where))


# ------------------------------------------------------- the whole pipeline
def screen_int(prim, obj, hx, hz, cam, yaw):
    """The frame's own arithmetic, integers only, exactly as the Z80 has it."""
    dx, dy, dz = obj[0] - cam[0], obj[1] - cam[1], obj[2] - cam[2]
    c, s = w("SC", yaw * 2), w("SC", yaw * 2 + 1)

    def mul(v, k):                       # 16-bit v by a signed 8.8 k
        return smul16x8(v, abs(k)) * (1 if k >= 0 else -1)

    # accumulate in 24 bits and shift ONCE, rounding: two truncations here
    # cost two units of depth, and two units of depth is a pixel up close.
    ox = asr(mul(dx, c) - mul(dz, s) + 128, 8)
    oz = asr(mul(dx, s) + mul(dz, c) + 128, 8)
    ox, oz = ox + asr(ox, 8), oz + asr(oz, 8)      # undo the 255/256
    if prim.foot == "quad":
        ax, az = w("RSC", ((hx - 1) * 64 + yaw) * 2), w("RSC", ((hx - 1) * 64 + yaw) * 2 + 1)
        bz, bx = w("RSC", ((hz - 1) * 64 + yaw) * 2), -w("RSC", ((hz - 1) * 64 + yaw) * 2 + 1)
        foot = [(-ax + bx, -az + bz), (ax + bx, az + bz),
                (ax - bx, az - bz), (-ax - bx, -az - bz)]
    else:
        n = int(prim.foot[4:])
        foot = []
        for ph in prims.ngon_phase(n):
            i = (ph - yaw) % ANG
            foot.append((w("RSC", ((hx - 1) * 64 + i) * 2 + 1),
                         w("RSC", ((hx - 1) * 64 + i) * 2)))
    out = []
    for corner, y in prim.verts:
        fx, fz = (0, 0) if corner == 0xFF or corner == -1 else foot[corner]
        vx, vy, vz = ox + fx, dy + y * HALF, oz + fz
        if vz < NEAR:
            out.append(None)
            continue
        out.append((M["cx"] + divide(vx, vz), M["cy"] - divide(vy, vz)))
    return out


print("\nthe whole pipeline against float, on-screen vertices only")
worst, where, n, all_e = 0.0, None, 0, []
for p in prims.PRIMS:
    pw = 0.0
    for yaw in range(ANG):
        for ox, oz in ((0, 1024), (700, 1500), (-1300, 900), (300, 3000)):
            for hx, hz in ((1, 1), (2, 3), (4, 4), (8, 2)):
                cam = (0, 128, 0)
                gi = screen_int(p, (ox, 0, oz), hx, hz, cam, yaw)
                gf = model.vertices(p, (ox, 0, oz), hx, hz, cam, yaw)
                for a, b in zip(gi, gf):
                    pf = model.project(b, MODE)
                    if a is None or pf is None:
                        continue
                    if not (0 <= pf[0] < M["w"] and 0 <= pf[1] < M["h"]):
                        continue            # only what the player can see
                    n += 1
                    e = max(abs(a[0] - pf[0]), abs(a[1] - pf[1]))
                    all_e.append(e)
                    if e > pw:
                        pw = e
                    if e > worst:
                        worst, where = e, (p.name, yaw, ox, oz, hx, hz)
    print("  %-8s worst %.2f px" % (p.name, pw))
all_e.sort()
med = all_e[len(all_e) // 2]
p99 = all_e[int(len(all_e) * 0.99)]
print("  %-8s median %.2f px, 99th %.2f px, worst %.2f px"
      % ("all", med, p99, worst))
check("%d on-screen vertices within 2 px" % n, worst < 2.0,
      "  worst %.2f px  %s" % (worst, where))

print()
if FAIL:
    print("FAILED: " + ", ".join(FAIL))
    sys.exit(1)
print("all tables agree with the float answer")
