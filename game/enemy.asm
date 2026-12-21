; ---------------------------------------------------------------------------
; enemy.asm -- the machines.
;
; Five kinds, and they do not merely look different.  A Tank closes to gun
; range and stands off.  A Scout circles you and only turns in to fire.  A
; Drone has no gun at all: it comes straight at you and is faster than you
; are until you have bought an engine.  A Heavy stands further off and fires
; twice as often.  The Dreadnought crawls, its turret follows you whichever
; way its hull is pointing, its shell is slow enough to see coming and big
; enough to count twice -- and it can only be hurt from behind.
;
; A machine moves every other tick and thinks every fourth: which way to
; turn is the sign of a cross product, and its step is one read of RSC,
; kept with eight bits of fraction so that the slow ones do not crawl along
; the axes.
; ---------------------------------------------------------------------------

ETSCOUT equ 0
ETTANK  equ 1
ETDRONE equ 2
ETHEAVY equ 3
ETDREAD equ 4

; prim, half-width, half-depth, height, pen, hull,
; speed, worth in hundreds, the wait between shells, how close it comes
;
; The speed is two shifts of the unit step, added: the high nibble and the
; low one, nought for none.  A shift of n is 2^(n-1) units a move.
ETYPE
    defb P_PRISM6, 1,1,2, 15, 1, #65, #01, 70, 0
    defb P_BOX,    1,2,1,  3, 1, #53, #02, 60, 3
    defb P_OCTA,   1,1,2, 13, 1, #75, #02,  0, 0
    defb P_BOX,    2,2,2,  4, 3, #42, #05, 34, 5
    defb P_PRISM8, 2,2,2,  9, 6, #31, #20, 45, 4
ETSZ    equ 10

; what the game keeps about each machine, beside its object
E_ALIVE equ 0               ; 0 waiting to come in, 1 driving, 2 coming apart
E_TYPE  equ 1
E_HULL  equ 2
E_COOL  equ 3               ; thinks until it may fire, or come in
E_BLAST equ 4
E_MODE  equ 5               ; a Scout: 0 circling, 1 turning in to fire;
                            ; the rest: thinks left of looking for a shot
E_TIM   equ 6
E_AVOID equ 7               ; going round something: see ENTHINK
E_WORTH equ 8
E_FX    equ 9               ; the fractions of its position
E_FZ    equ 10
E_VX    equ 11              ; its step, 8.8
E_VZ    equ 13
E_SPEED equ 15
ESZ     equ 16

ESTATE  defs NENEMY*ESZ
EOBJ    defw ENEMYDAT, ESTATE               ; each machine's object and state
        defw ENEMYDAT+OBJSZ, ESTATE+ESZ
        defw ENEMYDAT+2*OBJSZ, ESTATE+2*ESZ

ENINIT                      ; every slot empty; they come in one at a time
    ld iy,ESTATE
    ld ix,ENEMYDAT
    ld b,NENEMY
    ld c,30                 ; the first comes in after a couple of seconds,
ENI1                        ; the rest two seconds apart
    ld (iy+E_ALIVE),0
    ld (iy+E_COOL),c
    ld (ix+0),#FF
    ld (ix+1),K_ENEMY
    ld a,c
    add a,25
    ld c,a
    ld de,OBJSZ
    add ix,de
    ld de,ESZ
    add iy,de
    djnz ENI1
    xor a
    ld (ehunt),a
    ld a,#FF
    ld (TURRETDAT),a
    ret

ENSLOT                      ; A = which machine -> IX its object, IY its state
    ld (eidx),a
    add a,a
    add a,a
    ld e,a
    ld d,0
    ld hl,EOBJ
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    push de
    pop ix
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop iy
    ret

; ---------------------------------------------------------------------------
; ENMOVE -- every machine that is driving takes its step.
; ---------------------------------------------------------------------------
ENMOVE
    ld ix,ENEMYDAT
    ld iy,ESTATE
    ld b,NENEMY
ENM1
    push bc
    ld a,(iy+E_ALIVE)
    dec a
    jr z,ENM2
    dec a
    call z,ENWRECK
    jp ENM9
ENM2
    ; x, with its fraction; each axis on its own, so a wall is slid along
    ld a,(iy+E_VX+1)
    ld e,a
    rla
    sbc a,a
    ld d,a                  ; the whole part of the step, sign and all
    ld l,(ix+2)
    ld h,(ix+3)
    ld a,(iy+E_FX)
    add a,(iy+E_VX)
    ld c,a                  ; the new fraction ...
    adc hl,de               ; ... and its carry rides into the whole part
    push bc
    ld e,(ix+4)
    ld d,(ix+5)
    call FREEAT
    pop bc
    jr nz,ENM3
    push bc
    call EMEETS             ; and you are in the way as much as a wall is
    pop bc
    jr nz,ENM4
    ld (ix+2),l
    ld (ix+3),h
    ld (iy+E_FX),c
    jr ENM4
ENM3
    set AV_BUMPB,(iy+E_AVOID)   ; it has driven into something
ENM4
    ld a,(iy+E_VZ+1)
    ld e,a
    rla
    sbc a,a
    ld d,a
    ld l,(ix+4)
    ld h,(ix+5)
    ld a,(iy+E_FZ)
    add a,(iy+E_VZ)
    ld c,a
    adc hl,de
    push bc
    ex de,hl
    ld l,(ix+2)
    ld h,(ix+3)
    call FREEAT
    pop bc
    jr nz,ENM5
    push bc
    call EMEETS
    pop bc
    jr nz,ENM6
    ld (ix+4),e
    ld (ix+5),d
    ld (iy+E_FZ),c
    jr ENM6
ENM5
    set AV_BUMPB,(iy+E_AVOID)
ENM6
    ld a,(iy+E_TYPE)
    cp ETDREAD
    jr nz,ENM9
    ld l,(ix+2)             ; the turret rides on the hull
    ld h,(ix+3)
    ld (TURRETDAT+2),hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld (TURRETDAT+4),hl
ENM9
    ld de,OBJSZ
    add ix,de
    ld de,ESZ
    add iy,de
    pop bc
    dec b
    jp nz,ENM1
    ret

; ---------------------------------------------------------------------------
; You and the machines are solid to each other.  A machine takes up a square
; a cell wider all round than the thing itself -- which is also what keeps it
; out past the near plane, so it is never seen cut through -- and neither of
; you may step into the other.  Two that are already on top of each other
; may always move, or they could never part.  A Drone is not in the way of
; anything: it is a shell, and meeting you is what it is for.
;
;   MEETS    you, at (HL, DE): NZ if that is inside a machine
;   EMEETS   the machine IX/IY, at (HL, DE): NZ if that is on top of you;
;            HL and DE come back as they went in
; ---------------------------------------------------------------------------
MEETS
    ld (mtx),hl
    ld (mtz),de
    ld ix,ENEMYDAT
    ld iy,ESTATE
    ld b,NENEMY
MT1
    push bc
    ld a,(iy+E_ALIVE)
    dec a
    jr nz,MT8
    ld a,(iy+E_TYPE)
    cp ETDRONE
    jr z,MT8
    ld a,(mtx+1)            ; nowhere near it?  Then that is all
    sub (ix+3)
    add a,3
    cp 6
    jr nc,MT8
    ld a,(mtz+1)
    sub (ix+5)
    add a,3
    cp 6
    jr nc,MT8
    call MTRAD
    ld l,(ix+2)
    ld h,(ix+3)
    ld (mbx),hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld (mbz),hl
    ld hl,(mtx)
    ld de,(mtz)
    call INBOX
    jr nc,MT8
    ld hl,(camx)
    ld de,(camz)
    call INBOX
    jr c,MT8                ; on top of it already
    pop bc
    or 1
    ret
MT8
    ld de,OBJSZ
    add ix,de
    ld de,ESZ
    add iy,de
    pop bc
    djnz MT1
    xor a
    ret

EMEETS
    ld a,(iy+E_TYPE)
    cp ETDRONE
    jr z,EMT0
    ld a,(camx+1)
    sub h
    add a,3
    cp 6
    jr nc,EMT0
    ld a,(camz+1)
    sub d
    add a,3
    cp 6
    jr nc,EMT0
    push hl
    push de
    call MTRAD
    ld hl,(camx)
    ld (mbx),hl
    ld hl,(camz)
    ld (mbz),hl
    pop de
    pop hl
    push hl
    push de
    call INBOX
    jr nc,EMT1
    ld l,(ix+2)
    ld h,(ix+3)
    ld e,(ix+4)
    ld d,(ix+5)
    call INBOX
    jr c,EMT1               ; on top of you already
    pop de
    pop hl
    or 1
    ret
EMT1
    pop de
    pop hl
EMT0
    xor a
    ret

MTRAD                       ; how far out this machine keeps things: its
    ld a,(ix+7)             ; longer half, and a cell
    cp (ix+8)
    jr nc,MTR1
    ld a,(ix+8)
MTR1
    add a,2
    ld l,0
    srl a
    rr l
    ld h,a                  ; in half-cells, so times 128
    ld (mtr),hl
    add hl,hl
    ld (mtr2),hl
    ret

INBOX                       ; carry if (HL, DE) is within that of (mbx, mbz)
    ld bc,(mbx)
    or a
    sbc hl,bc
    ld bc,(mtr)
    add hl,bc
    ld bc,(mtr2)
    or a
    sbc hl,bc               ; -R <= d < R is one unsigned compare
    ret nc
    ex de,hl
    ld bc,(mbz)
    or a
    sbc hl,bc
    ld bc,(mtr)
    add hl,bc
    ld bc,(mtr2)
    or a
    sbc hl,bc
    ret

mtx     defw 0
mtz     defw 0
mbx     defw 0
mbz     defw 0
mtr     defw 0
mtr2    defw 0

ENWRECK                     ; a machine coming apart: its edges fly, then go
    dec (iy+E_BLAST)
    jr z,ENW1
    ld a,BLASTLEN
    sub (iy+E_BLAST)
    add a,a
    add a,a
    add a,a
    or K_WRECK
    ld (ix+1),a             ; how far apart they have got rides in the kind
    ret
ENW1
    ld (iy+E_ALIVE),0       ; gone, and waiting to come back
    ld (iy+E_COOL),30
    ld (ix+0),#FF
    ld (ix+1),K_ENEMY
    ret

BLASTLEN equ 12
RESTLESS equ 20             ; thinks a machine goes looking for a shot
GUNRANGE equ 7              ; cells: nearer than this and they will fire
DRONETURN equ 7             ; thinks a Drone turns one way before it stops to
FIRSTSHOT equ 55            ; thinks before a machine that has just come in
                            ; may fire: long enough to find it and turn

; ---------------------------------------------------------------------------
; ENTHINK -- one machine decides what to do next.  A = which.
; ---------------------------------------------------------------------------
ENTHINK
    call ENSLOT
    ld a,(iy+E_ALIVE)
    or a
    jp z,ENDEAD
    dec a
    ret nz                  ; coming apart: nothing to decide
    ld a,(iy+E_COOL)
    or a
    jr z,ENT0
    dec (iy+E_COOL)
ENT0
    ; --- the way to what it is after: you, or the beacon ---
    ld hl,(camx)
    ld de,(camz)
    ld a,(objkind)
    cp OB_DEFEND
    jr nz,ENT1
    ld hl,(BEACONDAT+2)
    ld de,(BEACONDAT+4)
ENT1
    ld c,(ix+2)
    ld b,(ix+3)
    or a
    sbc hl,bc
    ld (adx),hl
    ex de,hl
    ld c,(ix+4)
    ld b,(ix+5)
    or a
    sbc hl,bc
    ld (adz),hl
    ; how far, near enough: the longer of the two, in cells
    call ABSHL
    ld b,h
    ld hl,(adx)
    call ABSHL
    ld a,h
    cp b
    jr nc,ENT2
    ld a,b
ENT2
    ld (edist),a
    ld a,1
    ld (emove),a
    call ENSTAND            ; near enough to stand and trade: then it only turns
    ; --- finding a way round what is in the way ---
    ; It feels a cell and a half ahead on the map of the ground.  Met with
    ; something, it stops and turns on the spot, to whichever side is open,
    ; until the way ahead is clear; then it drives along the thing for as
    ; long as it is still there at its shoulder, and only then turns back
    ; for its quarry.  It remembers for a couple of seconds which way round
    ; it was going, so that the next corner of the same wall is taken the
    ; same way and not back the way it came.
    ld a,(emove)
    or a
    jp z,ENTCLR             ; standing: there is nothing to go round
    ld a,(edist)
    cp 3
    jp c,ENTCLR             ; the quarry is right there: straight at it
    bit AV_BUMPB,(iy+E_AVOID)
    jr nz,ENTB
    ld a,(iy+E_AVOID)       ; with nothing on its mind it feels ahead on
    and AV_COUNT            ; every other think, which is still six times
    jr nz,ENTF              ; a second and half of what feeling costs
    ld a,(tcnt)
    and 4
    jr nz,ENT3
ENTF
    ld a,(ix+6)
    call ENFEEL
    jr nz,ENTB
    ld a,(iy+E_AVOID)       ; the way ahead is open
    and AV_COUNT
    jr z,ENT3               ; and it has nothing on its mind
    cp AV_MEM+1
    jr c,ENTM
    bit AV_SIDEB,(iy+E_AVOID)
    ld a,(ix+6)             ; going round: is the thing still at its shoulder?
    jr nz,ENTI1
    sub 16
ENTI1
    add a,8
    and 63
    call ENFEEL
    jr z,ENTI2
    dec (iy+E_AVOID)        ; it is: straight on, alongside it
    jp ENGO
ENTI2
    ld a,(iy+E_AVOID)       ; it has fallen away: back to the quarry, with
    and AV_SIDE             ; the way round it kept in mind for a while
    or AV_MEM
    ld (iy+E_AVOID),a
    jr ENT3
ENTM
    dec (iy+E_AVOID)
    jr ENT3
ENTB                        ; something is in the way
    res AV_BUMPB,(iy+E_AVOID)
    ld a,(iy+E_AVOID)
    and AV_COUNT
    call z,ENSIDE           ; nothing in mind: pick a way round
    ld a,(iy+E_AVOID)
    and AV_COUNT
    cp AV_MEM+1
    jr nc,ENTB1
    ld a,(iy+E_AVOID)
    and AV_SIDE
    or AV_MEM+AV_RUN
    ld (iy+E_AVOID),a
ENTB1
    dec (iy+E_AVOID)        ; it does not turn for ever: see below
    ld b,2
    bit AV_SIDEB,(iy+E_AVOID)
    jr z,ENTB2
    ld b,-2
ENTB2
    ld a,(ix+6)
    add a,b
    and 63
    ld (ix+6),a
    xor a
    ld (emove),a            ; on the spot
    jp ENGO
ENTCLR
    res AV_BUMPB,(iy+E_AVOID)
ENT3
    ld a,(iy+E_TYPE)
    cp ETSCOUT
    jr z,ENSCOUT
    cp ETDRONE
    jp z,ENDRONE
    cp ETDREAD
    jp z,ENDREAD
    ; --- a Tank or a Heavy: turn to face, close to its range, fire ---
    call ENAIM
    ld a,(ealign)
    or a
    jp nz,ENGO
    ld a,(ix+6)
    ld c,S_ENEMY
    call ENFIRE
    jp ENGO

; --- a Scout: round and round, and in to fire when the gun is ready -------
ENSCOUT
    ld a,(iy+E_MODE)
    or a
    jr nz,ENSC2
    ld a,(edist)
    cp 6
    jr nc,ENSC1             ; still a long way off: straight in
    ld hl,(adx)             ; close: steer for a point abeam of you, which
    ld de,(adz)             ; is a circle
    ld (adx),de
    call NEG16
    ld (adz),hl
ENSC1
    call ENAIM
    ld a,(iy+E_COOL)
    or a
    jp nz,ENGO
    ld (iy+E_MODE),1
    jp ENGO
ENSC2
    call ENAIM
    ld a,(ealign)
    or a
    jr z,ENSC3
    xor a                   ; it is too quick to turn onto you while it runs:
    ld (emove),a            ; its circle is wider than the one it is flying.
    jp ENGO                 ; So it stops to bring its gun round -- and that
ENSC3                       ; is when to hit it
    ld a,(ix+6)
    ld c,S_ENEMY
    call ENFIRE
    ld (iy+E_MODE),0
    jp ENGO

; --- a Drone: no gun.  It is the shell. ------------------------------------
ENDRONE
    call ENAIM
    ld a,(iy+E_COOL)        ; newly come in, it hangs where it is and turns
    or a                    ; to face you: time to find it and put a shell
    jr z,ENDR0              ; into it before it starts its run
    xor a
    ld (emove),a
    jp ENGO
ENDR0
    ; A Drone turns too wide to come round onto something close: left to
    ; itself it would fly rings round you for ever.  When it has been
    ; turning the same way for a while and still is not pointing at you,
    ; it stops, turns where it is, and starts another run.
    ld a,(ealign)
    or a
    jr nz,ENDR00
    ld (iy+E_TIM),a
    jr ENDR01
ENDR00
    ld a,(iy+E_TIM)
    cp DRONETURN
    jr nc,ENDR02
    inc (iy+E_TIM)
    jr ENDR01
ENDR02
    xor a
    ld (emove),a
    jp ENGO
ENDR01
    ld hl,(adx)
    call ABSHL
    ld de,320
    or a
    sbc hl,de
    jp nc,ENGO
    ld hl,(adz)
    call ABSHL
    ld de,320
    or a
    sbc hl,de
    jp nc,ENGO
    ld a,(objkind)          ; it has arrived
    cp OB_DEFEND
    jr z,ENDR1
    ld a,1
    call PHIT
    jr ENDR2
ENDR1
    call BEACONHIT
ENDR2
    jp ENKILL               ; and that is the end of it, for nothing

; --- the Dreadnought: the hull crawls, the turret hunts --------------------
ENDREAD
    inc (iy+E_TIM)
    ld a,(iy+E_TIM)
    cp 3
    jr c,ENDD1
    ld (iy+E_TIM),0
    call ENAIM              ; the hull comes round one step in three
ENDD1
    ld a,(TURRETDAT+6)
    call BEARING
    ld (ealign),a
    ld b,a
    ld a,(TURRETDAT+6)
    add a,b
    and 63
    ld (TURRETDAT+6),a
    ld a,(ealign)
    or a
    jr nz,ENGO
    ld a,(TURRETDAT+6)
    ld c,S_HEAVY
    call ENFIRE
; fall through

; --- and whatever it decided, this is the step that carries it out --------
ENGO
    ld a,(emove)
    or a
    jr nz,ENGO1
    ld hl,0
    ld (iy+E_VX),l
    ld (iy+E_VX+1),h
    ld (iy+E_VZ),l
    ld (iy+E_VZ+1),h
    ret
ENGO1
    ld a,(ix+6)
    ld b,1
    call VEC
    ld hl,(vdx)
    call ENSPEED
    ld (iy+E_VX),l
    ld (iy+E_VX+1),h
    ld hl,(vdz)
    call ENSPEED
    ld (iy+E_VZ),l
    ld (iy+E_VZ+1),h
    ret

ENSPEED                     ; HL = a unit step -> HL = this machine's step
    ld a,(iy+E_SPEED)
    rrca
    rrca
    rrca
    rrca
    and 15
    ld b,a
    push hl
ENS1
    add hl,hl
    djnz ENS1
    ex de,hl
    pop hl
    ld a,(iy+E_SPEED)
    and 15
    jr z,ENS3
    ld b,a
ENS2
    add hl,hl
    djnz ENS2
    add hl,de
    ret
ENS3
    ex de,hl
    ret

ENAIM                       ; turn one step towards (adx, adz)
    ld a,(ix+6)
    call BEARING
    ld (ealign),a
    ld b,a
    ld a,(ix+6)
    add a,b
    and 63
    ld (ix+6),a
    ret

; What a machine has in mind about going round something, in one byte: the
; side it turns to, whether it has just been stopped by something, and a
; count.  The count is nought when it has nothing in mind; up to AV_MEM while
; it only remembers which side it took; and above that while it is going
; round, when it runs down a think at a time so that a machine with nowhere
; to turn to gives up turning and pushes on.
AV_SIDEB    equ 7
AV_BUMPB    equ 6
AV_SIDE     equ #80
AV_COUNT    equ #3F
AV_MEM      equ 28
AV_RUN      equ 30

; ENFEEL -- is the ground open ahead of this machine, on the heading in A?
; Z if it is.  Two looks, half a cell out and a cell and a half: cover is a
; cell thick at the least, so nothing nearer than that slips between them.
; The fence counts as something in the way.
ENFEEL
    ld b,1
    call VEC                ; half a cell that way
    ld l,(ix+2)
    ld h,(ix+3)
    ld de,(vdx)
    add hl,de
    push hl
    add hl,de
    add hl,de
    ld (efx),hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld de,(vdz)
    add hl,de
    push hl
    add hl,de
    add hl,de
    ex de,hl
    ld hl,(efx)
    call FREEAT             ; the far look
    pop de
    pop hl
    ret nz
    jp FREEAT               ; and the near one

; ENSIDE -- which way round?  Whichever side is open, an eighth of a turn
; off the nose; and if both are, or neither, by which machine this is, so
; that two of them meeting the same wall go round it opposite ways.
ENSIDE
    res AV_SIDEB,(iy+E_AVOID)
    ld a,(ix+6)
    add a,8
    and 63
    call ENFEEL
    ld a,0
    jr nz,ENSD1
    inc a
ENSD1
    push af
    ld a,(ix+6)
    sub 8
    and 63
    call ENFEEL
    pop bc                  ; B = 1 if the upward side is open
    ld a,0
    jr nz,ENSD2
    inc a
ENSD2
    cp b                    ; A = 1 if the downward side is
    jr z,ENSD3
    or a
    ret z                   ; only the upward one: turn up
    set AV_SIDEB,(iy+E_AVOID)
    ret
ENSD3
    ld a,(eidx)
    rra
    ret nc
    set AV_SIDEB,(iy+E_AVOID)
    ret

ENSTAND                     ; close enough?  Then it stands and trades --
    call ENTYPE             ; unless its last shell burst on cover: then it
    ld de,9                 ; has no shot from where it is, and it moves on
    add hl,de               ; for a while to find one
    ld a,(edist)
    cp (hl)
    ret nc
    ld a,(iy+E_MODE)
    or a
    jr z,ENST1
    dec (iy+E_MODE)
    ret
ENST1
    ld (emove),a
    ret

ENTYPE                      ; HL -> this machine's line of ETYPE
    ld a,(iy+E_TYPE)
    ld e,a
    add a,a
    add a,a
    add a,e
    add a,a                 ; ten bytes a kind
    ld e,a
    ld d,0
    ld hl,ETYPE
    add hl,de
    ret

ENFIRE                      ; A = the heading to fire along, C = what
    ld (fyaw),a
    ld a,c
    ld (fkind),a
    ld a,(eidx)
    inc a
    ld (fown),a             ; the shell knows whose it is
    ld a,(iy+E_COOL)
    or a
    ret nz
    ld a,(edist)
    cp GUNRANGE
    ret nc                  ; out of range: yours carries a good deal further
    ld l,(ix+2)
    ld h,(ix+3)
    ld (fx),hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld (fz),hl
    ld a,28
    ld (flife),a
    call SPAWNSHOT
    call ENTYPE
    ld de,8
    add hl,de
    ld a,(hl)
    ld (iy+E_COOL),a
    ret

; ---------------------------------------------------------------------------
; A slot with nothing in it: wait, then bring the next one in.
; ---------------------------------------------------------------------------
ENDEAD
    ld a,(iy+E_COOL)
    or a
    jr z,ENSPAWN
    dec (iy+E_COOL)
    ret
ENSPAWN
    ; never more at once than the orders say
    ld hl,ESTATE
    ld de,ESZ
    ld bc,NENEMY*256
ENSP1
    ld a,(hl)
    or a
    jr z,ENSP2
    inc c
ENSP2
    add hl,de
    djnz ENSP1
    ld a,(objmax)
    dec a
    cp c
    jr nc,ENSP3
    ld (iy+E_COOL),8
    ret
ENSP3
    ; eight cells away, on a bearing picked out of the same table as
    ; everything else -- from you, or from the beacon if that is the quarry
    call RAND
    ld a,h
    and 63
    ld (etmp),a
    ld b,8
    call VEC
    ld hl,(camx)
    ld de,(camz)
    ld a,(objkind)
    cp OB_DEFEND
    jr nz,ENSP4
    ld hl,(BEACONDAT+2)
    ld de,(BEACONDAT+4)
ENSP4
    push de
    ex de,hl
    ld hl,(vdx)
    add hl,hl               ; RSC page eight is four cells; twice that is eight
    add hl,de
    ex (sp),hl              ; x is kept; HL = the middle's z
    ex de,hl
    ld hl,(vdz)
    add hl,hl
    add hl,de
    ex de,hl
    pop hl                  ; HL = x, DE = z
    call FREEAT
    jr z,ENSP5
    ld (iy+E_COOL),1        ; off the field or inside something: try again
    ret
ENSP5
    ld (ix+2),l
    ld (ix+3),h
    ld (ix+4),e
    ld (ix+5),d
    ld a,(etmp)
    add a,32                ; and it comes in facing you
    and 63
    ld (ix+6),a
    call ENPICK
    ld (iy+E_ALIVE),1
    ld (iy+E_COOL),FIRSTSHOT
    xor a
    ld (iy+E_MODE),a
    ld (iy+E_TIM),a
    ld (iy+E_AVOID),a
    ld (iy+E_VX),a
    ld (iy+E_VX+1),a
    ld (iy+E_VZ),a
    ld (iy+E_VZ+1),a
    ld (ix+1),K_ENEMY
    ld a,(iy+E_TYPE)
    cp ETDREAD
    ret nz
    ld a,P_BOX              ; its turret: a gun's length, on top of the hull
    ld (TURRETDAT),a
    ld a,(ix+6)
    ld (TURRETDAT+6),a
    ld a,2
    ld (TURRETDAT+8),a
    ret

ENPICK                      ; choose a kind, and copy what it is made of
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
    ld (iy+E_TYPE),a
    call ENTYPE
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
    ld a,(hl)
    ld (iy+E_HULL),a        ; how much it can take
    inc hl
    ld a,(hl)
    ld (iy+E_SPEED),a       ; how fast it moves
    inc hl
    ld a,(hl)
    ld (iy+E_WORTH),a       ; and what it is worth
    ret

; ---------------------------------------------------------------------------
; ENHIT -- a shell of yours has reached this machine.  IX, IY = the machine,
; A = the heading the shell was flying on.
; ---------------------------------------------------------------------------
ENHIT
    ld b,a
    ld a,8
    ld (sboom),a
    ld a,(iy+E_TYPE)
    cp ETDREAD
    jr nz,ENH1
    ld a,b                  ; the Dreadnought only feels it from behind:
    sub (ix+6)              ; a shell flying the way the hull is facing
    add a,12
    and 63
    cp 25
    jr c,ENH1
    ld a,3
    ld (schirp),a           ; it rang, and that was all
    ret
ENH1
    dec (iy+E_HULL)
    ret nz                  ; it stood up to it
    ld a,(objk)
    inc a
    ld (objk),a
    ld a,(eidx)             ; was that the one they marked?
    ld c,a
    ld a,(ehuntslot)
    cp c
    jr nz,ENH2
    ld a,(ehunt)
    or a
    jr z,ENH2
    ld a,2
    ld (ehunt),a
ENH2
    ld d,(iy+E_WORTH)       ; what it was worth
    ld e,0
    call ADDSCORE
; fall through

ENKILL                      ; it comes apart, whoever did it
    ld (iy+E_ALIVE),2
    ld (iy+E_BLAST),BLASTLEN
    ld (ix+1),K_WRECK
    ld a,14
    ld (sboom),a
    xor a
    ld (iy+E_VX),a
    ld (iy+E_VX+1),a
    ld (iy+E_VZ),a
    ld (iy+E_VZ+1),a
    ld a,(iy+E_TYPE)
    cp ETDREAD
    ret nz
    ld a,#FF
    ld (TURRETDAT),a
    ret

eidx    defb 0
etmp    defb 0
edist   defb 0
emove   defb 0
ealign  defb 0
ehunt   defb 0
ehuntslot defb 0
efx     defw 0
