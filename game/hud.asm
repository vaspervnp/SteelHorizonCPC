; ---------------------------------------------------------------------------
; hud.asm -- the sights, inside the slit, and the dashboard below it.
;
; The sights are a handful of bytes ORed straight into the screen: a row, a
; byte across, and which pixels of that byte.  When a machine is lined up
; and inside the reach of your shell they turn yellow and grow four corners,
; which is something the player used to have to guess.
;
; None of the dashboard is inside the slit, all of it is on the black glass
; of the hull's picture, and none of it is drawn unless it has changed: each buffer remembers the figures it is showing and is
; only touched when the game's own are different.
; ---------------------------------------------------------------------------
SIGHT
    defb VWCY,(VWCX-5)>>1,#55, VWCY,(VWCX-4)>>1,#FF
    defb VWCY,(VWCX+3)>>1,#55, VWCY,(VWCX+4)>>1,#FF
    defb VWCY-5,VWCX>>1,#AA, VWCY-4,VWCX>>1,#AA, VWCY-3,VWCX>>1,#AA
    defb VWCY+3,VWCX>>1,#AA, VWCY+4,VWCX>>1,#AA, VWCY+5,VWCX>>1,#AA
    defb #FF
SIGHTL                      ; the four corners of a lock
    defb VWCY-8,(VWCX-8)>>1,#FF, VWCY-8,(VWCX+7)>>1,#FF
    defb VWCY-7,(VWCX-8)>>1,#AA, VWCY-7,(VWCX+7)>>1,#55
    defb VWCY+7,(VWCX-8)>>1,#AA, VWCY+7,(VWCX+7)>>1,#55
    defb VWCY+8,(VWCX-8)>>1,#FF, VWCY+8,(VWCX+7)>>1,#FF
    defb #FF

HUD
    call LOCKED
    ld (hlock),a
    ld hl,(VWCX+8)*256+VWCX-8
    ld (fxmin),hl           ; the sights must be cleared next frame too
    ld hl,(VWCY+8)*256+VWCY-8
    ld (fymin),hl
    xor a
    ld (dnear),a
    call FLUSHBB
    ld a,(pflash)
    or a
    ld a,(PENTAB+3)         ; red when something has got through
    jr nz,HU2
    ld a,(hlock)
    or a
    ld a,(PENTAB+7)
    jr z,HU2
    ld a,(PENTAB+8)
HU2
    ld c,a
    ld hl,SIGHT
    call DRAWBYTES
    ld a,(hlock)
    or a
    jr z,PANEL
    ld hl,SIGHTL
    call DRAWBYTES
    jr PANEL

DRAWBYTES                   ; HL -> (row, byte across, pixels) ..., #FF ends;
DBY1                        ; C = the pen
    ld a,(hl)
    inc a
    ret z
    dec a
    inc hl
    ld e,(hl)
    inc hl
    ld b,(hl)
    inc hl
    push hl
    ld l,a
    ld h,ROWL/256
    ld a,(hl)
    inc h
    ld h,(hl)
    ld l,a
    ld a,(lbase)
    add a,h
    ld h,a
    ld d,0
    add hl,de
    ld a,b
    and c
    or (hl)
    ld (hl),a
    pop hl
    jr DBY1

; Is a machine lined up, and inside the reach of a shell?  The renderer has
; already turned every machine into camera space for the scanner; a machine
; is lined up when it is within its own half-width of the middle.
LOCKED
    ld a,(rdn)
    or a
    ret z
    ld b,a
    ld hl,rdbuf
LK1
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    inc hl
    ld c,(hl)               ; how many cells off it is
    inc hl
    push hl
    ex de,hl
    call ABSHL
    ld de,384
    or a
    sbc hl,de
    pop hl
    jr nc,LK2
    ld a,c
    dec a
    jp m,LK2                ; behind, or on top of you
    ld a,(pshell)
    srl a                   ; a shell goes half a cell a move
    cp c
    jr c,LK2
    ld a,1
    ret
LK2
    djnz LK1
    xor a
    ret

; --- the dashboard ----------------------------------------------------------
PS_SCORE equ 0
PS_HULL  equ 2
PS_OBJ   equ 3
PS_BCN   equ 4
PSSZ     equ 5

PANEL
    ld ix,pshadow
    ld a,(lbase)
    or a
    jr z,PA0
    ld ix,pshadow+PSSZ
PA0
    ld hl,(score)
    ld a,(ix+PS_SCORE)
    cp l
    jr nz,PASC
    ld a,(ix+PS_SCORE+1)
    cp h
    jr z,PAHL
PASC
    ld (ix+PS_SCORE),l      ; this buffer is about to show it
    ld (ix+PS_SCORE+1),h
    call PSCORE
PAHL
    ld a,(plives)
    cp (ix+PS_HULL)
    jr z,PAOB
    ld (ix+PS_HULL),a
    ld bc,163*256+10        ; where: the row, and the first column
    ld d,a
    ld a,(PENTAB+11)
    call PIPS
PAOB
    call OBJVAL
    cp (ix+PS_OBJ)
    jr z,PABC
    ld (ix+PS_OBJ),a
    push af
    ld a,86
    ld (crx0),a
    ld a,97
    ld (crx1),a
    ld a,140
    ld (cry0),a
    ld a,144
    ld (cry1),a
    call CLSRECT
    ld a,(PENTAB+8)
    ld b,87
    ld c,140
    call TXAT
    pop af
    call PUTDEC2
PABC
    ld a,(objkind)
    cp OB_DEFEND
    jp nz,RADAR
    ld a,(bhull)
    cp (ix+PS_BCN)
    jp z,RADAR
    ld (ix+PS_BCN),a
    ld bc,176*256+10
    ld d,a
    ld a,(PENTAB+8)
    call PIPS
    jp RADAR

OBJVAL                      ; the one figure the orders come down to
    ld a,(objkind)
    cp OB_CLEAR
    jr z,OV1
    cp OB_HUNT
    jr z,OV2
    ld a,(objsec)           ; seconds still to hold
    ret
OV1
    ld a,(objk)             ; machines still to destroy
    ld b,a
    ld a,(objpar)
    sub b
    ret nc
    xor a
    ret
OV2
    ld a,(ehunt)            ; the marked one: there, or not
    cp 2
    ld a,1
    ret nz
    xor a
    ret

PSCORE
    ld a,10
    ld (crx0),a
    ld a,31
    ld (crx1),a
    ld a,149
    ld (cry0),a
    ld a,153
    ld (cry1),a
    call CLSRECT
    ld a,(PENTAB+8)
    ld b,11
    ld c,149
    call TXAT
    ld hl,score
    jp PUTBCD

; a row of blocks, one a point: the hull, and the beacon's
;   in   B = the row, C = the first column, D = how many, A = the pen
PIPS
    ld (pippen),a
    ld a,c
    ld (crx0),a
    add a,38
    ld (crx1),a
    ld a,b
    ld (cry0),a
    add a,4
    ld (cry1),a
    push bc
    push de
    call CLSRECT
    pop de
    pop bc
    ld a,d
    or a
    ret z
    inc c
    inc c
    inc b
    inc b
PI1
    push bc
    push de
    ld a,(pippen)
    ld d,b
    ld b,c
    ld c,d
    push bc
    call PLOT
    pop bc
    inc c
    inc c
    ld a,(pippen)
    call PLOT
    pop de
    pop bc
    ld a,c
    add a,4
    ld c,a
    dec d
    jr nz,PI1
    ret

PUTDEC2                     ; A = 0..99, as two figures at (txx),(txy)
    ld b,0
PD1
    cp 10
    jr c,PD2
    sub 10
    inc b
    jr PD1
PD2
    push af
    ld a,b
    add a,"0"
    call PUTCH
    ld a,(txx)
    add a,5
    ld (txx),a
    pop af
    add a,"0"
    jp PUTCH

PANELNEW                    ; make both buffers draw the whole dashboard afresh
    ld hl,pshadow
    ld b,2*PSSZ
PN1
    ld (hl),#EE             ; no score, hull or count is ever this
    inc hl
    djnz PN1
    ld hl,rdold
    ld b,2*RDSZ
PN2
    ld (hl),0
    inc hl
    djnz PN2
    ret

    RAM
pshadow defs 2*PSSZ         ; per buffer: the figures it is showing
    ENDRAM
pippen  defb 0
hlock   defb 0

; --- the scanner ------------------------------------------------------------
; Nothing is cleared: each buffer remembers the dots it is showing and rubs
; those out, a pixel each, before it plots where the machines are now.  The
; sweep is two more dots, a third and two thirds of the way out along a
; bearing that goes round -- two reads of RSC, and the glass looks alive.
RDSZ    equ 13              ; how many dots, then up to six of them

RADAR
    ld hl,rdold
    ld a,(lbase)
    or a
    jr z,RD0
    ld hl,rdold+RDSZ
RD0
    ld (rdp),hl
    ld a,(hl)
    or a
    jr z,RD3
    ld b,a
RD2
    inc hl
    ld d,(hl)
    inc hl
    ld e,(hl)
    push hl
    push bc
    ld b,d
    ld c,e
    call UNPLOT
    pop bc
    pop hl
    djnz RD2
RD3
    ld hl,(rdp)
    ld (hl),0
    ; the sweep
    ld a,(rswp)
    add a,3
    and 63
    ld (rswp),a
    ld b,2
    call RDSWP
    ld a,(rswp)
    ld b,4
    call RDSWP
    ; you, in the middle, pointing up the glass
    ld b,SCCX
    ld c,SCCY
    ld a,(PENTAB+7)
    call PLOT
    ld b,SCCX
    ld c,SCCY-2
    ld a,(PENTAB+7)
    call PLOT
    ld b,SCCX
    ld c,SCCY-3
    ld a,(PENTAB+7)
    call PLOT
    ; and the machines
    ld a,(rdn)
    or a
    ret z
    ld b,a
    ld ix,rdbuf
RD1
    push bc
    ld a,(ix+1)             ; a cell to the pixel on the glass
    ld b,SCR-1
    call RCLAMP
    add a,SCCX
    ld d,a
    ld a,(ix+3)
    ld b,SCR-1
    call RCLAMP
    ld c,a
    ld a,SCCY
    sub c
    ld c,a
    ld b,d
    ld a,(PENTAB+3)
    call RDDOT
    ld de,4
    add ix,de
    pop bc
    djnz RD1
    ret

RDSWP                       ; A = the bearing, B = how far out, in half-cells
    call VEC
    ld hl,(vdx)
    call SAR5
    ld a,l
    add a,SCCX
    ld b,a
    push bc
    ld hl,(vdz)
    call SAR5
    pop bc
    ld a,SCCY
    sub l
    ld c,a
    ld a,(PENTAB+10)
; fall through

RDDOT                       ; plot at B,C in pen A, and remember to rub it out
    push af
    ld hl,(rdp)
    inc (hl)
    ld a,(hl)
    add a,a
    dec a
    ld e,a
    ld d,0
    add hl,de
    ld (hl),b
    inc hl
    ld (hl),c
    pop af
    jp PLOT

SAR5
    sra h
    rr l
    sra h
    rr l
    jp SAR3

RCLAMP                      ; hold A inside -B..+B
    bit 7,a
    jr nz,RCN
    cp b
    ret c
    ld a,b
    ret
RCN
    neg
    cp b
    jr c,RCN1
    ld a,b
RCN1
    neg
    ret

    RAM
rdold   defs 2*RDSZ         ; per buffer: the dots it is showing
    ENDRAM
rdp     defw 0
rswp    defb 0
