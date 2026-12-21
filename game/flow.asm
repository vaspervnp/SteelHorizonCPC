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
T_K1     defb "DRIVE",0
T_K2     defb "TURN",0
T_K3     defb "FIRE",0
T_K3B    defb "PAUSE",0
T_K5     defb "K  CHOOSE KEYS    ESC  QUIT",0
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
    call MENUTEXT           ; the words, once into each buffer ...
    call MENUTANK
    call SHOWPAGE
    pop bc
    djnz MENU2
MENULP
    call MENUTANK           ; ... and after that only the tank, which turns
    call SHOWPAGE
    ld a,(morb)
    inc a
    and 63
    ld (morb),a
    ld b,4                  ; a step of its turn every twelfth of a second,
MENUW                       ; and the keys looked at every fiftieth
    push bc
    call HSFRAME
    call FIREDOWN
    pop bc
    ret z
    ld a,(KEYS+4)
    bit 5,a
    jr z,MENUK
    djnz MENUW
    jr MENULP
MENUK
    call KEYDEF             ; K: choose the keys, and come back to the title
    jr MENU1

MENUTEXT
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
    ld a,(PENTAB+13)        ; the best there has been, and whose
    ld b,43
    ld c,59
    ld hl,T_BEST
    call PUTAT
    ld a,70
    ld (txx),a
    ld a,(HISC)
    call HSCH
    ld a,(HISC+1)
    call HSCH
    ld a,(HISC+2)
    call HSCH
    ld a,94
    ld (txx),a
    ld hl,HISC+3
    call PUTBCD
    ld a,(PENTAB+11)
    ld b,46
    ld c,138
    ld hl,T_K0
    call PUTAT
    ld a,(PENTAB+6)         ; the keys as they stand, whatever was chosen
    ld b,22
    ld c,146
    ld hl,T_K1
    call PUTAT
    ld a,62
    ld (txx),a
    xor a
    call PUTKEY
    ld a,82
    ld (txx),a
    ld a,1
    call PUTKEY
    ld a,(PENTAB+6)
    ld b,22
    ld c,154
    ld hl,T_K2
    call PUTAT
    ld a,62
    ld (txx),a
    ld a,2
    call PUTKEY
    ld a,82
    ld (txx),a
    ld a,3
    call PUTKEY
    ld a,(PENTAB+6)
    ld b,22
    ld c,162
    ld hl,T_K3
    call PUTAT
    ld a,62
    ld (txx),a
    ld a,4
    call PUTKEY
    ld a,(PENTAB+6)
    ld b,92
    ld c,162
    ld hl,T_K3B
    call PUTAT
    ld a,122
    ld (txx),a
    ld a,5
    call PUTKEY
    ld a,(PENTAB+6)
    ld b,12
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
    jp PUTAT

MENUTANK                    ; a tank, turning slowly, to show what is coming
    ld a,0                  ; only it moves, so only it is cleared
    ld (crx0),a
    ld a,LW-1
    ld (crx1),a
    ld a,65
    ld (cry0),a
    ld a,134
    ld (cry1),a
    call CLSRECT
    ld hl,0
    ld (camx),hl
    ld hl,-2304
    ld (camz),hl
    ld hl,260
    ld (camy),hl
    xor a
    ld (camyaw),a
    ld (mcam),a
    ld hl,80
    ld (vpcx),hl
    ld hl,108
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
; Choosing the keys.  Each of the six controls is asked for in turn; whatever
; key goes down next is it.  ESC cannot be chosen, nor K, nor a key already
; given to something else, and the stick is not a key: it always works.
; ---------------------------------------------------------------------------
T_KD0    defb "CHOOSE YOUR KEYS",0
T_KD1    defb "PRESS THE KEY FOR",0
KDNAME   defw T_KDF, T_KDB, T_KDL, T_KDR, T_KDT, T_KDP
T_KDF    defb "FORWARD",0
T_KDB    defb "BACK",0
T_KDL    defb "LEFT",0
T_KDR    defb "RIGHT",0
T_KDT    defb "FIRE",0
T_KDP    defb "PAUSE",0

; which keys of each row may be chosen
KDALLOW  defb #FF,#FF,#FF,#FF,#DF,#FF,#FF,#FF,#FB,#80
KDALL    defb #40,#41,#42,#43,#44,#45,#46,#47,#48,#49,0

KEYDEF
    call BOTHCLR
    ld hl,KDALL             ; every row is read while a key is being chosen
    ld de,KROWS
    ld bc,11
    ldir
    xor a
    ld (kdn),a
KD1
    call KDSHOW
    call KDUP
KD2
    call KDSCAN             ; A = the row, C = the mask, carry if there is one
    jr nc,KD2
    ld b,a
    ; given to something already?
    ld hl,KMAP
    ld a,(kdn)
    or a
    jr z,KD4
    ld e,a
KD3
    ld a,(hl)
    inc hl
    cp b
    jr nz,KD35
    ld a,(hl)
    cp c
    jr z,KD2                ; yes: wait for another
KD35
    inc hl
    dec e
    jr nz,KD3
KD4
    ld (hl),b
    inc hl
    ld (hl),c
    ld hl,kdn
    inc (hl)
    ld a,(hl)
    cp 6
    jr c,KD1
    call KDSHOW
    call KDUP
    call KROWSET
    call HISSAVE            ; and the disc is told, if there is one
    ld b,25                 ; long enough to read what was chosen
KD5
    push bc
    call WAITVS
    ld b,0
KD6
    djnz KD6                ; out of the flyback before waiting for the next
    pop bc
    djnz KD5
    ret

KDUP                        ; wait until nothing that could be chosen is down
    call KDSCAN
    jr c,KDUP
    ret

KDSCAN                      ; carry if a key that may be chosen is down:
    call KEYSCAN            ; A = its row, C = its mask
    ld hl,KEYS
    ld de,KDALLOW
    ld b,0
KDS1
    ld a,(hl)
    cpl
    ex de,hl
    and (hl)
    ex de,hl
    jr nz,KDS2
    inc hl
    inc de
    inc b
    ld a,b
    cp 10
    jr c,KDS1
    or a
    ret
KDS2
    ld c,a
    neg
    and c                   ; the lowest of them, if there are several
    ld c,a
    ld a,b
    scf
    ret

KDSHOW                      ; the screen as it stands, into both buffers
    xor a
    ld (lbase),a
    call KDDRAW
    ld a,#C0
    ld (lbase),a
    call KDDRAW
    xor a
    ld (lbase),a
    ret

KDDRAW
    ld a,(PENTAB+8)
    ld b,40
    ld c,24
    ld hl,T_KD0
    call PUTAT
    ld a,(PENTAB+11)
    ld b,38
    ld c,44
    ld hl,T_KD1
    call PUTAT
    xor a
KDD1
    push af
    ld hl,kdn               ; the ones answered, and the one being asked
    cp (hl)
    jr z,KDD2
    jr nc,KDD4
KDD2
    add a,a
    ld e,a
    ld d,0
    ld hl,KDNAME
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    pop af
    push af
    call KDROW
    ld b,48
    ld a,(PENTAB+6)
    call PUTAT
    pop af
    push af
    ld hl,kdn
    cp (hl)
    jr nc,KDD4
    call KDROW
    ld a,c
    ld (txy),a
    ld a,100
    ld (txx),a
    ld a,(PENTAB+7)
    ld (txpen),a
    pop af
    push af
    call PUTKEYA
KDD4
    pop af
    inc a
    cp 6
    jr c,KDD1
    ret

KDROW                       ; A = which control -> C = the line it is on
    ld c,a
    add a,a
    add a,a
    add a,a
    add a,a
    sub c
    sub c                   ; fourteen lines apart
    add a,62
    ld c,a
    ret

kdn     defb 0

; PUTKEY -- the name of the key a control is on, at (txx) on the line and in
; the pen of whatever was last written.  A = which control.  PUTKEYA is the
; same without touching the pen.
PUTKEY
PUTKEYA
    add a,a
    ld e,a
    ld d,0
    ld hl,KMAP
    add hl,de
    ld a,(hl)               ; the row
    add a,a
    add a,a
    add a,a
    ld e,a
    inc hl
    ld a,(hl)               ; the mask: which bit is it?
PKY1
    rra
    jr c,PKY2
    inc e
    jr PKY1
PKY2
    ld l,e
    ld h,0
    ld d,h
    add hl,hl
    add hl,de               ; three letters a key
    ld de,KNAMES
    add hl,de
    ld b,3
PKY3
    push bc
    ld a,(hl)
    inc hl
    call PUTCHA
    pop bc
    djnz PKY3
    ret

; every key on the machine, in the order of the matrix: row 0 bit 0 first
KNAMES
    defb "UP RT DN F9 F6 F3 ENTF. "
    defb "LT CPYF7 F8 F5 F1 F2 F0 "
    defb "CLRBR1RETBR2F4 SHFBSLCTL"
    defb "HAT-  AT P  SEM:  /  .  "
    defb "0  9  O  I  L  K  M  COM"
    defb "8  7  U  Y  H  J  N  SPC"
    defb "6  5  R  T  G  F  B  V  "
    defb "4  3  E  W  S  D  C  X  "
    defb "1  2  ESCQ  TABA  CAPZ  "
    defb "JU JD JL JR JF2JF1   DEL"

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
    ret nc
    ld hl,#9999             ; four figures is all there is room for
    ld (score),hl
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

; ---------------------------------------------------------------------------
; The roll of honour: the five best scores there have been, best first, and
; three letters for whoever made each.  It is shown when a campaign ends; a
; score that belongs on it is put in its place and its letters are asked
; for -- up and down to change one, fire to keep it, so the stick will do --
; and then the whole roll is written back to the disc it came off.  The
; six keys go with it, and are written when they are chosen as well.
; ---------------------------------------------------------------------------
HSN     equ 5
HSSZ    equ 5               ; three letters, then the score as it is kept
T_ROLL  defb "ROLL OF HONOUR",0
T_HSE   defb "UP DOWN  CHANGE    FIRE  NEXT",0
T_BEST  defb "BEST",0

HISC
    defb "VAS",#00,#30
    defb "REV",#00,#25
    defb "IVE",#00,#20
    defb "8BT",#00,#15
    defb "CPC",#00,#10
HSSIG   defb "SHR2"         ; what marks the sector the roll is kept in
HSKEYS  equ 12              ; the six keys go in the same sector: KMAP as it is
HSKEPT  equ 4+HSN*HSSZ+HSKEYS  ; the mark, the roll, the keys; then their sum

HISCORE
    call BOTHCLR
    xor a
    ld (hsent),a
    ld hl,HISC+3
    ld bc,HSN*256
HS1
    ld e,(hl)
    inc hl
    ld d,(hl)
    push hl
    ld hl,(score)           ; decimal digits packed four to a word sort like
    ex de,hl                ; the number they spell
    or a
    sbc hl,de
    pop hl
    jr c,HSIN               ; beaten: this is the place
    inc hl
    inc hl
    inc hl
    inc hl
    inc c
    djnz HS1
    jp HSEND                ; not on the roll
HSIN
    ld a,HSN-1
    sub c
    jr z,HSI2               ; the last place: nothing to move down
    ld b,a
    add a,a
    add a,a
    add a,b
    push bc
    ld c,a
    ld b,0
    ld hl,HISC+(HSN-1)*HSSZ-1
    ld de,HISC+HSN*HSSZ-1
    lddr
    pop bc
HSI2
    ld a,c
    add a,a
    add a,a
    add a,c
    ld e,a
    ld d,0
    ld hl,HISC
    add hl,de
    ld (hsat),hl
    ld (hl),"A"
    inc hl
    ld (hl)," "
    inc hl
    ld (hl)," "
    inc hl
    ld de,(score)
    ld (hl),e
    inc hl
    ld (hl),d
    ld a,1
    ld (hsent),a
    xor a
    ld (hscur),a
HSE1
    call HSSHOW
    call HSKEY
    ld hl,(hsat)
    ld de,(hscur)
    ld d,0
    add hl,de               ; the letter being chosen
    bit I_FIRE,a
    jr nz,HSE4
    bit I_UP,a
    ld a,(hl)
    jr z,HSE2
    cp " "                  ; up: A to Z, then a space, and round again
    jr z,HSE22
    cp "Z"
    jr z,HSE21
    inc a
    jr HSE3
HSE2
    cp " "                  ; down: the other way
    jr z,HSE23
    cp "A"
    jr z,HSE21
    dec a
    jr HSE3
HSE21
    ld a," "
    jr HSE3
HSE22
    ld a,"A"
    jr HSE3
HSE23
    ld a,"Z"
HSE3
    ld (hl),a
    jr HSE1
HSE4
    ld hl,hscur
    inc (hl)
    ld a,(hl)
    cp 3
    jr nc,HSE5
    ld hl,(hsat)
    ld e,a
    ld d,0
    add hl,de
    ld (hl),"A"
    jr HSE1
HSE5
    xor a
    ld (hsent),a
    call HSSHOW
    call HISSAVE
HSEND
    call HSSHOW
    jp WAITFIRE

HSKEY                       ; wait for up, down or fire: A = what went down.
    ld b,9                  ; Held, up and down repeat; fire does not
HK1
    call HSFRAME
    push bc
    call INPUT
    pop bc
    ld a,(inp)
    and (1<<I_UP)|(1<<I_DOWN)|(1<<I_FIRE)
    jr z,HK2
    bit I_FIRE,a
    jr nz,HK1
    djnz HK1
    ret
HK2
    call HSFRAME
    call INPUT
    ld a,(inp)
    and (1<<I_UP)|(1<<I_DOWN)|(1<<I_FIRE)
    jr z,HK2
    ret

HSFRAME                     ; a fiftieth of a second, by the clock
    ld hl,frames
    ld a,(hl)
HSF1
    cp (hl)
    jr z,HSF1
    ret

HSSHOW                      ; the roll, into the buffer out of sight, and shown
    xor a
    ld (crx0),a
    ld (cry0),a
    ld a,LW-1
    ld (crx1),a
    ld a,LH-1
    ld (cry1),a
    call CLSRECT
    ld a,(PENTAB+8)
    ld b,45
    ld c,24
    ld hl,T_ROLL
    call PUTAT
    ld ix,HISC
    ld b,0
HSS1
    push bc
    ld a,b
    add a,a
    add a,a
    add a,a
    add a,a
    add a,56
    ld (txy),a              ; sixteen lines apart
    ld a,(PENTAB+6)
    ld (txpen),a
    ld a,(hsent)
    or a
    jr z,HSS2
    push ix
    pop hl
    ld de,(hsat)
    or a
    sbc hl,de
    jr nz,HSS2
    ld a,(PENTAB+7)         ; the one being written in
    ld (txpen),a
    ld a,(hscur)
    ld e,a
    add a,a
    add a,e
    add a,a                 ; six to a letter
    add a,62
    ld (txx),a
    ld a,(txy)
    push af
    add a,7
    ld (txy),a
    ld a,"-"                ; and a mark under the letter being chosen
    call PUTCH
    pop af
    ld (txy),a
HSS2
    ld a,44
    ld (txx),a
    pop bc
    push bc
    ld a,b
    add a,"1"
    call PUTCH
    ld a,62
    ld (txx),a
    ld a,(ix+0)
    call HSCH
    ld a,(ix+1)
    call HSCH
    ld a,(ix+2)
    call HSCH
    ld a,94
    ld (txx),a
    push ix
    pop hl
    inc hl
    inc hl
    inc hl
    call PUTBCD
    ld de,HSSZ
    add ix,de
    pop bc
    inc b
    ld a,b
    cp HSN
    jp c,HSS1
    ld a,(hsent)
    or a
    ld hl,T_HSF
    ld b,55
    jr z,HSS3
    ld hl,T_HSE
    ld b,10
HSS3
    ld a,(PENTAB+11)
    ld c,150
    call PUTAT
    jp SHOWPAGE

HSCH                        ; a letter, and along one: six, so that the
    call PUTCH              ; mark under a letter is under it whatever the
    ld a,(txx)              ; letters before it are
    add a,6
    ld (txx),a
    ret

T_HSF   defb "PRESS FIRE",0
hsent   defb 0              ; nonzero while letters are being chosen
hscur   defb 0,0            ; which of the three
hsat    defw HISC           ; and whose

; --- the roll, the keys and the disc -----------------------------------------
; The sector is the mark, the roll, the six keys that were last chosen, and
; a sum over all three.  Anything else there is somebody else's, and is left
; exactly as it was found.
HISLOAD
    ld de,(HISCLOC)
    ld a,e
    or a
    ret z                   ; no disc to ask
    push de
    call FDON
    pop de
    jr c,HSL9
    call FDREAD
    jr c,HSL9
    call HSMINE
    jr nz,HSL9
    ld hl,SECBUF+4
    ld de,HISC
    ld bc,HSN*HSSZ
    ldir
    push hl                 ; the keys: but only if every one of them is a
    ld b,6                  ; key, for a tank that cannot be driven is worse
HSL1                        ; than one driven with the keys it came with
    ld a,(hl)
    cp 10
    jr nc,HSL8              ; there is no such row
    inc hl
    ld a,(hl)
    or a
    jr z,HSL8               ; and no key on it
    inc hl
    djnz HSL1
    pop hl
    ld de,KMAP
    ld bc,HSKEYS
    ldir
    call KROWSET
    jr HSL9
HSL8
    pop hl
HSL9
    jp FDOFF

HISSAVE
    ld de,(HISCLOC)
    ld a,e
    or a
    ret z
    push de
    call FDON
    pop de
    jr c,HSL9
    push de
    call FDREAD
    pop de
    jr c,HSL9
    push de
    call HSMINE             ; is it the roll that is there now?
    pop de
    jr nz,HSL9              ; no: then nothing is written
    push de
    ld hl,HISC
    ld de,SECBUF+4
    ld bc,HSN*HSSZ
    ldir
    ld hl,KMAP
    ld bc,HSKEYS
    ldir
    call HSSUM
    ld (SECBUF+HSKEPT),a
    pop de
    call FDWRITE
    jr HSL9

HSMINE                      ; Z if SECBUF holds a roll
    ld hl,SECBUF
    ld de,HSSIG
    ld b,4
HSM1
    ld a,(de)
    cp (hl)
    ret nz
    inc hl
    inc de
    djnz HSM1
    call HSSUM
    ld hl,SECBUF+HSKEPT
    cp (hl)
    ret

HSSUM                       ; A = the sum of all that is kept, in SECBUF
    ld hl,SECBUF
    ld b,HSKEPT
    xor a
HSU1
    add a,(hl)
    inc hl
    djnz HSU1
    ret

; --- state ----------------------------------------------------------------
msec defb 0
morb    defb 0
brpar   defb 0
bsel    defb 0
bprev   defb 0
pclean  defb 0
endtxt  defw 0
upg     defs NUPG
