"""Where a frame's microseconds actually go, routine by routine.

Samples the program counter every microsecond for a few frames and charges
each sample to the routine it fell in.  `python3 tools/t_prof.py busy` parks
three machines in front of the gun first and `field` looks across the
middle of the sector; `-l` breaks it down by label.
"""
import sys

from harness import build, boot, to_sector, run_to
import t_frame

S = build()
# the routines worth telling apart; everything else is charged to whichever
# of these comes before it in memory
ROUTINES = ("MUL8", "MULS", "NEG24", "MULW", "ACCADD", "ACCRS8", "UN255",
            "ROTXZ", "FOOTQ", "V3NEGHL", "FOOTN", "PROJXY", "PROJ", "PROJZ",
            "PROJM", "MKROWS", "NEXTLINE", "PREVLINE", "LINE", "ABSHL",
            "MULDIV", "CLOC", "CLSWAP", "CLIPLINE", "CLDRAW", "CLIP0",
            "DRAWOBJ", "TRKX", "TRKB", "VGET", "SCENE", "SETPAL", "CLS",
            "CLSRECT", "CLSBANDS", "FLUSHBB", "KEYSCAN", "WAITVS", "FLIP", "EMIT", "DLPLAY",
            "CAMROT", "DEBRIS", "CORNER", "NEARCUT", "FENCES", "SKYLINE", "TICK",
            "ENMOVE", "ENTHINK", "WORLD", "INPUT", "WAITFLIP", "DOBJREM", "RDNOTE",
            "ROTTAB", "RTGET", "MULWW", "DRAWPRIM", "DOBJVL", "DOBJF", "DOBJE",
            "DOBJEC", "DOBJEK", "DOBJG", "DOBJQ", "DOBJD", "DOBJY", "CLIPLINET",
            "CLIPLC", "LVERT", "LINEQ", "LINER", "SETPEN",
            "CHIDX", "PUTCH", "PUTSTR", "VPUTSTR", "DRAWLINES", "VEC",
            "SMUL8", "BEARING", "RAND", "PLOT", "PLAYER", "FIRE", "SHOTS",
            "HITTEST", "ENEMIES", "HUD", "PANEL", "RADAR", "AYSET", "SOUND",
            "OBJS", "START", "SECTOR")
BYLABEL = "-l" in sys.argv


def table():
    names = [n for n in (S if BYLABEL else ROUTINES) if n in S]
    names = [n for n in names if S["LOADADR"] <= S[n] < 0x8000]
    return sorted((S[n], n) for n in names)


def profile(cpc, frames=4):
    tab = table()
    addrs = [a for a, _ in tab]
    import bisect
    hits = {}
    done, t = 0, 0
    top = S["GLOOP"]
    at_top = True
    while done < frames:
        cpc.run_us(1)
        t += 1
        pc = cpc.pc
        i = bisect.bisect_right(addrs, pc) - 1
        n = tab[i][1] if i >= 0 else "?"
        hits[n] = hits.get(n, 0) + 1
        if pc == top:
            if not at_top:
                done += 1
            at_top = True
        else:
            at_top = False
    return hits, t // frames


if __name__ == "__main__":
    import shots
    cpc = boot()
    to_sector(cpc, S)
    shots.hold_enemies(cpc, S)
    if "field" in sys.argv:
        shots.place(cpc, S, 0, 0, 48)
    if "close" in sys.argv:
        shots.place(cpc, S, -1950, -1700, 5)
    if "busy" in sys.argv:
        t_frame.park(cpc)
    t_frame.settle(cpc)
    frames = 4
    hits, per = profile(cpc, frames)
    print("\n%d us a frame" % per)
    for n, c in sorted(hits.items(), key=lambda kv: -kv[1])[:40]:
        print("  %-10s %7d us  %5.1f%%" % (n, c // frames, 100.0 * c / (per * frames)))
