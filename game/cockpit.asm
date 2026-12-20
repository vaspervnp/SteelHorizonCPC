; ---------------------------------------------------------------------------
; cockpit.asm -- what you are sitting inside.
;
; The world is drawn through a slit 96 by 120, which is three fifths of the
; screen each way and so a little over a third of its area.  Everything round
; it is hull: drawn once into each buffer when a sector begins, and never
; touched again.  That is the whole trick -- the frame only ever clears and
; redraws what can actually change.
; ---------------------------------------------------------------------------

VX0     equ 32              ; the slit
VY0     equ 8
VX1     equ 127
VY1     equ 127
VWCX    equ 80              ; and its middle, which the projection aims at
VWCY    equ 68

; --- a line table, five bytes an entry, #FF ends it ------------------------
DRAWLINES                   ; HL -> the table
DL1
    ld a,(hl)
    inc a
    ret z
    dec a
    ld e,a
    ld d,0
    ld (cx0),de
    inc hl
    ld e,(hl)
    ld (cy0),de
    inc hl
    ld e,(hl)
    ld (cx1),de
    inc hl
    ld e,(hl)
    ld (cy1),de
    inc hl
    ld e,(hl)
    inc hl
    push hl
    ld hl,PENTAB
    add hl,de
    ld a,(hl)
    ld (lpen),a
    call CLIPLINE
    pop hl
    jr DL1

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
HULLART
    defb VX0-2,VY0-2, VX1+2,VY0-2, 5      ; the frame of the slit, doubled
    defb VX1+2,VY0-2, VX1+2,VY1+2, 5
    defb VX1+2,VY1+2, VX0-2,VY1+2, 5
    defb VX0-2,VY1+2, VX0-2,VY0-2, 5
    defb VX0-4,VY0-4, VX1+4,VY0-4, 1
    defb VX1+4,VY0-4, VX1+4,VY1+4, 1
    defb VX1+4,VY1+4, VX0-4,VY1+4, 1
    defb VX0-4,VY1+4, VX0-4,VY0-4, 1
    defb 0,0,       VX0-4,VY0-4, 1        ; the armour, sloping away
    defb 159,0,     VX1+4,VY0-4, 1
    defb 0,129,     VX0-4,VY1+4, 1
    defb 159,129,   VX1+4,VY1+4, 1
    defb 0,0,       0,129,       5        ; the sides of the fighting
    defb 159,0,     159,129,     5        ; compartment
    defb 0,129,     159,129,     5
    defb 14,40,     14,100,      1        ; ribs, left and right
    defb 20,50,     20,92,       1
    defb 145,40,    145,100,     1
    defb 139,50,    139,92,      1
    defb 0,60,      14,56,       1
    defb 159,60,    145,56,      1
    defb SCX0-2,SCY0-2, SCX1+2,SCY0-2, 5  ; the scanner housing
    defb SCX1+2,SCY0-2, SCX1+2,SCY1+2, 5
    defb SCX1+2,SCY1+2, SCX0-2,SCY1+2, 5
    defb SCX0-2,SCY1+2, SCX0-2,SCY0-2, 5
    defb VX0,VWCY,  VX1,VWCY,    1        ; and the horizon, which never moves
    defb #FF

SCX0    equ 108             ; the scanner glass
SCY0    equ 140
SCX1    equ 150
SCY1    equ 182
SCCX    equ (SCX0+SCX1)/2
SCCY    equ (SCY0+SCY1)/2
SCR     equ 20

TXT_SCORE   defb "SCORE",0
TXT_HULL    defb "HULL",0
TXT_SCAN    defb "SCAN",0

COCKPIT                     ; into whichever buffer lbase points at
    call WIDEN
    ld hl,HULLART
    call DRAWLINES
    ld a,(PENTAB+6)
    ld b,8
    ld c,136
    ld hl,TXT_SCORE
    call PUTAT
    ld a,(PENTAB+6)
    ld b,8
    ld c,160
    ld hl,TXT_HULL
    call PUTAT
    ld a,(PENTAB+6)
    ld b,SCX0
    ld c,SCY0-12
    ld hl,TXT_SCAN
    call PUTAT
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
    ld b,8
    ld c,178
    call PUTAT
    ld a,(objkind)
    cp OB_DEFEND
    jr nz,CK1
    ld a,(PENTAB+6)
    ld b,8
    ld c,187
    ld hl,T_BEACON
    call PUTAT
CK1
    jp NARROW
