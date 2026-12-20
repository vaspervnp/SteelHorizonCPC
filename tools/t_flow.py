"""Walk the whole game: title, briefing, a sector, the debrief, the base."""
import os

from harness import build, boot, BUILD

S = build()
c = boot()
SP, UP, DN = 0x20, 0x0B, 0x0A
shots = []
def tap(k, hold=18, wait=45):
    c.key_down(k); c.run_frames(hold); c.key_up(k); c.run_frames(wait)
def shot(name):
    p = os.path.join(BUILD, "f_%s.png" % name)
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
out = os.path.join(BUILD, "flow.png"); sheet.save(out); print(out)
