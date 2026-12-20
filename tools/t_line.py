"""Check the clipper's arithmetic, and the line routine, on the real Z80."""
import random

from harness import build, boot, call

S = build()
cpc = boot(start=False)


def s16(v):
    return v - 65536 if v >= 32768 else v


def w(addr):
    b = cpc.read_ram(addr, 2)
    return b[0] | (b[1] << 8)


def setw(addr, v):
    cpc.write_ram(addr, bytes([v & 0xFF, (v >> 8) & 0xFF]))


def muldiv(a, b, c):
    setw(S["MDA"], a)
    setw(S["MDB"], b)
    setw(S["MDC"], c)
    us = call(cpc, S["MULDIV"], tail=[0x22, 0x00, 0x90])       # ld (#9000),hl
    return s16(w(0x9000)), us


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
FAIL = []
if bad:
    FAIL.append("MULDIV")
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
    us = call(cpc, S["LINE"])
    return pixels(), us


call(cpc, S["MKROWS"])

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


print("\nthe row table as MKROWS left it")
for y in (0, 1, 7, 8, 71, 72, 191, 192, 198, 199):
    want = 0xC000 + (y & 7) * 0x800 + (y >> 3) * 80
    got = cpc.read_ram(S["ROWL"] + y, 1)[0] | (cpc.read_ram(S["ROWH"] + y, 1)[0] << 8)
    print("   y %3d  got %04X  want %04X  %s"
          % (y, got, want, "ok" if got == want else "WRONG"))
    if got != want:
        FAIL.append("row %d" % y)


def bres(x0, y0, x1, y1):
    """The pixels the old one-pixel-at-a-time loop lit: left to right, the
    error starting at half the long side."""
    if x0 > x1:
        x0, y0, x1, y1 = x1, y1, x0, y0
    dx, dy = x1 - x0, abs(y1 - y0)
    sy = 1 if y1 >= y0 else -1
    out, x, y = [], x0, y0
    if dx >= dy:
        e = dx >> 1
        for _ in range(dx):
            out.append((x, y))
            x += 1
            e -= dy
            if e < 0:
                e += dx
                y += sy
    else:
        e = dy >> 1
        for _ in range(dy):
            out.append((x, y))
            y += sy
            e -= dx
            if e < 0:
                e += dy
                x += 1
    out.append((x, y))
    return out


print("\nLINE, pixel for pixel against Bresenham, 400 random lines")
bad, slow = None, 0.0
for i in range(400):
    a = (random.randrange(160), random.randrange(200),
         random.randrange(160), random.randrange(200))
    if i < 40:                               # the short and the degenerate
        a = (a[0], a[1], min(159, a[0] + i % 5), min(199, a[1] + i % 7))
    elif i < 140:                            # and the upright, either way up
        a = (a[0], a[1], a[0], a[3])
    px, us = drawline(*a)
    want = bres(*a)
    if sorted(px) != sorted(set(want)):
        bad = (a, len(px), len(want))
        break
    if len(want) > 40:
        slow = max(slow, us / float(len(want)))
print("  %s%s" % ("ok" if bad is None else "FAIL", "" if bad is None else "  %r" % (bad,)))
print("  at most %.1f us a pixel on a line of any length" % slow)
if bad:
    FAIL.append("LINE")

print()
if FAIL:
    print("FAILED: " + ", ".join(FAIL))
    raise SystemExit(1)
print("the line routine and the clipper's arithmetic are right")
