; ---------------------------------------------------------------------------
; cockpit.asm -- what you are sitting inside.
;
; The world is drawn through a slit 96 by 120, which is three fifths of the
; screen each way and so a little over a third of its area.  Everything round
; it is hull: drawn once into each buffer when a sector begins, and never
; touched again.  That is the whole trick -- the frame only ever clears and
; redraws what can actually change.
;
; The hull is a picture, and the dashboard writes on three pieces of black
; glass in it: on the left the score and the hull, on the right the scanner,
; and in the middle, under the sights, the one figure the orders count.
; ---------------------------------------------------------------------------

VX0     equ 32              ; the slit
VY0     equ 8
VX1     equ 127
VY1     equ 127
VWCX    equ 80              ; and its middle, which the projection aims at
VWCY    equ 68

WIDEN                       ; let the clipper see the whole screen
    ld hl,0
    ld (clipx0),hl
    ld (clipy0),hl
    ld hl,LW-1
    ld (clipx1),hl
    ld hl,LH-1
    ld (clipy1),hl
    ld a,1
    ld (vwide),a
    ret

NARROW                      ; and put it back to the slit
    ld hl,VX0
    ld (clipx0),hl
    ld hl,VY0
    ld (clipy0),hl
    ld hl,VX1
    ld (clipx1),hl
    ld hl,VY1
    ld (clipy1),hl
    ld hl,VWCX
    ld (vpcx),hl
    ld hl,VWCY
    ld (vpcy),hl
    ld a,VWCY>>3            ; the clear puts the horizon back where it rubs
    ld (hzrow),a            ; it out
    ld a,VWCY&7
    ld (hzline),a
    xor a
    ld (vwide),a
    ret

; --- the hull ---------------------------------------------------------------
; A picture: art/cockpit.aseprite, drawn in Aseprite, which tools/mkhull.py
; packs into game/hull.inc.  Only its left half is kept -- the lintel over the
; slit, the wall beside it and the dash under it, 5120 bytes in three pieces
; -- and the right half is the left one reflected, a byte at a time with its
; two pixels changed over.
;
; A piece is unpacked into the map of the field, which nothing is using
; between one sector and the next, and copied from there into both buffers.
; So this has to come before the sector is laid out.
HULL
    ld hl,(VX1>>2)*256+(VX0>>2) ; the row the horizon is in counts as drawn on
    ld (BANDS+2*(VWCY>>3)),hl   ; from end to end, in both buffers: the first
    ld (BANDS+64+2*(VWCY>>3)),hl ; clear of each lays the horizon across the slit
    ld hl,HULLPK
    ld b,HULLPKN
HL1
    push bc
    ld de,hupiece
    ld bc,3
    ldir                    ; its first row, how many rows, how many bytes across
    ld a,(hupiece+2)
    neg
    ld (uprow),a            ; which is how far back a row above is
    ld de,OCC
    call UNPACK
    push hl
    xor a
    call HUPUT
    ld a,#C0
    call HUPUT
    pop hl
    pop bc
    djnz HL1
    ret

HUPUT                       ; the piece that is in OCC, into the buffer A names
    ld (lbase),a
    ld hl,OCC
    ld a,(hupiece)
    ld bc,(hupiece+1)       ; C = rows, B = bytes across
HP1
    push af
    push bc
    ex de,hl
    ld l,a
    ld h,ROWL/256
    ld a,(hl)
    inc h
    ld h,(hl)
    ld l,a
    ld a,(lbase)
    add a,h
    ld h,a
    ex de,hl                ; HL -> the row's bytes, DE -> the row on the screen
    ld c,b
    ld b,0
    push bc
    ldir                    ; the left of it as it is
    pop bc
    ld a,80
    sub c
    sub c
    add a,e
    ld e,a
    jr nc,HP2
    inc d
HP2                         ; and the right of it backwards: the last byte first,
    ld b,c                  ; each with its two pixels changed over
HP3
    dec hl
    ld a,(hl)
    and #AA
    rrca
    ld c,a
    ld a,(hl)
    and #55
    rlca
    or c
    ld (de),a
    inc de
    djnz HP3
    pop bc
    ld e,b
    ld d,0
    add hl,de               ; on to the next row's bytes
    pop af
    inc a
    dec c
    jr nz,HP1
    ret

hupiece defb 0,0,0

; --- unpacking --------------------------------------------------------------
; What tools/mkhull.py packed.  The bits are read from the top of a byte, and
; the bytes that are not bits lie between them in the order they are wanted:
;   0   n        n bytes follow, as they are
;   10  n        n bytes the same as those a row above
;   110 n        n bytes the same as the one before
;   111 g b n    n bytes from further back: b is the low byte of how far, as
;                a negative, and g less one the high byte.  A g of one ends it.
UNPACK                      ; HL -> a packed piece, DE -> where it goes
    ld a,#80                ; A is the bits not read yet, with a one behind them
UNP1
    call UPBIT
    jr c,UNP2
    call UPNUM
    ldir
    jr UNP1
UNP2
uprow equ $+1
    ld bc,#FFD8
    call UPBIT
    jr nc,UNP3
    ld bc,#FFFF
    call UPBIT
    jr nc,UNP3
    call UPNUM
    dec c
    ret z
    push af
    xor a
    sub c
    ld b,a
    pop af
    ld c,(hl)
    inc hl
UNP3
    push bc                 ; how far back, as a negative
    call UPNUM              ; and how many
    ex (sp),hl
    add hl,de
    ldir
    pop hl
    jr UNP1

UPNUM                       ; a number from one up, as ZX0 writes them -> BC
    ld bc,1
UN1
    call UPBIT
    ret c
    call UPBIT
    rl c
    rl b
    jr UN1

UPBIT                       ; the next bit -> carry
    add a,a
    ret nz
    ld a,(hl)               ; that was the one behind them: another eight
    inc hl
    rla
    ret

SCX0    equ 108             ; the scanner glass
SCY0    equ 140
SCX1    equ 150
SCY1    equ 182
SCCX    equ (SCX0+SCX1)/2
SCCY    equ (SCY0+SCY1)/2
SCR     equ 20

TXT_SCORE   defb "SCORE",0
TXT_HULL    defb "HULL",0

COCKPIT                     ; what is written on the glass, into whichever
    call PUTI               ; buffer lbase points at
    defb 6,11,142
    defw TXT_SCORE
    call PUTI
    defb 6,11,157
    defw TXT_HULL
    ld a,(objkind)          ; what the orders count, and the figure after it
    add a,a
    ld e,a
    ld d,0
    ld hl,OBLAB
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld a,(PENTAB+6)
    ld b,62
    ld c,140
    call PUTAT
    ld a,(objkind)
    cp OB_DEFEND
    ret nz
    call PUTI
    defb 6,11,170
    defw T_BEACON
    ret
