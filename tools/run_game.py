"""Build the game, play a few seconds of sector one in a headless CPC with a
short script of keys, and save a frame after each step: build/tank_sheet.png.
"""
import os

from harness import (build, boot, to_sector, sheet, BUILD,
                     K_LEFT, K_RIGHT, K_UP, K_SPACE)

S = build()
cpc = boot()
to_sector(cpc, S)

# (frames, key or None)
SCRIPT = [(40, None), (25, K_RIGHT), (40, None), (60, K_UP),
          (12, K_SPACE), (45, None), (30, K_LEFT), (40, None),
          (12, K_SPACE), (70, None), (80, K_UP), (60, None)]
shots = []
for i, (n, key) in enumerate(SCRIPT):
    if key:
        cpc.key_down(key)
    cpc.run_frames(n)
    if key:
        cpc.key_up(key)
    p = os.path.join(BUILD, "tank%d.png" % i)
    cpc.screenshot(p, scale=1, aspect=True)
    shots.append(p)

E_SIZE, NENEMY = 16, 3              # one machine's state, and how many slots
alive = [cpc.read_ram(S["ESTATE"] + i * E_SIZE, 1)[0] for i in range(NENEMY)]
print("hull", cpc.read_ram(S["PLIVES"], 1)[0],
      "salvage", cpc.read_ram(S["SCORE"], 2)[::-1].hex(),
      "machines alive", alive)
try:
    print(sheet(shots, os.path.join(BUILD, "tank_sheet.png")))
except ImportError:
    pass
