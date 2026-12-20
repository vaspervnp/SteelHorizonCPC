; ---------------------------------------------------------------------------
; world.asm -- the ground a sector is fought on: what stands where, the
; fence round it, and the mountains that are never reached.
; ---------------------------------------------------------------------------

OC_ROCK     equ 1           ; cover: nothing drives through it, no shell passes
OC_BEACON   equ 2           ; the thing a DEFEND sector is about

; ---------------------------------------------------------------------------
; OCCAT -- what stands at (HL, DE)?  A = it, Z if nothing.
; The map is the battlefield in half-cells, 64 by 64, so the answer is one
; read: the column is the top seven bits of x, the row the top seven of z.
; Both must be inside the fence.  HL and DE are used up.
; ---------------------------------------------------------------------------
OCCAT
    ld a,h
    add a,16                ; the map starts sixteen cells west of the middle
    rl l
    rla
    and 63
    ld c,a                  ; C = the column
    ld a,d
    add a,16
    rl e
    rla                     ; A = the row
    rrca
    rrca                    ; times 64: its low two bits go to the top
    ld b,a
    and #C0
    or c
    ld l,a
    ld a,b
    and #0F
    or OCC/256
    ld h,a
    ld a,(hl)
    or a
    ret

; ---------------------------------------------------------------------------
; OCCBOX -- the square an object stands on.
;   in   IX -> the object, which sits on a whole cell
;   OCCTEST   A = whatever is already there, Z if the ground is clear
;   OCCMARK   writes C over it
; ---------------------------------------------------------------------------
OCCTEST
    call OCCSET
    xor a
OCT1
    push bc
    push hl
OCT2
    or (hl)
    inc hl
    djnz OCT2
    pop hl
    ld bc,64
    add hl,bc
    pop bc
    dec c
    jr nz,OCT1
    or a
    ret

OCCMARK
    ld a,c
    push af
    call OCCSET
    pop af
OCM1
    push bc
    push hl
OCM2
    ld (hl),a
    inc hl
    djnz OCM2
    pop hl
    ld bc,64
    add hl,bc
    pop bc
    dec c
    jr nz,OCM1
    ret

OCCSET                      ; -> HL = its top left on the map, B = C = how wide
    ld a,(ix+7)
    cp (ix+8)
    jr nc,OCS1
    ld a,(ix+8)
OCS1
    ld c,a                  ; half its width, in half-cells
    ld a,(ix+5)
    add a,16
    add a,a
    sub c                   ; the first row
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,(ix+3)
    add a,16
    add a,a
    sub c                   ; the first column
    ld e,a
    ld d,OCC/256
    add hl,de
    ld a,c
    add a,a
    ld b,a
    ld c,a
    ret

; ---------------------------------------------------------------------------
; SECGEN -- scatter this sector's cover.
;
; Every sector has its own ground, and the same ground every time it is
; played: the scatter is seeded from the sector's number.  What is scattered
; is the sector's own mix of four shapes out of the ten below, so the Ridge
; is ramps and peaks and the Cauldron is walls.
; ---------------------------------------------------------------------------
; prim, half-width, half-depth, height, pen
SHAPES
    defb P_PYR,    2,2,3,  6
    defb P_PYR,    2,2,2,  6
    defb P_BOX,    2,2,2,  5
    defb P_BOX,    2,2,3,  5
    defb P_WEDGE,  2,2,2, 14
    defb P_PRISM6, 1,1,4, 10
    defb P_BOX,    2,1,1,  5
    defb P_PRISM8, 2,2,2, 10
    defb P_TETRA,  2,2,3, 14
    defb P_BOX,    1,1,4,  5

THEMES
    defb 0,1,2,4            ; Approach: a little of everything
    defb 4,4,0,8            ; Ridge: ramps and peaks
    defb 2,3,6,7            ; Cauldron: walls and drums
    defb 5,5,9,1            ; Beacon Field: columns
    defb 6,6,4,7            ; Shoal: low and wide
    defb 3,3,2,0            ; Anvil: blocks
    defb 5,9,9,8            ; Long Dark: tall and thin
    defb 6,6,3,2            ; The Wall
    defb 0,0,3,5            ; Steel Horizon

SECGEN
    ld hl,OCC               ; nothing stands anywhere
    ld de,OCC+1
    ld bc,4095
    ld (hl),0
    ldir
    ld a,(msec)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld de,THEMES
    add hl,de
    ld (sgth),hl
    ld a,(msec)             ; the same seed every time this sector is played
    inc a
    ld b,a
    ld hl,#A55A
    ld de,#3D4B
SGS
    add hl,de
    djnz SGS
    ld (seed),hl
    ; --- the beacon, if this is that kind of sector: dead ahead, mid-field
    ld a,#FF
    ld (BEACONDAT),a
    ld a,(objkind)
    cp OB_DEFEND
    jr nz,SG0
    ld ix,BEACONDAT
    ld (ix+0),P_PRISM8
    ld (ix+3),0
    ld (ix+5),0
    ld a,BEACONHULL
    ld (bhull),a
    ld c,OC_BEACON
    call OCCMARK
SG0
    ; --- ten pieces of cover
    ld ix,SCENDAT
    ld b,NSCEN
SG1
    push bc
SG2
    call SGCELL             ; a cell, D across and E up the field
    ld a,d
    add a,2
    cp 5
    jr nc,SG3
    ld a,e
    add a,13
    cp 11
    jr c,SG2                ; not where you start, nor right in front of it
SG3
    ld (ix+3),d
    ld (ix+5),e
    call RAND
    ld a,h
    and 3
    ld e,a
    ld d,0
    push hl
    ld hl,(sgth)
    add hl,de
    ld a,(hl)               ; which shape
    ld e,a
    add a,a
    add a,a
    add a,e
    ld e,a
    ld hl,SHAPES
    add hl,de
    ld a,(hl)
    ld (ix+0),a
    inc hl
    ld a,(hl)
    ld (ix+7),a
    inc hl
    ld a,(hl)
    ld (ix+8),a
    inc hl
    ld a,(hl)
    ld (ix+9),a
    inc hl
    ld a,(hl)
    ld (ix+10),a
    pop hl
    ld a,l
    and 7
    add a,a
    add a,a
    add a,a
    ld (ix+6),a             ; and which of eight ways it faces
    call OCCTEST
    jr nz,SG2               ; something is there already
    ld c,OC_ROCK
    call OCCMARK
    ld de,OBJSZ
    add ix,de
    pop bc
    djnz SG1
    ; --- the supply post: not in the first sector, and never near the start
    ld a,#FF
    ld (SUPPLYDAT),a
    ld a,(msec)
    or a
    ret z
    ld ix,SUPPLYDAT
    ld (ix+7),1
    ld (ix+8),1
SG5
    call SGCELL
    bit 7,e
    jr nz,SG5               ; in the far half of the field
    ld (ix+3),d
    ld (ix+5),e
    call OCCTEST
    jr nz,SG5
    ld (ix+0),P_OCTA        ; it is not cover: you drive into it
    ret

SGCELL                      ; -> D, E = a cell within thirteen of the middle
    call RAND
    ld a,l
    and 31
    sub 16
    ld d,a
    add a,13
    cp 27
    jr nc,SGCELL
    ld a,h
    and 31
    sub 16
    ld e,a
    add a,13
    cp 27
    jr nc,SGCELL
    ret

sgth    defw 0
bhull   defb 0
BEACONHULL equ 5

; ---------------------------------------------------------------------------
; WORLD -- the sector's own business, one tick in four.
; ---------------------------------------------------------------------------
WORLD
    ld a,(SUPPLYDAT)
    inc a
    ret z                   ; no supply post, or it has been used
    ld a,(SUPPLYDAT+6)
    inc a
    and 63
    ld (SUPPLYDAT+6),a      ; it turns, so that it catches the eye
    ld hl,(SUPPLYDAT+2)
    ld de,(camx)
    or a
    sbc hl,de
    call ABSHL
    ld de,320
    or a
    sbc hl,de
    ret nc
    ld hl,(SUPPLYDAT+4)
    ld de,(camz)
    or a
    sbc hl,de
    call ABSHL
    ld de,320
    or a
    sbc hl,de
    ret nc
    ld a,(plives)           ; one hull point back, once -- if one is missing
    ld hl,pmaxl
    cp (hl)
    ret nc
    inc a
    ld (plives),a
    ld a,#FF
    ld (SUPPLYDAT),a
    ld a,10
    ld (schirp),a
    ret

BEACONHIT                   ; something has struck the beacon
    ld a,10
    ld (sboom),a
    ld hl,bhull
    ld a,(hl)
    or a
    ret z
    dec (hl)
    ret nz
    ld a,#FF                ; it has fallen, and the sector with it
    ld (BEACONDAT),a
    ld a,1
    ld (objfail),a
    ld a,2
    ld (gover),a
    ret

; ---------------------------------------------------------------------------
; VIEW -- everything seen through the slit: the mountains at the back, the
; sector's objects, and the fence if you are near enough to it to care.
; ---------------------------------------------------------------------------
VIEW
    call DLRESET
    ld hl,(bandp)
    ld (flbt),hl            ; what is listed now is the frame being worked out
    ld a,1
    ld (dlon),a
    call SKYLINE
    call SCENE
    call FENCES
    xor a
    ld (dlon),a
    ret

; ---------------------------------------------------------------------------
; FENCES -- the edge of the battlefield.
;
; A fence stands along each side: a post every two cells and a rail half
; way up them -- below the eye, so that it is still in the slit when you are
; hard up against it.  It is only drawn within five cells of it, which is when it
; matters, and it costs one rotation however many posts are in sight: the
; posts stand in a row, and a row turned into camera space is still a row.
; The first post is rotated; each of the rest is the one before plus a
; vector, and that vector -- two cells along the fence, turned by the
; heading -- is an entry of RSC as it stands.
; ---------------------------------------------------------------------------
FENCEH  equ 426             ; two half-cells high: over your head
FENCER  equ 213             ; and the rail half way up, which is under your eye
FNPOSTS equ 7

FENCES
    ld a,(PENTAB+12)
    ld hl,dlpen
    cp (hl)
    call nz,EMITPEN
    ld hl,#00FF
    ld (fxmin),hl
    ld (fymin),hl
    xor a
    ld (dnear),a
    ; north and south run along x; what differs is which way z is to them
    ld hl,FENCE
    ld de,(camz)
    or a
    sbc hl,de
    ld a,h
    cp 5
    jr nc,FN1
    xor a
    call FNWALL
FN1
    ld hl,-FENCE
    ld de,(camz)
    or a
    sbc hl,de
    ld a,h
    cp #FB
    jr c,FN2
    xor a
    call FNWALL
FN2
    ld hl,FENCE
    ld de,(camx)
    or a
    sbc hl,de
    ld a,h
    cp 5
    jr nc,FN3
    ld a,1
    call FNWALL
FN3
    ld hl,-FENCE
    ld de,(camx)
    or a
    sbc hl,de
    ld a,h
    cp #FB
    jr c,FN4
    ld a,1
    call FNWALL
FN4
    jp FLUSHBB

; one wall.  HL = how far it is from the camera, across its own direction;
; A = 0 if it runs along x, 1 if along z.
FNWALL
    ld (fnax),a
    ld (fnoff),hl
    ; the post nearest the camera, and three back from it
    or a
    ld hl,(camx)
    jr z,FNW1
    ld hl,(camz)
FNW1
    ld (fnalong),hl
    ld de,256
    add hl,de               ; round to the nearest two cells ...
    ld a,h
    sra a
    sub 3
    ld (fnk),a              ; ... and that is its number along the fence
    add a,a
    ld h,a
    ld l,0                  ; two cells is 512 units
    ld de,(fnalong)
    or a
    sbc hl,de               ; how far along from the camera the first post is
    ex de,hl
    ld bc,(fnoff)
    ld a,(fnax)
    or a
    jr z,FNW2
    ld h,b                  ; a wall along z: the two swap places
    ld l,c
    ld b,d
    ld c,e
    ex de,hl
FNW2
    ld a,(mcam)
    call ROTXZ
    ld hl,(v3ox)
    ld (fnx),hl
    ld hl,(v3oz)
    ld (fnz),hl
    ; the step from one post to the next
    ld a,(mcam)
    add a,a
    add a,a
    ld l,a
    ld h,RSC4/256
    ld e,(hl)
    inc l
    ld d,(hl)
    inc l
    ld a,(hl)
    inc l
    ld h,(hl)
    ld l,a                  ; DE = 512 cos, HL = 512 sin
    ld a,(fnax)
    or a
    jr z,FNW3
    call NEG16              ; along z the step is (-sin, cos)
    ex de,hl
FNW3
    ld (fndx),de
    ld (fndz),hl
    xor a
    ld (fnprev),a
    ld b,FNPOSTS
FNW4
    push bc
    ld a,(fnk)
    add a,8
    cp 17
    jp nc,FNW8              ; past the corner: there is no fence there
    ld hl,(fnz)
    ld a,h
    or a
    jp z,FNW8
    jp m,FNW8               ; behind the near plane
    ld b,h
    ld c,l
    call PROJZ
    ld de,(fnx)
    call PROJM
    ld de,(vpcx)
    add hl,de
    ld (cx0),hl
    ld (cx1),hl
    ld hl,(camy)
    call NEG16
    ex de,hl
    call PROJM              ; the foot of the post, on the ground
    ex de,hl
    ld hl,(vpcy)
    or a
    sbc hl,de
    ld (cy0),hl
    ld hl,FENCEH
    ld de,(camy)
    or a
    sbc hl,de
    ex de,hl
    call PROJM              ; and its head
    ex de,hl
    ld hl,(vpcy)
    or a
    sbc hl,de
    ld (cy1),hl
    ld hl,(cx1)
    ld (fntx),hl
    call CLIPLINET
    ld hl,FENCER
    ld de,(camy)
    or a
    sbc hl,de
    ex de,hl
    call PROJM              ; and where the rail crosses it
    ex de,hl
    ld hl,(vpcy)
    or a
    sbc hl,de
    ld (fnty),hl
    ld a,(fnprev)
    or a
    jr z,FNW7
    ld hl,(fnpx)            ; the rail, from where it crossed the last post
    ld (cx0),hl
    ld hl,(fnpy)
    ld (cy0),hl
    ld hl,(fntx)
    ld (cx1),hl
    ld hl,(fnty)
    ld (cy1),hl
    call CLIPLINET
FNW7
    ld hl,(fntx)
    ld (fnpx),hl
    ld hl,(fnty)
    ld (fnpy),hl
    ld a,1
    jr FNW9
FNW8
    xor a
FNW9
    ld (fnprev),a
    ld hl,(fnx)
    ld de,(fndx)
    add hl,de
    ld (fnx),hl
    ld hl,(fnz)
    ld de,(fndz)
    add hl,de
    ld (fnz),hl
    ld hl,fnk
    inc (hl)
    pop bc
    dec b
    jp nz,FNW4
    ret

fnax    defb 0
fnoff   defw 0
fnalong defw 0
fnk     defb 0
fnx     defw 0
fnz     defw 0
fndx    defw 0
fndz    defw 0
fnprev  defb 0
fnpx    defw 0
fnpy    defw 0
fntx    defw 0
fnty    defw 0

; ---------------------------------------------------------------------------
; SKYLINE -- mountains at infinity, and a sun.
;
; Being at infinity they need no perspective at all.  The camera only ever
; faces one of 64 headings, so the nine headings that fall across the slit
; always fall on the same nine columns: the skyline is a table of heights
; read from the camera's heading on, joined up.  The two outermost columns
; are off the slit, so their heights are brought in to its edges once and
; then nothing needs clipping: eight lines straight to the line loop.  Where
; the skyline is flat nothing is drawn, because the horizon is already there.
;
; It is drawn in the horizon's own pen.  Anything else would change colour
; wherever it ran along the horizon, since lines are ORed in.
; ---------------------------------------------------------------------------
SKYX                        ; 80 + 128 tan(k * 5.625 degrees), k = -4..4, with
    defb VX0,41,55,67,80,93,105,119,VX1     ; the two ends held to the slit

SKYH                        ; how high the skyline stands at each heading
    defb 0,3,7,12,9,14,18,11,6,2,0,0,0,0,0,0
    defb 0,4,9,6,13,8,3,0,0,0,0,0,0,0,2,5
    defb 10,16,21,15,19,12,7,3,0,0,0,0,0,0,0,0
    defb 0,5,8,4,10,15,9,12,6,2,0,0,0,0,0,0
    defb 0,3,7,12,9,14,18,11            ; and round again, so nine never wrap

SUNAT   equ 12              ; the heading the sun stands at
SUNUP   equ 30              ; and how far above the horizon

SKYLINE
    ld a,(PENTAB+1)
    ld hl,dlpen
    cp (hl)
    call nz,EMITPEN
    xor a
    ld (dnear),a
    ld a,(mcam)
    sub 4
    and 63
    ld e,a
    ld d,0
    ld hl,SKYH
    add hl,de
    ld de,skb
    ld bc,9
    ldir
    ; the first column is five fourteenths of the way from one heading to
    ; the next, the last eight fourteenths: three eighths and a half will do
    ld hl,skb
    ld a,(skb+1)
    sub (hl)
    ld b,a
    add a,a
    add a,b
    sra a
    sra a
    sra a
    add a,(hl)
    ld (hl),a
    ld hl,skb+7
    ld a,(skb+8)
    sub (hl)
    sra a
    add a,(hl)
    ld (skb+8),a
    ld hl,skb
    ld de,SKYX
    ld b,8
SKL
    push bc
    ld c,(hl)               ; the height at this column ...
    inc hl
    ld b,(hl)               ; ... and at the next
    ld a,b
    or c
    jr z,SKN                ; flat: the horizon already says so
    push hl
    push de
    ld a,(de)
    ld l,a
    inc de
    ld a,(de)
    ld h,a
    ld (fxmin),hl           ; L = the left column, H = the right
    ld a,VWCY
    sub c
    ld e,a
    ld a,VWCY
    sub b
    ld d,a                  ; E = the left row, D = the right
    cp e
    jr c,SKL1
    ld a,e
    ld (fymin),a
    ld a,d
    jr SKL2
SKL1
    ld (fymin),a
    ld a,e
SKL2
    ld (fymax),a
    push hl
    push de
    call FLUSHBB
    pop de
    pop hl
    ld a,h
    ld h,e
    ld e,a
    call EMIT
    pop de
    pop hl
SKN
    inc de
    pop bc
    djnz SKL
    ; the sun, a diamond, when its heading is one of the seven well inside
    ld a,(mcam)
    ld b,a
    ld a,SUNAT+3
    sub b
    and 63
    cp 7
    ret nc
    inc a
    ld e,a
    ld d,0
    ld hl,SKYX
    add hl,de
    ld a,(hl)
    ld (sunx),a
    sub 4
    ld l,a
    add a,8
    ld h,a
    ld (fxmin),hl
    ld hl,(VWCY-SUNUP+5)*256+VWCY-SUNUP-5
    ld (fymin),hl
    call FLUSHBB
    ld a,(PENTAB+8)
    call EMITPEN
    ld a,(sunx)
    ld c,a
    sub 4
    ld l,a
    ld h,VWCY-SUNUP
    ld e,c
    ld d,VWCY-SUNUP-5
    push bc
    call EMIT
    pop bc
    ld l,c
    ld h,VWCY-SUNUP-5
    ld a,c
    add a,4
    ld e,a
    ld d,VWCY-SUNUP
    push bc
    call EMIT
    pop bc
    ld a,c
    add a,4
    ld l,a
    ld h,VWCY-SUNUP
    ld e,c
    ld d,VWCY-SUNUP+5
    push bc
    call EMIT
    pop bc
    ld l,c
    ld h,VWCY-SUNUP+5
    ld a,c
    sub 4
    ld e,a
    ld d,VWCY-SUNUP
    jp EMIT

skb     defs 9
sunx    defb 0
