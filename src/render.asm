; ---------------------------------------------------------------------------
; render.asm -- an object list onto the screen.
;
; Per object: one rotation, one footprint, then a divide per vertex.  Nothing
; in here multiplies to find a corner; the corners come out of RSC.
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
K_ESHOT     equ 3
K_WRECK     equ 4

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
    ld bc,(dtmpz)
    ld de,(dtmpx)
    ld a,(mcam)
    call ROTXZ
    ; An enemy that got this far has had its rotation paid for; the scanner
    ; may as well have it, rather than working the same sum out again.
    ld a,(ix+1)
    cp 1
    jr nz,DOBJR
    ld a,(rdn)
    cp 4
    jr nc,DOBJR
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
DOBJR
    ld hl,(v3oz)
    bit 7,h
    ret nz                  ; behind the camera altogether
    ld de,(vfar)
    or a
    sbc hl,de
    ret nc                  ; and beyond the view distance
    ld hl,(v3oz)
    ; and off to the side?  The screen spans five eighths of the depth either
    ; way, so one shift and one add settles it before a single vertex is paid
    ; for.  Two cells of slack covers the biggest object in the catalogue.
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
    add hl,de
    ld de,512
    add hl,de
    ex de,hl
    ld hl,(v3ox)
    bit 7,h
    jr z,DOBJX
    ld a,l
    cpl
    ld l,a
    ld a,h
    cpl
    ld h,a
    inc hl
DOBJX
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
    ; --- project every vertex ---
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
    ld l,a                  ; HL -> the (corner, height) list
    ld iy,VBUF
    ld de,VVIS
    ld (dvis),de
    ld a,(dnv)
    ld b,a
DOBJVL
    push bc
    ld a,(hl)               ; the corner of the footprint
    inc hl
    ld c,(hl)               ; the height
    inc hl
    push hl
    inc a
    jr nz,DOBJVC
    ld hl,0                 ; #FF: the axis, the middle of the footprint
    ld (dfx),hl
    ld (dfz),hl
    jr DOBJVY
DOBJVC
    dec a
    add a,a
    add a,a
    ld l,a
    ld h,0
    ld de,v3foot
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld (dfx),de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (dfz),de
DOBJVY
    ld hl,(v3ox)
    ld de,(dfx)
    add hl,de
    ld (v3vx),hl
    ld hl,(v3oz)
    ld de,(dfz)
    add hl,de
    ld (dvz),hl
    ld a,c
    add a,a
    ld l,a
    ld h,0
    ld de,YTAB
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (v3vy),de
    ; near enough the camera to be nonsense?
    ld hl,(dvz)
    ld de,V3D_NEAR
    or a
    sbc hl,de
    jr nc,DOBJVP
    ld hl,(dvis)
    ld (hl),0
    inc hl
    ld (dvis),hl
    inc iy
    inc iy
    inc iy
    inc iy
    jr DOBJVN
DOBJVP
    ld bc,(dvz)
    call PROJXY
    ld hl,(v3sx)
    ld de,(vpcx)
    add hl,de
    ld (iy+0),l
    ld (iy+1),h
    ld hl,(vpcy)
    ld de,(v3sy)
    or a
    sbc hl,de               ; the screen counts y downwards
    ld (iy+2),l
    ld (iy+3),h
    inc iy
    inc iy
    inc iy
    inc iy
    ld hl,(dvis)
    ld (hl),1
    inc hl
    ld (dvis),hl
DOBJVN
    pop hl
    pop bc
    dec b
    jp nz,DOBJVL
    ; --- and draw the edges between them ---
    ld e,(ix+10)
    ld d,0
    ld hl,PENTAB
    add hl,de
    ld a,(hl)
    ld (lpen),a
    ld hl,PETAB
    ld de,(dprim)
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
DOBJE
    ld a,(hl)
    inc a
    ret z                   ; #FF ends the list
    dec a
    inc hl
    ld c,(hl)
    inc hl
    push hl
    ld b,a
    ld hl,VVIS
    ld e,b
    ld d,0
    add hl,de
    ld a,(hl)
    or a
    jr z,DOBJEN
    ld hl,VVIS
    ld e,c
    ld d,0
    add hl,de
    ld a,(hl)
    or a
    jr z,DOBJEN
    ld a,b
    call VGET
    ld (cx0),de
    ld (cy0),hl
    ld a,c
    call VGET
    ld (cx1),de
    ld (cy1),hl
    push bc
    call CLIPLINE
    pop bc
DOBJEN
    pop hl
    jr DOBJE

TRKX                        ; A = a column that is about to be drawn on
    push hl
    ld hl,fxmin
    cp (hl)
    jr nc,TRX1
    ld (hl),a
TRX1
    ld hl,fxmax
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
    ld hl,fymax
    cp (hl)
    jr c,TRK2
    ld (hl),a
TRK2
    pop hl
    ret

VGET                        ; A = vertex -> DE = screen x, HL = screen y
    add a,a
    add a,a
    ld l,a
    ld h,0
    ld de,VBUF
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    push de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    pop de
    ret

; ---------------------------------------------------------------------------
; SCENE -- the whole object list, and a horizon to stand it on.
; ---------------------------------------------------------------------------
SCENE
    ld a,(vpcy)             ; the horizon is drawn every frame, so start there
    ld (fymin),a
    ld (fymax),a
    ld a,(clipx1)
    ld (fxmin),a
    ld a,(clipx0)
    ld (fxmax),a
    xor a
    ld (rdn),a
    ; the horizon: where the ground would meet the sky, which for a camera
    ; looking level is simply the middle of the screen.
    ld a,(PENTAB+1)
    ld (lpen),a
    ld hl,(clipx0)
    ld (cx0),hl
    ld hl,(clipx1)
    ld (cx1),hl
    ld hl,(vpcy)
    ld (cy0),hl
    ld (cy1),hl
    call CLIPLINE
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
dvis    defw 0
dfx     defw 0
dfz     defw 0
dvz     defw 0
YTAB    defw 0,0,0
vpcx    defw V3D_CX
vpcy    defw V3D_CY
vfar    defw 4352               ; nothing past this is drawn
fymin   defb 0
fymax   defb 0
fxmin   defb 0
fxmax   defb 0
rdn     defb 0
rdbuf   defs 16
VBUF    defs 64
VVIS    defs 16
