"""Put a tank straight ahead, fire, and see the score move."""
import os
import subprocess
import sys

sys.path.insert(0, os.path.expanduser("~/cpcemu"))
from cpc import CPC                                           # noqa: E402

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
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
cpc.set_pc(0x4000)


def tap(k, hold=18, wait=45):
    cpc.key_down(k)
    cpc.run_frames(hold)
    cpc.key_up(k)
    cpc.run_frames(wait)


cpc.run_frames(90)
tap(0x20)                                    # past the title
tap(0x20)                                    # past the briefing, into sector one
cpc.run_frames(60)

OBJSZ = 12
E0 = S["ENEMYDAT"]
cpc.write_ram(S["EHULL"], bytes([1]))


def w(a):
    b = cpc.read_ram(a, 2)
    return b[0] | (b[1] << 8)


def s16(v):
    return v - 65536 if v >= 32768 else v


camx, camz = s16(w(S["CAMX"])), s16(w(S["CAMZ"]))
print("player at", camx, camz, "yaw", cpc.read_ram(S["CAMYAW"], 1)[0])
# tank number one, five cells straight ahead (the player faces +z)
tz = camz + 5 * 256
cpc.write_ram(E0 + 2, bytes([camx & 0xFF, (camx >> 8) & 0xFF,
                             tz & 0xFF, (tz >> 8) & 0xFF]))
cpc.write_ram(S["EALIVE"], bytes([1]))
cpc.write_ram(E0 + 0, bytes([3]))            # P_BOX
print("tank at", s16(w(E0 + 2)), s16(w(E0 + 4)), "alive", cpc.read_ram(S["EALIVE"], 1)[0])
cpc.key_down(0x20)
cpc.run_frames(5)
cpc.key_up(0x20)
for i in range(10):
    cpc.run_frames(6)
    print("  t+%2d  score %s  alive %s  shotlife %s"
          % (i * 6, cpc.read_ram(S["SCORE"], 2).hex(),
             list(cpc.read_ram(S["EALIVE"], 3)),
             list(cpc.read_ram(S["SLIFE"], 3))))
cpc.screenshot("/tmp/hit.png", scale=1, aspect=True)
