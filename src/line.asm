; ---------------------------------------------------------------------------
; line.asm -- clipped line drawing for mode 0, 160x200, 16 pens.
;
; Mode 0 is the choice that makes the inner loop cheap: 160 across means every
; screen coordinate fits in a byte, so the whole Bresenham runs in 8 bits.  A
; pixel is two bits in each of four nibble positions, and a byte holds a left
; pixel and a right one.
;
; The loops are unrolled by that pair.  Nothing in them works out which half
; of the byte it is in: there is a piece of code for the left pixel and a
; piece for the right, each ORing in a constant, and the constant is patched
; into the code when the pen changes -- once an object, not once a pixel.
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
; bit 3 in 1 and 0.  AND it with #AA and you have the left pixel.
PENTAB
    defb #00,#C0,#0C,#CC,#30,#F0,#3C,#FC
    defb #03,#C3,#0F,#CF,#33,#F3,#3F,#FF

; ---------------------------------------------------------------------------
; MKROWS -- fill ROWL and ROWH with the address of x=0 on each of the 200
; lines.  Eight interleaved bands of 80 bytes; working it out once beats
; working it out per line.
; ---------------------------------------------------------------------------
MKROWS
    ld hl,ROWL
    ld de,#C000
    ld b,25
MKROW
    push de
    ld c,8
MKLIN
    ld (hl),e
    inc h
    ld (hl),d
    dec h
    inc l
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
; DOWNLINE / UPLINE -- HL one scan line down, or up.  A is the only other
; register touched.  Macros, because the loops that use them step a line
; every pixel or nearly, and a call and a return would be a third of the cost.
; ---------------------------------------------------------------------------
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

; ---------------------------------------------------------------------------
; SETPEN -- make A the pen mask the line loops draw in.
; Ten constants in the code, five for each half of a byte.
; ---------------------------------------------------------------------------
SETPEN
    ld (lpen),a
    ld (lpenin),a
    ld c,a
    and #AA
    ld (lpl1),a
    ld (lpl2),a
    ld (lpl3),a
    ld (lpl4),a
    ld (lpl5),a
    ld a,c
    and #55
    ld (lpr1),a
    ld (lpr2),a
    ld (lpr3),a
    ld (lpr4),a
    ld (lpr5),a
    ret

; ---------------------------------------------------------------------------
; LINE -- draw from (lx0,ly0) to (lx1,ly1) in pen mask lpen.
; Both ends must already be inside the screen; CLIPLINE sees to that.
;
; LINER is the same with the ends in registers: L,H = x0,y0 and E,D = x1,y1.
; LINEQ is LINER for a caller that has already called SETPEN.
;
; There are four loops, x major and y major, each going down and going up,
; and every pixel in every one of them is followed by its step and its error
; update -- so a loop of n pixels needs no special case for the last.  The x
; major loops take the pixels a byte at a time, left then right; a line that
; ends on a left pixel has that one drawn by LTAIL, whose address is put on
; the stack before the loop is entered so that the loop's own return goes
; through it.
; ---------------------------------------------------------------------------
    macro LNADDR            ; E = x, H = y  ->  HL = where that pixel lives
    ld l,h
    ld h,ROWL/256
    ld a,(hl)
    inc h
    ld h,(hl)
    ld l,a
    ld a,e
    srl a                   ; two pixels to the byte
    add a,l
    ld l,a
    ld a,(lbase)            ; #00 draws to #C000, #C0 to #8000
    adc a,h
    ld h,a
    mend

LINE
    ld hl,(lx0)
    ld de,(lx1)
LINER
    ld a,(lpen)
lpenin equ $+1
    cp 0
    jr z,LINEQ
    push hl
    push de
    call SETPEN
    pop de
    pop hl
LINEQ
    ld a,e
    sub l
    jp z,LVERT              ; straight up and down has a loop of its own
    jr nc,LN1
    ex de,hl                ; draw left to right, always
    neg
LN1
    ld c,a                  ; C = dx, never negative
    ld a,d
    sub h
    jp c,LNUP               ; the right end is higher up the screen
    ld b,a                  ; B = dy
    cp c
    jr z,LXD
    jp nc,LYD
    ; ---- x major, going down ----
LXD
    ld a,c
    or a
    jp z,LDOT               ; no length at all
    bit 0,e                 ; does it end on a left pixel?
    jr nz,LXD1
    ld de,LTAIL
    push de
LXD1
    ld d,b                  ; D = what the error loses a pixel
    ld e,l
    LNADDR
    ld a,e                  ; the column it starts in
    ld e,c                  ; E = what it gets back when it steps a line
    rra
    jr c,LXD2
    ld a,c
    inc a
    srl a
    ld b,a                  ; whole bytes; an odd pixel is LTAIL's
    srl c                   ; the error starts at half way
    jp LXDE
LXD2
    ld a,c                  ; a right pixel first, then whole bytes
    srl a
    inc a
    ld b,a
    srl c
    jp LXDO

LXDE
    ld a,(hl)
lpl1 equ $+1
    or 0
    ld (hl),a
    ld a,c
    sub d
    jr c,LXDS1
    ld c,a
LXDO
    ld a,(hl)
lpr1 equ $+1
    or 0
    ld (hl),a
    inc hl
    ld a,c
    sub d
    jr c,LXDS2
    ld c,a
    djnz LXDE
    ret
LXDS1
    add a,e
    ld c,a
    DOWNLINE
    jp LXDO
LXDS2
    add a,e
    ld c,a
    DOWNLINE
    djnz LXDE
    ret

; ---- straight up and down --------------------------------------------------
; The camera only yaws, so every upright edge of every box and column is
; exactly this, and up close they are the longest lines in the frame.  There
; is no error term to carry, and a character row's eight lines sit exactly
; 2K apart: eight pixels are eight ORs and eight adds, and only then is there
; anything to work out.  Under ten microseconds a pixel, against twenty-six.
LVERT
    ld a,d
    sub h
    jp z,LDOT
    jr nc,LV1
    ex de,hl
    neg
LV1                         ; H = the upper end, A = how many pixels less one
    inc a
    ld b,a
    ld a,h
    and 7
    ld c,a                  ; C = which line of its character row it starts on
    push bc
    ld e,l
    LNADDR
    ld a,(lpenin)
    bit 0,e
    jr nz,LV2
    and #AA
    jr LV3
LV2
    and #55
LV3
    pop bc
    ld e,a
    ld a,c
    ld c,e                  ; C = the pixel, A = the line it starts on
    ld de,#0800
    or a
    jr z,LVF0
    neg
    add a,8                 ; how many lines are left of this character row
    cp b
    jr nc,LVT1              ; it ends inside it
    ld d,a
    ld a,b
    sub d
    ld b,d
    ld d,8                  ; (DE is #0800 again)
    ex af,af'               ; what is left after the first row
LVH
    ld a,(hl)
    or c
    ld (hl),a
    add hl,de
    djnz LVH
    ld a,l
    add a,80
    ld l,a
    ld a,h
    adc a,#C0               ; back up eight lines and on one character row
    ld h,a
    ex af,af'
    jr LVF
LVF0
    ld a,b
LVF                         ; A = how many are left, at the top of a row
    ld b,a
    and 7
    ex af,af'               ; the odd ones are for the end
    ld a,b
    rrca
    rrca
    rrca
    and 31
    jr z,LVT0
    ld b,a
LVB
    repeat 8
    ld a,(hl)
    or c
    ld (hl),a
    add hl,de
    rend
    ld a,l
    add a,80
    ld l,a
    ld a,h
    adc a,#C0
    ld h,a
    djnz LVB
LVT0
    ex af,af'
    or a
    ret z
    ld b,a
LVT1
LVT
    ld a,(hl)
    or c
    ld (hl),a
    add hl,de
    djnz LVT
    ret

LTAIL                       ; the last pixel of a line that ends on a left one
    ld a,(hl)
lpl5 equ $+1
    or 0
    ld (hl),a
    ret

LDOT                        ; a line with no length: L,H is the pixel
    ld e,l
    LNADDR
    bit 0,e
    jr z,LTAIL
    ld a,(hl)
lpr5 equ $+1
    or 0
    ld (hl),a
    ret

    ; ---- y major, going down ----
LYD
    ld d,c                  ; D = dx, what the error loses a line
    ld e,l
    LNADDR
    ld a,e
    ld e,b                  ; E = dy, what it gets back when it steps a column
    ld c,b
    srl c
    inc b                   ; pixels, both ends counted
    rra
    jr c,LYDR
LYDL
    ld a,(hl)
lpl3 equ $+1
    or 0
    ld (hl),a
    DOWNLINE
    ld a,c
    sub d
    jr c,LYDLS
    ld c,a
    djnz LYDL
    ret
LYDLS
    add a,e
    ld c,a
    djnz LYDR
    ret
LYDR
    ld a,(hl)
lpr3 equ $+1
    or 0
    ld (hl),a
    DOWNLINE
    ld a,c
    sub d
    jr c,LYDRS
    ld c,a
    djnz LYDR
    ret
LYDRS
    add a,e
    ld c,a
    inc hl
    djnz LYDL
    ret

    ; ---- and the same two, going up ----
LNUP
    neg
    ld b,a                  ; B = |dy|
    cp c
    jr z,LXU
    jp nc,LYU
LXU
    bit 0,e
    jr nz,LXU1
    ld de,LTAIL
    push de
LXU1
    ld d,b
    ld e,l
    LNADDR
    ld a,e
    ld e,c
    rra
    jr c,LXU2
    ld a,c
    inc a
    srl a
    ld b,a
    srl c
    jp LXUE
LXU2
    ld a,c
    srl a
    inc a
    ld b,a
    srl c
    jp LXUO

LXUE
    ld a,(hl)
lpl2 equ $+1
    or 0
    ld (hl),a
    ld a,c
    sub d
    jr c,LXUS1
    ld c,a
LXUO
    ld a,(hl)
lpr2 equ $+1
    or 0
    ld (hl),a
    inc hl
    ld a,c
    sub d
    jr c,LXUS2
    ld c,a
    djnz LXUE
    ret
LXUS1
    add a,e
    ld c,a
    UPLINE
    jp LXUO
LXUS2
    add a,e
    ld c,a
    UPLINE
    djnz LXUE
    ret

LYU
    ld d,c
    ld e,l
    LNADDR
    ld a,e
    ld e,b
    ld c,b
    srl c
    inc b
    rra
    jr c,LYUR
LYUL
    ld a,(hl)
lpl4 equ $+1
    or 0
    ld (hl),a
    UPLINE
    ld a,c
    sub d
    jr c,LYULS
    ld c,a
    djnz LYUL
    ret
LYULS
    add a,e
    ld c,a
    djnz LYUR
    ret
LYUR
    ld a,(hl)
lpr4 equ $+1
    or 0
    ld (hl),a
    UPLINE
    ld a,c
    sub d
    jr c,LYURS
    ld c,a
    djnz LYUR
    ret
LYURS
    add a,e
    ld c,a
    inc hl
    djnz LYUL
    ret

; ---------------------------------------------------------------------------
; MULDIV -- (mda * mdb) / mdc, all three signed 16, quotient in HL.
;
; The middle one must not be bigger than the last, which is what a clipper
; always has: how far it is to the boundary, over how far it is to the other
; end.  Then the quotient cannot be bigger than mda, and one loop over the
; bits of mda does the multiply and the divide together: the remainder
; doubles and takes mdb in when a bit comes out, and gives up mdc whenever it
; can, at most twice.  The quotient goes into the bits mda leaves behind.
;
; Half the cost of a 16 by 16 followed by a 32 by 16, and when mda fits a
; byte -- most crossings on a screen 160 wide -- half as much again.
; ---------------------------------------------------------------------------
ABSHL                       ; |HL|, and A says whether it was negated
    bit 7,h
    jr nz,ABSN
    xor a
    ret
ABSN
    xor a
    sub l
    ld l,a
    sbc a,a
    sub h
    ld h,a
    ld a,1
    ret

MULDIV
    ld hl,(mdc)
    call ABSHL
    ld c,a
    ex de,hl                ; DE = |c|
    ld a,d
    or e
    jr z,MDBIG              ; a zero divisor means a degenerate edge
    ld hl,(mdb)
    call ABSHL
    xor c
    ld c,a
    push hl
    ld hl,(mda)
    call ABSHL
    xor c
    ld (mdneg),a
    pop bc                  ; BC = |b|
    ld a,h
    or a
    ld a,16
    jr nz,MDGO
    ld h,l                  ; nothing in the top byte: start half way down
    ld l,0
    ld a,8
MDGO
    push ix
    push hl
    pop ix                  ; IX = |a|, and the quotient as it forms
    ld hl,0                 ; HL = the remainder
MDL
    add hl,hl
    add ix,ix
    jr nc,MD1
    add hl,bc
MD1
    sbc hl,de
    jr nc,MD2
    add hl,de
    jr MD4
MD2
    inc ix
    sbc hl,de
    jr nc,MD3
    add hl,de
    jr MD4
MD3
    inc ix
MD4
    dec a
    jr nz,MDL
    push ix
    pop hl
    pop ix
MDSIGN
    ld a,(mdneg)
    or a
    ret z
    xor a
    sub l
    ld l,a
    sbc a,a
    sub h
    ld h,a
    ret
MDBIG
    ld hl,#7FFF
    ret

; ---------------------------------------------------------------------------
; CLIPLINE -- clip a 16-bit segment to the window, then draw what is left.
; Cohen and Sutherland: throw away what is trivially outside, accept what is
; trivially inside, and walk the remaining ends onto the boundary.
;
; CLIPLC is the same for a caller that already knows both outcodes.
; CLIPLINET also folds what it draws into the box that is cleared next frame.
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

CLIPLINET
    ld a,1
    ld (cltrk),a
    call CLIPLINE
    xor a
    ld (cltrk),a
    ret

CLIPLINE
    ld hl,cx0
    call CLOC
    ld (coc0),a
    ld hl,cx1
    call CLOC
    ld (coc1),a
CLIPLC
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
    ld l,a
    ld a,(cy0)
    ld h,a
    ld a,(cx1)
    ld e,a
    ld a,(cy1)
    ld d,a
cltrk equ $+1
    ld a,0
    or a
    jr z,CLDR1
    ld a,l
    call TRKX
    ld a,e
    call TRKX
    ld a,h
    call TRKB
    ld a,d
    call TRKB
CLDR1
    ld a,(dlon)
    or a
    jp z,LINER
; fall through

; ---------------------------------------------------------------------------
; The display list.  A frame is worked out before it is drawn: every line of
; it, already clipped, goes into a list -- four bytes, the two ends -- and the
; list is played into the buffer in one go.  Working it out touches no screen
; memory, so it can be done while the buffer is still on show.
; ---------------------------------------------------------------------------
EMIT                        ; L,H = one end, E,D = the other
    ld bc,(dlp)
    ld a,b
    cp DLEND/256
    ret nc                  ; the list is full: the line is not drawn
    ld a,l
    ld (bc),a
    inc bc
    ld a,h
    ld (bc),a
    inc bc
    ld a,e
    ld (bc),a
    inc bc
    ld a,d
    ld (bc),a
    inc bc
    ld (dlp),bc
    ret

EMITPEN                     ; the lines from here on are in pen mask A
    ld (dlpen),a
    ld bc,(dlp)
    ld e,a
    ld a,#FE
    ld (bc),a
    inc bc
    ld a,e
    ld (bc),a
    inc bc
    ld (dlp),bc
    ret

DLRESET                     ; an empty list
    ld hl,DLIST
    ld (dlp),hl
    ld a,#FF
    ld (dlpen),a            ; no pen yet: the first thing listed names one
    ret

DLPLAY                      ; draw the list
    ld hl,(dlp)
    ld (hl),#FF
    ld hl,DLIST
DLP1
    ld a,(hl)
    cp #FE
    jr nc,DLP2
    ld c,a
    inc hl
    ld b,(hl)
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    push hl
    ld h,b
    ld l,c
    call LINEQ
    pop hl
    jr DLP1
DLP2
    ret nz                  ; #FF: the end
    inc hl
    ld a,(hl)
    inc hl
    push hl
    call SETPEN
    pop hl
    jr DLP1

dlp     defw DLIST
dlpen   defb #FF
dlon    defb 0              ; nonzero while lines are listed and not drawn

TRKX                        ; A = a column that is about to be drawn on
    push hl
    ld hl,fxmin
    cp (hl)
    jr nc,TRX1
    ld (hl),a
TRX1
    inc hl
    cp (hl)
    jr c,TRX2
    ld (hl),a
TRX2
    pop hl
    ret

TRKB                        ; A = a row that is about to be drawn on
    push hl
    ld hl,fymin
    cp (hl)
    jr nc,TRK1
    ld (hl),a
TRK1
    inc hl
    cp (hl)
    jr c,TRK2
    ld (hl),a
TRK2
    pop hl
    ret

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
mdneg   defb 0
fxmin   defb 255                ; the box an object is drawn in: columns ...
fxmax   defb 0
fymin   defb 255                ; ... and rows
fymax   defb 0
