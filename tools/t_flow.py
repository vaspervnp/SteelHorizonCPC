"""Walk the whole game: title, briefing, a sector, the debrief, the base."""
import os, subprocess, sys
sys.path.insert(0, os.path.expanduser("~/cpcemu"))
from cpc import CPC
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
subprocess.run(["rasm", "game/tank.asm", "-I", "src", "-I", "game", "-o", "/tmp/tank",
                "-s", "-ec", "-os", "/tmp/tank.sym"], cwd=HERE, check=True,
               stdout=subprocess.DEVNULL)
S = {}
for line in open("/tmp/tank.sym"):
    p = line.split()
    if len(p) >= 2 and p[1].startswith("#"):
        S[p[0].upper()] = int(p[1][1:], 16)
c = CPC(); c.run_frames(120)
c.write_ram(0x4000, open("/tmp/tank.bin", "rb").read()); c.set_pc(0x4000)
SP, UP, DN = 0x20, 0x0B, 0x0A
shots = []
def tap(k, hold=18, wait=45):
    c.key_down(k); c.run_frames(hold); c.key_up(k); c.run_frames(wait)
def shot(name):
    p = "/tmp/f_%s.png" % name
    c.screenshot(p, scale=1, aspect=True); shots.append(p); return p
c.run_frames(90);  shot("menu")
tap(SP);           shot("brief")
tap(SP);           c.run_frames(80); shot("sector")
print("  kind", c.read_ram(S["OBJKIND"],1)[0], "par", c.read_ram(S["OBJPAR"],1)[0],
      "k", c.read_ram(S["OBJK"],1)[0], "lives", c.read_ram(S["PLIVES"],1)[0])
c.write_ram(S["OBJK"], bytes([9]))   # carry out the orders by decree
c.run_frames(20)
tap(SP, 6, 40);    shot("debrief")
tap(SP, 6, 40);    shot("base")
tap(DN, 6, 20); tap(DN, 6, 20); shot("base_sel")
print("score", c.read_ram(S["SCORE"], 2).hex(), "msec", c.read_ram(S["MSEC"],1)[0],
      "upg", list(c.read_ram(S["UPG"], 5)), "pc", hex(c.pc))
from PIL import Image
ims=[Image.open(p) for p in shots]; w,h=ims[0].size
sheet=Image.new("RGB",(w*3,h*((len(ims)+2)//3)))
for i,im in enumerate(ims): sheet.paste(im,((i%3)*w,(i//3)*h))
sheet.save("/tmp/flow.png"); print("/tmp/flow.png")
