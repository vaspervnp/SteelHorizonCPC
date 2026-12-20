"""Check the clipper's arithmetic, and the line routine, on the real Z80."""
import os
import random
import subprocess
import sys

sys.path.insert(0, os.path.expanduser("~/cpcemu"))
from cpc import CPC                                           # noqa: E402

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STUB = 0x7000
subprocess.run(["rasm", "game/tank.asm", "-I", "src", "-I", "game",
                "-o", "/tmp/tank", "-s", "-ec", "-os", "/tmp/tank.sym"],
               cwd=HERE, check=True, stdout=subprocess.DEVNULL)
S = {}
for line in open("/tmp/tank.sym"):
    p = line.split()
    if len(p) >= 2 and p[1].startswith("#"):
        S[p[0].upper()] = int(p[1][1:], 16)

cpc = CPC()
cpc.run_frames(120)
cpc.write_ram(0x4000, open("/tmp/tank.bin", "rb").read())


def s16(v):
    return v - 65536 if v >= 32768 else v


def w(addr):
    b = cpc.read_ram(addr, 2)
    return b[0] | (b[1] << 8)


def setw(addr, v):
    cpc.write_ram(addr, bytes([v & 0xFF, (v >> 8) & 0xFF]))


def call(routine):
    code = [0xF3, 0xCD, S[routine] & 0xFF, S[routine] >> 8, 0x18, 0xFE]
    cpc.write_ram(STUB, bytes(code))
    cpc.set_pc(STUB)
    us = 0
    while cpc.pc != STUB + 4 and us < 20000:
        cpc.run_us(1)
        us += 1
    assert us < 20000, routine + " never came back"
    return us


def muldiv(a, b, c):
    setw(S["MDA"], a)
    setw(S["MDB"], b)
    setw(S["MDC"], c)
    cpc.write_ram(STUB, bytes([0xF3, 0xCD, S["MULDIV"] & 0xFF, S["MULDIV"] >> 8,
                               0x22, 0x00, 0x90, 0x18, 0xFE]))
    cpc.set_pc(STUB)
    n = 0
    while cpc.pc != STUB + 7 and n < 20000:
        cpc.run_us(1)
        n += 1
    assert n < 20000, "MULDIV never came back"
    return s16(w(0x9000)), n


print("\nMULDIV, (a*b)/c against Python")
bad, slow = None, 0
for _ in range(300):
    a = random.randrange(-6000, 6000)
    c = random.randrange(-3000, 3000)
    if c == 0:
        continue
    b = random.randrange(-abs(c), abs(c) + 1)   # what Cohen-Sutherland gives
    got, us = muldiv(a, b, c)
    slow = max(slow, us)
    want = min(abs(a) * abs(b) // abs(c), 0x7FFF)
    if ((a < 0) + (b < 0) + (c < 0)) % 2:
        want = -want
    if got != want:
        bad = (a, b, c, got, want)
        break
print("  300 products over quotients   %s%s"
      % ("ok" if bad is None else "FAIL", "" if bad is None else "  %r" % (bad,)))
print("  MULDIV %d us" % slow)


def pixels():
    """Every lit pixel of the mode 0 screen at #C000, as (x,y)."""
    ram = cpc.read_ram(0xC000, 0x4000)
    out = []
    for y in range(200):
        base = (y & 7) * 0x800 + (y >> 3) * 80
        for bx in range(80):
            b = ram[base + bx]
            if b & 0xAA:
                out.append((bx * 2, y))
            if b & 0x55:
                out.append((bx * 2 + 1, y))
    return out


def drawline(x0, y0, x1, y1):
    cpc.write_ram(0xC000, bytes(0x4000))
    cpc.write_ram(S["LX0"], bytes([x0, y0, x1, y1, 0xFF]))
    cpc.write_ram(S["LBASE"], bytes([0]))
    cpc.write_ram(STUB, bytes([0xF3, 0xCD, S["LINE"] & 0xFF, S["LINE"] >> 8,
                               0x18, 0xFE]))
    cpc.set_pc(STUB)
    n = 0
    while cpc.pc != STUB + 4 and n < 40000:
        cpc.run_us(1)
        n += 1
    assert n < 40000, "LINE never came back"
    return pixels(), n


cpc.write_ram(STUB, bytes([0xF3, 0xCD, S["MKROWS"] & 0xFF, S["MKROWS"] >> 8,
                           0x18, 0xFE]))
cpc.set_pc(STUB)
for _ in range(20000):
    if cpc.pc == STUB + 4:
        break
    cpc.run_us(1)

print("\nLINE, the pixels it actually lights")
for a in ((159, 0, 159, 199), (0, 199, 0, 0), (159, 199, 0, 199),
          (0, 0, 159, 0), (0, 0, 159, 199), (10, 190, 150, 10)):
    px, us = drawline(*a)
    if not px:
        print("  %-22s NOTHING DRAWN" % str(a))
        continue
    xs = sorted(set(p[0] for p in px))
    ys = sorted(set(p[1] for p in px))
    print("  %-22s %4d pixels  x %d..%d  y %d..%d  %d us"
          % (str(a), len(px), xs[0], xs[-1], ys[0], ys[-1], us))


print("\nwhere the vertical at x=159 actually goes")
px, _ = drawline(159, 0, 159, 199)
d = {}
for x, y in px:
    d.setdefault(y, []).append(x)
prev = None
for y in range(200):
    v = d.get(y)
    if v != prev:
        print("   y %3d -> x %s" % (y, v))
        prev = v


print("\nROWTAB as MKROWS left it")
for y in (0, 1, 7, 8, 71, 72, 191, 192, 198, 199):
    want = 0xC000 + (y & 7) * 0x800 + (y >> 3) * 80
    got = w(S["ROWTAB"] + y * 2)
    print("   y %3d  got %04X  want %04X  %s"
          % (y, got, want, "ok" if got == want else "WRONG"))
print("   ROWTAB at %04X, ends %04X" % (S["ROWTAB"], S["ROWTAB"] + 400))
