"""Leave a monkey at the controls for a long time, in every sector.

Nothing here knows how to play.  Keys are pressed at random -- turn, drive,
fire, all at once -- for a minute of each sector with the hull topped up so
that the sector goes on, and then for ten minutes of the whole game with
nothing held back: title, briefing, sector, debrief, base, the lot.

What is checked is that the machine is still the game: the program counter
never leaves the program, the tables are still the tables, the object list
still ends where it ends, and you are still inside the fence.
"""
import os
import random
import sys

from harness import (build, boot, tap, run_to, word, s16, BUILD,
                     K_SPACE, K_UP, K_DOWN, K_LEFT, K_RIGHT)

S = build()
BIN = open(os.path.join(BUILD, "tank.bin"), "rb").read()
LO, HI = S["LOADADR"], S["LOADADR"] + len(BIN)
T0, T1 = S["SC"], S["QSQH"] + 512
KEYS = (K_UP, K_DOWN, K_LEFT, K_RIGHT, K_SPACE)
FAIL = []
random.seed(1985)


def sane(cpc, where):
    pc = cpc.pc
    if not (LO <= pc < HI or 0x37 <= pc <= 0x3A):     # the interrupt vector
        return "the program counter is at %04X (%s)" % (pc, where)
    if cpc.read_ram(S["SHOTDAT"] + 4 * 12, 1)[0] != 0xFE:
        return "the object list has lost its end (%s)" % where
    x, z = s16(word(cpc, S["CAMX"])), s16(word(cpc, S["CAMZ"]))
    if abs(x) > 3840 or abs(z) > 3840:
        return "you are outside the fence at %d,%d (%s)" % (x, z, where)
    return None


def tables(cpc):
    return cpc.read_ram(T0, T1 - T0) == BIN[T0 - LO:T1 - LO]


def monkey(cpc, frames, where, god=False):
    held = set()
    for f in range(0, frames, 5):
        for k in KEYS:
            if random.random() < 0.3:
                if k in held:
                    cpc.key_up(k)
                    held.discard(k)
                else:
                    cpc.key_down(k)
                    held.add(k)
        if god:
            cpc.write_ram(S["PLIVES"], bytes([5]))
        for _ in range(5):
            cpc.run_frames(1)
            bad = sane(cpc, where)
            if bad:
                return bad
    for k in held:
        cpc.key_up(k)
    return None if tables(cpc) else "the tables have been written on (%s)" % where


print("\na monkey at the controls")
for n in range(9):
    cpc = boot()
    cpc.run_frames(90)
    tap(cpc, K_SPACE)
    cpc.write_ram(S["MSEC"], bytes([n]))
    tap(cpc, K_SPACE, 6, 0)
    run_to(cpc, S["GLOOP"])
    bad = monkey(cpc, 3000, "sector %d" % (n + 1), god=True)
    print("  a minute of sector %d                               %s"
          % (n + 1, "ok" if not bad else "FAIL  " + bad))
    if bad:
        FAIL.append(bad)
cpc = boot()
bad = monkey(cpc, 30000, "the whole game")
print("  ten minutes of the whole game                      %s"
      % ("ok" if not bad else "FAIL  " + bad))
if bad:
    FAIL.append(bad)
print("     ended in sector %d with %s salvage"
      % (cpc.read_ram(S["MSEC"], 1)[0] + 1, cpc.read_ram(S["SCORE"], 2)[::-1].hex()))

print()
if FAIL:
    print("FAILED: " + "; ".join(FAIL))
    sys.exit(1)
print("it is still the game")
