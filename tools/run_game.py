"""Build and run the tank game in a headless CPC; drive it with keys."""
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

# a short script: (frames, key or None)
K_UP, K_RIGHT, K_DOWN, K_LEFT, K_SPACE = 0x0B, 0x09, 0x0A, 0x08, 0x20
SCRIPT = [(40, None), (25, K_RIGHT), (40, None), (25, K_UP),
          (12, K_SPACE), (45, None), (30, K_LEFT), (40, None),
          (12, K_SPACE), (70, None)]
shots = []
for i, (n, key) in enumerate(SCRIPT):
    if key:
        cpc.key_down(key)
    cpc.run_frames(n)
    if key:
        cpc.key_up(key)
    p = "/tmp/tank%d.png" % i
    cpc.screenshot(p, scale=1, aspect=True)
    shots.append(p)
print("lives", cpc.read_ram(S["PLIVES"], 1)[0],
      "score", cpc.read_ram(S["SCORE"], 2).hex(),
      "alive", list(cpc.read_ram(S["EALIVE"], 3)))
try:
    from PIL import Image
    ims = [Image.open(p) for p in shots]
    w, h = ims[0].size
    sheet = Image.new("RGB", (w * 3, h * ((len(ims) + 2) // 3)))
    for i, im in enumerate(ims):
        sheet.paste(im, ((i % 3) * w, (i // 3) * h))
    sheet.save("/tmp/tank_sheet.png")
    print("/tmp/tank_sheet.png")
except ImportError:
    pass
