"""One way in for every tool that runs the game: build it, boot a headless
CPC, load the binary, and walk past the title and the briefing into a sector.

Everything lands in build/, which is ignored, rather than in /tmp.
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.expanduser("~/cpcemu"))
from cpc import CPC                                           # noqa: E402

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(HERE, "build")
K_LEFT, K_RIGHT, K_DOWN, K_UP, K_SPACE = 0x08, 0x09, 0x0A, 0x0B, 0x20
K_ESC = 0x03


def build(src="game/tank.asm", out="tank", inc=("src", "game")):
    """Assemble, and return the symbol table with the case folded."""
    os.makedirs(BUILD, exist_ok=True)
    base = os.path.join(BUILD, out)
    cmd = ["rasm", src]
    for i in inc:
        cmd += ["-I", i]
    cmd += ["-o", base, "-s", "-ec", "-os", base + ".sym"]
    r = subprocess.run(cmd, cwd=HERE, stdout=subprocess.PIPE,
                       stderr=subprocess.STDOUT, text=True)
    if r.returncode:
        sys.stdout.write(r.stdout)
        raise SystemExit("rasm failed")
    sym = {}
    for line in open(base + ".sym"):
        p = line.split()
        if len(p) >= 2 and p[1].startswith("#"):
            sym[p[0].upper()] = int(p[1][1:], 16)
    LOADED[out] = sym.get("LOADADR", 0x4000)
    return sym


LOADED = {}                     # where each thing that was built loads


def boot(out="tank", start=True):
    """A CPC with the firmware settled and the binary in memory where it
    belongs, which the build says: the label LOADADR."""
    at = LOADED.get(out, 0x4000)
    cpc = CPC()
    cpc.run_frames(120)
    cpc.write_ram(at, open(os.path.join(BUILD, out + ".bin"), "rb").read())
    if start:
        # the program sits partly under the lower ROM, so it cannot simply be
        # jumped to while the firmware is paged in: di, page it out, then go
        code = [0xF3, 0x01, 0x8C, 0x7F, 0xED, 0x49, 0xC3, at & 0xFF, at >> 8]
        cpc.write_ram(0xBF00, bytes(code))
        cpc.set_pc(0xBF00)
    return cpc


def tap(cpc, key, hold=18, wait=45):
    cpc.key_down(key)
    cpc.run_frames(hold)
    cpc.key_up(key)
    cpc.run_frames(wait)


def run_to(cpc, addr, limit=4000000):
    """Step a microsecond at a time until the program counter is at addr."""
    for n in range(limit):
        if cpc.pc == addr:
            return n
        cpc.run_us(1)
    raise SystemExit("never reached %04X" % addr)


def to_sector(cpc, sym):
    """Past the title and the briefing, and stop at the top of a frame."""
    cpc.run_frames(90)
    tap(cpc, K_SPACE)
    tap(cpc, K_SPACE, 6, 0)
    run_to(cpc, sym["GLOOP"])


STUB = 0xBF00                   # in the second screen: RAM whatever is paged


def call(cpc, addr, limit=400000, tail=()):
    """Call a routine from a poked stub, with the ROMs out of the way so the
    tables below the program can be read.  Returns the microseconds it took;
    `tail` is extra code to run after it, before the stub parks itself."""
    pre = [0xF3, 0x01, 0x8C, 0x7F, 0xED, 0x49]          # di; ld bc,#7F8C; out (c),c
    body = [0xCD, addr & 0xFF, addr >> 8]
    code = pre + body + list(tail) + [0x18, 0xFE]
    cpc.write_ram(STUB, bytes(code))
    cpc.set_pc(STUB)
    at, ret, end = STUB + len(pre), STUB + len(pre) + 3, STUB + len(code) - 2
    us = None
    for n in range(limit):
        pc = cpc.pc
        if pc == at and us is None:
            us = n
        if pc == ret:
            us = n - us
            break
        cpc.run_us(1)
    else:
        raise SystemExit("%04X never came back" % addr)
    for _ in range(limit):
        if cpc.pc == end:
            return us
        cpc.run_us(1)
    raise SystemExit("the stub never parked")


def s16(v):
    return v - 65536 if v >= 32768 else v


def word(cpc, addr):
    b = cpc.read_ram(addr, 2)
    return b[0] | (b[1] << 8)


def setw(cpc, addr, v):
    cpc.write_ram(addr, bytes([v & 0xFF, (v >> 8) & 0xFF]))


def sheet(paths, out, cols=3):
    """Paste a list of screenshots into one contact sheet."""
    from PIL import Image
    ims = [Image.open(p) for p in paths]
    w, h = ims[0].size
    rows = (len(ims) + cols - 1) // cols
    im = Image.new("RGB", (w * cols, h * rows))
    for i, x in enumerate(ims):
        im.paste(x, ((i % cols) * w, (i // cols) * h))
    im.save(out)
    return out
