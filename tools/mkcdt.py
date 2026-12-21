"""Put the game on a tape, for a CPC with no disc drive: a 464.

    python3 tools/mkcdt.py            build/tank.bin -> build/steel.cdt

The game needs nothing a 464 has not got -- 64K, and no disc once it is
loaded -- so all a 464 lacks is a way of getting it in.  This writes the one
file as the firmware would have saved it at 2000 baud, in a .cdt, which is
what emulators and tape-playing gadgets take.

    RUN""       and PLAY: the first thing on the tape is a binary with an
                entry address, which runs itself when it has loaded.

A file goes onto a CPC tape in blocks of 2K.  Each block is two records, a
header and the data; each record is a leader of ones, one nought, a byte
saying which kind of record it is, then 256 bytes at a time each followed by
its own check, and a short tail.  A bit is one cycle, and a one is a cycle
twice as long as a nought.

There are no scores kept on a tape: the roll of honour lasts until the
machine is switched off.
"""
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BAUD = 2000
ZERO = round(3500000 / (3 * BAUD))      # half a nought, in the 3.5MHz ticks a .cdt counts in
ONE = 2 * ZERO
LEADER = 4096                           # half-cycles of ones before a record
BLOCK = 2048


def crc(data):
    """The check on 256 bytes: CCITT, started at all ones, and inverted."""
    c = 0xFFFF
    for b in data:
        c ^= b << 8
        for _ in range(8):
            c = ((c << 1) ^ 0x1021 if c & 0x8000 else c << 1) & 0xFFFF
    return c ^ 0xFFFF


def record(kind, data):
    """One record as bytes on the tape: its kind, the data in 256s each with
    its check, and the tail."""
    out = bytearray([kind])
    for i in range(0, len(data), 256):
        seg = data[i:i + 256].ljust(256, b"\0")
        c = crc(seg)
        out += seg + bytes([c >> 8, c & 0xFF])
    return bytes(out + b"\xFF\xFF\xFF\xFF")


def turbo(data, pause):
    """A .cdt "turbo" block: the leader, the one nought, the bytes."""
    w = lambda v: bytes([v & 0xFF, v >> 8])
    return (b"\x11" + w(ONE) + w(ZERO) + w(ZERO) + w(ZERO) + w(ONE) + w(LEADER)
            + bytes([8]) + w(pause)
            + bytes([len(data) & 0xFF, (len(data) >> 8) & 0xFF, len(data) >> 16]) + data)


def tape(name, body, load, entry, kind=2):
    out = bytearray(b"ZXTape!\x1a\x01\x0a")
    out += b"\x20" + bytes([0xB8, 0x0B])            # three seconds of nothing first
    blocks = [body[i:i + BLOCK] for i in range(0, len(body), BLOCK)]
    for n, chunk in enumerate(blocks):
        h = bytearray(64)
        h[0:len(name)] = name.encode()
        h[16] = n + 1
        h[17] = 0xFF if n == len(blocks) - 1 else 0
        h[18] = kind
        h[19], h[20] = len(chunk) & 0xFF, len(chunk) >> 8
        at = load + n * BLOCK
        h[21], h[22] = at & 0xFF, at >> 8
        h[23] = 0xFF if n == 0 else 0
        h[24], h[25] = len(body) & 0xFF, len(body) >> 8
        h[26], h[27] = entry & 0xFF, entry >> 8
        out += turbo(record(0x2C, bytes(h)), 14)
        out += turbo(record(0x16, chunk), 2500)
    return bytes(out)


def main():
    build = os.path.join(HERE, "build")
    sym = {}
    for line in open(os.path.join(build, "tank.sym")):
        p = line.split()
        if len(p) >= 2 and p[1].startswith("#"):
            sym[p[0].upper()] = int(p[1][1:], 16)
    at = sym["LOADADR"]
    body = open(os.path.join(build, "tank.bin"), "rb").read()
    # The program and its tables stop three bytes short of the second screen,
    # and the build sees to that.  The picture of the hull is loaded above
    # them, where that screen is going to be, and what it must keep clear of
    # is what the firmware and AMSDOS hold on to while they load it.
    if at + len(body) > 0xA600:
        sys.exit("the game runs into the firmware's own memory: %04X" % (at + len(body)))
    out = os.path.join(build, "steel.cdt")
    data = tape("TANK", body, at, at)
    open(out, "wb").write(data)
    blocks = (len(body) + BLOCK - 1) // BLOCK
    secs = blocks * (2 * LEADER * ONE + (263 + 5 + (BLOCK // 256) * 258) * 8 * 1.5 * ZERO * 2) / 3.5e6 \
        + blocks * 2.5 + 3
    print("%s: TANK, %d bytes at &%04X in %d blocks at %d baud -- about %d minutes to load"
          % (out, len(body), at, blocks, BAUD, round(secs / 60)))
    print("%d bytes of it are spare, between the program and its tables"
          % (sym["VH"] - sym["CODEEND"]))


if __name__ == "__main__":
    main()
