"""Write game/font.inc: a small bitmap face for the panel, and a stroke face
for the title, because a vector game deserves a title drawn in lines."""
import os

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# --- four by five, one byte a row ----------------------------------------
# Two of them are five wide.  In four columns an M and a W are the same block
# with its two full rows one line higher or lower, and at a glance the same
# letter; they need the middle column that four have not got.  So a row is
# five bits, bit 4 leftmost, and whoever writes one of the two moves along
# six instead of five (PUTCHA, in text.asm).
B = {
    "0": "0110 1001 1001 1001 0110", "1": "0010 0110 0010 0010 0111",
    "2": "1110 0001 0110 1000 1111", "3": "1110 0001 0110 0001 1110",
    "4": "1001 1001 1111 0001 0001", "5": "1111 1000 1110 0001 1110",
    "6": "0110 1000 1110 1001 0110", "7": "1111 0001 0010 0100 0100",
    "8": "0110 1001 0110 1001 0110", "9": "0110 1001 0111 0001 0110",
    "A": "0110 1001 1111 1001 1001", "B": "1110 1001 1110 1001 1110",
    "C": "0111 1000 1000 1000 0111", "D": "1110 1001 1001 1001 1110",
    "E": "1111 1000 1110 1000 1111", "F": "1111 1000 1110 1000 1000",
    "G": "0111 1000 1011 1001 0111", "H": "1001 1001 1111 1001 1001",
    "I": "1110 0100 0100 0100 1110", "J": "0001 0001 0001 1001 0110",
    "K": "1001 1010 1100 1010 1001", "L": "1000 1000 1000 1000 1111",
    "M": "10001 11011 10101 10001 10001", "N": "1001 1101 1111 1011 1001",
    "O": "0110 1001 1001 1001 0110", "P": "1110 1001 1110 1000 1000",
    "Q": "0110 1001 1001 1011 0111", "R": "1110 1001 1110 1010 1001",
    "S": "0111 1000 0110 0001 1110", "T": "1111 0100 0100 0100 0100",
    "U": "1001 1001 1001 1001 0110", "V": "1010 1010 1010 1010 0100",
    "W": "10001 10001 10101 11011 10001", "X": "1001 1001 0110 1001 1001",
    "Y": "1001 1001 0110 0100 0100", "Z": "1111 0001 0110 1000 1111",
    " ": "0000 0000 0000 0000 0000", ".": "0000 0000 0000 0000 0100",
    "-": "0000 0000 1111 0000 0000", ":": "0000 0100 0000 0100 0000",
    "/": "0001 0010 0010 0100 1000", "+": "0000 0100 1110 0100 0000",
}
ORDER = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ .-:/+"

# --- six by ten, in segments, for the title -------------------------------
V = {
    "S": [(5, 0, 0, 0), (0, 0, 0, 4), (0, 4, 5, 4), (5, 4, 5, 9), (5, 9, 0, 9)],
    "T": [(0, 0, 5, 0), (2, 0, 2, 9)],
    "E": [(5, 0, 0, 0), (0, 0, 0, 9), (0, 9, 5, 9), (0, 4, 4, 4)],
    "L": [(0, 0, 0, 9), (0, 9, 5, 9)],
    "H": [(0, 0, 0, 9), (5, 0, 5, 9), (0, 4, 5, 4)],
    "O": [(0, 0, 5, 0), (5, 0, 5, 9), (5, 9, 0, 9), (0, 9, 0, 0)],
    "R": [(0, 9, 0, 0), (0, 0, 5, 0), (5, 0, 5, 4), (5, 4, 0, 4), (0, 4, 5, 9)],
    "I": [(1, 0, 4, 0), (2, 0, 2, 9), (1, 9, 4, 9)],
    "Z": [(0, 0, 5, 0), (5, 0, 0, 9), (0, 9, 5, 9)],
    "N": [(0, 9, 0, 0), (0, 0, 5, 9), (5, 9, 5, 0)],
    " ": [],
}
VORDER = " EHILNORSTZ"

out = ["; font.inc -- WRITTEN BY tools/genfont.py, DO NOT EDIT", ""]
out.append("; four by five, for the panel -- M and W five by five; the index is")
out.append("; CHSET, below.  Bit 4 is the leftmost column.")
out.append("F35")
for ch in ORDER:
    rows = [r.ljust(5, "0") for r in B[ch].split()]
    out.append("    defb " + ",".join("%%%s" % r for r in rows)
               + "        ; " + (ch if ch != " " else "space"))
out.append("")
out.append("; the character set, in the order F35 holds them")
out.append("CHSET")
out.append('    defb "' + ORDER.replace('"', '') + '"')
out.append("CHSETN      equ %d" % len(ORDER))
out.append("")
out.append("; six by ten, in line segments, for the title")
for ch in VORDER:
    name = "VG_SP" if ch == " " else "VG_" + ch
    out.append("%s" % name)
    for (x0, y0, x1, y1) in V[ch]:
        out.append("    defb %d,%d,%d,%d" % (x0, y0, x1, y1))
    out.append("    defb #FF")
out.append("")
out.append("VSET")
out.append('    defb "' + VORDER + '"')
out.append("VSETN       equ %d" % len(VORDER))
out.append("VTAB")
for ch in VORDER:
    out.append("    defw %s" % ("VG_SP" if ch == " " else "VG_" + ch))
out.append("")
p = os.path.join(HERE, "game", "font.inc")
open(p, "w").write("\n".join(out) + "\n")
print("game/font.inc written: %d panel glyphs, %d title glyphs"
      % (len(ORDER), len(VORDER)))
