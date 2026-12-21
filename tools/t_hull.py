"""The inside of the tank, against the picture it was packed from.

A sector is started and both buffers are read back a pixel at a time.
Outside the slit and off the glass, every pixel must be the pen that
art/cockpit.png has there: the packing, the unpacking on the Z80 and the
reflection of the left half into the right are all in that one comparison.
On the glass the game must have written something, and what it writes
there must leave the picture round it alone -- through a pause, and in a
sector that has a beacon to count as well.
"""
import sys

import os

from harness import build, boot, to_sector, run_to, tap, call, word, setw, BUILD, K_SPACE
import mkhull
import shots

S = build()
PIC = mkhull.pens(mkhull.SRC)
FAIL = []
OB_DEFEND = 3                   # game/flow.asm: the orders are to keep a beacon standing


def check(name, ok, note=""):
    print("  %-52s %s%s" % (name, "ok" if ok else "FAIL", note if not ok else ""))
    if not ok:
        FAIL.append(name)


def pens(cpc, base):
    """A buffer as 200 rows of 160 pen numbers."""
    ram = cpc.read_ram(base, 0x4000)
    rows = []
    for y in range(200):
        at = (y & 7) * 0x800 + (y >> 3) * 80
        row = []
        for b in ram[at:at + 80]:
            row.append((b >> 7 & 1) | (b >> 3 & 1) << 1 | (b >> 5 & 1) << 2 | (b >> 1 & 1) << 3)
            row.append((b >> 6 & 1) | (b >> 2 & 1) << 1 | (b >> 4 & 1) << 2 | (b & 1) << 3)
        rows.append(row)
    return rows


def glass(x, y):
    return any(x0 <= x <= x1 and y0 <= y <= y1 for _, x0, y0, x1, y1 in mkhull.BLACK)


def wrong(cpc):
    """Pixels of the hull, in either buffer, that are not the picture's."""
    bad = []
    for base in (0xC000, 0x8000):
        got = pens(cpc, base)
        bad += [(base, x, y, got[y][x], PIC[y][x]) for y in range(200) for x in range(160)
                if not glass(x, y) and got[y][x] != PIC[y][x]]
    return bad


def lit(cpc, base, x0, y0, x1, y1):
    got = pens(cpc, base)
    return sum(1 for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if got[y][x])


print("\nthe hull against art/cockpit.png")
cpc = boot()
cpc.run_frames(90)                      # the title is up: the tables are made
us = call(cpc, S["HULL"], limit=3000000)
print("     both buffers are given their hull in %d milliseconds" % (us // 1000))
check("it takes less than half a second", us < 500000, "  %d us" % us)

cpc = boot()
to_sector(cpc, S)
shots.hold_enemies(cpc, S)
shots.frames(cpc, S, 3)
bad = wrong(cpc)
check("both buffers are the picture, pixel for pixel", not bad,
      "  %d differ, the first %s" % (len(bad), bad[:1]))
for base in (0xC000, 0x8000):
    row = pens(cpc, base)[68]
    check("the horizon is laid across the slit in &%04X" % base,
          all(row[x] & 1 for x in range(32, 128)),
          "  " + "".join("%x" % v for v in row[32:128]))
    check("  the score and the hull are on the left glass",
          lit(cpc, base, 10, 141, 50, 168) > 100)
    check("  what the orders count is in the middle window",
          lit(cpc, base, 60, 140, 99, 144) > 40)
    check("  and you are on the scanner", lit(cpc, base, 127, 156, 131, 163) >= 3)

# P holds everything, says so across the scanner, and gives the glass back
cpc.key_down("p")
cpc.run_frames(12)
cpc.key_up("p")
cpc.run_frames(12)
said = sorted(lit(cpc, base, 114, 144, 145, 148) for base in (0xC000, 0x8000))
check("PAUSED is written across the scanner, in one buffer", said[1] > 60 and said[0] < 8,
      "  %d and %d lit" % tuple(said))
cpc.key_down("p")
cpc.run_frames(12)
cpc.key_up("p")
cpc.run_frames(12)
shots.frames(cpc, S, 3)
left = max(lit(cpc, base, 114, 144, 145, 148) for base in (0xC000, 0x8000))
check("and is gone when the game goes on", left < 8, "  %d lit" % left)
check("with the hull as it was", not wrong(cpc))

# a sector with a beacon in it: one more line on the left glass
for n in range(9):
    cpc = boot()
    cpc.run_frames(90)
    tap(cpc, K_SPACE)
    cpc.write_ram(S["MSEC"], bytes([n]))
    tap(cpc, K_SPACE, 6, 0)
    run_to(cpc, S["GLOOP"])
    if cpc.read_ram(S["OBJKIND"], 1)[0] == OB_DEFEND:
        break
else:
    sys.exit("no sector has a beacon")
shots.frames(cpc, S, 3)
for base in (0xC000, 0x8000):
    check("sector %d, &%04X: BEACON and its points on the glass" % (n + 1, base),
          lit(cpc, base, 10, 170, 50, 174) > 40 and lit(cpc, base, 10, 176, 50, 180) >= 2)
check("and the hull is the picture there too", not wrong(cpc))
cpc.screenshot("%s/hull_beacon.png" % shots.BUILD, scale=1, aspect=True)

# The packed picture lies straight after the display list, in what used to
# be the list's own second half.  A list that fills must stop short of it.
BIN = open(os.path.join(BUILD, "tank.bin"), "rb").read()
packed = BIN[0x8000 - S["LOADADR"]:]
check("the picture is where START put it", cpc.read_ram(S["HULLPK"], len(packed)) == packed)
setw(cpc, S["DLP"], S["DLIST"] + 760)
stub = [0xF3, 0x01, 0x8C, 0x7F, 0xED, 0x49,         # di: ld bc,#7F8C: out (c),c
        0x06, 0x40,                                 # ld b,64
        0xC5, 0x21, 0x34, 0x12, 0x11, 0x78, 0x56,   # push bc: ld hl,..: ld de,..
        0xCD, S["EMIT"] & 0xFF, S["EMIT"] >> 8,     # call EMIT
        0xC1, 0x10, 0xF3, 0x18, 0xFE]               # pop bc: djnz: and stay
cpc.write_ram(0xBF00, bytes(stub))
cpc.set_pc(0xBF00)
run_to(cpc, 0xBF00 + len(stub) - 2)
end = word(cpc, S["DLP"]) - S["DLIST"]
check("sixty-four lines too many leave the list at 768 bytes", end == 768, "  %d" % end)
check("and the picture behind it as it was",
      cpc.read_ram(S["HULLPK"], len(packed)) == packed)

print()
if FAIL:
    print("FAILED: " + "; ".join(FAIL))
    sys.exit(1)
print("the hull is the picture")
