; font.inc -- WRITTEN BY tools/genfont.py, DO NOT EDIT

; four by five, for the panel; the index is CHSET, below
F35
    defb %0110,%1001,%1001,%1001,%0110        ; 0
    defb %0010,%0110,%0010,%0010,%0111        ; 1
    defb %1110,%0001,%0110,%1000,%1111        ; 2
    defb %1110,%0001,%0110,%0001,%1110        ; 3
    defb %1001,%1001,%1111,%0001,%0001        ; 4
    defb %1111,%1000,%1110,%0001,%1110        ; 5
    defb %0110,%1000,%1110,%1001,%0110        ; 6
    defb %1111,%0001,%0010,%0100,%0100        ; 7
    defb %0110,%1001,%0110,%1001,%0110        ; 8
    defb %0110,%1001,%0111,%0001,%0110        ; 9
    defb %0110,%1001,%1111,%1001,%1001        ; A
    defb %1110,%1001,%1110,%1001,%1110        ; B
    defb %0111,%1000,%1000,%1000,%0111        ; C
    defb %1110,%1001,%1001,%1001,%1110        ; D
    defb %1111,%1000,%1110,%1000,%1111        ; E
    defb %1111,%1000,%1110,%1000,%1000        ; F
    defb %0111,%1000,%1011,%1001,%0111        ; G
    defb %1001,%1001,%1111,%1001,%1001        ; H
    defb %1110,%0100,%0100,%0100,%1110        ; I
    defb %0001,%0001,%0001,%1001,%0110        ; J
    defb %1001,%1010,%1100,%1010,%1001        ; K
    defb %1000,%1000,%1000,%1000,%1111        ; L
    defb %1001,%1111,%1111,%1001,%1001        ; M
    defb %1001,%1101,%1111,%1011,%1001        ; N
    defb %0110,%1001,%1001,%1001,%0110        ; O
    defb %1110,%1001,%1110,%1000,%1000        ; P
    defb %0110,%1001,%1001,%1011,%0111        ; Q
    defb %1110,%1001,%1110,%1010,%1001        ; R
    defb %0111,%1000,%0110,%0001,%1110        ; S
    defb %1111,%0100,%0100,%0100,%0100        ; T
    defb %1001,%1001,%1001,%1001,%0110        ; U
    defb %1010,%1010,%1010,%1010,%0100        ; V
    defb %1001,%1001,%1111,%1111,%1001        ; W
    defb %1001,%1001,%0110,%1001,%1001        ; X
    defb %1001,%1001,%0110,%0100,%0100        ; Y
    defb %1111,%0001,%0110,%1000,%1111        ; Z
    defb %0000,%0000,%0000,%0000,%0000        ; space
    defb %0000,%0000,%0000,%0000,%0100        ; .
    defb %0000,%0000,%1111,%0000,%0000        ; -
    defb %0000,%0100,%0000,%0100,%0000        ; :
    defb %0001,%0010,%0010,%0100,%1000        ; /
    defb %0000,%0100,%1110,%0100,%0000        ; +

; the character set, in the order F35 holds them
CHSET
    defb "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ .-:/+"
CHSETN      equ 42

; six by ten, in line segments, for the title
VG_SP
    defb #FF
VG_E
    defb 5,0,0,0
    defb 0,0,0,9
    defb 0,9,5,9
    defb 0,4,4,4
    defb #FF
VG_H
    defb 0,0,0,9
    defb 5,0,5,9
    defb 0,4,5,4
    defb #FF
VG_I
    defb 1,0,4,0
    defb 2,0,2,9
    defb 1,9,4,9
    defb #FF
VG_L
    defb 0,0,0,9
    defb 0,9,5,9
    defb #FF
VG_N
    defb 0,9,0,0
    defb 0,0,5,9
    defb 5,9,5,0
    defb #FF
VG_O
    defb 0,0,5,0
    defb 5,0,5,9
    defb 5,9,0,9
    defb 0,9,0,0
    defb #FF
VG_R
    defb 0,9,0,0
    defb 0,0,5,0
    defb 5,0,5,4
    defb 5,4,0,4
    defb 0,4,5,9
    defb #FF
VG_S
    defb 5,0,0,0
    defb 0,0,0,4
    defb 0,4,5,4
    defb 5,4,5,9
    defb 5,9,0,9
    defb #FF
VG_T
    defb 0,0,5,0
    defb 2,0,2,9
    defb #FF
VG_Z
    defb 0,0,5,0
    defb 5,0,0,9
    defb 0,9,5,9
    defb #FF

VSET
    defb " EHILNORSTZ"
VSETN       equ 11
VTAB
    defw VG_SP
    defw VG_E
    defw VG_H
    defw VG_I
    defw VG_L
    defw VG_N
    defw VG_O
    defw VG_R
    defw VG_S
    defw VG_T
    defw VG_Z

