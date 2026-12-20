"""Put the game on a disc a real CPC can read.

    python3 tools/mkdsk.py            build/tank.bin -> build/steel.dsk

The disc is a plain 40-track, single-sided DATA format image -- nine sectors
of 512 bytes numbered from &C1, the directory in the first four of them and
the files after it in blocks of 1K, no system tracks.  Two files go on it:

    TANK.BIN    the game, behind the 128-byte header AMSDOS wants: where it
                loads, how long it is and where to enter it, and a checksum
                over the header, without which AMSDOS takes it for text.
    DISC.BAS    a one-line loader, so that RUN"DISC is all anyone has to type.
                It is saved as text, which needs no header at all.

RUN"TANK works too: a binary with an entry address runs itself.
"""
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TRACKS, SECTORS, SECSZ = 40, 9, 512
BLOCK, DIRBLOCKS = 1024, 2


def header(name, ext, load, entry, length, kind=2):
    h = bytearray(128)
    h[1:9] = name.ljust(8).encode()
    h[9:12] = ext.ljust(3).encode()
    h[18] = kind                        # 2: a binary, not protected
    h[21], h[22] = load & 0xFF, load >> 8
    h[23] = 0xFF
    h[24], h[25] = length & 0xFF, length >> 8
    h[26], h[27] = entry & 0xFF, entry >> 8
    h[64], h[65], h[66] = length & 0xFF, (length >> 8) & 0xFF, length >> 16
    s = sum(h[0:67])
    h[67], h[68] = s & 0xFF, s >> 8
    return bytes(h)


def image(files):
    """files: [(name, ext, bytes)] -> the .dsk as bytes."""
    data = bytearray(b"\xE5" * (TRACKS * SECTORS * SECSZ))
    directory = bytearray(b"\xE5" * (DIRBLOCKS * BLOCK))
    entry, block = 0, DIRBLOCKS
    for name, ext, body in files:
        records = (len(body) + 127) // 128
        blocks = []
        for off in range(0, len(body), BLOCK):
            chunk = body[off:off + BLOCK]
            data[block * BLOCK:block * BLOCK + len(chunk)] = chunk
            blocks.append(block)
            block += 1
        extent = 0
        while records > 0 or extent == 0:
            n = min(records, 128)
            e = bytearray(32)
            e[1:9] = name.ljust(8).encode()
            e[9:12] = ext.ljust(3).encode()
            e[12] = extent
            e[15] = n
            mine = blocks[extent * 16:extent * 16 + 16]
            e[16:16 + len(mine)] = bytes(mine)
            directory[entry * 32:entry * 32 + 32] = e
            entry += 1
            extent += 1
            records -= n
    data[0:len(directory)] = directory
    out = bytearray(b"MV - CPCEMU Disk-File\r\nDisk-Info\r\n".ljust(34, b"\0"))
    out += b"SteelHorizon  "
    out += bytes([TRACKS, 1, (256 + SECTORS * SECSZ) & 0xFF, (256 + SECTORS * SECSZ) >> 8])
    out = out.ljust(256, b"\0")
    for t in range(TRACKS):
        ti = bytearray(b"Track-Info\r\n".ljust(16, b"\0"))
        ti += bytes([t, 0, 0, 0, 2, SECTORS, 0x4E, 0xE5])
        for s in range(SECTORS):
            ti += bytes([t, 0, 0xC1 + s, 2, 0, 0, 0, 0])
        out += ti.ljust(256, b"\0")
        out += data[t * SECTORS * SECSZ:(t + 1) * SECTORS * SECSZ]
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
    if at + len(body) > 0x8000:
        sys.exit("the game runs into the second screen: %04X" % (at + len(body)))
    game = header("TANK", "BIN", at, at, len(body)) + body
    loader = ('10 MEMORY &%X:LOAD"TANK.BIN",&%X:CALL &%X\r\n' % (at - 1, at, at)).encode()
    loader += b"\x1A"
    out = os.path.join(build, "steel.dsk")
    open(out, "wb").write(image([("DISC", "BAS", loader), ("TANK", "BIN", game)]))
    print("%s: TANK.BIN %d bytes at &%04X, and DISC.BAS to run it" % (out, len(body), at))


if __name__ == "__main__":
    main()
