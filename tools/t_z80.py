"""Run the real Z80 routines in a headless CPC and check them against Python.

The tables were checked on their own in t_tables.py; this checks the code that
reads them -- the same answers, out of a 4MHz Z80, and timed while we are here.
"""
import os
import math
import random
import subprocess
import sys

sys.path.insert(0, os.path.expanduser("~/cpcemu"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cpc import CPC                                           # noqa: E402
import prims                                                  # noqa: E402

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SYM, STUB, OUT = "/tmp/v3sym.txt", 0x8000, 0x9000
ANG, CELL, HALF, NEAR = 64, 256, 128, 256
CX, CY, FOCAL = 160, 100, 256

subprocess.run(["rasm", "src/t_entry.asm", "-I", "src", "-o", "/tmp/v3test",
                "-s", "-ec", "-os", SYM], cwd=HERE, check=True,
               stdout=subprocess.DEVNULL)
S = {}
for line in open(SYM):
    p = line.split()
    if len(p) >= 2 and p[1].startswith("#"):
        S[p[0].upper()] = int(p[1][1:], 16)   # rasm mangles case; fold it

cpc = CPC()
cpc.run_frames(120)                       # let the firmware finish booting
cpc.write_ram(0x4000, open("/tmp/v3test.bin", "rb").read())


def s16(v):
    return v - 65536 if v >= 32768 else v


def word(addr):
    b = cpc.read_ram(addr, 2)
    return b[0] | (b[1] << 8)


def tab(name, i):
    return s16(word(S[name.upper()] + i * 2))


def byte(name, i):
    return cpc.read_ram(S[name.upper()] + i, 1)[0]


def run(routine, a=0, de=0, bc=0, hl=None, save24=False):
    """Call a routine from a poked stub.  Returns (HL, C, microseconds).

    The microseconds are counted up to the call's return, so the stub's own
    register loads and the result store are not in the figure.
    """
    pre = [0xF3]                                       # di
    if hl is not None:
        pre += [0x21, hl & 0xFF, (hl >> 8) & 0xFF]
    pre += [0x11, de & 0xFF, (de >> 8) & 0xFF]
    pre += [0x01, bc & 0xFF, (bc >> 8) & 0xFF]
    pre += [0x3E, a & 0xFF]
    body = [0xCD, S[routine.upper()] & 0xFF, S[routine.upper()] >> 8]
    post = [0x22, OUT & 0xFF, OUT >> 8]                # ld (OUT),hl
    if save24:
        post += [0x79, 0x32, (OUT + 2) & 0xFF, (OUT + 2) >> 8]
    code = pre + body + post + [0x18, 0xFE]
    ret_at = STUB + len(pre) + len(body)
    halt_at = STUB + len(pre + body + post)
    cpc.write_ram(STUB, bytes(code))
    cpc.write_ram(OUT, bytes(4))
    cpc.set_pc(STUB)
    # the stub's own prologue first
    us = 0
    while cpc.pc < ret_at and us < 6000:
        cpc.run_us(1)
        us += 1
        if cpc.pc == STUB + len(pre):
            us = 0                                     # start the clock at the call
    assert us < 6000, "%s never came back" % routine
    while cpc.pc != halt_at:
        cpc.run_us(1)
    return s16(word(OUT)), cpc.read_ram(OUT + 2, 1)[0], us


FAIL = []


def check(name, ok, extra=""):
    print("  %-44s %s%s" % (name, "ok" if ok else "FAIL", extra))
    if not ok:
        FAIL.append(name)


# --- the same arithmetic in Python, to compare against exactly --------------
def asr(v, n):
    """SRA floors; so does Python's >>.  The rounding constant needs that."""
    return v >> n


def smul(x, m):
    return x * m


def rot(dx, dz, yaw):
    c, s = tab("SC", yaw * 2), tab("SC", yaw * 2 + 1)
    ox = asr(smul(dx, c) - smul(dz, s) + 128, 8)
    oz = asr(smul(dx, s) + smul(dz, c) + 128, 8)
    return ox + asr(ox, 8), oz + asr(oz, 8)


def divide(x, z):
    k = byte("NRM", z >> 8)
    i = (z >> k) & 0xFF
    sh = byte("RCPS", i) + k
    p = (x << 8) + smul(x, byte("RCPF", i))
    return asr(p + (1 << (sh - 1)), sh)


# --- the arithmetic --------------------------------------------------------
print("\nthe multiplies, against Python")
bad, slow = None, 0
for _ in range(300):
    x, y = random.randrange(256), random.randrange(256)
    hl, _, us = run("MUL8", bc=y)
    # MUL8 wants B and C; the stub only sets BC, so B is the high byte
    hl, _, us = run("MUL8", bc=(x << 8) | y)
    slow = max(slow, us)
    if (hl & 0xFFFF) != ((x * y) & 0xFFFF) or x * y != (hl % 65536):
        bad = (x, y, hl, x * y)
        break
check("MUL8, 300 random byte products", bad is None,
      "" if bad is None else "  %r" % (bad,))
print("      MUL8 %d us" % slow)

bad, slow = None, 0
for _ in range(300):
    x = random.randrange(-32768, 32768)
    m = random.randrange(256)
    lo, hi, us = run("MULS", a=m, de=x & 0xFFFF, save24=True)
    slow = max(slow, us)
    got = (lo & 0xFFFF) | (hi << 16)
    if got >= 1 << 23:
        got -= 1 << 24
    if got != x * m:
        bad = (x, m, got, x * m)
        break
check("MULS, 300 signed 16 x unsigned 8", bad is None,
      "" if bad is None else "  %r" % (bad,))
print("      MULS %d us" % slow)

# --- the rotation ----------------------------------------------------------
print("\nROTXZ, exactly against the same arithmetic in Python")
bad, slow, drift = None, 0, 0.0
for _ in range(400):
    dx = random.randrange(-4000, 4000)
    dz = random.randrange(-4000, 4000)
    yaw = random.randrange(ANG)
    _, _, us = run("ROTXZ", a=yaw, de=dx & 0xFFFF, bc=dz & 0xFFFF)
    slow = max(slow, us)
    got = (s16(word(S["V3OX"])), s16(word(S["V3OZ"])))
    if got != rot(dx, dz, yaw):
        bad = (dx, dz, yaw, got, rot(dx, dz, yaw))
        break
    t = 2.0 * math.pi * yaw / ANG
    c, s = math.cos(t), math.sin(t)
    r = math.hypot(dx, dz)
    if r >= 500:                      # a rounding unit is not a percentage
        drift = max(drift, abs(got[0] - (dx * c - dz * s)) / r,
                    abs(got[1] - (dx * s + dz * c)) / r)
check("400 rotations, byte for byte", bad is None,
      "" if bad is None else "  %r" % (bad,))
print("      off the true circle by %.3f%% of the radius" % (drift * 100))
print("      ROTXZ %d us" % slow)

# --- the footprint ---------------------------------------------------------
print("\nFOOTQ, against the float footprint")
worst, slow = 0.0, 0
for yaw in range(ANG):
    for hx in (1, 3, 8):
        for hz in (1, 4, 8):
            _, _, us = run("FOOTQ", a=yaw, bc=(hx << 8) | hz)
            slow = max(slow, us)
            got = [(s16(word(S["V3FOOT"] + i * 4)),
                    s16(word(S["V3FOOT"] + i * 4 + 2))) for i in range(4)]
            t = 2.0 * math.pi * yaw / ANG
            c, s = math.cos(t), math.sin(t)
            ax, az = hx * HALF * c, hx * HALF * s
            bx, bz = -hz * HALF * s, hz * HALF * c
            want = [(-ax + bx, -az + bz), (ax + bx, az + bz),
                    (ax - bx, az - bz), (-ax - bx, -az - bz)]
            for (gx, gz), (wx, wz) in zip(got, want):
                worst = max(worst, abs(gx - wx), abs(gz - wz))
check("every heading and extent within 2 units", worst <= 2.0,
      "  worst %.2f units" % worst)
print("      FOOTQ %d us for four corners" % slow)

# --- the n-gon footprint ---------------------------------------------------
print("\nFOOTN, against the float footprint")
worst, slow = 0.0, 0
for n in (3, 4, 6, 8, 16):
    ph = prims.ngon_phase(n)
    cpc.write_ram(0x8800, bytes(ph))
    for yaw in (0, 7, 23, 40, 63):
        for r in (1, 5, 8):
            _, _, us = run("FOOTN", a=yaw, bc=(r << 8) | n, hl=0x8800)
            slow = max(slow, us / float(n))
            for i, p in enumerate(ph):
                gx = s16(word(S["V3FOOT"] + i * 4))
                gz = s16(word(S["V3FOOT"] + i * 4 + 2))
                u = 2.0 * math.pi * ((p - yaw) % ANG) / ANG
                worst = max(worst, abs(gx - r * HALF * math.sin(u)),
                            abs(gz - r * HALF * math.cos(u)))
check("3, 4, 6, 8 and 16 sides within 2 units", worst <= 2.0,
      "  worst %.2f units" % worst)
print("      FOOTN %.0f us a corner" % slow)

# --- the divide ------------------------------------------------------------
print("\nPROJ, exactly against the same arithmetic in Python")
bad, slow, worst, n = None, 0, 0.0, 0
for _ in range(400):
    z = random.randrange(NEAR, 16000)
    x = random.randrange(-6000, 6000)
    hl, _, us = run("PROJ", de=x & 0xFFFF, bc=z)
    slow = max(slow, us)
    if hl != divide(x, z):
        bad = (x, z, hl, divide(x, z))
        break
    if 0 <= CX + x * FOCAL / float(z) < 320:          # only where it can be drawn
        worst = max(worst, abs(hl - x * FOCAL / float(z)))
        n += 1
check("400 divides, byte for byte", bad is None,
      "" if bad is None else "  %r" % (bad,))
print("      %d of them on screen, worst %.2f px off the true divide"
      % (n, worst))
print("      PROJ %d us" % slow)
projus = slow

print("\nPROJXY, one normalised depth for both coordinates")
bad, slow = None, 0
for _ in range(200):
    z = random.randrange(NEAR, 16000)
    x = random.randrange(-6000, 6000)
    y = random.randrange(-2000, 2000)
    cpc.write_ram(S["V3VX"], bytes([x & 0xFF, (x >> 8) & 0xFF,
                                    y & 0xFF, (y >> 8) & 0xFF]))
    _, _, us = run("PROJXY", bc=z)
    slow = max(slow, us)
    got = (s16(word(S["V3SX"])), s16(word(S["V3SY"])))
    if got != (divide(x, z), divide(y, z)):
        bad = (x, y, z, got, (divide(x, z), divide(y, z)))
        break
check("200 vertices, both coordinates", bad is None,
      "" if bad is None else "  %r" % (bad,))
print("      PROJXY %d us a vertex, against %d for two PROJ" % (slow, 2 * projus))

print()
if FAIL:
    print("FAILED: " + ", ".join(FAIL))
    sys.exit(1)
print("the Z80 agrees with the float answer")
