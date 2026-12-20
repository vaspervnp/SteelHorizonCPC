"""How long one frame of Steel Horizon takes, on the real thing."""
import os
import subprocess
import sys

sys.path.insert(0, os.path.expanduser("~/cpcemu"))
from cpc import CPC                                           # noqa: E402

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC, OUT, TOP = "game/tank.asm", "/tmp/tank", "GLOOP"
MARKS = ("KEYSCAN", "PLAYER", "ENEMIES", "SHOTS", "CLSBAND", "SCENE", "HUD",
         "SAVEBAND", "WAITVS", "FLIP")
subprocess.run(["rasm", SRC, "-I", "src", "-I", os.path.dirname(SRC),
                "-o", OUT, "-s", "-ec", "-os", OUT + ".sym"],
               cwd=HERE, check=True, stdout=subprocess.DEVNULL)
S = {}
for line in open(OUT + ".sym"):
    p = line.split()
    if len(p) >= 2 and p[1].startswith("#"):
        S[p[0].upper()] = int(p[1][1:], 16)

cpc = CPC()
cpc.run_frames(120)
cpc.write_ram(0x4000, open(OUT + ".bin", "rb").read())
cpc.set_pc(0x4000)

# get to the top of a frame
for _ in range(400000):
    if cpc.pc == S[TOP]:
        break
    cpc.run_us(1)

marks = {name: S[name] for name in MARKS}
print("\none frame, microseconds, averaged over ten")
total = {k: 0 for k in marks}
frames, last, lastmark = 0, 0, None
t = 0
while frames < 10:
    cpc.run_us(1)
    t += 1
    pc = cpc.pc
    for name, addr in marks.items():
        if pc == addr and name != lastmark:
            if lastmark is not None:
                total[lastmark] += t - last
            lastmark, last = name, t
            break
    if pc == S[TOP]:
        frames += 1
for name in MARKS:
    print("  %-8s %6d us" % (name, total[name] // 10))
tot = sum(total.values()) // 10
print("  %-8s %6d us   = %.1f frames a second" % ("total", tot, 1e6 / tot))
