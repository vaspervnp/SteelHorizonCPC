; ---------------------------------------------------------------------------
; render.asm -- an object list onto the screen.
;
; Per object: one rotation, one footprint, then the divides -- one for the
; depth and one for the column of each CORNER of the footprint, and one for
; the row of each vertex that stands on it.  A box is four corners and two
; heights, not eight unrelated vertices.  Nothing in here multiplies to find
; a corner; the corners come out of RSC.
;
; Nothing here writes to the screen.  Every edge that survives goes into the
; display list, which is played into the buffer when the buffer is free.
;
; Three things are decided about an edge before it is listed:
;
;   which faces are turned towards the camera.  The camera only yaws, so a
;   wall is seen from outside exactly when two of its corners come out in a
;   known order across the screen: one compare of two columns that were
;   worked out anyway.  An edge is drawn if either face it belongs to is seen.
;
;   which side of the window each vertex is on, once a vertex and not twice
;   an edge.  An edge with both ends inside goes straight to the line loop.
;
;   whether an end is behind the near plane.  Then the edge is cut where it
;   crosses that plane -- and at one cell's depth the divide is a halving.
;
; An object is twelve bytes:
;    0 primitive   #FF an empty slot, #FE the end of the list
;    1 kind, for the game logic; the renderer does not look at it
;  2,3 x and 4,5 z in world units, so things can move smoothly
;    6 heading
;  7,8 half-width and half-depth, in half-cells, 1..8
;    9 height step, indexing VH
;   10 pen
;   11 base height, indexing VH -- so things can stand on other things
; ---------------------------------------------------------------------------

; A record, written in cells because that is how a world is laid out.
    macro OBJ p,kd,cx,cz,yw,hx,hz,hh,pn,bs
    defb {p},{kd}
    defw {cx}*256
    defw {cz}*256
    defb {yw},{hx},{hz},{hh},{pn},{bs}
    mend

K_SCENERY   equ 0
K_ENEMY     equ 1
K_SHOT      equ 2
K_WRECK     equ 4           ; and how far apart it has come, in the bits above

DRAWOBJ
    ; --- where the object is, as the camera sees it ---
    ld l,(ix+2)
    ld h,(ix+3)
    ld de,(camx)
    or a
    sbc hl,de
    ld (dtmpx),hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld de,(camz)
    or a
    sbc hl,de
    ld (dtmpz),hl
    ; Too far off to matter?  Settle that before paying for a rotation: a
    ; box test in world space costs twenty microseconds, the rotation costs
    ; a thousand, and most of a sector is out of sight most of the time.
    call ABSHL
    ld de,(vfar)
    or a
    sbc hl,de
    ret nc
    ld hl,(dtmpx)
    call ABSHL
    ld de,(vfar)
    or a
    sbc hl,de
    ret nc
    ; In reach of the table?  A cell from -16 to 16 each way is, and that
    ; is everything inside the fence.
    ld a,(ix+3)
    add a,16
    cp 33
    jr nc,DOBJFAR
    ld a,(ix+5)
    add a,16
    cp 33
    jr c,DOBJQ
DOBJFAR
    ; --- out past the fence: the long way, two multiplies a coordinate ---
    xor a
    ld (drot),a
    ld bc,(dtmpz)
    ld de,(dtmpx)
    ld a,(mcam)
    call ROTSET
    call ROTZ               ; the depth first: half of what is left is behind
    ld a,(ix+1)
    cp K_ENEMY
    jp nz,DOBJD
    ; An enemy is wanted on the scanner wherever it is, so it has the other
    ; half of its rotation paid for now, and the scanner takes the answer.
    call ROTX
    ld a,1
    ld (drot),a
    call RDNOTE
    jp DOBJD

    ; A place is 256 times a small number each way, plus how far into that
    ; cell it is.  A small number times a cosine is a table that is made once
    ; a heading: the cell's part, turned into the camera's frame, is four
    ; reads, and the camera's own place, turned once a frame, comes off it.
    ; OX, OZ are where four times the camera's place is to be found.
    macro CELLROT OX,OZ
    ld a,(ix+3)
    call RTGET
    push hl
    push de
    ld a,(ix+5)
    call RTGET
    ex de,hl
    ex (sp),hl
    or a
    sbc hl,de
    ld de,({OX})
    or a
    sbc hl,de
    inc hl
    inc hl
    sra h
    rr l
    sra h
    rr l
    ld (v3ox),hl
    pop hl
    pop de
    add hl,de
    ld de,({OZ})
    or a
    sbc hl,de
    inc hl
    inc hl
    sra h
    rr l
    sra h
    rr l
    ld (v3oz),hl
    mend

DOBJQ
    ld a,1
    ld (drot),a
    ld a,(ix+2)
    or (ix+4)
    jr nz,DOBJR
    CELLROT rtpx,rtpz       ; standing on a cell: no multiply at all
    jr DOBJD
DOBJR
    ; Something that moves is part of the way into its cell.  That part is
    ; two bytes, and it is turned on its own -- four byte multiplies -- and
    ; taken off the camera's place, so the cell's part is added as before.
    call DOBJREM
    CELLROT dqx,dqz
    ld a,(ix+1)
    cp K_ENEMY
    call z,RDNOTE           ; the scanner wants every machine there is
DOBJD
    ld hl,(v3oz)
    bit 7,h
    jr z,DOBJD1
    ld a,h
    cp #FE
    ret c                   ; more than two cells behind: none of it can show
    ld hl,0
    jr DOBJD2
DOBJD1
    ld de,(vfar)
    or a
    sbc hl,de
    ret nc                  ; beyond the view distance
    add hl,de
DOBJD2
    push hl
    ld a,(drot)
    or a
    call z,ROTX
    pop hl
    ; and off to the side?  The window spans three eighths of the depth
    ; either way -- five eighths when it is the whole screen -- so a shift
    ; and an add settle it before a single vertex is paid for.  The slack
    ; is the widest thing in the catalogue, corner to corner.
    ld d,h
    ld e,l
    srl d
    rr e                    ; half the depth
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l                    ; an eighth of it
    ld a,(vwide)
    or a
    jr nz,DOBJD3
    ex de,hl
    or a
    sbc hl,de               ; a half less an eighth
    jr DOBJD4
DOBJD3
    add hl,de               ; a half and an eighth
DOBJD4
    ld de,400
    add hl,de
    ex de,hl
    ld hl,(v3ox)
    call ABSHL
    or a
    sbc hl,de
    ret nc
    ; --- its footprint, at its heading relative to the camera ---
    ld a,(ix+6)
    ld b,a
    ld a,(mcam)
    add a,b
    and 63
    ld (dyaw),a
    ld e,(ix+0)
    ld d,0
    ld (dprim),de
    ld hl,PFOOT
    add hl,de
    ld a,(hl)
    or a
    jr nz,DOBJN
    ld b,(ix+7)
    ld c,(ix+8)
    ld a,(dyaw)
    call FOOTQ
    jr DOBJY
DOBJN
    ld c,a                  ; the number of sides
    ld hl,PPHASE_AT
    ld de,(dprim)
    add hl,de
    ld l,(hl)
    ld h,0
    ld de,PPHASE
    add hl,de
    ld b,(ix+7)
    ld a,(dyaw)
    call FOOTN
    ; --- the three heights it can use, worked out once ---
DOBJY
    ld l,(ix+9)
    ld h,0
    add hl,hl
    ld de,VH
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (dstep),de           ; one height step, in units
    ld l,(ix+11)
    ld h,0
    add hl,hl
    ld de,VH
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl                ; where the object's own base sits
    ld de,(camy)
    or a
    sbc hl,de
    ld (YTAB),hl
    ld de,(dstep)
    add hl,de
    ld (YTAB+2),hl
    add hl,de
    ld (YTAB+4),hl
    ; --- a wreck?  Then how far apart it has come rides in its kind ---
    ld a,(ix+1)
    ld b,a
    and 7
    cp K_WRECK
    ld a,0
    jr nz,DOBJW
    ld a,b
    rrca
    rrca
    rrca
    and 31
    inc a
DOBJW
    ld (dwreck),a
    ; --- the pen, which the line loops carry as constants ---
    ld e,(ix+10)
    ld d,0
    ld hl,PENTAB
    add hl,de
    ld a,(hl)
    ld hl,dlpen
    cp (hl)
    call nz,EMITPEN
; DRAWPRIM -- the rest of it, for a caller that has placed the thing itself:
; (v3ox),(v3oz), the footprint, YTAB, (dprim) and the pen are all set.
DRAWPRIM
    ; --- a new object: its serial is what makes every corner record stale ---
    ld hl,dser
    inc (hl)
    call z,V3STALE
    ld hl,#00FF
    ld (fxmin),hl           ; an empty box: nothing drawn yet
    ld (fymin),hl
    xor a
    ld (dnear),a
    ld a,15
    ld (dand),a
    ; --- every vertex: its corner if that is new, then its own row ---
    ld hl,PVNTAB
    ld de,(dprim)
    add hl,de
    ld a,(hl)
    ld (dnv),a
    ld hl,PVTAB
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a                  ; HL -> the (corner record, height) list
    ld (dpv0),hl
    ld (dpv),hl
    xor a
    ld (dvi),a
DOBJVL
    ld hl,(dpv)
    ld a,(hl)               ; the corner record
    inc hl
    ld c,(hl)               ; the height
    inc hl
    ld (dpv),hl
    ld l,a
    ld h,CORN/256
    ld a,(dser)
    cp (hl)
    call nz,CORNER          ; not seen yet for this object
    inc l
    ld a,(hl)
    or a
    jp nz,DOBJVN            ; behind the near plane: it has no place on screen
    inc l
    ld e,(hl)
    inc l
    ld d,(hl)               ; the column, which every vertex on it shares
    inc l
    ld b,(hl)               ; and that column's outcode
    inc l
    ld a,(hl)
    ld (v3f),a              ; the depth's reciprocal ...
    inc l
    ld a,(hl)
    ld (pmsh),a             ; ... and its shift
    ld a,(dvi)
    ld l,a
    ld h,VTXP/256
    ld (hl),e
    set 4,l
    ld (hl),d
    push bc
    ld b,0
    ld hl,YTAB
    add hl,bc
    ld e,(hl)
    inc hl
    ld d,(hl)
    call PROJM              ; the one divide that is the vertex's own
    ex de,hl
    ld hl,(vpcy)
    or a
    sbc hl,de               ; the screen counts y downwards
    pop bc
    ; which side of the window the row is on, and the box it belongs in
    ld a,h
    or a
    jr nz,DOBJYO            ; not on the screen at all
    ld a,(clipy1)
    cp l
    jr c,DOBJYB
    ld a,(clipy0)
    ld c,a
    ld a,l
    cp c
    jr c,DOBJYT
    ex de,hl
    ld hl,fymin
    cp (hl)
    jr nc,DOBJY1
    ld (hl),a
DOBJY1
    inc hl
    cp (hl)
    jr c,DOBJY2
    ld (hl),a
DOBJY2
    ld c,b                  ; inside: the outcode is the column's alone
    jr DOBJYS
DOBJYO
    bit 7,h
    jr z,DOBJYB
DOBJYT
    ex de,hl
    ld a,(clipy0)
    ld (fymin),a
    ld a,b
    or 4
    ld c,a
    jr DOBJYS
DOBJYB
    ex de,hl
    ld a,(clipy1)
    ld (fymax),a
    ld a,b
    or 8
    ld c,a
DOBJYS                      ; DE = the row, C = the whole outcode
    ld a,(dvi)
    or 32
    ld l,a
    ld h,VTXP/256
    ld (hl),e
    set 4,l
    ld (hl),d
    add a,32
    ld l,a
    ld (hl),c
    ld hl,dand
    ld a,(hl)
    and c
    ld (hl),a
    jr DOBJVX
DOBJVN
    ld a,(dvi)
    or 64
    ld l,a
    ld h,VTXP/256
    ld (hl),#80
    xor a
    ld (dand),a
DOBJVX
    ld hl,dvi
    inc (hl)
    ld hl,dnv
    dec (hl)
    jp nz,DOBJVL
    ld a,(dand)
    or a
    ret nz                  ; every vertex is off the same side of the window
    ld a,(dwreck)
    or a
    jp nz,DEBRIS
    ; --- which faces are turned this way ---
    ld hl,PTTAB
    ld de,(dprim)
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld iy,FVIS
DOBJF
    ld a,(hl)
    inc hl
    cp #FD
    jr z,DOBJFX
    ld c,(hl)
    inc hl
    push hl
    cp #FE
    jr nc,DOBJFH
    ld h,CORN/256           ; a wall: two corners, and the order they come in
    ld l,a
    inc l
    ld a,(hl)
    inc l
    ld e,(hl)
    inc l
    ld d,(hl)
    ld l,c
    inc l
    or (hl)
    jr nz,DOBJFV            ; a corner behind the near plane: call it seen
    inc l
    ld a,(hl)
    inc l
    ld h,(hl)
    ld l,a
    ex de,hl
    or a
    sbc hl,de
    ld a,h
    rlca
    and 1                   ; seen when the first is left of the second
    jr DOBJFS
DOBJFH
    ld b,a                  ; a flat face: only its height matters
    ld hl,YTAB
    ld e,c
    ld d,0
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    inc b
    jr z,DOBJFU
    bit 7,h                 ; faces down: seen from underneath
    jr nz,DOBJFN
    ld a,h
    or l
    jr z,DOBJFN
DOBJFV
    ld a,1
    jr DOBJFS
DOBJFU
    bit 7,h                 ; faces up: seen from above
    jr nz,DOBJFV
DOBJFN
    xor a
DOBJFS
    ld (iy+0),a
    inc iy
    pop hl
    jr DOBJF
DOBJFX
    ; --- and the edges between them ---
    ld hl,PETAB
    ld de,(dprim)
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld (dpe),hl
DOBJE
    ld hl,(dpe)
    ld a,(hl)
    inc a
    jp z,FLUSHBB            ; #FF ends the list: what was drawn is cleared next
    dec a
    ld b,a
    inc hl
    ld c,(hl)               ; B and C = the two vertices
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)               ; E and D = the two faces
    inc hl
    ld (dpe),hl
    ld h,VTXP/256
    ld l,e
    ld a,(hl)
    ld l,d
    or (hl)
    jr z,DOBJE              ; both the faces it belongs to are turned away
    ld a,b
    or 64
    ld l,a
    ld e,(hl)
    ld a,c
    or 64
    ld l,a
    ld a,(hl)
    ld d,a
    or e
    jr nz,DOBJEC
    ld l,c                  ; both ends plainly inside: bytes, and no clipper
    ld e,(hl)
    set 5,l
    ld d,(hl)
    ld l,b
    ld a,(hl)
    set 5,l
    ld h,(hl)
    ld l,a
    call EMIT
    jp DOBJE
DOBJEC
    jp m,DOBJEK             ; an end behind the near plane
    ld a,d
    and e
    jr nz,DOBJE             ; both ends off the same side
    ld (coc0),de
    ld a,b
    ld de,cx0
    call DOBJG
    ld a,c
    ld de,cx1
    call DOBJG
    call CLIPLC
    jp DOBJE
DOBJEK
    ld a,d
    and e
    jp m,DOBJE              ; both ends behind it
    bit 7,e
    jr z,DOBJEK1
    ld a,b
    ld b,c
    ld c,a
DOBJEK1                     ; B = the end in front, C = the end behind
    push bc
    ld a,b
    ld de,cx0
    call DOBJG              ; the end in front is where it always was
    pop bc
    call NEARCUT            ; and the other is where the edge meets the plane
    call CLIPLINET          ; which is no vertex's place: the box is told of it
    jp DOBJE

DOBJG                       ; A = a vertex -> its screen place, as words, at DE
    ld l,a
    ld h,VTXP/256
    ld a,(hl)
    ld (de),a
    inc de
    set 4,l
    ld a,(hl)
    ld (de),a
    inc de
    ld a,l
    add a,16
    ld l,a
    ld a,(hl)
    ld (de),a
    inc de
    set 4,l
    ld a,(hl)
    ld (de),a
    ret

; ---------------------------------------------------------------------------
; DEBRIS -- a machine coming apart.
;
; No new geometry: it is the machine's own edges, each one thrown outward
; from the middle of the thing and a little downward, further every frame.
; The vertices are projected as they always are, so the pieces stay where
; they are in the world while you turn; each edge is then moved, whole, by
; its own midpoint's offset from the centre, times how long it has been.
; Towards the end every other edge is left out, and they go.
; ---------------------------------------------------------------------------
DEBRIS
    ld hl,(v3oz)
    ld a,h
    or a
    ret z
    ret m                   ; its middle is behind the near plane: let it go
    ld b,h
    ld c,l
    call PROJZ
    ld de,(v3ox)
    call PROJM
    ld de,(vpcx)
    add hl,de
    ld (dbcx),hl
    ld de,(YTAB+2)
    call PROJM
    ex de,hl
    ld hl,(vpcy)
    or a
    sbc hl,de
    ld (dbcy),hl
    ld a,1
    ld (dnear),a            ; the pieces may be anywhere: clear the lot
    ld hl,PETAB
    ld de,(dprim)
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld (dpe),hl
    xor a
    ld (dbn),a
DEB1
    ld hl,(dpe)
    ld a,(hl)
    inc a
    jp z,FLUSHBB
    dec a
    ld b,a
    inc hl
    ld c,(hl)
    inc hl
    inc hl
    inc hl
    ld (dpe),hl
    ld hl,dbn
    inc (hl)
    ld a,(dwreck)
    cp 8
    jr c,DEB2
    xor (hl)                ; late on, every other one has already gone
    rra
    jr c,DEB1
DEB2
    ld h,VTXP/256
    ld a,b
    or 64
    ld l,a
    ld e,(hl)
    ld a,c
    or 64
    ld l,a
    ld a,(hl)
    or e
    jp m,DEB1               ; an end behind the near plane
    push bc
    ld a,b
    ld de,cx0
    call DOBJG
    pop bc
    ld a,c
    ld de,cx1
    call DOBJG
    ld hl,(cx0)             ; how far the middle of it is from the centre
    ld de,(cx1)
    add hl,de
    sra h
    rr l
    ld de,(dbcx)
    or a
    sbc hl,de
    call DEBMUL
    ex de,hl
    ld hl,(cx0)
    add hl,de
    ld (cx0),hl
    ld hl,(cx1)
    add hl,de
    ld (cx1),hl
    ld hl,(cy0)
    ld de,(cy1)
    add hl,de
    sra h
    rr l
    ld de,(dbcy)
    or a
    sbc hl,de
    call DEBMUL
    ld a,(dwreck)           ; and it falls, a little
    ld e,a
    ld d,0
    add hl,de
    ex de,hl
    ld hl,(cy0)
    add hl,de
    ld (cy0),hl
    ld hl,(cy1)
    add hl,de
    ld (cy1),hl
    call CLIPLINE
    jp DEB1

DEBMUL                      ; HL times how long it has been, over four
    ld a,(dwreck)
    ld b,a
    ld d,h
    ld e,l
    ld hl,0
DBM1
    add hl,de
    djnz DBM1
    sra h
    rr l
    sra h
    rr l
    ret

dbcx    defw 0
dbcy    defw 0
dbn     defb 0
dwreck  defb 0

; ---------------------------------------------------------------------------
; CORNER -- a corner of the footprint that this object has not used yet.
;   in   HL -> its record, A = the object's serial
;   out  the record filled in; HL and C as they were
;
; Its place in camera space, then -- unless it is behind the near plane --
; the depth's reciprocal and the column, which is everything the vertices
; standing on it have in common.
; ---------------------------------------------------------------------------
    assert V3D_NEAR == 256
    assert V3D_NEAR == 2*V3D_FOCAL

CORNER
    push bc
    ld (hl),a
    ld (dcrn),hl
    ld a,l
    cp V3D_AXIS
    jr z,CORNA
    rrca
    rrca                    ; sixteen bytes a record, four a footprint corner
    ld e,a
    ld d,0
    ld hl,v3foot
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld bc,(v3oz)
    add hl,bc
    ex de,hl                ; DE = its depth
    ld bc,(v3ox)
    add hl,bc               ; HL = how far to the side
    jr CORNS
CORNA
    ld hl,(v3ox)            ; the axis: the middle of the footprint
    ld de,(v3oz)
CORNS
    ld b,h
    ld c,l
    ld hl,(dcrn)
    ld a,l
    add a,CR_CX
    ld l,a
    ld (hl),c
    inc l
    ld (hl),b
    inc l
    ld (hl),e
    inc l
    ld (hl),d
    ld a,d
    or a
    jr z,CORNN
    jp m,CORNN              ; nearer than one cell
    push bc
    ld b,d
    ld c,e
    call PROJZ
    pop de
    call PROJM
    ld de,(vpcx)
    add hl,de
    ex de,hl                ; DE = the column
    ; which side of the window, and the box
    ld a,d
    or a
    jr nz,CORNXO
    ld a,(clipx1)
    cp e
    jr c,CORNXR
    ld a,(clipx0)
    ld c,a
    ld a,e
    cp c
    jr c,CORNXL
    ld hl,fxmin
    cp (hl)
    jr nc,CORNX1
    ld (hl),a
CORNX1
    inc hl
    cp (hl)
    jr c,CORNX2
    ld (hl),a
CORNX2
    xor a
    jr CORNXS
CORNXO
    jp p,CORNXR
CORNXL
    ld a,(clipx0)
    ld (fxmin),a
    ld a,1
    jr CORNXS
CORNXR
    ld a,(clipx1)
    ld (fxmax),a
    ld a,2
CORNXS
    ld hl,(dcrn)
    inc l
    ld (hl),0               ; CR_ST
    inc l
    ld (hl),e               ; CR_SX
    inc l
    ld (hl),d
    inc l
    ld (hl),a               ; CR_XC
    inc l
    ld a,(v3f)
    ld (hl),a               ; CR_F
    inc l
    ld a,(pmsh)
    ld (hl),a               ; CR_SH
    ld hl,(dcrn)
    pop bc
    ret
CORNN
    ld hl,(dcrn)
    inc l
    ld (hl),#80
    dec l
    pop bc
    ret

; ---------------------------------------------------------------------------
; NEARCUT -- where an edge meets the near plane, as a place on the screen.
;   in   B = the vertex in front of the plane, C = the one behind
;   out  (cx1),(cy1)
;
; The plane is one cell out and the focal length is half a cell, so a point
; on it is projected by halving it: the cut costs two multiply-divides and
; no reciprocal at all.
; ---------------------------------------------------------------------------
NEARCUT
    ld a,b
    ld de,nca
    call VCAM
    ld a,c
    ld de,ncb
    call VCAM
    ld hl,(nca+4)
    dec h                   ; how far the near end is beyond the plane ...
    ld (mdb),hl
    ld hl,(nca+4)
    ld de,(ncb+4)
    or a
    sbc hl,de
    ld (mdc),hl             ; ... over how far it is beyond the other end
    ld hl,(ncb)
    ld de,(nca)
    or a
    sbc hl,de
    ld (mda),hl
    call MULDIV
    ld de,(nca)
    add hl,de
    sra h
    rr l
    ld de,(vpcx)
    add hl,de
    ld (cx1),hl
    ld hl,(ncb+2)
    ld de,(nca+2)
    or a
    sbc hl,de
    ld (mda),hl
    call MULDIV
    ld de,(nca+2)
    add hl,de
    sra h
    rr l
    ex de,hl
    ld hl,(vpcy)
    or a
    sbc hl,de
    ld (cy1),hl
    ret

VCAM                        ; A = a vertex -> x, y, z in camera space, at DE
    push bc
    ld l,a
    ld h,0
    add hl,hl
    ld bc,(dpv0)
    add hl,bc
    ld a,(hl)
    inc hl
    ld c,(hl)
    add a,CR_CX
    ld l,a
    ld h,CORN/256
    ld a,(hl)
    ld (de),a
    inc de
    inc l
    ld a,(hl)
    ld (de),a
    inc de
    inc l
    push hl
    ld b,0
    ld hl,YTAB
    add hl,bc
    ld a,(hl)
    ld (de),a
    inc de
    inc hl
    ld a,(hl)
    ld (de),a
    inc de
    pop hl
    ld a,(hl)
    ld (de),a
    inc de
    inc l
    ld a,(hl)
    ld (de),a
    pop bc
    ret

; ---------------------------------------------------------------------------
; RDNOTE -- a machine has been turned into the camera's frame: remember where
; it came out, for the scanner and for the sights.
; ---------------------------------------------------------------------------
RDNOTE
    ld a,(rdn)
    cp 4
    ret nc
    inc a
    ld (rdn),a
    dec a
    add a,a
    add a,a
    ld e,a
    ld d,0
    ld hl,rdbuf
    add hl,de
    ld de,(v3ox)
    ld (hl),e
    inc hl
    ld (hl),d
    inc hl
    ld de,(v3oz)
    ld (hl),e
    inc hl
    ld (hl),d
    ret

; ---------------------------------------------------------------------------
; DOBJREM -- how far into its cell a thing is, turned by the camera's heading.
;
; The two bytes are 0..255, never negative, so the only signs are the
; cosine's and the sine's, and those belong to the heading: they are settled
; when the heading changes and cost two tests here.  Each product is quartered
; so that two of them fit in a word; SC is scaled by 255, which is put right
; before the sum comes down to fours of a unit -- what the cell's part is in.
;
;   across = xr cos - zr sin        deep = xr sin + zr cos
;
; Out: (dqx),(dqz) = four times the camera's place, less this.
; ---------------------------------------------------------------------------
    macro QUARTER
    srl h
    rr l
    srl h
    rr l
    mend

DOBJREM
    ld a,(rtcm)
    ld c,a
    ld b,(ix+2)
    QMUL8                   ; xr |cos|
    QUARTER
    push hl
    ld b,(ix+4)
    QMUL8                   ; zr |cos|
    QUARTER
    push hl
    ld a,(rtsm)
    ld c,a
    QMUL8                   ; zr |sin|
    QUARTER
    push hl
    ld b,(ix+2)
    QMUL8                   ; xr |sin|
    QUARTER
    pop de                  ; zr |sin|
    pop bc                  ; zr |cos|
    ld a,(rtq)
    bit 1,a
    jr z,DRM1
    call V3NEGHL            ; cos and sin of different signs: the two sine
    ex de,hl                ; terms change sides
    call V3NEGHL
    ex de,hl
DRM1
    add hl,bc               ; how deep, but for the cosine's sign
    ex de,hl
    ex (sp),hl              ; HL = xr |cos|
    pop bc
    or a
    sbc hl,bc               ; how far across, but for the cosine's sign
    ld a,(rtq)
    rra
    jr nc,DRM2
    call V3NEGHL
    ex de,hl
    call V3NEGHL
    ex de,hl
DRM2
    push de
    call DRSCALE
    ex de,hl
    ld hl,(rtpx)
    or a
    sbc hl,de
    ld (dqx),hl
    pop hl
    call DRSCALE
    ex de,hl
    ld hl,(rtpz)
    or a
    sbc hl,de
    ld (dqz),hl
    ret

DRSCALE                     ; HL, times 255/4 -> HL, times four
    ld a,h
    ld e,a
    rla
    sbc a,a
    ld d,a
    add hl,de               ; the 255 undone
    ld de,8
    add hl,de
    sra h
    rr l
    sra h
    rr l
    sra h
    rr l
    sra h
    rr l
    ret

; ---------------------------------------------------------------------------
; CAMROT -- once a frame, before anything standing on a cell is drawn.
;
; Rotating the camera's own position and taking it off each object's is the
; same as rotating the difference -- provided both are turned by exactly the
; same matrix, or the two errors, each of them large, do not cancel and
; whatever is close to you shivers as you turn.  So both use RSC's last page,
; cos and sin times 1024: the objects through a table of its multiples, made
; whenever the heading changes, and the camera here, by a real multiply.
; ---------------------------------------------------------------------------
RTCO    equ 96              ; where the two tables sit in the vertex page:
RTSO    equ 162             ; 33 words each, for cells -16..16

CAMROT
    ld a,(mcam)
    ld hl,rtyaw
    cp (hl)
    call nz,ROTTAB
    ld de,(camx)
    ld bc,(rtc)
    call MULWW
    ld (v3acc),hl
    ld a,c
    ld (v3acc+2),a
    ld de,(camz)
    ld bc,(rts)
    call MULWW
    call NEG24
    call ACCADD
    call ACCRS8
    ld (rtpx),hl            ; four times how far across the camera is
    ld de,(camx)
    ld bc,(rts)
    call MULWW
    ld (v3acc),hl
    ld a,c
    ld (v3acc+2),a
    ld de,(camz)
    ld bc,(rtc)
    call MULWW
    call ACCADD
    call ACCRS8
    ld (rtpz),hl            ; and four times how deep
    ret

ROTTAB                      ; A = the heading, HL -> where it is remembered
    ld (hl),a
    add a,a
    add a,a
    ld l,a
    push af
    ld h,SC/256             ; a byte's worth of each, for the part of a cell
    ld a,(hl)
    inc l
    ld b,(hl)
    inc l
    bit 7,b
    jr z,RTB1
    neg
RTB1
    ld (rtcm),a
    ld a,(hl)
    inc l
    ld c,(hl)
    bit 7,c
    jr z,RTB2
    neg
RTB2
    ld (rtsm),a
    ld a,b
    xor c
    and 2                   ; bit 1: the two are of different signs
    ld c,a
    ld a,b
    and 1                   ; bit 0: the cosine is negative
    or c
    ld (rtq),a
    pop af
    ld l,a
    ld h,RSC8/256
    ld e,(hl)
    inc l
    ld d,(hl)
    inc l
    ld a,(hl)
    inc l
    ld h,(hl)
    ld l,a
    ld (rtc),de             ; 1024 cos
    ld (rts),hl             ; 1024 sin
    ld hl,VTXP+RTCO+32
    call RTFILL
    ld de,(rts)
    ld hl,VTXP+RTSO+32
RTFILL                      ; HL -> the middle of a table, DE = one cell's worth
    push hl
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld bc,0
    ld a,16
RTF1
    push hl
    ld h,b
    ld l,c
    add hl,de
    ld b,h
    ld c,l
    pop hl
    ld (hl),c
    inc hl
    ld (hl),b
    inc hl
    dec a
    jr nz,RTF1
    pop hl                  ; and the other side of nought is the same, negated
    ld d,h
    ld e,l
    ld b,16
RTF2
    inc hl
    inc hl
    dec de
    dec de
    xor a
    sub (hl)
    ld (de),a
    inc hl
    inc de
    ld a,0
    sbc a,(hl)
    ld (de),a
    dec hl
    dec de
    djnz RTF2
    ret

RTGET                       ; A = a cell -> DE = it times cos, HL = times sin
    add a,16
    add a,a
    add a,RTCO
    ld l,a
    ld h,VTXP/256
    ld e,(hl)
    inc l
    ld d,(hl)
    add a,RTSO-RTCO
    ld l,a
    ld a,(hl)
    inc l
    ld h,(hl)
    ld l,a
    ret

; MULWW -- DE signed sixteen times BC, signed and no bigger than 1024,
; into C:HL.  The low byte of BC is one MULS; what is above it is at most
; four, so it is added in, shifted up a byte.
MULWW
    xor a
    bit 7,b
    jr z,MWW1
    sub c
    ld c,a
    sbc a,a
    sub b
    ld b,a
    ld a,1
MWW1
    push af                 ; whether the answer is to be negated
    push bc
    push de
    ld a,c
    call MULS
    pop de
    pop af                  ; A = the high byte of the multiplier
    or a
    jr z,MWW3
    ld b,a
MWW2
    ld a,h
    add a,e
    ld h,a
    ld a,c
    adc a,d
    ld c,a
    djnz MWW2
MWW3
    pop af
    or a
    ret z
    jp NEG24

rtyaw   defb #FF
rtc     defw 0
rts     defw 0
rtpx    defw 0
rtpz    defw 0
rtcm    defb 0              ; |cos| and |sin| of it, as bytes out of SC,
rtsm    defb 0
rtq     defb 0              ; and their signs
dqx     defw 0
dqz     defw 0
drot    defb 0
vwide   defb 1              ; the window is the whole screen, not the slit

; ---------------------------------------------------------------------------
; V3INIT -- once, before anything is drawn.  V3STALE is the part of it that
; has to happen again each time the serial number comes round.
; ---------------------------------------------------------------------------
V3INIT
    ld a,1
    ld (FVIS+V3D_ALWAYS-V3D_FVIS),a     ; the face that is never turned away
    xor a
    ld (dser),a
V3STALE
    ld hl,CORN
    ld de,V3D_CORNSZ
    ld b,9
V3ST1
    ld (hl),0               ; serial nought means never worked out
    add hl,de
    djnz V3ST1
    ld hl,dser
    inc (hl)
    ret

; ---------------------------------------------------------------------------
; SCENE -- the whole object list.  The horizon is not drawn here: it never
; moves, so the clear puts it back wherever it rubs it out.
; ---------------------------------------------------------------------------
SCENE
    xor a
    ld (rdn),a
    call CAMROT
    ld ix,OBJS
SCENEL
    ld a,(ix+0)
    inc a
    jr z,SCENES             ; #FF: an empty slot, step over it
    inc a
    ret z                   ; #FE: the end
    push ix
    call DRAWOBJ
    pop ix
SCENES
    ld de,OBJSZ
    add ix,de
    jr SCENEL

OBJSZ   equ 12

; --- scratch ---------------------------------------------------------------
camx    defw 0
camz    defw 0
camy    defw 0
camyaw  defb 0
mcam    defb 0
dtmpx   defw 0
dtmpz   defw 0
dyaw    defb 0
dprim   defw 0
dstep   defw 0
dnv     defb 0
dvi     defb 0
dser    defb 0
dnear   defb 0
dand    defb 0
dpv     defw 0
dpv0    defw 0
dpe     defw 0
dcrn    defw 0
    RAM
nca     defs 6
ncb     defs 6
    ENDRAM
YTAB    defw 0,0,0
vpcx    defw V3D_CX
vpcy    defw V3D_CY
vfar    defw 4352               ; nothing past this is drawn
rdn     defb 0
    RAM
rdbuf   defs 16
    ENDRAM
