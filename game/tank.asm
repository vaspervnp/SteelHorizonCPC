; ---------------------------------------------------------------------------
; tank.asm -- a 3D tank battle on an Amstrad CPC, out of the tables in
; src/gen_tab3d.inc.  Mode 0, 160x200, two screens, no firmware.
;
;   cursor left/right   turn
;   cursor up/down      drive
;   space               fire
;
; Everything the game needs of trigonometry it takes from RSC: the tank's
; own step, the shells' flight, the enemies' heading -- all of them are one
; entry of the same table, read at a heading and added.
; ---------------------------------------------------------------------------

    org #4000
    jp START

    include "vec3d.asm"
    include "line.asm"
    include "render.asm"
    include "cpc.asm"
    include "text.asm"
    include "cockpit.asm"
    include "flow.asm"

NENEMY  equ 3
NSHOT   equ 3
ENEMY0  equ ENEMYDAT        ; tied to the data itself, so the two cannot drift
SHOT0   equ SHOTDAT
ARENA   equ 4096            ; the battlefield is sixteen cells each way
SHOTLIFE equ 26
EFIRERNG equ 5120

PALETTE
    defb #14                ; 0  black
    defb #04                ; 1  blue, the ground
    defb #15                ; 2  bright blue
    defb #0C                ; 3  bright red, the enemy
    defb #1C                ; 4  red
    defb #06                ; 5  cyan
    defb #13                ; 6  bright cyan, the scenery
    defb #0B                ; 7  bright white, shells and sights
    defb #1E                ; 8  yellow
    defb #0E                ; 9  orange, the blast
    defb #16                ; 10 green
    defb #12                ; 11 bright green, the radar
    defb #18                ; 12 magenta
    defb #0D                ; 13 bright magenta
    defb #1A                ; 14 lime
    defb #00                ; 15 white

; ---------------------------------------------------------------------------
; VEC -- the step of one heading, straight out of RSC.
;   in   A = heading, B = radius in half-cells, 1..8
;   out  (vdx), (vdz)
; ---------------------------------------------------------------------------
VEC
    add a,a
    add a,a
    ld l,a
    ld a,RSC/256
    add a,b
    dec a
    ld h,a
    ld e,(hl)
    inc l
    ld d,(hl)
    inc l
    ld (vdz),de             ; the cos field is the z part
    ld e,(hl)
    inc l
    ld d,(hl)
    ld (vdx),de             ; and the sin field is the x part
    ret

; ---------------------------------------------------------------------------
; SMUL8 -- B times C, both signed bytes, into HL signed.
; Only the sign of the answer is ever wanted, but it costs nothing to be
; exact about it.
; ---------------------------------------------------------------------------
SMUL8
    xor a
    ld (smneg),a
    bit 7,b
    jr z,SM1
    ld a,b
    neg
    ld b,a
    ld a,1
    ld (smneg),a
SM1
    bit 7,c
    jr z,SM2
    ld a,c
    neg
    ld c,a
    ld a,(smneg)
    xor 1
    ld (smneg),a
SM2
    call MUL8
    ld a,(smneg)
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

; ---------------------------------------------------------------------------
; BEARING -- which way to turn to face (adx, adz).
;   in   A = the heading being turned, (adx), (adz) = the way to the target
;   out  A = 0 to hold, 1 to turn up, #FF to turn down
;
; The sign of the cross product of the forward vector with the target says
; which side the target is on.  Both are squeezed into bytes first, because
; only the sign matters and a byte multiply is a table lookup.
; ---------------------------------------------------------------------------
BEARING
    ld b,1
    push af
    call VEC                ; the forward vector of that heading
    pop af
    ld hl,(adx)
    ld de,(adz)
BRSH                        ; squeeze both down until each fits a signed byte
    ld a,l
    rla
    sbc a,a
    cp h
    jr nz,BRSHD
    ld a,e
    rla
    sbc a,a
    cp d
    jr z,BRSHO
BRSHD
    sra h
    rr l
    sra d
    rr e
    jr BRSH
BRSHO
    ld a,l
    ld (abx),a
    ld a,e
    ld (abz),a
    ld hl,(vdx)
    sra h
    rr l                    ; RSC page one reaches 128, which a byte cannot
    ld b,l
    ld a,(abz)
    ld c,a
    call SMUL8
    push hl
    ld hl,(vdz)
    sra h
    rr l
    ld b,l
    ld a,(abx)
    ld c,a
    call SMUL8
    pop de
    ex de,hl
    or a
    sbc hl,de               ; the cross product of forward with the target
    ld a,h
    or l
    ret z
    bit 7,h
    ld a,1
    ret z
    ld a,#FF
    ret

; ---------------------------------------------------------------------------
; RND -- a sixteen bit shift register, good enough to scatter tanks with.
; ---------------------------------------------------------------------------
RAND
    ld hl,(seed)
    ld a,h
    rra
    ld a,l
    rra
    xor h
    ld h,a
    ld a,l
    rra
    ld a,h
    rra
    xor l
    ld l,a
    xor h
    ld h,a
    ld (seed),hl
    ret

; ---------------------------------------------------------------------------
; PLOT -- one pixel, for the sights and the scanner.
;   in   B = x, C = y, A = pen mask
; ---------------------------------------------------------------------------
PLOT
    ld (plpen),a
    ld l,c
    ld h,0
    add hl,hl
    ld de,ROWTAB
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld a,(lbase)
    add a,h
    ld h,a
    ld a,b
    srl a
    ld e,a
    ld d,0
    ld a,#AA
    jr nc,PLP1
    ld a,#55
PLP1
    add hl,de
plpen equ $+1
    and 0
    or (hl)
    ld (hl),a
    ret

; ---------------------------------------------------------------------------
; The player
; ---------------------------------------------------------------------------
PLAYER
    ld a,(pcool)
    or a
    jr z,PL0
    dec a
    ld (pcool),a
PL0
    ld a,(KEYS+1)
    bit 0,a                 ; cursor left
    jr nz,PL1
    ld a,(camyaw)
    dec a
    and 63
    ld (camyaw),a
    ld (mcam),a
PL1
    ld a,(KEYS+0)
    bit 1,a                 ; cursor right
    jr nz,PL2
    ld a,(camyaw)
    inc a
    and 63
    ld (camyaw),a
    ld (mcam),a
PL2
    ld a,(KEYS+0)
    bit 0,a                 ; cursor up
    jr nz,PL3
    xor a
    call PDRIVE
PL3
    ld a,(KEYS+0)
    bit 2,a                 ; cursor down
    jr nz,PL4
    ld a,1
    call PDRIVE
PL4
    ld a,(KEYS+5)
    bit 7,a                 ; space
    ret nz
    jp FIRE

PDRIVE                      ; A nonzero to reverse
    ld (pback),a
    ld a,(camyaw)
    ld hl,ppage
    ld b,(hl)
    call VEC
    ld hl,(vdx)
    sra h
    rr l                    ; a quarter of a cell a frame
    ld (vdx),hl
    ld hl,(vdz)
    sra h
    rr l
    ld (vdz),hl
    ld a,(pback)
    or a
    jr z,PD1
    ld hl,(vdx)
    call NEG16
    ld (vdx),hl
    ld hl,(vdz)
    call NEG16
    ld (vdz),hl
PD1
    ld a,7
    ld (seng),a         ; the engine only speaks while you are moving
    ld hl,(camx)
    ld de,(vdx)
    add hl,de
    call CLAMP
    ld (camx),hl
    ld hl,(camz)
    ld de,(vdz)
    add hl,de
    call CLAMP
    ld (camz),hl
    ret

NEG16
    ld a,l
    cpl
    ld l,a
    ld a,h
    cpl
    ld h,a
    inc hl
    ret

CLAMP                       ; keep HL inside the battlefield
    bit 7,h                 ; sbc compares unsigned, so sort out the sign first
    jr nz,CLNEG
    ld de,ARENA
    push hl
    or a
    sbc hl,de
    pop hl
    ret c
    ld hl,ARENA
    ret
CLNEG
    push hl
    call ABSHL
    ld de,ARENA
    or a
    sbc hl,de
    pop hl
    ret c
    ld hl,-ARENA
    ret

; ---------------------------------------------------------------------------
; Shells
; ---------------------------------------------------------------------------
FIRE
    ld a,(pcool)
    or a
    ret nz
    ld a,(pgun)
    ld (pcool),a
    ld a,3
    ld (sfire),a
    ld hl,(camx)
    ld (fx),hl
    ld hl,(camz)
    ld (fz),hl
    ld a,(camyaw)
    ld (fyaw),a
    ld a,K_SHOT
    ld (fkind),a
    jp SPAWNSHOT

SPAWNSHOT                   ; from (fx),(fz),(fyaw),(fkind)
    ld ix,SHOT0
    ld b,NSHOT
    ld hl,slife
SS1
    ld a,(hl)
    or a
    jr z,SS2
    inc hl
    ld de,OBJSZ
    add ix,de
    djnz SS1
    ret                     ; no room; the shot is simply not fired
SS2
    ld a,(pshell)
    ld (hl),a
    ld a,P_POLE
    ld (ix+0),a
    ld a,(fkind)
    ld (ix+1),a
    ld hl,(fx)
    ld (ix+2),l
    ld (ix+3),h
    ld hl,(fz)
    ld (ix+4),l
    ld (ix+5),h
    ld a,(fyaw)
    ld (ix+6),a
    ret

SHOTS
    ld ix,SHOT0
    ld b,NSHOT
    ld hl,slife
SH1
    push bc
    push hl
    ld a,(hl)
    or a
    jr z,SH9
    dec a
    ld (hl),a
    jr nz,SH2
    ld (ix+0),#FF           ; spent
    jr SH9
SH2
    ld a,(ix+6)
    ld b,2                  ; one cell a frame: fast, but not so fast that it
    call VEC                ; can step clean over a tank between two frames
    ld l,(ix+2)
    ld h,(ix+3)
    ld de,(vdx)
    add hl,de
    ld (ix+2),l
    ld (ix+3),h
    ld l,(ix+4)
    ld h,(ix+5)
    ld de,(vdz)
    add hl,de
    ld (ix+4),l
    ld (ix+5),h
    call HITTEST
    ld a,(ix+0)
    inc a
    jr nz,SH9
    pop hl
    ld (hl),0               ; it struck something; free the slot at once
    push hl
SH9
    pop hl
    inc hl
    pop bc
    ld de,OBJSZ
    add ix,de
    djnz SH1
    ret

HITTEST                     ; IX = the shell
    ld a,(ix+1)
    cp K_SHOT
    jr z,HITE
    ; an enemy shell, looking for the player
    ld l,(ix+2)
    ld h,(ix+3)
    ld de,(camx)
    or a
    sbc hl,de
    call ABSHL
    ld de,300
    or a
    sbc hl,de
    ret nc
    ld l,(ix+4)
    ld h,(ix+5)
    ld de,(camz)
    or a
    sbc hl,de
    call ABSHL
    ld de,300
    or a
    sbc hl,de
    ret nc
    ld (ix+0),#FF
    jp PHIT
HITE
    ld iy,ENEMY0
    ld b,NENEMY
    ld hl,ealive
    xor a
    ld (hidx),a
HE1
    ld a,(hl)
    dec a
    jr nz,HE9               ; only a tank still driving can be struck
    push bc
    push hl
    ld l,(ix+2)
    ld h,(ix+3)
    ld e,(iy+2)
    ld d,(iy+3)
    or a
    sbc hl,de
    call ABSHL
    ld de,384
    or a
    sbc hl,de
    jr nc,HE8
    ld l,(ix+4)
    ld h,(ix+5)
    ld e,(iy+4)
    ld d,(iy+5)
    or a
    sbc hl,de
    call ABSHL
    ld de,384
    or a
    sbc hl,de
    jr nc,HE8
    pop hl
    pop bc
    jp BLOWUP
HE8
    pop hl
    pop bc
HE9
    ld a,(hidx)
    inc a
    ld (hidx),a
    inc hl
    ld de,OBJSZ
    add iy,de
    djnz HE1
    ret

BLOWUP                      ; IY = the tank, HL -> its alive byte, IX = the shell
    ld (ix+0),#FF           ; the shell is spent either way
    ld a,3
    ld (sboom),a
    ld a,(hidx)
    ld e,a
    ld d,0
    push hl
    ld hl,ehull
    add hl,de
    dec (hl)
    ld a,(hl)
    pop hl
    or a
    ret nz                  ; it stood up to it
    ld (hl),2               ; it did not
    push hl
    ld de,eblast-ealive
    add hl,de
    ld (hl),7
    pop hl
    ld a,P_OCTA
    ld (iy+0),a
    ld (iy+7),1
    ld (iy+8),1
    ld (iy+9),1
    ld a,9
    ld (iy+10),a
    ld (iy+11),2
    ld a,7
    ld (sboom),a
    ld a,(objk)
    inc a
    ld (objk),a
    ld a,(hidx)             ; was that the one they marked?
    ld c,a
    ld a,(ehuntslot)
    cp c
    jr nz,BU1
    ld a,(ehunt)
    or a
    jr z,BU1
    ld a,2
    ld (ehunt),a
BU1
    ld a,(hidx)             ; and what it was worth
    ld e,a
    ld d,0
    ld hl,ework
    add hl,de
    ld d,(hl)
    ld e,0
    jp ADDSCORE

PHIT                        ; the player has been struck
    xor a
    ld (pclean),a
    ld a,(plives)
    or a
    ret z
    dec a
    ld (plives),a
    ld a,10
    ld (pflash),a
    ld a,7
    ld (sboom),a
    ret

; ---------------------------------------------------------------------------
; The enemy tanks
; ---------------------------------------------------------------------------
ENEMIES
    ld ix,ENEMY0
    ld b,NENEMY
    ld hl,ealive
    xor a
    ld (eidx),a
EN1
    push bc
    push hl
    ld a,(hl)
    or a
    jp z,ENDEAD
    cp 2
    jp z,ENBLAST
    ; --- the way to the player ---
    ld hl,(camx)
    ld e,(ix+2)
    ld d,(ix+3)
    or a
    sbc hl,de
    ld (adx),hl
    ld hl,(camz)
    ld e,(ix+4)
    ld d,(ix+5)
    or a
    sbc hl,de
    ld (adz),hl
    ; --- turn toward it ---
    ld a,(ix+6)
    call BEARING
    ld b,a
    ld a,(ix+6)
    add a,b
    and 63
    ld (ix+6),a
    ; --- and close, at whatever pace its kind manages ---
    ld b,1
    call VEC
    ld a,(eidx)
    ld e,a
    ld d,0
    ld hl,espeed
    add hl,de
    ld a,(hl)
    ld (enshift),a
    ld hl,(vdx)
    call ENSHR
    ld (vdx),hl
    ld hl,(vdz)
    call ENSHR
    ld (vdz),hl
    ld l,(ix+2)
    ld h,(ix+3)
    ld de,(vdx)
    add hl,de
    call CLAMP
    ld (ix+2),l
    ld (ix+3),h
    ld l,(ix+4)
    ld h,(ix+5)
    ld de,(vdz)
    add hl,de
    call CLAMP
    ld (ix+4),l
    ld (ix+5),h
    ; --- fire, if it is facing you and close enough ---
    pop hl
    push hl
    ld de,ecool-ealive
    add hl,de
    ld a,(hl)
    or a
    jr z,ENFIRE
    dec a
    ld (hl),a
    jp ENDONE
ENFIRE
    ld a,(adx)
    ld l,a
    ld a,(adx+1)
    ld h,a
    call ABSHL
    ld de,EFIRERNG
    or a
    sbc hl,de
    jp nc,ENDONE
    ld hl,(adz)
    call ABSHL
    ld de,EFIRERNG
    or a
    sbc hl,de
    jp nc,ENDONE
    ld a,(ix+6)
    ld (fyaw),a
    ld l,(ix+2)
    ld h,(ix+3)
    ld (fx),hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld (fz),hl
    ld a,K_ESHOT
    ld (fkind),a
    call SPAWNSHOT
    pop hl
    push hl
    ld de,ecool-ealive
    add hl,de
    ld (hl),40
    jp ENDONE

ENBLAST                     ; a tank coming apart: the shard grows, then goes
    pop hl
    push hl
    ld de,eblast-ealive
    add hl,de
    ld a,(hl)
    dec a
    ld (hl),a
    jr z,ENGONE
    inc (ix+9)              ; the shard swells
    ld a,(ix+7)
    cp 6
    jp nc,ENDONE
    inc (ix+7)
    inc (ix+8)
    jp ENDONE
ENGONE
    pop hl
    push hl
    ld (hl),0               ; dead, and waiting to come back
    ld de,ecool-ealive
    add hl,de
    ld (hl),30
    ld (ix+0),#FF
    jp ENDONE

ENDEAD
    pop hl
    push hl
    ld de,ecool-ealive
    add hl,de
    ld a,(hl)
    or a
    jr z,ENSPAWN
    dec a
    ld (hl),a
    jp ENDONE
ENSPAWN                     ; it comes in from eight cells away, on a bearing
    call ENPICK             ; picked out of the same table as everything else
    call RAND
    ld a,h
    and 63
    ld (etmp),a
    ld b,8
    call VEC
    ld hl,(vdx)
    add hl,hl               ; RSC page eight is four cells; twice that is eight
    ld de,(camx)
    add hl,de
    call CLAMP
    ld (ix+2),l
    ld (ix+3),h
    ld hl,(vdz)
    add hl,hl
    ld de,(camz)
    add hl,de
    call CLAMP
    ld (ix+4),l
    ld (ix+5),h
    ld a,(etmp)
    add a,32                ; and it comes in facing you
    and 63
    ld (ix+6),a
    pop hl
    push hl
    ld (hl),1
    ld de,ecool-ealive
    add hl,de
    ld (hl),20
    jp ENDONE

ENPICK                      ; choose a kind, and copy what it is made of
    ld c,0
    ld a,(objkind)
    cp OB_HUNT
    jr nz,ENPR
    ld a,(ehunt)
    or a
    jr nz,ENPH2
    ld a,1                  ; the marked one goes out first
    ld (ehunt),a
    ld a,(eidx)
    ld (ehuntslot),a
    ld a,(objt1)
    jr ENPGO
ENPH2
    ld a,(objt2)
    jr ENPGO
ENPR
    call RAND
    ld a,h
    and 1
    ld a,(objt2)
    jr nz,ENPGO
    ld a,(objt1)
ENPGO
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl               ; eight bytes a kind
    ld de,ETYPE
    add hl,de
    ld a,(hl)
    ld (ix+0),a             ; what it looks like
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
    ld (ix+11),0
    inc hl
    ld a,(eidx)
    ld e,a
    ld d,0
    push hl
    ld hl,ehull
    add hl,de
    ex de,hl
    pop hl
    ld a,(hl)
    ld (de),a               ; how much it can take
    inc hl
    ld a,(eidx)
    ld e,a
    ld d,0
    push hl
    ld hl,espeed
    add hl,de
    ex de,hl
    pop hl
    ld a,(hl)
    ld (de),a               ; how fast it moves
    inc hl
    ld a,(eidx)
    ld e,a
    ld d,0
    push hl
    ld hl,ework
    add hl,de
    ex de,hl
    pop hl
    ld a,(hl)
    ld (de),a               ; and what it is worth
    ret

ENSHR                       ; HL right, arithmetically, as many times as asked
enshift equ $+1
    ld a,0
    or a
    ret z
ENSH1
    sra h
    rr l
    dec a
    jr nz,ENSH1
    ret

ENDONE
    ld a,(eidx)
    inc a
    ld (eidx),a
    pop hl
    inc hl
    pop bc
    ld de,OBJSZ
    add ix,de
    dec b
    jp nz,EN1
    ret

; ---------------------------------------------------------------------------
; The sights, inside the slit, and the dashboard below it.
; ---------------------------------------------------------------------------
SIGHT
    defb VWCX-5,VWCY, VWCX-4,VWCY, VWCX-3,VWCY
    defb VWCX+3,VWCY, VWCX+4,VWCY, VWCX+5,VWCY
    defb VWCX,VWCY-5, VWCX,VWCY-4, VWCX,VWCY-3
    defb VWCX,VWCY+3, VWCX,VWCY+4, VWCX,VWCY+5

HUD
    ld a,VWCY-5
    call TRKB               ; the sights must be cleared next frame too
    ld a,VWCY+5
    call TRKB
    ld a,VWCX-5
    call TRKX
    ld a,VWCX+5
    call TRKX
    ld hl,SIGHT
    ld b,12
HU1
    push bc
    ld b,(hl)
    inc hl
    ld c,(hl)
    inc hl
    push hl
    ld a,(pflash)
    or a
    ld a,(PENTAB+7)
    jr z,HU2
    ld a,(PENTAB+3)         ; they flash red when something gets through
HU2
    call PLOT
    pop hl
    pop bc
    djnz HU1
    ld a,(pflash)
    or a
    jr z,HU3
    dec a
    ld (pflash),a
HU3
    jp PANEL

; --- the dashboard.  None of it is inside the slit, so none of it is in the
; tracked rectangle; each piece clears its own small box instead.
PANEL
    ld a,6                  ; the score
    ld (crx0),a
    ld a,30
    ld (crx1),a
    ld a,144
    ld (cry0),a
    ld a,149
    ld (cry1),a
    call CLSRECT
    ld hl,6
    ld (dgy),hl
    ld a,144
    ld (dgy),a
    ld a,(score+1)
    rrca
    rrca
    rrca
    rrca
    call DGAT6
    ld a,(score+1)
    call DGAT10
    ld a,(score)
    rrca
    rrca
    rrca
    rrca
    call DGAT14
    ld a,(score)
    call DGAT18
    ld a,6                  ; the hull, one block a point
    ld (crx0),a
    ld a,44
    ld (crx1),a
    ld a,166
    ld (cry0),a
    ld a,173
    ld (cry1),a
    call CLSRECT
    ld a,(plives)
    or a
    jr z,PA2
    ld b,a
    ld c,8
PA1
    push bc
    ld a,(PENTAB+11)
    ld b,c
    ld c,168
    call PLOT
    pop bc
    push bc
    ld a,(PENTAB+11)
    ld b,c
    ld c,170
    call PLOT
    pop bc
    ld a,c
    add a,4
    ld c,a
    djnz PA1
PA2
    jp RADAR

DGAT6
    push af
    ld a,8
    jr DGAT
DGAT10
    push af
    ld a,12
    jr DGAT
DGAT14
    push af
    ld a,16
    jr DGAT
DGAT18
    push af
    ld a,20
DGAT
    ld (txx),a
    ld a,144
    ld (txy),a
    ld a,(PENTAB+8)
    ld (txpen),a
    pop af
    and 15
    add a,"0"
    jp PUTCH

; --- the scanner ------------------------------------------------------------
RADAR
    ld a,SCX0
    ld (crx0),a
    ld a,SCX1
    ld (crx1),a
    ld a,SCY0
    ld (cry0),a
    ld a,SCY1
    ld (cry1),a
    call CLSRECT
    ld b,SCCX               ; you, in the middle, pointing up the glass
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
    ld a,(rdn)
    or a
    ret z
    ld b,a
    ld ix,rdbuf
RD1
    push bc
    ld l,(ix+0)
    ld h,(ix+1)
    ld a,h                  ; a cell to the pixel on the glass
    ld b,SCR-1
    call RCLAMP
    add a,SCCX
    ld b,a
    ld a,(ix+3)
    push bc
    ld b,SCR-1
    call RCLAMP
    pop bc
    ld c,a
    ld a,SCCY
    sub c
    ld c,a
    ld a,(PENTAB+3)
    call PLOT
    ld de,4
    add ix,de
    pop bc
    djnz RD1
    ret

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

; ---------------------------------------------------------------------------
; Sound.  The AY sits behind the same PPI as the keyboard, so writing a
; register is the same little dance: put the number on port A, strobe, put
; the value on port A, strobe again.
;
; Channel A carries the engine as a tone, B the gun and C the blast as noise.
; ---------------------------------------------------------------------------
AYSET                       ; A = register, E = value
    ld bc,#F400
    out (c),a
    ld bc,#F6C0
    out (c),c
    ld bc,#F600
    out (c),c
    ld bc,#F400
    out (c),e
    ld bc,#F680
    out (c),c
    ld bc,#F600
    out (c),c
    ret

SNDINIT
    ld bc,#F782             ; port A out, which is what writing needs
    out (c),c
    ld a,7
    ld e,%00001110          ; tone on A, noise on B and C, ports left as input
    call AYSET
    xor a
    ld (seng),a
    ld (sfire),a
    ld (sboom),a
    ret

SOUND
    ld bc,#F782
    out (c),c
    ld a,7
    ld e,%00001110
    call AYSET
    ld a,0                  ; the engine, a slow tone that you feel
    ld e,#C0
    call AYSET
    ld a,1
    ld e,#02
    call AYSET
    ld a,(seng)
    ld e,a
    ld a,8
    call AYSET
    ld a,(sboom)            ; one noise generator, so the blast has first claim
    or a
    ld e,26
    jr nz,SN1
    ld e,3
SN1
    ld a,6
    call AYSET
    ld a,(sfire)
    or a
    jr z,SN2
    dec a
    ld (sfire),a
SN2
    ld a,(sfire)
    add a,a
    add a,a
    ld e,a
    ld a,9
    call AYSET
    ld a,(sboom)
    or a
    jr z,SN3
    dec a
    ld (sboom),a
SN3
    ld a,(sboom)
    add a,a
    ld e,a
    ld a,10
    call AYSET
    xor a                   ; the engine falls quiet unless something drives it
    ld (seng),a
    ret


; ---------------------------------------------------------------------------
; The battlefield.  Ten obstacles to hide behind and eight posts to mark the
; edge of it, then the tanks and the shells, which fill themselves in.
; ---------------------------------------------------------------------------
OBJS
;       prim      kind       cx   cz yaw hx hz  h pen base
    OBJ P_PYR,    K_SCENERY,  -9,  7, 0, 2, 2,  3,  6, 0
    OBJ P_PYR,    K_SCENERY,   6,-11, 0, 2, 2,  2,  6, 0
    OBJ P_PYR,    K_SCENERY,  11,  9, 0, 2, 2,  3,  6, 0
    OBJ P_PYR,    K_SCENERY, -13, -9, 0, 2, 2,  2,  6, 0
    OBJ P_BOX,    K_SCENERY,  -7, -6, 8, 2, 2,  2,  5, 0
    OBJ P_BOX,    K_SCENERY,   9,  0,24, 2, 2,  3,  5, 0
    OBJ P_BOX,    K_SCENERY,  -2, 12,40, 2, 2,  2,  5, 0
    OBJ P_WEDGE,  K_SCENERY,   2, -4,16, 2, 2,  2, 14, 0
    OBJ P_PRISM6, K_SCENERY, -12, -2, 0, 1, 1,  4, 10, 0
    OBJ P_PRISM6, K_SCENERY,  13, -8, 0, 1, 1,  4, 10, 0
    OBJ P_POLE,   K_SCENERY, -15,-15, 0, 1, 1,  4, 12, 0
    OBJ P_POLE,   K_SCENERY,  15,-15, 0, 1, 1,  4, 12, 0
    OBJ P_POLE,   K_SCENERY, -15, 15, 0, 1, 1,  4, 12, 0
    OBJ P_POLE,   K_SCENERY,  15, 15, 0, 1, 1,  4, 12, 0
ENEMYDAT
    OBJ #FF,      K_ENEMY,    0,   0, 0, 1, 2,  1,  3, 0
    OBJ #FF,      K_ENEMY,    0,   0, 0, 1, 2,  1,  3, 0
    OBJ #FF,      K_ENEMY,    0,   0, 0, 1, 2,  1,  3, 0
SHOTDAT
    OBJ #FF,      K_SHOT,     0,   0, 0, 1, 1,  1,  7, 1
    OBJ #FF,      K_SHOT,     0,   0, 0, 1, 1,  1,  7, 1
    OBJ #FF,      K_SHOT,     0,   0, 0, 1, 1,  1,  7, 1
    defb #FE

; --- state ----------------------------------------------------------------
vdx     defw 0
vdz     defw 0
adx     defw 0
adz     defw 0
abx     defb 0
abz     defb 0
smneg   defb 0
seed    defw #A55A
etmp    defb 0
pback   defb 0
pcool   defb 0
seng    defb 0
sfire   defb 0
sboom   defb 0
pflash  defb 0
plives  defb 4
score   defw 0
fx      defw 0
fz      defw 0
fyaw    defb 0
fkind   defb 0
dgx     defw 0
dgy     defw 0
dgry    defb 0
rl0     defw 0
rl1     defw 0
ealive  defs NENEMY
ecool   defs NENEMY
eblast  defs NENEMY
slife   defs NSHOT

; ---------------------------------------------------------------------------
START
    ld sp,#7F00
    call SCRINIT
    call SNDINIT
GAME
    call MENU
    ; a fresh campaign
    xor a
    ld (msec),a
    ld (score),a
    ld (score+1),a
    ld hl,upg
    ld b,NUPG
GM0
    ld (hl),0
    inc hl
    djnz GM0
GMLOOP
    call BRIEF
    call SECTOR
    or a
    jr z,GMDEAD
    call DEBRIEF
    ld a,(msec)
    inc a
    ld (msec),a
    cp NMISSION
    jr c,GMBASE
    ld hl,T_WON
    call ENDSCR
    jr GAME
GMBASE
    call BASE
    jr GMLOOP
GMDEAD
    ld hl,T_OVER
    call ENDSCR
    jr GAME

; ---------------------------------------------------------------------------
; One sector.  Returns A = 1 if the orders were carried out, 0 if you were
; not there at the end to say so.
; ---------------------------------------------------------------------------
SECTOR
    call SECSETUP
    call BOTHCLR            ; the briefing must not show through the hull
    xor a
    ld (lbase),a
    call COCKPIT
    ld a,#C0
    ld (lbase),a
    call COCKPIT
    xor a
    ld (lbase),a
GLOOP
    call KEYSCAN
    call PLAYER
    call ENEMIES
    call SHOTS
    call SOUND
    call CLSBAND
    call SCENE
    call HUD
    call SAVEBAND
    call WAITVS
    call FLIP
    ld a,(plives)
    or a
    jr z,GLOST
    call OBJCHK
    or a
    jp z,GLOOP
    ld a,1
    ret
GLOST
    xor a
    ret

SECSETUP
    call NARROW
    ld hl,300
    ld (camy),hl
    ld hl,0
    ld (camx),hl
    ld hl,-2560
    ld (camz),hl
    xor a
    ld (camyaw),a
    ld (mcam),a
    ld (pcool),a
    ld (pflash),a
    ld (objk),a
    ld a,1
    ld (pclean),a
    ; what the upgrades bought
    ld hl,upg
    ld a,(hl)
    ld e,a
    ld d,0
    push de
    ld hl,UPARMOUR
    add hl,de
    ld a,(hl)
    ld (plives),a
    pop de
    ld a,(upg+1)
    ld e,a
    ld hl,UPGUN
    add hl,de
    ld a,(hl)
    ld (pgun),a
    ld a,(upg+2)
    ld e,a
    ld hl,UPENGINE
    add hl,de
    ld a,(hl)
    ld (ppage),a
    ld a,(upg+3)
    ld e,a
    ld hl,UPSCAN
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld (vfar),hl
    ld a,(upg+4)
    ld e,a
    ld hl,UPSHELL
    add hl,de
    ld a,(hl)
    ld (pshell),a
    ; what the orders ask for
    call MISPTR
    ld a,(hl)
    ld (objkind),a
    inc hl
    ld a,(hl)
    ld (objpar),a
    inc hl
    ld a,(hl)
    ld (objmax),a
    inc hl
    ld a,(hl)
    ld (objt1),a
    inc hl
    ld a,(hl)
    ld (objt2),a
    ld a,(objkind)
    cp OB_SURVIVE
    jr nz,SQ1
    ld a,(objpar)           ; seconds, at about twelve frames to the second
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld d,h
    ld e,l
    add hl,hl
    add hl,de
    ld (objtime),hl
SQ1
    ; every slot empty, and the tanks come in one at a time
    ld ix,ENEMY0
    ld b,NENEMY
    ld hl,ealive
    ld c,12
SQ2
    ld (hl),0
    ld (ix+0),#FF
    push hl
    ld de,ecool-ealive
    add hl,de
    ld (hl),c
    pop hl
    inc hl
    ld a,c
    add a,18
    ld c,a
    ld de,OBJSZ
    add ix,de
    djnz SQ2
    xor a
    ld (ehunt),a
    ld ix,SHOT0
    ld b,NSHOT
    ld hl,slife
SQ3
    ld (hl),0
    ld (ix+0),#FF
    inc hl
    ld de,OBJSZ
    add ix,de
    djnz SQ3
    ret

OBJCHK                      ; A = 1 once the orders have been carried out
    ld a,(objkind)
    cp OB_SURVIVE
    jr z,OBCS
    cp OB_HUNT
    jr z,OBCH
    ld a,(objpar)           ; CLEAR: enough of them destroyed
    ld hl,objk
    cp (hl)
    jr z,OBCDONE
    jr c,OBCDONE
    xor a
    ret
OBCS
    ld hl,(objtime)         ; SURVIVE: long enough
    ld a,h
    or l
    jr z,OBCDONE
    dec hl
    ld (objtime),hl
    xor a
    ret
OBCH
    ld a,(ehunt)            ; HUNT: the marked one is gone
    cp 2
    jr z,OBCDONE
    xor a
    ret
OBCDONE
    ld a,1
    ret

objkind defb 0
objpar  defb 0
objmax  defb 0
objt1   defb 0
objt2   defb 0
objk    defb 0
objtime defw 0
ehunt   defb 0
pgun    defb 14
ppage   defb 2
pshell  defb 20
eidx    defb 0
hidx    defb 0
ehuntslot defb 0
ehull   defs NENEMY
espeed  defs NENEMY
ework   defs NENEMY
