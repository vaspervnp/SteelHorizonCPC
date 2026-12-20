"""Stage a moment of the game in a headless CPC and photograph it.

    python3 tools/shots.py out.png [x z yaw]     the sector from a given spot

The player is put at (x, z) in units facing heading yaw, the game is left
to draw a few frames, and the display is saved.
"""
import sys

from harness import build, boot, to_sector, run_to, setw, sheet, BUILD  # noqa: F401


def frames(cpc, S, n):
    """Let the game draw n whole frames."""
    for _ in range(n):
        run_to(cpc, S["FLIPREQ"])
        run_to(cpc, S["GLOOP"])


def place(cpc, S, x, z, yaw):
    setw(cpc, S["CAMX"], x)
    setw(cpc, S["CAMZ"], z)
    cpc.write_ram(S["CAMYAW"], bytes([yaw & 63, yaw & 63]))


ESZ, E_ALIVE, E_TYPE, E_HULL, E_COOL = 16, 0, 1, 2, 3


def hold_enemies(cpc, S, spots=()):
    """Park machines at given spots: (x, z, prim, hx, hz, hh, pen, yaw).
    They are drawn but not driven: an empty slot with a long wait."""
    E0 = S["ENEMYDAT"]
    for i in range(3):
        a = E0 + i * 12
        if i < len(spots):
            x, z, prim, hx, hz, hh, pen, yaw = spots[i]
            cpc.write_ram(a, bytes([prim, 1]))
            setw(cpc, a + 2, x)
            setw(cpc, a + 4, z)
            cpc.write_ram(a + 6, bytes([yaw, hx, hz, hh, pen, 0]))
        else:
            cpc.write_ram(a, bytes([0xFF]))
        st = S["ESTATE"] + i * ESZ
        cpc.write_ram(st + E_ALIVE, bytes([0]))
        cpc.write_ram(st + E_COOL, bytes([255]))


def live_enemy(cpc, S, slot, kind, x, z, yaw=32, hull=None):
    """Put a real machine of a given kind on the field, driving."""
    et = S["ETYPE"] + kind * 10
    t = cpc.read_ram(et, 10)
    a = S["ENEMYDAT"] + slot * 12
    cpc.write_ram(a, bytes([t[0], 1]))
    setw(cpc, a + 2, x)
    setw(cpc, a + 4, z)
    cpc.write_ram(a + 6, bytes([yaw, t[1], t[2], t[3], t[4], 0]))
    st = S["ESTATE"] + slot * ESZ
    cpc.write_ram(st, bytes([1, kind, t[5] if hull is None else hull, 20, 0, 0, 0, 0,
                             t[7], 0, 0, 0, 0, 0, 0, t[6]]))


def shot(cpc, path):
    cpc.run_frames(2)                   # let the display take the new buffer
    cpc.screenshot(path, scale=1, aspect=True)
    return path


if __name__ == "__main__":
    S = build()
    cpc = boot()
    to_sector(cpc, S)
    out = sys.argv[1]
    if len(sys.argv) >= 5:
        place(cpc, S, int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]))
    hold_enemies(cpc, S)
    frames(cpc, S, 3)
    shot(cpc, out)
    print(out)
