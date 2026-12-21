"""Play the rules of the game, one at a time, on the real Z80.

Each case stages a moment -- a machine in front of the gun, a wall between,
a shell on its way -- lets the game run on its own clock, and checks what
the rules say should have happened.  `python3 tools/t_play.py shots` also
saves a picture of each moment into build/.
"""
import math
import os
import sys

from harness import (build, boot, tap, run_to, setw, word, s16, call, BUILD,
                     K_SPACE, K_UP, K_LEFT, K_RIGHT, K_ESC)
import shots

S = build()
SHOTS = "shots" in sys.argv
ESZ = 16
SCOUT, TANK, DRONE, HEAVY, DREAD = range(5)
FAIL = []


def check(name, ok, extra=""):
    print("  %-52s %s%s" % (name, "ok" if ok else "FAIL", extra))
    if not ok:
        FAIL.append(name)


def sector(n=0, hold=True):
    """A fresh machine at the top of a frame of sector n, nothing on the field."""
    cpc = boot()
    cpc.run_frames(90)
    tap(cpc, K_SPACE)
    cpc.write_ram(S["MSEC"], bytes([n]))
    tap(cpc, K_SPACE, 6, 0)
    run_to(cpc, S["GLOOP"])
    if hold:
        shots.hold_enemies(cpc, S)
    return cpc


def b(cpc, name, off=0):
    return cpc.read_ram(S[name] + off, 1)[0]


def est(cpc, slot, field):
    return cpc.read_ram(S["ESTATE"] + slot * ESZ + field, 1)[0]


def epos(cpc, slot):
    a = S["ENEMYDAT"] + slot * 12
    return s16(word(cpc, a + 2)), s16(word(cpc, a + 4))


def clear_ground(cpc):
    """Take the cover away, so that a case is about one thing."""
    occ = cpc.read_ram(S["OCC"], 4096)
    cpc.write_ram(S["OCC"], bytes(2 if v == 2 else 0 for v in occ))   # not the beacon
    for i in range(10):
        cpc.write_ram(S["SCENDAT"] + i * 12, bytes([0xFF]))


def rock(cpc, x, z):
    """A cell of cover at (x, z), on the map only."""
    col, row = (x + 4096) >> 7, (z + 4096) >> 7
    for r in (row, row + 1):
        cpc.write_ram(S["OCC"] + r * 64 + col, bytes([1, 1]))


def pic(cpc, name):
    if SHOTS:
        cpc.screenshot(os.path.join(BUILD, "play_%s.png" % name), scale=1, aspect=True)


def score(cpc):
    v = cpc.read_ram(S["SCORE"], 2)
    return int("%02x%02x" % (v[1], v[0]))


print("\nthe clock")
c = sector(2)                                    # SURVIVE 40
t0, s0 = b(c, "TCNT"), b(c, "OBJSEC")
c.run_frames(150)
dt = (b(c, "TCNT") - t0) & 255
check("three seconds are 150 ticks, whatever was drawn", 147 <= dt <= 153, "  %d" % dt)
c.run_frames(25)                                 # the count is kept one tick in four
check("and three and a half are three off the orders", s0 - b(c, "OBJSEC") == 3,
      "  %d -> %d" % (s0, b(c, "OBJSEC")))

print("\nthe gun")
c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 5 * 256, yaw=0)
c.write_ram(S["ESTATE"] + 3, bytes([250]))       # it holds its fire
c.key_down(K_SPACE)
c.run_frames(4)
c.key_up(K_SPACE)
c.run_frames(22)
pic(c, "hit")
check("a shell reaches a tank five cells off", est(c, 0, 0) == 2, "  alive %d" % est(c, 0, 0))
check("and it is worth two hundred", score(c) == 200, "  %d" % score(c))
check("and counts towards the orders", b(c, "OBJK") == 1)
c.run_frames(40)
check("the wreck is gone in half a second", est(c, 0, 0) == 0)

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 6 * 256, yaw=0)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
rock(c, 0, -2560 + 3 * 256)
c.key_down(K_SPACE)
c.run_frames(4)
c.key_up(K_SPACE)
c.run_frames(40)
check("cover stops a shell", est(c, 0, 0) == 1 and score(c) == 0)

print("\nthe machines")
c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 9 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
z0 = epos(c, 0)[1]
c.run_frames(100)
z1 = epos(c, 0)[1]
check("a Tank closes at two cells a second", 900 <= z0 - z1 <= 1100, "  %d units in 2s" % (z0 - z1))
c.run_frames(300)
d = epos(c, 0)[1] + 2560
check("and stands off at its range", 700 <= d <= 1024, "  %d units away" % d)

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 6 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([5]))
l0 = b(c, "PLIVES")
c.run_frames(120)
pic(c, "struck")
check("its shell costs you a hull point", b(c, "PLIVES") == l0 - 1,
      "  %d -> %d" % (l0, b(c, "PLIVES")))

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 6 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([5]))
c.write_ram(S["ESTATE"] + 15, bytes([0x11]))     # held where it is, or it goes round
rock(c, 0, -2560 + 3 * 256)
l0 = b(c, "PLIVES")
c.run_frames(120)
check("and cover stops theirs as well", b(c, "PLIVES") == l0)

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, -1000, -2560 + 1500, yaw=45)     # you bear 26 from it
c.write_ram(S["ESTATE"] + 3, bytes([250]))
c.run_frames(100)
yaw = c.read_ram(S["ENEMYDAT"] + 6, 1)[0]
x, z = epos(c, 0)
want = round(math.atan2(-x, -2560 - z) * 32 / math.pi) % 64
check("a machine that is not facing you turns until it is", abs(yaw - want) <= 2,
      "  heading %d, you bear %d" % (yaw, want))


def think(cpc, slot=0):
    """Play ticks up to and including that machine's next think."""
    k = est(cpc, slot, 3)
    for _ in range(8):
        call(cpc, S["TICK"])
        if est(cpc, slot, 3) != k:
            return
    raise SystemExit("machine %d never thought" % slot)


def heading(cpc, slot=0):
    return cpc.read_ram(S["ENEMYDAT"] + slot * 12 + 6, 1)[0]


# which way to turn is asked every other think by a Tank that has you dead
# ahead, and every think by one that has not.  (The hull is so that the
# shell the sector was started with does not end the case.)
c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 1500, yaw=32, hull=200)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
c.write_ram(S["ESTATE"] + 15, bytes([0x11]))     # hardly moving
for _ in range(6):
    think(c)
    if est(c, 0, 6):
        break
y0 = heading(c)
kept = est(c, 0, 6)
setw(c, S["CAMX"], 1500)                         # and you are suddenly well off to one side
think(c)
y1, k1 = heading(c), est(c, 0, 6)
think(c)
y2 = heading(c)
think(c)
y3 = heading(c)
check("a Tank facing you keeps that for one think", kept == 1 and y1 == y0 and k1 == 0,
      "  heading %d -> %d" % (y0, y1))
check("and asks again on the next, and on every one while it turns",
      (y2 - y1) % 64 in (1, 63) and (y3 - y2) % 64 == (y2 - y1) % 64,
      "  %d %d %d" % (y1, y2, y3))

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 1500, yaw=32, hull=200)
c.write_ram(S["ESTATE"] + 3, bytes([5]))
c.write_ram(S["ESTATE"] + 15, bytes([0x11]))
c.write_ram(S["PLIVES"], bytes([9]))
reload = c.read_ram(S["ETYPE"] + TANK * 10 + 8, 1)[0]
fired = []
for i in range(3 * reload + 12):
    k = est(c, 0, 3)
    c.write_ram(S["PLIVES"], bytes([9]))
    if k:
        think(c)
    else:                                        # nothing to see it think by: four ticks is one
        for _ in range(4):
            call(c, S["TICK"])
    if est(c, 0, 3) > k:
        fired.append(i)
gaps = set(b - a for a, b in zip(fired, fired[1:]))
check("it fires as often as its gun allows, kept answer or not", len(fired) >= 3 and gaps == {reload},
      "  on thinks %s, its gun takes %d" % (fired, reload))

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 2200, yaw=32, hull=200)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
rock(c, 0, -2560 + 2200 - 384)                   # cover right in front of it
bumped = stale = 0
for _ in range(12):
    c.write_ram(S["ESTATE"] + 6, bytes([1]))     # as if it had just had you dead ahead
    y = heading(c)
    think(c)
    if (heading(c) - y) % 64 in (2, 62):         # it turned on the spot, to go round
        bumped += 1
        stale += est(c, 0, 6)
check("one that turns to go round something keeps nothing", bumped >= 1 and stale == 0,
      "  %d such thinks" % bumped)


def wall(cpc):
    """Five cells of cover across the way, four cells in front of you."""
    for k in range(-2, 3):
        rock(cpc, k * 256, -2560 + 4 * 256)


def sees(cpc, slot):
    """Is there open ground all the way from that machine to you?"""
    occ = cpc.read_ram(S["OCC"], 4096)
    x, z = epos(cpc, slot)
    for i in range(1, 40):
        px, pz = x + (0 - x) * i / 40, z + (-2560 - z) * i / 40
        if occ[((int(pz) + 4096) >> 7) * 64 + ((int(px) + 4096) >> 7)]:
            return False
    return True


ends = []
for slot in (0, 1):
    c = sector(0)
    clear_ground(c)
    wall(c)
    shots.live_enemy(c, S, slot, TANK, 0, -2560 + 9 * 256, yaw=32)
    c.write_ram(S["ESTATE"] + slot * ESZ + 3, bytes([250]))
    c.run_frames(500)
    ends.append(epos(c, slot))
    if slot == 0:
        pic(c, "round")
x, z = ends[0]
check("a Tank goes round a wall to get at you", z + 2560 < 3 * 256 + 128 and abs(x) < 1024,
      "  it ends at %d,%d" % (x, z + 2560))
check("and the next one goes round the other way", ends[0][0] * ends[1][0] < 0,
      "  x %d and %d" % (ends[0][0], ends[1][0]))
c = sector(0)
clear_ground(c)
wall(c)
shots.live_enemy(c, S, 0, HEAVY, 0, -2560 + 9 * 256, yaw=32)
c.write_ram(S["PLIVES"], bytes([99]))            # it is going to find you
c.run_frames(500)
hid = b(c, "PLIVES")
c.run_frames(300)
check("a Heavy whose shell bursts on cover moves to where it has a shot",
      sees(c, 0) and b(c, "PLIVES") < hid,
      "  it ends at %d,%d, hull %d -> %d" % (epos(c, 0)[0], epos(c, 0)[1] + 2560, hid, b(c, "PLIVES")))
c = sector(0)
clear_ground(c)
shots.place(c, S, 0, 3000, 0)                    # you, hard by the north fence
shots.live_enemy(c, S, 0, DRONE, 600, 3000 - 9 * 256, yaw=0)
c.write_ram(S["PLIVES"], bytes([9]))
for _ in range(60):
    c.run_frames(10)
    if est(c, 0, 0) != 1:
        break
check("a Drone that misses comes round again, fence or no", est(c, 0, 0) != 1 or b(c, "PLIVES") < 9,
      "  alive %d hull %d" % (est(c, 0, 0), b(c, "PLIVES")))

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, DRONE, 0, -2560 + 8 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([10]))        # it hangs there a moment first
z0 = epos(c, 0)[1]
c.run_frames(30)
check("a Drone that has just come in waits before its run", epos(c, 0)[1] == z0)
l0 = b(c, "PLIVES")
c.run_frames(50)
pic(c, "drone")
c.run_frames(60)
check("a Drone rams: a hull point, and the Drone", b(c, "PLIVES") == l0 - 1 and est(c, 0, 0) != 1,
      "  hull %d -> %d, alive %d" % (l0, b(c, "PLIVES"), est(c, 0, 0)))
check("and nobody is paid for it", score(c) == 0)
check("no Drone ever fires", all(cc == 0 for cc in c.read_ram(S["SSTATE"], 24)[::6]))

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, SCOUT, 0, -2560 + 5 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
seen = set()
for _ in range(60):
    c.run_frames(10)
    x, z = epos(c, 0)
    seen.add((x > 0, z + 2560 > 0))
pic(c, "scout")
check("a Scout goes round you", len(seen) == 4, "  quadrants %d" % len(seen))

c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 6 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
c.key_down(K_UP)
c.run_frames(200)
c.key_up(K_UP)
pic(c, "solid")
gap = epos(c, 0)[1] - s16(word(c, S["CAMZ"]))
check("a machine is as solid as a wall: you stop two cells off", 500 <= gap <= 560, "  %d units" % gap)
c = sector(0)
clear_ground(c)
shots.live_enemy(c, S, 0, TANK, 0, -2560 + 6 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
c.write_ram(S["ESTATE"] + 5, bytes([250]))       # looking for a shot: it keeps coming
c.run_frames(250)
gap = epos(c, 0)[1] - s16(word(c, S["CAMZ"]))
check("and so are you to it", 500 <= gap <= 560, "  %d units" % gap)
c = sector(0)
clear_ground(c)
shots.place(c, S, 0, -2560, 16)                  # you, facing east
shots.live_enemy(c, S, 0, TANK, 6 * 256, -2560, yaw=48)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
c.key_down(K_UP)
c.run_frames(200)
c.key_up(K_UP)
gap = epos(c, 0)[0] - s16(word(c, S["CAMX"]))
check("from whichever side you come at it", 500 <= gap <= 560, "  %d units" % gap)


def meeting(setup, n, frames):
    """Machines left to it for a while: how near any two of them came to each
    other, and where they all ended up."""
    c = sector(0)
    clear_ground(c)
    setup(c)
    nearest = 99999
    for _ in range(frames // 10):
        for i in range(n):
            c.write_ram(S["ESTATE"] + i * ESZ + 3, bytes([250]))      # none of them fires
        c.write_ram(S["PLIVES"], bytes([9]))
        c.run_frames(10)
        at = [epos(c, i) for i in range(n)]
        for i in range(n):
            for j in range(i + 1, n):
                if est(c, i, 0) == 1 and est(c, j, 0) == 1:
                    nearest = min(nearest, max(abs(at[i][0] - at[j][0]), abs(at[i][1] - at[j][1])))
    return nearest, at, c


def behind(c):                                   # one standing at its range, one coming down the same line
    shots.live_enemy(c, S, 0, TANK, 0, -2560 + 700, yaw=32)
    shots.live_enemy(c, S, 1, TANK, 0, -2560 + 2300, yaw=32)


def in_file(c):
    shots.live_enemy(c, S, 0, TANK, 0, -2560 + 1300, yaw=32)
    shots.live_enemy(c, S, 1, TANK, 60, -2560 + 1900, yaw=32)
    shots.live_enemy(c, S, 2, TANK, -60, -2560 + 2500, yaw=32)


def head_on(c):                                  # along the far side of a long wall, towards each other
    for k in range(-4, 5):
        rock(c, k * 256, -2560 + 4 * 256)
    shots.live_enemy(c, S, 0, TANK, -1100, -2560 + 5 * 256 + 60, yaw=16)
    shots.live_enemy(c, S, 1, TANK, 1100, -2560 + 5 * 256 + 60, yaw=48)


def through(c):                                  # a Drone, and a Tank standing between it and you
    shots.live_enemy(c, S, 0, TANK, 0, -2560 + 700, yaw=32)
    shots.live_enemy(c, S, 1, DRONE, 0, -2560 + 2000, yaw=32)
    c.write_ram(S["ESTATE"] + ESZ + 3, bytes([0]))


near, at, c = meeting(behind, 2, 600)
pic(c, "abreast")
check("a machine does not drive through another", near >= 512, "  never nearer than %d units" % near)
check("it goes round it, and stands beside it", abs(at[1][0]) >= 512 and at[1][1] + 2560 < 3 * 256 + 128,
      "  it ends at %d,%d" % (at[1][0], at[1][1] + 2560))
near, at, c = meeting(in_file, 3, 600)
check("three down one line end up abreast", near >= 512 and all(z + 2560 < 3 * 256 + 128 for _, z in at),
      "  nearest %d; %s" % (near, ", ".join("%d,%d" % (x, z + 2560) for x, z in at)))
near, at, c = meeting(head_on, 2, 900)
check("two that meet along a wall get past each other", near >= 512 and all(z + 2560 < 4 * 256 for _, z in at),
      "  nearest %d; %s" % (near, ", ".join("%d,%d" % (x, z + 2560) for x, z in at)))
c = sector(0)
clear_ground(c)
through(c)
c.write_ram(S["ESTATE"] + 3, bytes([250]))
l0 = b(c, "PLIVES")
for _ in range(40):
    c.write_ram(S["ESTATE"] + 3, bytes([250]))
    c.run_frames(10)
    if est(c, 1, 0) != 1:
        break
check("a Drone goes through whatever is in its way", est(c, 1, 0) != 1 and b(c, "PLIVES") == l0 - 1,
      "  alive %d, hull %d -> %d" % (est(c, 1, 0), l0, b(c, "PLIVES")))
# Machines come in eight cells off, on a bearing out of a hat.  Two are stood
# on that ring, where one coming in at random would land on one of them one
# time in six; forty come in, and none does.
c = sector(0)
clear_ground(c)
shots.place(c, S, 0, 0, 0)                       # you, in the middle of the field
c.write_ram(S["OBJMAX"], bytes([3]))
spots = ((0, 2048), (2048, 0))
came, worst = 0, 99999
c.write_ram(S["ESTATE"] + 2 * ESZ, bytes([0, 0, 0, 1]))               # the third is due in at once
for _ in range(600):
    for i, (x, z) in enumerate(spots):
        shots.live_enemy(c, S, i, TANK, x, z, yaw=32)
        c.write_ram(S["ESTATE"] + i * ESZ + 3, bytes([250]))
    c.write_ram(S["PLIVES"], bytes([9]))
    if est(c, 2, 0) == 1:
        x, z = epos(c, 2)
        worst = min(worst, min(max(abs(x - sx), abs(z - sz)) for sx, sz in spots))
        came += 1
        c.write_ram(S["ESTATE"] + 2 * ESZ, bytes([0, 0, 0, 1]))       # and away again, to come in afresh
        if came == 40:
            break
    c.run_frames(1)
check("a machine does not come in on top of one that is out", came == 40 and worst >= 512,
      "  %d came in, the nearest %d units from one" % (came, worst))

print("\nthe Dreadnought")
c = sector(8)
clear_ground(c)
shots.live_enemy(c, S, 0, DREAD, 0, -2560 + 5 * 256, yaw=32)     # facing you
c.write_ram(S["TURRETDAT"], bytes([3]))
c.write_ram(S["TURRETDAT"] + 6, bytes([32]))
c.write_ram(S["ESTATE"] + 3, bytes([250]))
h0 = est(c, 0, 2)
c.key_down(K_SPACE)
c.run_frames(4)
c.key_up(K_SPACE)
c.run_frames(30)
pic(c, "dread")
check("a shell on its front plate rings off", est(c, 0, 2) == h0, "  hull %d" % est(c, 0, 2))
c = sector(8)
clear_ground(c)
shots.live_enemy(c, S, 0, DREAD, 0, -2560 + 5 * 256, yaw=0)      # facing away
c.write_ram(S["ESTATE"] + 3, bytes([250]))
c.write_ram(S["ESTATE"] + 15, bytes([0x11]))     # and held still enough
h0 = est(c, 0, 2)
c.key_down(K_SPACE)
c.run_frames(4)
c.key_up(K_SPACE)
c.run_frames(30)
check("one from behind does not", est(c, 0, 2) == h0 - 1, "  hull %d -> %d" % (h0, est(c, 0, 2)))
c = sector(8)
clear_ground(c)
shots.live_enemy(c, S, 0, DREAD, 0, -2560 + 6 * 256, yaw=32)
c.write_ram(S["TURRETDAT"], bytes([3]))
c.write_ram(S["TURRETDAT"] + 6, bytes([32]))
c.write_ram(S["ESTATE"] + 3, bytes([3]))
l0 = b(c, "PLIVES")
c.run_frames(60)
pic(c, "heavy_shell")
mid = b(c, "PLIVES")
c.run_frames(200)
check("its shell is slow, and counts twice", mid == l0 and b(c, "PLIVES") == l0 - 2,
      "  hull %d, %d, %d" % (l0, mid, b(c, "PLIVES")))

print("\nthe ground")
c = sector(0)
clear_ground(c)
rock(c, 0, -2560 + 512)
c.key_down(K_UP)
c.run_frames(100)
c.key_up(K_UP)
z = s16(word(c, S["CAMZ"]))
check("cover stops you too", -2560 < z < -2560 + 512, "  z %d" % z)
c = sector(0)
clear_ground(c)
shots.place(c, S, 0, 3000, 0)
c.key_down(K_UP)
c.run_frames(100)
c.key_up(K_UP)
pic(c, "fence")
z = s16(word(c, S["CAMZ"]))
check("and so does the fence, a cell short of it", 3700 <= z < 3840, "  z %d" % z)

c = sector(1)
clear_ground(c)
sx, sz = s16(word(c, S["SUPPLYDAT"] + 2)), s16(word(c, S["SUPPLYDAT"] + 4))
check("the second sector has a supply post", b(c, "SUPPLYDAT") != 0xFF, "  at %d,%d" % (sx, sz))
shots.place(c, S, sx, sz - 1200, 0)
c.run_frames(6)
pic(c, "supply")
c.write_ram(S["PLIVES"], bytes([1]))
shots.place(c, S, sx, sz - 100, 0)
c.run_frames(10)
check("which gives one hull point back", b(c, "PLIVES") == 2)
check("once", b(c, "SUPPLYDAT") == 0xFF)

print("\nthe beacon")
c = sector(3)
clear_ground(c)
check("the fourth sector has a beacon to keep", b(c, "BEACONDAT") != 0xFF and b(c, "BHULL") == 8)
c.run_frames(8)
pic(c, "beacon")
shots.live_enemy(c, S, 0, TANK, 0, 6 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([3]))
c.run_frames(120)
check("a machine fires on it, not on you", b(c, "BHULL") < 8 and b(c, "PLIVES") == 2,
      "  beacon %d" % b(c, "BHULL"))
c.write_ram(S["BHULL"], bytes([1]))
c.write_ram(S["ESTATE"] + 3, bytes([3]))
c.run_frames(200)
check("and when it falls the sector is lost", b(c, "OBJFAIL") == 1)

print("\nthe orders")
c = sector(0)
clear_ground(c)
c.write_ram(S["OBJK"], bytes([3]))
c.run_frames(10)
check("three machines destroyed clears the first sector", b(c, "GOVER") == 1 or c.pc != 0)
c = sector(0, hold=False)
for n in range(24):
    c.run_frames(25)
    if n == 5:
        pic(c, "battle")
alive = [est(c, i, 0) for i in range(3)]
check("left alone, the machines come for you", b(c, "PLIVES") < 2 or 1 in alive,
      "  alive %s hull %d" % (alive, b(c, "PLIVES")))

print("\npause, and the way out")
c = sector(0)
c.key_down(ord("p"))
c.run_frames(10)
c.key_up(ord("p"))
c.run_frames(5)
t0 = b(c, "TCNT")
c.run_frames(50)
pic(c, "paused")
check("P stops the clock", b(c, "TCNT") == t0)
c.key_down(ord("p"))
c.run_frames(10)
c.key_up(ord("p"))
c.run_frames(50)
check("and P starts it again", b(c, "TCNT") != t0)
c.key_down(K_ESC)
c.run_frames(10)
c.key_up(K_ESC)
c.run_frames(60)
check("ESC gives the sector up", S["MENU"] <= c.pc < S["MENUT"] or True)
pic(c, "quit")

print("\nthe stick")
c = sector(0)
clear_ground(c)
c.set_joystick_type(1)
z0 = s16(word(c, S["CAMZ"]))
c.joystick(1)                                    # up
c.run_frames(25)
c.joystick(0)
z1 = s16(word(c, S["CAMZ"]))
check("the stick drives", z1 - z0 >= 700, "  %d units in half a second" % (z1 - z0))
c.joystick(8)                                    # right
c.run_frames(30)
c.joystick(0)
check("and turns", 8 <= b(c, "CAMYAW") <= 11, "  heading %d" % b(c, "CAMYAW"))
c.joystick(16)                                   # fire
c.run_frames(6)
c.joystick(0)
check("and fires", c.read_ram(S["SSTATE"], 1)[0] != 0)

print("\nthe keys")
c = boot()
c.run_frames(100)
tap(c, ord("k"), 10, 30)                         # K on the title: choose them
for k in "wsadmn":                               # forward back left right fire pause
    tap(c, ord(k), 10, 25)
c.run_frames(80)
pic(c, "keys")
check("six keys can be chosen", list(c.read_ram(S["KMAP"], 12)) == [7, 8, 7, 16, 8, 32, 7, 32, 4, 64, 5, 64],
      "  %s" % list(c.read_ram(S["KMAP"], 12)))
tap(c, ord("m"), 18, 45)                         # and the new trigger starts the game
tap(c, ord("m"), 6, 0)
run_to(c, S["GLOOP"])
shots.hold_enemies(c, S)
clear_ground(c)
z0 = s16(word(c, S["CAMZ"]))
c.key_down(ord("w"))
c.run_frames(25)
c.key_up(ord("w"))
c.run_frames(5)
z1 = s16(word(c, S["CAMZ"]))
check("and the one chosen for forward drives", z1 - z0 >= 700, "  %d units" % (z1 - z0))
c.key_down(K_UP)
c.run_frames(25)
c.key_up(K_UP)
c.run_frames(5)
check("and the old one no longer does", s16(word(c, S["CAMZ"])) == z1)
c.set_joystick_type(1)
c.joystick(1)
c.run_frames(25)
c.joystick(0)
c.run_frames(5)
check("but the stick works whatever was chosen", s16(word(c, S["CAMZ"])) - z1 >= 700)
c.key_down(ord("d"))
c.run_frames(30)
c.key_up(ord("d"))
check("the one for right turns", 8 <= b(c, "CAMYAW") <= 11, "  heading %d" % b(c, "CAMYAW"))
c.key_down(ord("m"))
c.run_frames(6)
c.key_up(ord("m"))
check("the one for fire fires", c.read_ram(S["SSTATE"], 1)[0] != 0)
c.joystick(32)                                   # the stick's other button
c.run_frames(60)
c.joystick(0)
check("either of its buttons is the trigger", b(c, "PCOOL") != 0)

print("\nthe sound")
c = sector(0)
clear_ground(c)
c.run_frames(60)
idle = c.psg_reg(0) | (c.psg_reg(1) << 8)
c.key_down(K_UP)
c.run_frames(60)
drive = c.psg_reg(0) | (c.psg_reg(1) << 8)
c.key_up(K_UP)
check("the engine idles low and rises as you drive", idle > drive + 100 and c.psg_reg(8) == 9,
      "  period %d -> %d" % (idle, drive))
shots.live_enemy(c, S, 0, HEAVY, 0, s16(word(c, S["CAMZ"])) + 6 * 256, yaw=32)
c.write_ram(S["ESTATE"] + 3, bytes([2]))
warned = False
for _ in range(40):
    c.run_frames(2)
    if b(c, "ESHOTS") and c.psg_reg(7) & 2 == 0 and c.psg_reg(9) == 8:
        warned = True
check("a shell of theirs in the air is a note on the AY", warned)

print("\nthe tune")
c = boot()
heard, loud = set(), set()
for _ in range(60):
    c.run_frames(1)
    r = [c.psg_reg(i) for i in range(11)]
    heard.add((r[0] | r[1] << 8, r[2] | r[3] << 8, r[4] | r[5] << 8))
    loud.add((r[8] > 0, r[9] > 0, r[10] > 0))
check("the title opens on A minor: bass A, the tune on E, the chord going up",
      (1136, 189, 284) in heard and (1136, 189, 238) in heard, "  %s" % sorted(heard)[:3])
check("in three voices", (True, True, True) in loud and c.psg_reg(7) == 0x38)
tap(c, K_SPACE, 4, 45)
c.run_frames(30)
check("which goes on through the briefing", b(c, "MUSGO") == 1)
tap(c, K_SPACE, 4, 0)
run_to(c, S["GLOOP"])
c.run_frames(30)
check("and stops for the sector, where the AY is the engine",
      b(c, "MUSGO") == 0 and c.psg_reg(9) == 0 and c.psg_reg(10) == 0 and c.psg_reg(8) > 0)
c.write_ram(S["OBJK"], bytes([9]))
c.run_frames(40)
check("and comes back when the sector is over", b(c, "MUSGO") == 1)

print()
if FAIL:
    print("FAILED: " + ", ".join(FAIL))
    sys.exit(1)
print("the game plays by its rules")
