; ---------------------------------------------------------------------------
; shots.asm -- shells in flight: yours, theirs, and the Dreadnought's.
;
; A shell moves every other tick, half a cell at a time, and is stopped by
; whatever it meets: a machine, you, or the cover -- which is one read of the
; map, so hiding behind a wall works, for both sides.
;
; Yours is a white mast, dead ahead of the gun.  Theirs is an orange crystal, big enough to be seen
; coming, and the Dreadnought's is a larger, slower, yellow one that counts
; twice.
; ---------------------------------------------------------------------------

S_MINE  equ 0
S_ENEMY equ 1
S_HEAVY equ 2
EMAXSH  equ 2               ; how many of theirs may be in the air at once
HITBOX  equ 224             ; how near the middle of you a shell has to come

; what is kept about each shell, beside its object
SH_LIFE equ 0               ; moves left; nought is an empty slot
SH_KIND equ 1               ; and, in the top half, which machine fired it
SH_VX   equ 2
SH_VZ   equ 4
SHSZ    equ 6

    RAM
SSTATE  defs NSHOT*SHSZ
    ENDRAM

; prim, half-width, height, pen, base -- by kind
SHLOOK
    defb P_MAST, 1, 1,  7, 1
    defb P_OCTA, 1, 1,  9, 1
    defb P_OCTA, 2, 2,  8, 0

SHINIT
    ld hl,SSTATE
    ld ix,SHOTDAT
    ld b,NSHOT
    ld de,OBJSZ
SHI1
    ld (hl),0
    ld (ix+0),#FF
    add ix,de
    inc hl
    inc hl
    inc hl
    inc hl
    inc hl
    inc hl
    djnz SHI1
    xor a
    ld (eshots),a
    ld (nshots),a
    ret

; ---------------------------------------------------------------------------
; SPAWNSHOT -- from (fx),(fz) along (fyaw); (fkind) says whose, (flife) how
; far.  If every slot is in the air the shot is simply not fired.
; ---------------------------------------------------------------------------
SPAWNSHOT
    push ix
    push iy
    call SS0
    pop iy
    pop ix
    ret
SS0
    ld iy,SSTATE
    ld ix,SHOTDAT
    ld b,NSHOT
    ld a,(fkind)
    or a
    jr z,SS1
    ; Theirs may only have the last two slots: however many of them are
    ; firing, there is always room for a shell of yours, and never more
    ; than two of theirs to keep an eye on.
    ld iy,SSTATE+(NSHOT-EMAXSH)*SHSZ
    ld ix,SHOTDAT+(NSHOT-EMAXSH)*OBJSZ
    ld b,EMAXSH
SS1
    ld a,(iy+SH_LIFE)
    or a
    jr z,SS2
    ld de,OBJSZ
    add ix,de
    ld de,SHSZ
    add iy,de
    djnz SS1
    ret
SS2
    ld hl,nshots
    inc (hl)
    ld a,(flife)
    ld (iy+SH_LIFE),a
    ld a,(fkind)
    ld (iy+SH_KIND),a
    ld e,a
    add a,a
    add a,a
    add a,e
    ld e,a
    ld d,0
    ld hl,SHLOOK
    add hl,de
    ld a,(hl)
    ld (ix+0),a
    inc hl
    ld a,(hl)
    ld (ix+7),a
    ld (ix+8),a
    inc hl
    ld a,(hl)
    ld (ix+9),a
    inc hl
    ld a,(hl)
    ld (ix+10),a
    inc hl
    ld a,(hl)
    ld (ix+11),a
    ld (ix+1),K_SHOT
    ld a,(fyaw)
    ld (ix+6),a
    ld b,1
    call VEC                ; half a cell a move
    ld a,(iy+SH_KIND)
    or a
    jr z,SS3                ; yours: as fast as that
    cp S_HEAVY
    jr z,SS25
    ; Theirs is three quarters as fast as yours: a shell that can be seen
    ; coming.  Move across its path and it misses; drive down its line, or
    ; sit still, and it does not -- and it is still half as fast again as
    ; a tank with the engine it started with, so backing away is no answer.
    ld hl,(vdx)
    call SS34
    ld (vdx),hl
    ld hl,(vdz)
    call SS34
    ld (vdz),hl
    ld a,(iy+SH_LIFE)       ; and flies as far for it: a third as long again
    ld e,a
    srl a
    srl a
    add a,e
    srl e
    srl e
    srl e
    srl e
    add a,e
    ld (iy+SH_LIFE),a
    jr SS3
SS34                        ; three quarters of HL
    ld d,h
    ld e,l
    sra d
    rr e
    sra d
    rr e
    or a
    sbc hl,de
    ret
SS25
    ld hl,(vdx)             ; the heavy shell is a quarter as fast: you can
    call SAR2               ; see it coming and drive out of its way
    ld (vdx),hl
    ld hl,(vdz)
    call SAR2
    ld (vdz),hl
    ld a,(iy+SH_LIFE)
    add a,a
    add a,a
    ld (iy+SH_LIFE),a
SS3
    ld a,(fown)
    rlca
    rlca
    rlca
    rlca
    or (iy+SH_KIND)
    ld (iy+SH_KIND),a
    ld hl,(vdx)
    ld (iy+SH_VX),l
    ld (iy+SH_VX+1),h
    ld de,(fx)
    add hl,de
    ld (ix+2),l
    ld (ix+3),h
    ld hl,(vdz)
    ld (iy+SH_VZ),l
    ld (iy+SH_VZ+1),h
    ld de,(fz)
    add hl,de
    ld (ix+4),l
    ld (ix+5),h
    ret

; ---------------------------------------------------------------------------
; SHOTS -- every shell in the air takes its step, and meets what it meets.
; ---------------------------------------------------------------------------
SHOTS
    xor a
    ld (eshots),a
    ld a,(nshots)
    or a
    ret z                   ; nothing in the air
    ld iy,SSTATE
    ld ix,SHOTDAT
    ld b,NSHOT
SH1
    ld a,(iy+SH_LIFE)
    or a
    jp z,SH9
    push bc
    dec (iy+SH_LIFE)
    jr z,SHGONE
    ld l,(ix+2)
    ld h,(ix+3)
    ld e,(iy+SH_VX)
    ld d,(iy+SH_VX+1)
    add hl,de
    ld (ix+2),l
    ld (ix+3),h
    ld a,h
    add a,16
    cp 32
    jr nc,SHGONE            ; over the fence
    ex de,hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld c,(iy+SH_VZ)
    ld b,(iy+SH_VZ+1)
    add hl,bc
    ld (ix+4),l
    ld (ix+5),h
    ld a,h
    add a,16
    cp 32
    jr nc,SHGONE
    ex de,hl                ; HL = x, DE = z
    call OCCAT
    jr z,SH2
    cp OC_BEACON
    jr nz,SHROCK            ; cover: it stops here
    ld a,(iy+SH_KIND)
    or a
    call nz,BEACONHIT       ; theirs, and it found the beacon
    jr SHGONE
SHROCK
    ld a,(iy+SH_KIND)
    and #30
    jr z,SHGONE             ; one of yours
    sub #10                 ; one of theirs: the machine that fired it has no
    ld e,a                  ; shot from where it stands, and is told so
    ld d,0
    ld hl,ESTATE+E_TYPE
    add hl,de
    ld a,(hl)
    or a
    jr z,SHGONE             ; (a Scout never stands anyway)
    ld de,E_MODE-E_TYPE
    add hl,de
    ld (hl),RESTLESS
    jr SHGONE
SH2
    ld a,(iy+SH_KIND)
    or a
    jr z,SHMINE
    ld hl,eshots
    inc (hl)                ; one of theirs is in the air
    call HITYOU
    jr nc,SH8
SHGONE
    ld (iy+SH_LIFE),0
    ld (ix+0),#FF
    ld hl,nshots
    dec (hl)
SH8
    pop bc
SH9
    ld de,OBJSZ
    add ix,de
    ld de,SHSZ
    add iy,de
    dec b
    jp nz,SH1
    ret
SHMINE
    call HITTHEM
    jr c,SHGONE
    jr SH8

; one of theirs, looking for you.  Carry if it found you.
HITYOU
    ld l,(ix+2)
    ld h,(ix+3)
    ld de,(camx)
    or a
    sbc hl,de
    call ABSHL
    ld de,HITBOX
    or a
    sbc hl,de
    ret nc
    ld l,(ix+4)
    ld h,(ix+5)
    ld de,(camz)
    or a
    sbc hl,de
    call ABSHL
    ld de,HITBOX
    or a
    sbc hl,de
    ret nc
    ld a,(iy+SH_KIND)       ; a heavy shell counts twice
    and 3
    call PHIT
    scf
    ret

; one of yours, looking for a machine.  Carry if it found one.
HITTHEM
    push ix
    push iy
    ld l,(ix+2)
    ld h,(ix+3)
    ld (hsx),hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld (hsz),hl
    ld a,(ix+6)
    ld (hsyaw),a
    ld ix,ENEMYDAT
    ld iy,ESTATE
    ld b,NENEMY
HT1
    ld a,(iy+E_ALIVE)
    dec a
    jr nz,HT8               ; only a machine still driving can be struck
    ld hl,(hsx)
    ld e,(ix+2)
    ld d,(ix+3)
    or a
    sbc hl,de
    call ABSHL
    ld de,384
    or a
    sbc hl,de
    jr nc,HT8
    ld hl,(hsz)
    ld e,(ix+4)
    ld d,(ix+5)
    or a
    sbc hl,de
    call ABSHL
    ld de,384
    or a
    sbc hl,de
    jr nc,HT8
    ld a,NENEMY
    sub b
    ld (eidx),a             ; which one it was: the orders may have marked it
    ld a,(hsyaw)
    call ENHIT
    pop iy
    pop ix
    scf
    ret
HT8
    ld de,OBJSZ
    add ix,de
    ld de,ESZ
    add iy,de
    djnz HT1
    pop iy
    pop ix
    or a
    ret

hsx     defw 0
hsz     defw 0
hsyaw   defb 0
eshots  defb 0              ; how many of theirs are in the air: the warning
nshots  defb 0              ; and how many there are in the air altogether
