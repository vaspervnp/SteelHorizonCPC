"""How long one frame of Steel Horizon takes, on the real thing.

Three scenes, all fixed so that two builds can be compared figure for figure:

    quiet   the start of sector one: open ground, the mountains, nothing else
    field   the middle of the sector, looking across its cover
    close   hard up against a piece of cover, which the near plane cuts
    busy    three machines parked in front of the gun, one of them close

The figure for TICK is all the game played in that frame: as many fiftieths
of a second as the frame before it took to draw.
"""
import sys

from harness import build, boot, to_sector, run_to, setw

MARKS = ("INPUT", "TICK", "SKYLINE", "SCENE", "FENCES", "WAITFLIP",
         "CLSBANDS", "DLPLAY", "HUD", "FLIPREQ")
S = build()
MARKS = tuple(m for m in MARKS if m in S)


def measure(cpc, frames=10):
    """Microseconds between each pair of marks, summed over some frames."""
    marks = {S[n]: n for n in MARKS}
    top = S["GLOOP"]
    total = {n: 0 for n in MARKS}
    done, last, lastmark, t, was = 0, 0, None, 0, top
    while done < frames:
        cpc.run_us(1)
        t += 1
        pc = cpc.pc
        name = marks.get(pc)
        if name is not None and name != lastmark:
            if lastmark is not None:
                total[lastmark] += t - last
            lastmark, last = name, t
        if pc == top and was != top:      # an interrupt can hold it there
            done += 1
        was = pc
    return {n: total[n] // frames for n in MARKS}


def show(title, r):
    print("\n%s: one frame, microseconds, averaged over ten" % title)
    for n in MARKS:
        print("  %-9s %6d us" % (n, r[n]))
    tot = sum(r.values())
    work = tot - r["WAITFLIP"]
    print("  %-9s %6d us   = %.1f frames a second   (%d us of work)"
          % ("total", tot, 1e6 / tot, work))
    return tot, work


def park(cpc):
    """Three machines where they can be seen, and held there."""
    import shots
    shots.hold_enemies(cpc, S, ((-300, -1500, 3, 1, 2, 1, 3, 8),      # a tank, close
                                (500, -700, 8, 1, 1, 2, 15, 28),      # a scout
                                (-700, -300, 3, 2, 2, 2, 4, 48)))     # a heavy


def settle(cpc, n=3):
    for _ in range(n):                    # let both buffers see the scene
        run_to(cpc, S["FLIPREQ"])
        run_to(cpc, S["GLOOP"])


if __name__ == "__main__":
    import shots
    out = sys.argv[1] if len(sys.argv) > 1 else None
    for name in ("quiet", "field", "close", "busy"):
        cpc = boot()
        to_sector(cpc, S)
        shots.hold_enemies(cpc, S)
        if name == "field":
            shots.place(cpc, S, 0, 0, 48)
        if name == "close":
            shots.place(cpc, S, -1950, -1700, 5)
        if name == "busy":
            park(cpc)
        settle(cpc)
        show(name, measure(cpc))
        if out:
            cpc.screenshot("%s-%s.png" % (out, name), scale=1, aspect=True)
