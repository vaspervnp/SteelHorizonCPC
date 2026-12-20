; ---------------------------------------------------------------------------
; flow.asm -- everything that is not the sector itself: the title, the
; briefing, the base where you spend what you took, and the end.
; ---------------------------------------------------------------------------

NMISSION    equ 9
NUPG        equ 5

; --- the campaign ----------------------------------------------------------
; objective, parameter, how many at once, the types it sends, name
OB_CLEAR    equ 0
OB_SURVIVE  equ 1
OB_HUNT     equ 2
OB_DEFEND   equ 3

MISSION
    defb OB_CLEAR,   3, 2, ETTANK,  ETTANK
    defw MN1
    defb OB_CLEAR,   4, 3, ETTANK,  ETSCOUT
    defw MN2
    defb OB_SURVIVE,40, 3, ETTANK,  ETTANK
    defw MN3
    defb OB_DEFEND, 45, 3, ETSCOUT, ETDRONE
    defw MN4
    defb OB_CLEAR,   6, 3, ETDRONE, ETSCOUT
    defw MN5
    defb OB_HUNT,    1, 3, ETHEAVY, ETTANK
    defw MN6
    defb OB_SURVIVE,55, 3, ETSCOUT, ETDRONE
    defw MN7
    defb OB_CLEAR,   6, 3, ETHEAVY, ETTANK
    defw MN8
    defb OB_HUNT,    1, 2, ETDREAD, ETTANK
    defw MN9
MISSZ   equ 7

MN1 defb "APPROACH",0
MN2 defb "RIDGE",0
MN3 defb "CAULDRON",0
MN4 defb "BEACON FIELD",0
MN5 defb "SHOAL",0
MN6 defb "ANVIL",0
MN7 defb "LONG DARK",0
MN8 defb "THE WALL",0
MN9 defb "STEEL HORIZON",0

OBNAME
    defw OB1
    defw OB2
    defw OB3
    defw OB4
OB1 defb "CLEAR THE SECTOR",0
OB2 defb "HOLD OUT",0
OB3 defb "KILL THE MARKED ONE",0
OB4 defb "KEEP THE BEACON STANDING",0

OBLAB                       ; what the one figure on the dashboard counts
    defw OL1
    defw OL2
    defw OL3
    defw OL2
OL1 defb "LEFT",0
OL2 defb "TIME",0
OL3 defb "MARK",0
T_BEACON defb "BEACON",0

; --- the upgrades ----------------------------------------------------------
UPNAME
    defw UP1
    defw UP2
    defw UP3
    defw UP4
    defw UP5
UP1 defb "ARMOUR",0
UP2 defb "GUN",0
UP3 defb "ENGINE",0
UP4 defb "SCANNER",0
UP5 defb "SHELL",0
UPLAUNCH defb "LAUNCH",0
UPCOSTB defb #05,#15,#40    ; five hundred, fifteen hundred, four thousand

; what each level is worth, read when a sector begins
UPARMOUR  defb 2,3,4,5
UPGUN     defb 56,40,28,16  ; ticks between shells
UPENGINE  defb 2,3,4,6      ; which page of RSC your step comes from
UPSCAN    defw 3584,4352,5120,5888
UPSHELL   defb 40,52,64,80  ; how many half-cells a shell flies

; ---------------------------------------------------------------------------
; Little helpers for the still screens
; ---------------------------------------------------------------------------
BOTHCLR                     ; blank both buffers and let the clipper see all
    call WIDEN
    xor a
    ld (crx0),a
    ld (cry0),a
    ld a,LW-1
    ld (crx1),a
    ld a,LH-1
    ld (cry1),a
    xor a
    ld (lbase),a
    call CLSRECT
    ld a,#C0
    ld (lbase),a
    call CLSRECT
    xor a
    ld (lbase),a
    jp BANDRESET

SHOWPAGE                    ; put what was just drawn in front of the eye
    call WAITVS
    jp FLIP

FIREDOWN                    ; zero flag set while the trigger is held
    call INPUT
    ld a,(inp)
    cpl
    and 1<<I_FIRE
    ret

WAITFIRE                    ; let go, then press
WF1
    call FIREDOWN
    jr z,WF1
WF2
    call FIREDOWN
    jr nz,WF2
    ret

; --- a number, in the small face -------------------------------------------
PUTBCD                      ; HL -> two BCD bytes, low one first
    ld c,(hl)
    inc hl
    ld a,(hl)
    push bc
    push af
    rrca
    rrca
    rrca
    rrca
    call PUTNIB
    pop af
    call PUTNIB
    pop bc
    ld a,c
    push af
    rrca
    rrca
    rrca
    rrca
    call PUTNIB
    pop af
    jp PUTNIB
PUTNIB
    and 15
    add a,"0"
    push hl
    call PUTCH
    ld a,(txx)
    add a,5
    ld (txx),a
    pop hl
    ret

TXAT                        ; B = x, C = y, A = pen
    ld (txpen),a
    ld a,b
    ld (txx),a
    ld a,c
    ld (txy),a
    ret

; ---------------------------------------------------------------------------
; The title
; ---------------------------------------------------------------------------
T_STEEL  defb "STEEL",0
T_HORIZ  defb "HORIZON",0
T_K0     defb "KEYS OR STICK",0
T_K1     defb "LEFT RIGHT   TURN",0
T_K2     defb "UP   DOWN    DRIVE",0
T_K3     defb "SPACE        FIRE",0
T_K5     defb "P  PAUSE     ESC  QUIT",0
T_K4     defb "PRESS FIRE TO BEGIN",0
T_CREDIT defb "REVIVE8BIT - 2026 - VASPER",0

MENU
    ld a,16
    ld (morb),a
MENU1
    call BOTHCLR
    ld b,2
MENU2
    push bc
    call MENUDRAW
    call SHOWPAGE
    pop bc
    djnz MENU2
MENULP
    call MENUDRAW
    call SHOWPAGE
    ld a,(morb)
    inc a
    and 63
    ld (morb),a
    call FIREDOWN
    jr nz,MENULP
    ret

MENUDRAW
    ld a,0                  ; only the tank moves, so only it is cleared
    ld (crx0),a
    ld a,LW-1
    ld (crx1),a
    ld a,68
    ld (cry0),a
    ld a,134
    ld (cry1),a
    call CLSRECT
    ld a,(PENTAB+7)
    ld (vtpen),a
    ld a,2
    ld (vts),a
    ld a,34
    ld (vtx),a
    ld a,10
    ld (vty),a
    ld hl,T_STEEL
    call VPUTSTR
    ld a,(PENTAB+3)
    ld (vtpen),a
    ld a,24
    ld (vtx),a
    ld a,34
    ld (vty),a
    ld hl,T_HORIZ
    call VPUTSTR
    ld a,(PENTAB+11)
    ld b,46
    ld c,138
    ld hl,T_K0
    call PUTAT
    ld a,(PENTAB+6)
    ld b,22
    ld c,146
    ld hl,T_K1
    call PUTAT
    ld a,(PENTAB+6)
    ld b,22
    ld c,154
    ld hl,T_K2
    call PUTAT
    ld a,(PENTAB+6)
    ld b,22
    ld c,162
    ld hl,T_K3
    call PUTAT
    ld a,(PENTAB+6)
    ld b,22
    ld c,170
    ld hl,T_K5
    call PUTAT
    ld a,(PENTAB+8)
    ld b,32
    ld c,181
    ld hl,T_K4
    call PUTAT
    ld a,(PENTAB+13)        ; and who made it, along the bottom
    ld b,15
    ld c,193
    ld hl,T_CREDIT
    call PUTAT
    ; a tank, turning slowly, to show what is coming for you
    ld hl,0
    ld (camx),hl
    ld hl,-2048
    ld (camz),hl
    ld hl,260
    ld (camy),hl
    xor a
    ld (camyaw),a
    ld (mcam),a
    ld hl,80
    ld (vpcx),hl
    ld hl,110
    ld (vpcy),hl
    ld a,(morb)
    ld (MENUT+6),a          ; the heading byte of the record
    call CAMROT
    call DLRESET
    ld a,1
    ld (dlon),a
    ld ix,MENUT
    call DRAWOBJ
    xor a
    ld (dlon),a
    jp DLPLAY

MENUT
    OBJ P_BOX, K_SCENERY, 0, 0, 0, 2, 3, 2, 3, 0

; ---------------------------------------------------------------------------
; The briefing
; ---------------------------------------------------------------------------
T_SECTOR defb "SECTOR",0
T_ORDERS defb "ORDERS",0
T_GO     defb "PRESS FIRE TO LAUNCH",0
T_OF     defb "OF 9",0

MISPTR                      ; HL -> the current msec record
    ld a,(msec)
    ld l,a
    ld h,0
    ld d,h
    ld e,l
    add hl,hl
    add hl,hl
    add hl,hl
    or a
    sbc hl,de               ; seven bytes a msec
    ld de,MISSION
    add hl,de
    ret

BRIEF
    call BOTHCLR
    ld b,2
BR1
    push bc
    call BRIEFDRAW
    call SHOWPAGE
    pop bc
    djnz BR1
    jp WAITFIRE

BRIEFDRAW
    ld a,(PENTAB+7)
    ld (vtpen),a
    ld a,2
    ld (vts),a
    ld a,34
    ld (vtx),a
    ld a,6
    ld (vty),a
    ld hl,T_STEEL
    call VPUTSTR
    ld a,(PENTAB+6)
    ld b,20
    ld c,50
    ld hl,T_SECTOR
    call PUTAT
    ld a,(PENTAB+8)
    ld (txpen),a
    ld a,52
    ld (txx),a
    ld a,50
    ld (txy),a
    ld a,(msec)
    inc a
    add a,"0"
    call PUTCH
    ld a,(PENTAB+6)
    ld b,62
    ld c,50
    ld hl,T_OF
    call PUTAT
    call MISPTR
    push hl
    ld de,5
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld a,(PENTAB+3)
    ld b,20
    ld c,66
    call PUTAT
    pop hl
    push hl
    ld a,(PENTAB+6)
    ld b,20
    ld c,86
    push hl
    ld hl,T_ORDERS
    call PUTAT
    pop hl
    ld a,(hl)
    add a,a
    ld e,a
    ld d,0
    ld hl,OBNAME
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld a,(PENTAB+7)
    ld b,20
    ld c,98
    call PUTAT
    pop hl
    ; how many, or how long
    inc hl
    ld a,(hl)
    ld (brpar),a
    ld a,(PENTAB+8)
    ld (txpen),a
    ld a,20
    ld (txx),a
    ld a,112
    ld (txy),a
    ld a,(brpar)
    ld b,0
BRD1
    cp 10
    jr c,BRD2
    sub 10
    inc b
    jr BRD1
BRD2
    push af
    ld a,b
    or a
    jr z,BRD3
    add a,"0"
    call PUTCH
    ld a,(txx)
    add a,4
    ld (txx),a
BRD3
    pop af
    add a,"0"
    call PUTCH
    ld a,(PENTAB+8)
    ld b,16
    ld c,180
    ld hl,T_GO
    call PUTAT
    ret

; ---------------------------------------------------------------------------
; The debrief
; ---------------------------------------------------------------------------
T_CLEARED defb "SECTOR CLEARED",0
T_BONUS   defb "OBJECTIVE",0
T_HULLB   defb "HULL",0
T_CLEANB  defb "UNTOUCHED",0
T_TOTAL   defb "SALVAGE",0

DEBRIEF
    call BOTHCLR
    ; the objective itself
    ld de,#1000             ; the objective met
    call ADDSCORE
    ld a,(plives)
    or a
    jr z,DB1
    ld b,a
DB0
    push bc
    ld de,#0250             ; and every hull point still on you
    call ADDSCORE
    pop bc
    djnz DB0
DB1
    ld a,(pclean)
    or a
    jr z,DB2
    ld de,#1000             ; nothing laid a finger on you
    call ADDSCORE
DB2
    ld b,2
DB3
    push bc
    ld a,(PENTAB+7)
    ld (vtpen),a
    ld a,2
    ld (vts),a
    ld a,24
    ld (vtx),a
    ld a,10
    ld (vty),a
    ld hl,T_HORIZ
    call VPUTSTR
    ld a,(PENTAB+11)
    ld b,30
    ld c,60
    ld hl,T_CLEARED
    call PUTAT
    ld a,(PENTAB+6)
    ld b,30
    ld c,80
    ld hl,T_BONUS
    call PUTAT
    ld a,(PENTAB+6)
    ld b,30
    ld c,90
    ld hl,T_HULLB
    call PUTAT
    ld a,(pclean)
    or a
    jr z,DB4
    ld a,(PENTAB+6)
    ld b,30
    ld c,100
    ld hl,T_CLEANB
    call PUTAT
DB4
    ld a,(PENTAB+8)
    ld b,30
    ld c,120
    ld hl,T_TOTAL
    call PUTAT
    ld a,(PENTAB+8)
    ld b,80
    ld c,120
    call TXAT
    ld hl,score
    call PUTBCD
    ld a,(PENTAB+8)
    ld b,16
    ld c,180
    ld hl,T_GO
    call PUTAT
    call SHOWPAGE
    pop bc
    dec b
    jp nz,DB3
    jp WAITFIRE

ADDSCORE                    ; DE = an amount, in binary coded decimal
    ld a,(score)
    add a,e
    daa
    ld (score),a
    ld a,(score+1)
    adc a,d
    daa
    ld (score+1),a
    ret

SUBSCORE                    ; DE taken off it
    ld a,(score)
    sub e
    daa
    ld (score),a
    ld a,(score+1)
    sbc a,d
    daa
    ld (score+1),a
    ret

CANPAY                      ; carry set if the score is less than DE
    ld hl,(score)
    ld a,l
    sub e
    ld a,h
    sbc a,d
    ret

; ---------------------------------------------------------------------------
; The base.  Repair is free; the rest is what the sector paid you, and
; spending it is the cost of staying alive, which is the whole economy.
; ---------------------------------------------------------------------------
T_BASE   defb "BASE",0
T_SALV   defb "SALVAGE",0
T_MAXED  defb "MAX",0
T_PICK   defb "UP DOWN PICK    FIRE BUY",0

BASE
    xor a
    ld (bsel),a
    call BOTHCLR
BASEREL
    call FIREDOWN           ; let go of the trigger first
    jr z,BASEREL
    xor a
    ld (bprev),a
BASELP
    call BASEDRAW
    call SHOWPAGE
    call BASEDRAW            ; both buffers carry the same still picture
    call SHOWPAGE
BASEKEY
    call INPUT
    ld a,(inp)
    and (1<<I_UP)|(1<<I_DOWN)|(1<<I_FIRE)
    ld c,a
    ld a,(bprev)
    cp c
    jr z,BASEKEY             ; nothing has changed since last time round
    ld a,c
    ld (bprev),a
    bit I_UP,c
    jr z,BK1
    ld a,(bsel)
    or a
    jr z,BK1
    dec a
    ld (bsel),a
    jr BASELP
BK1
    bit I_DOWN,c
    jr z,BK2
    ld a,(bsel)
    cp NUPG
    jr z,BK2
    inc a
    ld (bsel),a
    jr BASELP
BK2
    bit I_FIRE,c
    jr z,BASEKEY
    ld a,(bsel)
    cp NUPG
    ret z                    ; LAUNCH
    call BUY
    jr BASELP

BUY                          ; the line in (bsel), if it can be paid for
    ld a,(bsel)
    ld e,a
    ld d,0
    ld hl,upg
    add hl,de
    ld a,(hl)
    cp 3
    ret z                    ; already at the top
    push hl
    ld e,a
    ld d,0
    ld hl,UPCOSTB
    add hl,de
    ld d,(hl)
    ld e,0                   ; the cost, in BCD hundreds
    push de
    call CANPAY
    pop de
    jr c,BUYNO
    call SUBSCORE
    pop hl
    inc (hl)
    ld a,8
    ld (schirp),a
    call SOUND
    ret
BUYNO
    pop hl
    ret

BASEDRAW
    ld a,0
    ld (crx0),a
    ld a,LW-1
    ld (crx1),a
    ld a,50
    ld (cry0),a
    ld a,NUPG*16+84
    ld (cry1),a
    call CLSRECT
    ld a,(PENTAB+7)
    ld (vtpen),a
    ld a,2
    ld (vts),a
    ld a,34
    ld (vtx),a
    ld a,6
    ld (vty),a
    ld hl,T_STEEL
    call VPUTSTR
    ld a,(PENTAB+11)
    ld b,60
    ld c,40
    ld hl,T_BASE
    call PUTAT
    ld a,(PENTAB+8)
    ld b,20
    ld c,54
    ld hl,T_SALV
    call PUTAT
    ld a,(PENTAB+8)
    ld b,60
    ld c,54
    call TXAT
    ld hl,score
    call PUTBCD
    ; the five lines, and LAUNCH under them
    ld b,0
BD1
    push bc
    ld a,b
    add a,a
    add a,a
    add a,a
    add a,a
    add a,70
    ld c,a                   ; the row on the screen
    ld a,b
    ld hl,bsel
    cp (hl)
    ld a,(PENTAB+3)
    jr z,BD2
    ld a,(PENTAB+6)
BD2
    push bc
    ld e,b
    ld d,0
    ld hl,UPNAME
    add hl,de
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    ld b,20
    pop de
    ld c,e
    push de
    call PUTAT
    pop de
    ; the pips, one a level
    pop bc
    push bc
    ld a,b
    ld e,a
    ld d,0
    ld hl,upg
    add hl,de
    ld a,(hl)
    or a
    jr z,BD4
    ld d,a
    ld e,0
BD3
    push de
    ld a,b
    add a,a
    add a,a
    add a,a
    add a,a
    add a,70
    ld c,a
    ld a,e
    add a,a
    add a,a
    add a,80
    ld b,a
    ld a,(PENTAB+11)
    call PLOT
    pop de
    inc e
    dec d
    jr nz,BD3
BD4
    pop bc
    inc b
    ld a,b
    cp NUPG
    jr nz,BD1
    ld a,(bsel)
    cp NUPG
    ld a,(PENTAB+3)
    jr z,BD5
    ld a,(PENTAB+6)
BD5
    ld b,20
    ld c,NUPG*16+78
    ld hl,UPLAUNCH
    call PUTAT
    ld a,(PENTAB+8)
    ld b,6
    ld c,186
    ld hl,T_PICK
    jp PUTAT

; ---------------------------------------------------------------------------
; The two ways it ends
; ---------------------------------------------------------------------------
T_OVER  defb "DESTROYED",0
T_FELL  defb "THE BEACON FELL",0
T_WON   defb "THE LINE HELD",0
T_FINAL defb "FINAL",0

ENDSCR                      ; HL -> the words
    ld (endtxt),hl
    call BOTHCLR
    ld b,2
ES1
    push bc
    ld a,(PENTAB+7)
    ld (vtpen),a
    ld a,2
    ld (vts),a
    ld a,34
    ld (vtx),a
    ld a,20
    ld (vty),a
    ld hl,T_STEEL
    call VPUTSTR
    ld a,(PENTAB+3)
    ld (vtpen),a
    ld a,24
    ld (vtx),a
    ld a,44
    ld (vty),a
    ld hl,T_HORIZ
    call VPUTSTR
    ld a,(PENTAB+11)
    ld b,44
    ld c,96
    ld hl,(endtxt)
    call PUTAT
    ld a,(PENTAB+8)
    ld b,44
    ld c,120
    ld hl,T_FINAL
    call PUTAT
    ld a,(PENTAB+8)
    ld b,76
    ld c,120
    call TXAT
    ld hl,score
    call PUTBCD
    call SHOWPAGE
    pop bc
    djnz ES1
    jp WAITFIRE

; --- state ----------------------------------------------------------------
msec defb 0
morb    defb 0
brpar   defb 0
bsel    defb 0
bprev   defb 0
pclean  defb 0
endtxt  defw 0
upg     defs NUPG
