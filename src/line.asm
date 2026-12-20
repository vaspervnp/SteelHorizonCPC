; ---------------------------------------------------------------------------
; line.asm -- clipped line drawing for mode 0, 160x200, 16 pens.
;
; Mode 0 is the choice that makes the inner loop cheap: 160 across means every
; screen coordinate fits in a byte, so the whole Bresenham runs in 8 bits.  A
; pixel is two bits in each of four nibble positions, and the byte to write is
; simply `posmask AND penmask` -- where `posmask` is #AA for the left pixel of
; a byte and #55 for the right, and `rrc` turns one into the other and sets
; carry exactly when it is time to step to the next byte.
; ---------------------------------------------------------------------------

LW      equ 160                 ; the screen
LH      equ 200

; The window the clipper clips to is not the screen: in the game it is the
; slit you look through from inside the tank, and everything outside it is
; hull, drawn once and never touched again.
clipx0  defw 0
clipy0  defw 0
clipx1  defw LW-1
clipy1  defw LH-1

; --- penmask: the bits of a pen value, in both pixel positions --------------
; pen bit 0 lives in bits 7 and 6, bit 1 in 3 and 2, bit 2 in 5 and 4,
; bit 3 in 1 and 0.  AND it with a posmask and you have one pixel.
PENTAB
    defb #00,#C0,#0C,#CC,#30,#F0,#3C,#FC
    defb #03,#C3,#0F,#CF,#33,#F3,#3F,#FF

; ---------------------------------------------------------------------------
; MKROWS -- fill ROWTAB with the address of x=0 on each of the 200 lines.
; Eight interleaved bands of 80 bytes; working it out once beats working it
; out per line, and 400 bytes is cheap.
; ---------------------------------------------------------------------------
MKROWS
    ld hl,ROWTAB
    ld de,#C000
    ld b,25
MKROW
    push de
    ld c,8
MKLIN
    ld a,e
    ld (hl),a
    inc hl
    ld a,d
    ld (hl),a
    inc hl
    ld a,d
    add a,8                 ; down one line is up 2K
    ld d,a
    dec c
    jr nz,MKLIN
    pop de
    ld a,e
    add a,80                ; down one character row is 80 bytes on
    ld e,a
    jr nc,MKROW1
    inc d
MKROW1
    djnz MKROW
    ret

; ---------------------------------------------------------------------------
; NEXTLINE / PREVLINE -- HL one scan line down, or up.  A is the only other
; register touched, which is why the inner loops can call them for free.
; ---------------------------------------------------------------------------
; and as macros, for the loop that steps a line every single pixel: there the
; call and the return are a fifth of the whole cost.
    macro DOWNLINE
    ld a,h
    add a,8
    ld h,a
    and #38
    jr nz,@dl
    ld a,h
    sub #40
    ld h,a
    ld a,l
    add a,80
    ld l,a
    jr nc,@dl
    inc h
@dl
    mend

    macro UPLINE
    ld a,h
    sub 8
    ld h,a
    and #38
    cp #38
    jr nz,@ul
    ld a,h
    add a,#40
    ld h,a
    ld a,l
    sub 80
    ld l,a
    jr nc,@ul
    dec h
@ul
    mend

NEXTLINE
    ld a,h
    add a,8
    ld h,a
    and #38
    ret nz                  ; still inside the character row
    ld a,h
    sub #40
    ld h,a
    ld a,l
    add a,80
    ld l,a
    ret nc
    inc h
    ret

PREVLINE
    ld a,h
    sub 8
    ld h,a
    and #38
    cp #38
    ret nz
    ld a,h
    add a,#40
    ld h,a
    ld a,l
    sub 80
    ld l,a
    ret nc
    dec h
    ret

; ---------------------------------------------------------------------------
; LINE -- draw from (lx0,ly0) to (lx1,ly1) in pen mask lpen.
; Both ends must already be inside the window; CLIPLINE sees to that.
; ---------------------------------------------------------------------------
LINE
    ld a,(lx0)
    ld l,a
    ld a,(ly0)
    ld h,a
    ld a,(lx1)
    ld e,a
    ld a,(ly1)
    ld d,a
    ld a,l
    cp e
    jr c,LNORD
    ex de,hl                ; draw left to right, always
LNORD
    ld a,h
    ld (lsy),a              ; the starting row
    ld a,l
    ld (lsx),a
    ld a,e
    sub l
    ld (ldx),a              ; dx, never negative
    ld c,a
    ld a,d
    sub h
    jr nc,LNDOWN
    neg
    ld b,a                  ; |dy|
    ld hl,PREVLINE
    ld (lstep1),hl
    ld hl,LYUP
    jr LNDIR
LNDOWN
    ld b,a
    ld hl,NEXTLINE
    ld (lstep1),hl
    ld hl,LYDN
LNDIR
    ld (lymaj),hl
    ld a,b
    ld (ldy),a
    ; --- the screen address and the pixel mask ---
    ld a,(lsy)
    ld l,a
    ld h,0
    add hl,hl               ; two bytes an entry, and 199*2 does not fit in A
    ld de,ROWTAB
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld a,(lbase)            ; #00 draws to #C000, #C0 to #8000
    add a,h
    ld h,a
    ld a,(lsx)
    srl a                   ; carry says which pixel of the byte ...
    ld e,a
    ld d,0
    ld a,#AA
    jr nc,LNPOS
    ld a,#55
LNPOS                       ; ... so settle it before add hl,de eats the carry
    add hl,de
    ld d,a                  ; D = posmask
    ld a,(lpen)
    ld e,a                  ; E = penmask
    ; --- which way round is the loop? ---
    ld a,(ldy)
    ld b,a
    ld a,(ldx)
    cp b
    jp c,LYMAJOR
    ; ---- x major ----
    or a
    jr z,LDOT
    ld b,a                  ; B = dx steps
    srl a
    ld c,a                  ; err = dx/2
    ld a,(ldy)
    ld (lxmdy),a
    ld a,(ldx)
    ld (lxmdx),a
LXMAJ
    ld a,d
    and e
    or (hl)
    ld (hl),a
    rrc d
    jr nc,LXM1
    inc hl
LXM1
    ld a,c
lxmdy equ $+1
    sub 0
    jr nc,LXM2
lxmdx equ $+1
    add a,0
    ld c,a
lstep1 equ $+1
    call NEXTLINE
    djnz LXMAJ
    jr LDOT
LXM2
    ld c,a
    djnz LXMAJ
LDOT
    ld a,d                  ; the far end, which the loop stops short of
    and e
    or (hl)
    ld (hl),a
    ret
    ; ---- y major: one of two loops, so the line step can be inline ----
LYMAJOR
    ld a,b                  ; B already holds |dy|, the step count
    srl a
    ld c,a                  ; err = dy/2
    ld a,(ldx)
    ld (lymdx1),a
    ld (lymdx2),a
    ld a,(ldy)
    ld (lymdy1),a
    ld (lymdy2),a
lymaj equ $+1
    jp LYDN

LYDN
    ld a,d
    and e
    or (hl)
    ld (hl),a
    DOWNLINE
    ld a,c
lymdx1 equ $+1
    sub 0
    jr nc,LYDN2
lymdy1 equ $+1
    add a,0
    ld c,a
    rrc d
    jr nc,LYDN3
    inc hl
LYDN3
    djnz LYDN
    jp LDOT
LYDN2
    ld c,a
    djnz LYDN
    jp LDOT

LYUP
    ld a,d
    and e
    or (hl)
    ld (hl),a
    UPLINE
    ld a,c
lymdx2 equ $+1
    sub 0
    jr nc,LYUP2
lymdy2 equ $+1
    add a,0
    ld c,a
    rrc d
    jr nc,LYUP3
    inc hl
LYUP3
    djnz LYUP
    jp LDOT
LYUP2
    ld c,a
    djnz LYUP
    jp LDOT

; ---------------------------------------------------------------------------
; MULDIV -- (mda * mdb) / mdc, all three signed 16, quotient in HL.
; Used only where a line crosses the edge of the screen, so a few hundred
; microseconds is a price worth paying for an exact crossing.
; ---------------------------------------------------------------------------
ABSHL                       ; |HL|, and A says whether it was negated
    bit 7,h
    jr nz,ABSN
    xor a
    ret
ABSN
    ld a,l
    cpl
    ld l,a
    ld a,h
    cpl
    ld h,a
    inc hl
    ld a,1
    ret

MULDIV
    ld hl,(mda)
    call ABSHL
    ld (mda),hl
    ld c,a
    ld hl,(mdb)
    call ABSHL
    ld (mdb),hl
    xor c
    ld c,a
    ld hl,(mdc)
    call ABSHL
    ld (mdc),hl
    xor c
    ld (mdneg),a
    ; 16 by 16 into 32: the product shifts up through the multiplier's own
    ; register pair, so no third pair is needed to hold it.
    ld bc,(mda)
    ld de,(mdb)
    ld hl,0
    ld a,16
MDMUL
    add hl,hl
    rl e
    rl d
    jr nc,MDMUL1
    add hl,bc
    jr nc,MDMUL1
    inc de
MDMUL1
    dec a
    jr nz,MDMUL
    ; 32 by 16: the dividend shifts out of DE:HL and the quotient shifts into
    ; the bits it leaves behind.
    ld bc,(mdc)
    ld a,b
    or c
    jr z,MDBIG              ; a zero divisor means a degenerate edge
    ld a,d
    cp b
    jr c,MDDIV
    jr nz,MDBIG
    ld a,e
    cp c
    jr nc,MDBIG             ; the quotient would not fit in sixteen bits
MDDIV
    ld a,16
    ld (mdn),a
MDLOOP
    add hl,hl
    rl e
    rl d
    ld a,e
    sub c
    ld e,a
    ld a,d
    sbc a,b
    ld d,a
    jr nc,MDSET
    ld a,e
    add a,c
    ld e,a
    ld a,d
    adc a,b
    ld d,a
    jr MDNEXT
MDSET
    inc l
MDNEXT
    ld a,(mdn)
    dec a
    ld (mdn),a
    jr nz,MDLOOP
MDSIGN
    ld a,(mdneg)
    or a
    ret z
    ld a,l
    cpl
    ld l,a
    ld a,h
    cpl
    ld h,a
    inc hl
    ret
MDBIG
    ld hl,#7FFF
    jr MDSIGN

; ---------------------------------------------------------------------------
; CLIPLINE -- clip a 16-bit segment to the window, then draw what is left.
; Cohen and Sutherland: throw away what is trivially outside, accept what is
; trivially inside, and walk the remaining ends onto the boundary.
; ---------------------------------------------------------------------------
CLOC                        ; HL -> an (x,y) pair of words; A = its outcode
    ld c,0
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    push hl
    bit 7,d
    jr nz,CLOCL             ; below zero is left of any window
    ld hl,(clipx0)
    or a
    sbc hl,de
    jr z,CLOCX1
    jr c,CLOCX1
CLOCL
    set 0,c
    jr CLOCY
CLOCX1
    ld hl,(clipx1)
    or a
    sbc hl,de
    jr nc,CLOCY
    set 1,c
CLOCY
    pop hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    bit 7,d
    jr nz,CLOCT
    ld hl,(clipy0)
    or a
    sbc hl,de
    jr z,CLOCY1
    jr c,CLOCY1
CLOCT
    set 2,c
    jr CLOCZ
CLOCY1
    ld hl,(clipy1)
    or a
    sbc hl,de
    jr nc,CLOCZ
    set 3,c
CLOCZ
    ld a,c
    ret

CLSWAP                      ; exchange the two ends, outcodes and all
    ld b,4
    ld hl,cx0
    ld de,cx1
CLSW1
    ld a,(de)
    ld c,(hl)
    ld (hl),a
    ld a,c
    ld (de),a
    inc hl
    inc de
    djnz CLSW1
    ld hl,(coc0)
    ld a,l
    ld l,h
    ld h,a
    ld (coc0),hl
    ret

CLIPLINE
    ld hl,cx0
    call CLOC
    ld (coc0),a
    ld hl,cx1
    call CLOC
    ld (coc1),a
CLOOP
    ld hl,(coc0)            ; L = one outcode, H = the other
    ld a,l
    and h
    ret nz                  ; both ends past the same edge: nothing to draw
    ld a,l
    or h
    jr z,CLDRAW             ; both ends inside: draw it as it stands
    ld a,l
    or a
    jr nz,CLDO
    call CLSWAP             ; work on whichever end is outside
    jr CLOOP
CLDO
    call CLIP0
    ld hl,cx0
    call CLOC
    ld (coc0),a
    jr CLOOP

CLDRAW
    ld a,(cx0)
    ld (lx0),a
    ld a,(cy0)
    ld (ly0),a
    call TRKB               ; what to clear next time is what we draw now
    ld a,(cx0)
    call TRKX
    ld a,(cx1)
    ld (lx1),a
    ld a,(cy1)
    ld (ly1),a
    call TRKB
    ld a,(cx1)
    call TRKX
    jp LINE

; walk end 0 onto the boundary it is outside of
CLIP0
    bit 0,a
    jr nz,CLXL
    bit 1,a
    jr nz,CLXR
    bit 2,a
    jr nz,CLYT
    ld hl,(clipy1)
    jr CLYB
CLYT
    ld hl,(clipy0)
CLYB                        ; x moves, y lands on the boundary in HL
    ld (ctmp),hl
    ld hl,(cx1)
    ld de,(cx0)
    or a
    sbc hl,de
    ld (mda),hl             ; x1 - x0
    ld hl,(ctmp)
    ld de,(cy0)
    or a
    sbc hl,de
    ld (mdb),hl             ; yb - y0
    ld hl,(cy1)
    ld de,(cy0)
    or a
    sbc hl,de
    ld (mdc),hl             ; y1 - y0
    call MULDIV
    ld de,(cx0)
    add hl,de
    ld (cx0),hl
    ld hl,(ctmp)
    ld (cy0),hl
    ret
CLXL
    ld hl,(clipx0)
    jr CLXB
CLXR
    ld hl,(clipx1)
CLXB                        ; y moves, x lands on the boundary in HL
    ld (ctmp),hl
    ld hl,(cy1)
    ld de,(cy0)
    or a
    sbc hl,de
    ld (mda),hl             ; y1 - y0
    ld hl,(ctmp)
    ld de,(cx0)
    or a
    sbc hl,de
    ld (mdb),hl             ; xb - x0
    ld hl,(cx1)
    ld de,(cx0)
    or a
    sbc hl,de
    ld (mdc),hl             ; x1 - x0
    call MULDIV
    ld de,(cy0)
    add hl,de
    ld (cy0),hl
    ld hl,(ctmp)
    ld (cx0),hl
    ret

; --- scratch ---------------------------------------------------------------
lx0     defb 0
ly0     defb 0
lx1     defb 0
ly1     defb 0
lpen    defb 0
lbase   defb 0
lsx     defb 0
lsy     defb 0
ldx     defb 0
ldy     defb 0
cx0     defw 0
cy0     defw 0
cx1     defw 0
cy1     defw 0
coc0    defb 0
coc1    defb 0
ctmp    defw 0
mda     defw 0
mdb     defw 0
mdc     defw 0
mdneg  defb 0
mdn     defb 0
ROWTAB  defs 400
