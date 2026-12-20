"""Boot the disc on a CPC 6128 the way a person would, and see the title.

Nothing is poked: the image goes in the drive, RUN"DISC is typed at the
BASIC prompt, and AMSDOS has to find the loader, the loader has to load the
game, and the game has to take the machine over from the firmware.
"""
import os
import subprocess
import sys

from harness import build, BUILD, CPC, K_SPACE, tap

S = build()
subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), "mkdsk.py")],
               check=True)
FAIL = []


def check(name, ok, extra=""):
    print("  %-50s %s%s" % (name, "ok" if ok else "FAIL", extra))
    if not ok:
        FAIL.append(name)


def title(cpc):
    """Is the game running, and showing its title?"""
    want = open(os.path.join(BUILD, "tank.bin"), "rb").read()
    got = cpc.read_ram(S["LOADADR"], 64)
    lit = sum(1 for v in cpc.read_ram(0xC000, 0x4000) if v)
    return got == want[:64] and S["LOADADR"] <= cpc.pc < 0x8000 and lit > 600, lit


print("\nthe disc")
for cmd in ('run"disc', 'run"tank'):
    cpc = CPC()
    cpc.run_frames(150)
    cpc.insert_disc(os.path.join(BUILD, "steel.dsk"))
    cpc.type_text(cmd + "\n")
    cpc.run_frames(700)
    ok, lit = title(cpc)
    check("%s brings up the title" % cmd.upper(), ok, "  pc %04X, %d bytes lit" % (cpc.pc, lit))
    cpc.screenshot(os.path.join(BUILD, "disc_%s.png" % cmd[-4:]), scale=1, aspect=True)
    tap(cpc, K_SPACE)
    tap(cpc, K_SPACE, 6, 60)
    check("and the game plays from it", cpc.read_ram(S["TCNT"], 1)[0] > 20,
          "  %d ticks in" % cpc.read_ram(S["TCNT"], 1)[0])

print()
if FAIL:
    print("FAILED: " + ", ".join(FAIL))
    sys.exit(1)
print("the disc boots")
