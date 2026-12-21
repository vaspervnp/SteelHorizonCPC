"""Write game/tune.inc: the piece that plays on every screen but the sector.

Three voices on the AY, eight bars, written out here the way a tracker
would show them: sixteen steps to a bar, a note name where a note starts,
"-" to let it ring and "." to stop it.  A bar that comes round again is
stored once: the tune is a list of which bar each voice plays.

    bass   the root of the chord, in quavers
    lead   the tune itself
    arp    the chord, a note at a time, twice as fast as the bass
"""
import os

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAMES = {"c": 0, "c#": 1, "d": 2, "d#": 3, "e": 4, "f": 5, "f#": 6, "g": 7,
         "g#": 8, "a": 9, "a#": 10, "b": 11}
HOLD, REST = 0, 1           # and a note is its semitone above C1, plus two


def bar(text):
    out = []
    for tok in text.split():
        if tok == "-":
            out.append(HOLD)
        elif tok == ".":
            out.append(REST)
        else:
            out.append(2 + NAMES[tok[:-1]] + 12 * (int(tok[-1]) - 1))
    assert len(out) == 16, text
    return tuple(out)


def pulse(root, lift):
    """Quavers on the root, with a lift on the last of each half bar."""
    return bar("%s . %s . %s . %s . %s . %s . %s . %s ."
               % (root, root, root, lift, root, root, root, lift))


def arp(a, b, c):
    return bar(" ".join([a, b, c, b] * 4))


BASS = {
    "Am": pulse("a1", "a2"), "F": pulse("f1", "f2"),
    "G": pulse("g1", "g2"), "Em": pulse("e1", "e2"), "E": pulse("e1", "b1"),
}
ARP = {
    "Am": arp("a3", "c4", "e4"), "F": arp("f3", "a3", "c4"),
    "G": arp("g3", "b3", "d4"), "Em": arp("e3", "g3", "b3"),
    "E": arp("e3", "g#3", "b3"),
}
LEAD = [
    bar("e4 - - - a4 - c5 - b4 - - - a4 - e4 -"),
    bar("f4 - - - a4 - c5 - d5 - - - c5 - a4 -"),
    bar("g4 - - - b4 - d5 - e5 - - - d5 - b4 -"),
    bar("e5 - - - d5 - b4 - g4 - - - e4 - - -"),
    bar("a4 - c5 - e5 - - - c5 - a4 - e4 - - -"),
    bar("a4 - c5 - f5 - - - c5 - a4 - f4 - - -"),
    bar("b4 - d5 - g5 - - - d5 - b4 - g4 - - -"),
    bar("g#4 - b4 - e5 - - - d5 - b4 - g#4 - e4 -"),
]
CHORDS = ["Am", "F", "G", "Em", "Am", "F", "G", "E"]

# the lowest octave's periods for a 1MHz AY: 62500 / frequency
C1 = 32.7032
PERIODS = [round(62500 / (C1 * 2 ** (n / 12))) for n in range(12)]


def main():
    bars, order = [], []

    def index(b):
        if b not in bars:
            bars.append(b)
        return bars.index(b)

    for i, ch in enumerate(CHORDS):
        order.append((index(BASS[ch]), index(LEAD[i]), index(ARP[ch])))
    out = ["; tune.inc -- WRITTEN BY tools/gentune.py, DO NOT EDIT", "",
           "; the periods of the lowest octave, C1 up; each octave above is half",
           "MUSPER",
           "    defw " + ",".join(str(p) for p in PERIODS), "",
           "; which bar each of the three voices plays, bar by bar; #FF ends",
           "MUSORD"]
    for o in order:
        out.append("    defb %d,%d,%d" % o)
    out += ["    defb #FF", "",
            "; the bars: 0 lets a note ring, 1 stops it, else the semitone plus two",
            "MUSBAR"]
    for b in bars:
        out.append("    defb " + ",".join("%d" % v for v in b))
    out.append("")
    p = os.path.join(HERE, "game", "tune.inc")
    open(p, "w").write("\n".join(out) + "\n")
    print("game/tune.inc written: %d bars to play, %d kept, %d bytes"
          % (len(order), len(bars), 24 + 3 * len(order) + 1 + 16 * len(bars)))


if __name__ == "__main__":
    main()
