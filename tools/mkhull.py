"""Turn the picture of the inside of the tank into what the game unpacks.

    python3 tools/mkhull.py            art/cockpit.png -> game/hull.inc

The picture is drawn in Aseprite (art/cockpit.aseprite) and exported as a
PNG: 160 by 200, the game's sixteen pens, pixels twice as wide as tall.
What the game keeps of it is very little, so the picture has to keep three
promises, and this says which pixel broke one:

    it is the same on the right as on the left, mirrored: the game stores
    the left half and reflects it;

    it uses the sixteen colours below and no others;

    it is black wherever the game writes -- the slit the world is seen
    through, the two glasses, the window the orders are counted in.  The
    game ORs its pixels in and rubs them out to black, so anything else
    there would show through the figures or be eaten by them.

The left half is cut into three pieces -- the lintel over the slit, the wall
beside it, the dash under it -- and each is packed on its own.  A piece is a
string of tokens, read a bit at a time from the top of a byte; the bytes
that are not bits lie between them in the order they are wanted:

    0    n          n bytes follow, as they are
    10   n          n bytes the same as those a row above
    110  n          n bytes the same as the one before
    111  g  b  n    n bytes from further back: b is the low byte of how far,
                    counted down from the byte being written, and g, less
                    two, how many whole 256s more.  A g of one ends it.

n and g are numbers from one up, written the way ZX0 writes them: a nought
and then a bit for each bit under the top one, and a one to finish.  The
parse is the cheapest there is -- every way of cutting the piece into tokens
is priced -- and what comes out is unpacked again here before it is written.
"""
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(HERE, "art", "cockpit.png")
OUT = os.path.join(HERE, "game", "hull.inc")

# the sixteen pens, as game/tank.asm sets them and as the CPC shows them
INK = [(0, 0, 0), (0, 0, 128), (0, 0, 255), (255, 0, 0), (128, 0, 0), (0, 128, 128),
       (0, 255, 255), (255, 255, 255), (128, 128, 0), (255, 128, 0), (0, 128, 0),
       (0, 255, 0), (128, 0, 128), (255, 0, 255), (128, 255, 0), (128, 128, 128)]
PENTAB = [0x00, 0xC0, 0x0C, 0xCC, 0x30, 0xF0, 0x3C, 0xFC,
          0x03, 0xC3, 0x0F, 0xCF, 0x33, 0xF3, 0x3F, 0xFF]

# first row, rows, bytes across: the three pieces of the left half
PIECES = (("the lintel", 0, 8, 40), ("the wall", 8, 120, 16), ("the dash", 128, 72, 40))

# where the game writes, as game/cockpit.asm and game/hud.asm have it:
# (name, first column, first row, last column, last row)
BLACK = (("the slit", 32, 8, 127, 127),
         ("the glass on the left", 10, 141, 50, 181),
         ("the scanner's glass", 109, 141, 149, 181),
         ("the orders' window", 60, 140, 99, 144))


def pens(path):
    """The picture as 200 rows of 160 pen numbers."""
    im = Image.open(path).convert("RGB")
    if im.size != (160, 200):
        sys.exit("%s is %d by %d; the screen is 160 by 200" % ((path,) + im.size))
    px = im.load()
    rows = []
    for y in range(200):
        row = []
        for x in range(160):
            if px[x, y] not in INK:
                sys.exit("the pixel at %d,%d is %s, which is none of the sixteen pens"
                         % (x, y, px[x, y]))
            row.append(INK.index(px[x, y]))
        rows.append(row)
    return rows


def check(rows):
    for y in range(200):
        for x in range(80):
            if rows[y][x] != rows[y][159 - x]:
                sys.exit("the pixel at %d,%d is pen %d and its mirror at %d,%d is pen %d: "
                         "the two halves must be the same"
                         % (x, y, rows[y][x], 159 - x, y, rows[y][159 - x]))
    for name, x0, y0, x1, y1 in BLACK:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if rows[y][x]:
                    sys.exit("the pixel at %d,%d is pen %d, inside %s: the game writes "
                             "there, so it has to be black" % (x, y, rows[y][x], name))


def screen(rows):
    """Pens to the bytes of mode 0: two pixels a byte, the left one first."""
    return [[(PENTAB[r[2 * b]] & 0xAA) | (PENTAB[r[2 * b + 1]] & 0x55) for b in range(80)]
            for r in rows]


def gbits(n):
    return 2 * n.bit_length() - 1


class Bits:
    """Bits from the top of a byte, with whole bytes lying between them."""
    def __init__(self):
        self.out, self.at, self.n = bytearray(), None, 0

    def bit(self, b):
        if self.n == 0:
            self.at = len(self.out)
            self.out.append(0)
            self.n = 8
        self.n -= 1
        self.out[self.at] |= b << self.n

    def bits(self, *bs):
        for b in bs:
            self.bit(b)

    def gamma(self, n):
        for i in range(n.bit_length() - 2, -1, -1):
            self.bits(0, (n >> i) & 1)
        self.bit(1)

    def byte(self, b):
        self.out.append(b)


def pack(data, width):
    """The cheapest string of tokens that unpacks to data."""
    n = len(data)
    gam = [0] + [gbits(i) for i in range(1, n + 1)]
    cost = [0] * (n + 1)                # of everything from here to the end
    how = [None] * n
    ml = [0] * (n + 1)                  # at this place: how far each offset matches
    for i in range(n - 1, -1, -1):
        d = data[i]
        for o in range(1, i + 1):
            ml[o] = ml[o] + 1 if data[i - o] == d else 0
        best, tok = None, None
        for ln in range(1, min(n - i, 255) + 1):
            c = 1 + gam[ln] + 8 * ln + cost[i + ln]
            if best is None or c < best:
                best, tok = c, ("lit", ln, 0)
        kinds = []
        if i >= width:
            kinds.append((2, width, ml[width]))
        if i >= 1:
            kinds.append((3, 1, ml[1]))
        lo = 1
        while lo <= i:                  # further back: 256 offsets to a price
            hi = min(lo + 255, i)
            m = max(ml[lo:hi + 1])
            if m > 1:
                o = lo + ml[lo:hi + 1].index(m)
                kinds.append((3 + gbits((o - 1) // 256 + 2) + 8, o, m))
            lo += 256
        for pre, o, m in kinds:
            for ln in range(1, m + 1):
                c = pre + gam[ln] + cost[i + ln]
                if c < best:
                    best, tok = c, ("copy", ln, o)
        cost[i], how[i] = best, tok
    b = Bits()
    i = 0
    while i < n:
        kind, ln, o = how[i]
        if kind == "lit":
            b.bit(0)
            b.gamma(ln)
            for v in data[i:i + ln]:
                b.byte(v)
        elif o == width:
            b.bits(1, 0)
            b.gamma(ln)
        elif o == 1:
            b.bits(1, 1, 0)
            b.gamma(ln)
        else:
            b.bits(1, 1, 1)
            b.gamma((o - 1) // 256 + 2)
            b.byte((-o) & 0xFF)
            b.gamma(ln)
        i += ln
    b.bits(1, 1, 1)
    b.gamma(1)
    return bytes(b.out)


def unpack(packed, width):
    """What the game does with it, to be sure of what was written."""
    out, at, buf, left = [], 0, 0, 0

    def bit():
        nonlocal at, buf, left
        if left == 0:
            buf, left = packed[at], 8
            at += 1
        left -= 1
        return (buf >> left) & 1

    def gamma():
        v = 1
        while not bit():
            v = v * 2 + bit()
        return v

    while True:
        if not bit():
            ln = gamma()
            out += packed[at:at + ln]
            at += ln
            continue
        if not bit():
            o = width
        elif not bit():
            o = 1
        else:
            g = gamma()
            if g == 1:
                return out, at
            o = (g - 2) * 256 + 256 - packed[at]
            at += 1
        for _ in range(gamma()):
            out.append(out[-o])


def main():
    rows = pens(SRC)
    check(rows)
    scr = screen(rows)
    lines = ["; made by tools/mkhull.py from art/cockpit.png -- do not edit",
             "; the left half of the hull in three pieces, each of them: the first",
             "; row, how many rows, how many bytes across, and then the piece, packed",
             "HULLPK"]
    total = 0
    for name, y0, n, w in PIECES:
        data = [v for y in range(y0, y0 + n) for v in scr[y][:w]]
        packed = pack(data, w)
        back, used = unpack(packed, w)
        if back != data or used != len(packed):
            sys.exit("%s does not unpack to itself" % name)
        lines.append("    defb %d,%d,%d                ; %s: %d bytes in %d"
                     % (y0, n, w, name, len(data), len(packed)))
        for i in range(0, len(packed), 16):
            lines.append("    defb " + ",".join("#%02X" % v for v in packed[i:i + 16]))
        total += 3 + len(packed)
        print("  %-10s %4d bytes in %4d" % (name, len(data), len(packed)))
    lines.append("HULLPKN equ %d" % len(PIECES))
    open(OUT, "w").write("\n".join(lines) + "\n")
    print("game/hull.inc written: the hull in %d bytes" % total)


if __name__ == "__main__":
    main()
