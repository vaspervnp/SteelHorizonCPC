"""The disc in a second emulator: Caprice32, if it is installed.

Everything else here is checked in one emulator, and an emulator is somebody's
reading of the machine.  This puts the same disc in another one and walks it
through the things that lean hardest on the hardware being what we think it
is: the firmware loading the game and letting go, the two buffers swapped
from the frame interrupt, the keyboard read under that interrupt -- and the
disc controller talked to directly, to read the roll of honour and to write
it back.

Caprice32 types what it is told and takes pictures; it cannot be asked what
is in memory.  So the disc used here is doctored: the campaign starts with
4500 points already taken, which is enough to get onto the roll by doing
nothing but being destroyed.  Then the machine is reset, the disc is run
again, and the title has to show the new best -- which it can only do if the
sector was really written and really read back.

And the tape goes into the same emulator set up as a 464 -- 64K, no disc
ROM, BASIC 1.0 -- where RUN"" has to ask for PLAY, load twelve blocks, and
end up at the title.

    python3 tools/t_cap32.py [disc|tape]     needs the caprice32 snap and xvfb-run

It is not part of `make test`: it needs a second emulator and takes four or
five minutes.
"""
import glob
import os
import shutil
import subprocess
import sys

from harness import build, BUILD
import mkdsk

HOME = os.path.expanduser("~/snap/caprice32/current")
WORK = os.path.join(HOME, "steel")                 # the snap may read and write here
SNAPBIN = "/snap/caprice32/current/usr/bin"
DELAY = 150                                         # frames a CAP32_DELAY lasts


def doctored(S):
    """The disc, with 4500 points on the board before a shot is fired."""
    at = S["LOADADR"]
    body = bytearray(open(os.path.join(BUILD, "tank.bin"), "rb").read())
    sc = S["SCORE"]
    clear = bytes([0x32, sc & 0xFF, sc >> 8,                   # ld (score),a
                   0x32, (sc + 1) & 0xFF, (sc + 1) >> 8])      # ld (score+1),a
    i = body.find(clear)
    assert i > 0 and body.count(clear) == 1, "where the campaign clears the score"
    body[i + 3:i + 6] = b"\0\0\0"
    body[sc + 1 - at] = 0x45
    loader = ('10 MEMORY &%X:LOAD"TANK.BIN",&%X:CALL &%X\r\n' % (at - 1, at, at)).encode() + b"\x1A"
    n = S["HSSIG"] - S["HISC"]
    roll = body[S["HSSIG"] - at:S["HSSIG"] - at + 4] + body[S["HISC"] - at:S["HISC"] - at + n]
    scores = (bytes(roll) + bytes([sum(roll) & 0xFF])).ljust(mkdsk.BLOCK, b"\0")
    files = [("DISC", "BAS", loader), ("TANK", "BIN", bytes(128 + len(body))),
             ("SCORES", "DAT", scores)]
    track, sector = mkdsk.where(mkdsk.layout(files)["SCORES"])
    body[S["HISCLOC"] - at], body[S["HISCLOC"] - at + 1] = sector, track
    files[1] = ("TANK", "BIN", mkdsk.header("TANK", "BIN", at, at, len(body)) + bytes(body))
    return mkdsk.image(files)


def script():
    """What is typed, and when the pictures are taken."""
    s = ['run"disc'] + ["CAP32_DELAY"] * 4 + ["CAP32_SCRNSHOT"]         # 0 the title
    s += [" ", "CAP32_DELAY", " ", "CAP32_DELAY", "CAP32_DELAY", "CAP32_SCRNSHOT"]  # 1 the sector
    s += ["CAP32_DELAY"] * 14 + ["CAP32_SCRNSHOT"]                      # 2 destroyed
    s += [" ", "CAP32_DELAY", "CAP32_SCRNSHOT"]                         # 3 a name is wanted
    s += [" ", "CAP32_DELAY", " ", "CAP32_DELAY", " "]                  # three letters
    s += ["CAP32_DELAY"] * 3 + ["CAP32_SCRNSHOT"]                       # 4 the roll, written
    s += [" ", "CAP32_DELAY", "CAP32_SCRNSHOT"]                         # 5 the title again
    s += ["CAP32_RESET", "CAP32_DELAY", 'run"disc'] + ["CAP32_DELAY"] * 4
    s += ["CAP32_SCRNSHOT"]                                             # 6 after a reset
    return s


def run(cmd, shots, want, limit):
    """Run the emulator out of sight until it has taken `want` pictures, or
    `limit` seconds have gone.  It is not trusted to stop by itself."""
    import signal
    import time
    p = subprocess.Popen(["xvfb-run", "-a", "snap", "run", "--shell", "caprice32.launcher", "-c", cmd],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    t0 = time.time()
    while time.time() - t0 < limit and p.poll() is None:
        if len(glob.glob(os.path.join(shots, "*.png"))) >= want:
            time.sleep(3)
            break
        time.sleep(2)
    if p.poll() is None:
        os.killpg(p.pid, signal.SIGTERM)
        try:
            p.wait(10)
        except subprocess.TimeoutExpired:
            os.killpg(p.pid, signal.SIGKILL)
    return sorted(glob.glob(os.path.join(shots, "*.png")))


def setup(model="2"):
    """A place the snap can read and write, a config that points at it, and
    a way of starting the emulator inside the snap with our own arguments."""
    shots = os.path.join(WORK, "shots")
    os.makedirs(shots, exist_ok=True)
    for old in glob.glob(os.path.join(shots, "*.png")):
        os.remove(old)
    cfg = open("/snap/caprice32/current/etc/cap32.cfg").read().splitlines()
    want = {"rom_path": SNAPBIN + "/rom", "resources_path": SNAPBIN + "/resources",
            "sdump_dir": shots, "slot07": "amsdos.rom" if model != "0" else "",
            "boot_time": str(DELAY), "model": model, "scr_window": "1",
            "ram_size": "128" if model != "0" else "64"}
    cfg = ["%s=%s" % (l.split("=")[0], want[l.split("=")[0]]) if l.split("=")[0] in want else l
           for l in cfg]
    open(os.path.join(WORK, "cap32.cfg"), "w").write("\n".join(cfg) + "\n")
    go = os.path.join(WORK, "go.sh")
    open(go, "w").write('#!/bin/bash\ncd "$1"\nshift\nexec $SNAP/usr/bin/cap32 "$@"\n')
    os.chmod(go, 0o755)
    return shots, go


def command(go, keys, media):
    args = " ".join("-a '%s'" % a for a in keys)
    return "%s %s --cfg_file=%s/cap32.cfg %s %s" % (go, WORK, WORK, args, os.path.join(WORK, media))


def available():
    return os.path.exists(SNAPBIN + "/cap32") and shutil.which("xvfb-run")


FAIL = []


def check(name, ok, extra=""):
    print("  %-56s %s%s" % (name, "ok" if ok else "FAIL", extra))
    if not ok:
        FAIL.append(name)


def pictures(got, names):
    from PIL import Image
    ims = {}
    for n, p in zip(names, got):
        out = os.path.join(BUILD, "cap32_%s.png" % n)
        shutil.copy(p, out)
        ims[n] = Image.open(out).convert("RGB")
    return ims


def lit(im, box):
    d = im.crop(box).tobytes()
    return sum(1 for i in range(0, len(d), 3) if d[i] or d[i + 1] or d[i + 2])


def same(a, b, box):
    from PIL import ImageChops
    return ImageChops.difference(a.crop(box), b.crop(box)).getbbox() is None


def disc(S):
    shots, go = setup()
    open(os.path.join(WORK, "steel.dsk"), "wb").write(doctored(S))
    got = run(command(go, script(), "steel.dsk"), shots, 7, 400)
    names = ["title", "sector", "destroyed", "name", "roll", "title2", "reset"]
    print("\nthe disc in Caprice32, on a 6128")
    check("it took its seven pictures", len(got) == 7, "  %d" % len(got))
    if len(got) != 7:
        return
    im = pictures(got, names)
    w, h = im["title"].size
    best = (0, int(h * 0.355), w, int(h * 0.40))        # the line that says who is best
    words = (0, int(h * 0.64), w, h)                    # the keys and the credit: they do not move
    whole = (0, int(h * 0.05), w, h)                    # all but the emulator's own frame counter
    check("AMSDOS loads it and the title comes up", lit(im["title"], words) > 3000,
          "  %d pixels of words" % lit(im["title"], words))
    check("with the roll read off the disc: a best score is shown", lit(im["title"], best) > 200)
    check("fire starts a sector: the hull and the panel are drawn",
          not same(im["title"], im["sector"], words) and lit(im["sector"], whole) > 4000)
    check("left alone you are destroyed, and the end screen says so",
          not same(im["sector"], im["destroyed"], whole))
    check("4500 is worth a place: three letters are asked for",
          not same(im["destroyed"], im["name"], whole))
    check("the title comes back with a different best",
          not same(im["title"], im["title2"], best) and same(im["title"], im["title2"], words))
    check("and after a reset the disc gives the same one back: it was written",
          same(im["title2"], im["reset"], best) and same(im["title2"], im["reset"], words))
    return names


def tape(S):
    import mkcdt
    mkcdt.main()
    shots, go = setup(model="0")
    shutil.copy(os.path.join(BUILD, "steel.cdt"), os.path.join(WORK, "steel.cdt"))
    keys = ['run"', " ", "CAP32_TAPEPLAY", "CAP32_DELAY", "CAP32_SCRNSHOT", "CAP32_SPEED"]
    keys += ["CAP32_DELAY"] * 75 + ["CAP32_SPEED", "CAP32_DELAY", "CAP32_SCRNSHOT"]
    keys += [" ", "CAP32_DELAY", " ", "CAP32_DELAY", "CAP32_DELAY", "CAP32_SCRNSHOT"]
    got = run(command(go, keys, "steel.cdt"), shots, 3, 500)
    names = ["tape_play", "tape_title", "tape_sector"]
    print("\nthe tape in Caprice32, on a 464")
    check("it took its three pictures", len(got) == 3, "  %d" % len(got))
    if len(got) != 3:
        return
    im = pictures(got, names)
    w, h = im["tape_title"].size
    words = (0, int(h * 0.64), w, h)
    whole = (0, int(h * 0.05), w, h)
    check('RUN" asks for PLAY, as a 464 does', lit(im["tape_play"], whole) > 100000)
    check("the tape loads, and runs itself: the title comes up", 3000 < lit(im["tape_title"], words) < 20000,
          "  %d pixels of words" % lit(im["tape_title"], words))
    check("and fire starts a sector, in 64K and with no disc ROM",
          not same(im["tape_title"], im["tape_sector"], words) and lit(im["tape_sector"], whole) > 4000)
    return names


def main():
    if not available():
        print("caprice32 (snap) or xvfb-run is not here: nothing checked")
        return 0
    S = build()
    names = []
    if "tape" not in sys.argv[1:]:
        names += disc(S) or []
    if "disc" not in sys.argv[1:]:
        names += tape(S) or []
    try:
        from harness import sheet
        print(sheet([os.path.join(BUILD, "cap32_%s.png" % n) for n in names],
                    os.path.join(BUILD, "cap32_sheet.png"), cols=5))
    except ImportError:
        pass
    tidy()
    if FAIL:
        print("FAILED: " + ", ".join(FAIL))
        return 1
    print("it plays in Caprice32: off the disc, keeping its scores, and off the tape on a 464")
    return 0


def tidy():
    """Leave nothing behind in the emulator's own folder."""
    shots = os.path.join(WORK, "shots")
    for f in glob.glob(os.path.join(shots, "*.png")):
        os.remove(f)
    for f in ("steel.dsk", "steel.cdt", "cap32.cfg", "go.sh", "run.log", "printer.dat"):
        if os.path.exists(os.path.join(WORK, f)):
            os.remove(os.path.join(WORK, f))
    for d in (shots, WORK):
        try:
            os.rmdir(d)
        except OSError:
            pass


if __name__ == "__main__":
    sys.exit(main())
