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
    skip = S["HISCLOC"] - S["LOADADR"]          # two bytes the disc tool fills in
    same = all(got[i] == want[i] for i in range(64) if i not in (skip, skip + 1))
    return same and S["LOADADR"] <= cpc.pc < 0x8000 and lit > 600, lit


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

# --- the roll of honour, which the game reads and writes without AMSDOS -----
print("\nthe roll of honour")
dsk = bytearray(open(os.path.join(BUILD, "steel.dsk"), "rb").read())
cpc = CPC()
cpc.run_frames(150)
cpc.insert_disc(bytes(dsk))
cpc.type_text('run"disc\n')
cpc.run_frames(800)
sector, track = cpc.read_ram(S["HISCLOC"], 2)
check("the game on the disc knows where its roll is", sector >= 0xC1 and track > 0,
      "  track %d sector &%02X" % (track, sector))
want = cpc.disc_sector(track, sector)
n = S["HSSIG"] - S["HISC"]
check("and that sector holds the roll, behind its mark", want is not None and want[:4] == b"SHR1"
      and want[4:4 + n] == bytes(cpc.read_ram(S["HISC"], n)))

# a disc whose roll somebody else has been on: the game must come up with it
roll = b"SHR1" + b"ZED\x00\x99" + b"YAK\x50\x12" + bytes(want[14:4 + n])
start = dsk.find(bytes(want[:4 + n + 1]))
dsk[start:start + len(roll) + 1] = roll + bytes([sum(roll) & 0xFF])
cpc = CPC()
cpc.run_frames(150)
cpc.insert_disc(bytes(dsk))
cpc.type_text('run"disc\n')
cpc.run_frames(800)
check("the roll on the disc is the one the game comes up with",
      bytes(cpc.read_ram(S["HISC"], 10)) == b"ZED\x00\x99YAK\x50\x12")
cpc.screenshot(os.path.join(BUILD, "roll_title.png"), scale=1, aspect=True)

# a campaign ends with a score that belongs second on it
tap(cpc, K_SPACE)
tap(cpc, K_SPACE, 6, 60)
cpc.write_ram(S["SCORE"], bytes([0x00, 0x45]))             # 4500
cpc.write_ram(S["PLIVES"], bytes([0]))
cpc.run_frames(60)
tap(cpc, K_SPACE, 10, 40)                                  # past DESTROYED
cpc.screenshot(os.path.join(BUILD, "roll_entry.png"), scale=1, aspect=True)
K_UP, K_DOWN = 0x0B, 0x0A
for presses, key in ((2, K_UP), (1, K_DOWN), (0, K_UP)):   # C, then space, then A
    for _ in range(presses):
        tap(cpc, key, 4, 8)
    tap(cpc, K_SPACE, 6, 12)
cpc.run_frames(150)                                        # the motor, the seek, the write
cpc.screenshot(os.path.join(BUILD, "roll_done.png"), scale=1, aspect=True)
got = cpc.disc_sector(track, sector)
check("a score that gets onto the roll is written to the disc",
      got[:19] == b"SHR1" + b"ZED\x00\x99" + b"C A\x00\x45" + b"YAK\x50\x12",
      "  %r" % bytes(got[4:19]))
check("with its sum", got[4 + n] == sum(got[:4 + n]) & 0xFF)
after = cpc.disc_image()
cpc = CPC()
cpc.run_frames(150)
cpc.insert_disc(after)
cpc.type_text('run"disc\n')
cpc.run_frames(800)
check("and is there the next time the disc is run",
      bytes(cpc.read_ram(S["HISC"] + 5, 5)) == b"C A\x00\x45")

# a disc where something else is in that sector is left exactly as it was
other = bytearray(dsk)
other[start:start + 4] = b"DATA"
cpc = CPC()
cpc.run_frames(150)
cpc.insert_disc(bytes(other))
cpc.type_text('run"disc\n')
cpc.run_frames(800)
before = cpc.disc_sector(track, sector)
check("a sector without the mark is not taken for a roll",
      bytes(cpc.read_ram(S["HISC"], 3)) == b"VAS")
cpc.write_ram(S["SCORE"], bytes([0x00, 0x99]))
cpc.set_pc(S["GMDEAD"])                                    # straight to the end of a campaign
cpc.run_frames(60)
tap(cpc, K_SPACE, 10, 40)
for _ in range(3):
    tap(cpc, K_SPACE, 6, 12)
cpc.run_frames(150)
check("and is never written to", cpc.disc_sector(track, sector) == before)

print()
if FAIL:
    print("FAILED: " + ", ".join(FAIL))
    sys.exit(1)
print("the disc boots")
