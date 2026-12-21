"""What a fiftieth of a second of the game costs, with machines alive.

    python3 tools/t_tick.py

The frame bench parks its machines, so that the picture is the same picture
every time; parked machines do not think, and the bench says nothing about
what a fight costs.  This stages five fights with three machines driving,
steering and firing, calls TICK ninety-six times in each -- the game's own
routine, on the real Z80, with nothing drawn -- and says what one took.

A frame that takes three fiftieths to draw plays three of these.
"""
from harness import build, boot, to_sector, call
import shots

P0 = -2560                      # where you start
SCOUT, TANK, DRONE, HEAVY, DREAD = range(5)
UP, LEFT, RIGHT, FIRE = 1, 4, 8, 16


def live(cpc, S, slot, kind, x, z, yaw, wait=20):
    """A machine that is out, will not be destroyed, and may fire after
    `wait` thinks."""
    shots.live_enemy(cpc, S, slot, kind, x, z, yaw=yaw, hull=200)
    cpc.write_ram(S["ESTATE"] + slot * shots.ESZ + shots.E_COOL, bytes([wait]))


def coming(c, S):
    live(c, S, 0, TANK, -1100, P0 + 1900, 30)
    live(c, S, 1, TANK, 0, P0 + 2200, 32)
    live(c, S, 2, TANK, 1100, P0 + 1900, 34)


def trading(c, S):
    live(c, S, 0, TANK, -640, P0 + 500, 24, 5)
    live(c, S, 1, TANK, 0, P0 + 760, 32, 9)
    live(c, S, 2, TANK, 640, P0 + 500, 40, 13)


def mixed(c, S):
    live(c, S, 0, SCOUT, -900, P0 + 900, 20)
    live(c, S, 1, TANK, 200, P0 + 1700, 32)
    live(c, S, 2, HEAVY, 900, P0 + 1100, 44, 9)


def in_file(c, S):
    live(c, S, 0, TANK, 0, P0 + 1300, 32)
    live(c, S, 1, TANK, 60, P0 + 1900, 32)
    live(c, S, 2, TANK, -60, P0 + 2500, 32)


def still(i):
    return 0


def driving(i):
    """Forward, weaving, and a shot now and then."""
    return UP | (LEFT if (i // 16) % 2 else RIGHT) | (FIRE if i % 24 == 0 else 0)


SCENES = (
    ("three Tanks coming on, you standing", coming, still),
    ("three Tanks coming on, you driving and firing", coming, driving),
    ("three Tanks standing off, you driving into them", trading, driving),
    ("a Scout, a Tank and a Heavy, you driving", mixed, driving),
    ("three Tanks down one line, you standing", in_file, still),
)


def ticks(S, stage, inp, n=96):
    cpc = boot()
    to_sector(cpc, S)
    shots.hold_enemies(cpc, S)
    stage(cpc, S)
    total, worst = 0, 0
    for i in range(n):
        cpc.write_ram(S["INP"], bytes([inp(i)]))
        cpc.write_ram(S["PLIVES"], bytes([200]))
        us = call(cpc, S["TICK"])
        total += us
        worst = max(worst, us)
    return total // n, worst


if __name__ == "__main__":
    S = build()
    print("a tick, microseconds, over ninety-six of them")
    for name, stage, inp in SCENES:
        mean, worst = ticks(S, stage, inp)
        print("  %-48s %5d   the worst %5d" % (name, mean, worst))
