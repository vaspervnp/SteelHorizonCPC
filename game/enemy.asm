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
E_NEAR  equ 4               ; which other machines are near it: see ENNEAR
E_MODE  equ 5               ; a Scout: 0 circling, 1 turning in to fire;
                            ; the rest: thinks left of looking for a shot
E_TIM   equ 6               ; a Drone: thinks spent turning; the Dreadnought:
                            ; which think in three; a Tank or a Heavy: 1 if
                            ; the last think found its quarry dead ahead
E_BLAST equ E_TIM           ; coming apart, it has no more use for that
E_AVOID equ 7               ; going round something: see ENTHINK
E_VYAW  equ 8               ; the heading its step was worked out for, and
                            ; one; nought when it is standing
E_FX    equ 9               ; the fractions of its position
E_FZ    equ 10
E_VX    equ 11              ; its step, 8.8
E_VZ    equ 13
E_SPEED equ 15
ESZ     equ 16

    RAM
ESTATE  defs NENEMY*ESZ
    ENDRAM

ENINIT                      ; every slot empty; they come in one at a time
    ld iy,ESTATE
    ld ix,ENEMYDAT
    ld b,NENEMY
    ld c,30                 ; the first comes in after a couple of seconds,
ENI1                        ; the rest two seconds apart
    ld (iy+E_ALIVE),0
    ld (iy+E_COOL),c
    ld (iy+E_NEAR),0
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

; ---------------------------------------------------------------------------
; ENMOVE -- every machine that is driving takes its step.
;
; Nearly always there is nothing to it.  One that is standing has no step to
; take.  One that has not left the half-cell it is on has nothing to ask the
; map, you are usually nowhere near, and neither is another machine: then
; the step is simply taken.  Otherwise the whole step is asked about, and
; only if something is in its way is it taken an axis at a time, so that
; whatever it is gets slid along.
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
    ld a,(iy+E_VYAW)
    or a
    jp z,ENM9               ; standing
    ld a,(iy+E_VZ+1)
    ld e,a
    rla
    sbc a,a
    ld d,a                  ; the whole part of the step, sign and all
    ld l,(ix+4)
    ld h,(ix+5)
    ld a,(iy+E_FZ)
    add a,(iy+E_VZ)
    ld b,a                  ; the new fraction ...
    adc hl,de               ; ... and its carry rides into the whole part
    push hl
    ld a,(iy+E_VX+1)
    ld e,a
    rla
    sbc a,a
    ld d,a
    ld l,(ix+2)
    ld h,(ix+3)
    ld a,(iy+E_FX)
    add a,(iy+E_VX)
    ld c,a
    adc hl,de
    pop de                  ; HL, DE = where it would be; C, B the fractions
    ; Is there anything to ask?  Not you, nor another machine, unless
    ; ENNEAR has noted one close.  Not the map, while it is on the half-cell
    ; it was on -- and a step being less than half a cell, that is one bit
    ; of each low byte.
    ld a,(iy+E_NEAR)
    and #0F
    jr nz,ENMS
    ld a,l
    xor (ix+2)
    rla
    jr c,ENMS
    ld a,e
    xor (ix+4)
    rla
    jr c,ENMS
    ld (ix+2),l
    ld (ix+3),h
    ld (ix+4),e
    ld (ix+5),d
    ld (iy+E_FX),c
    ld (iy+E_FZ),b
    jp ENM6
ENMS                        ; there may be: ask, of the whole step first
    ld (enx),hl
    ld (enz),de
    ld a,c
    ld (enfx),a
    ld a,b
    ld (enfz),a
    ld a,l
    xor (ix+2)
    rla
    sbc a,a
    ld c,a                  ; has it left its half-cell one way ...
    ld a,e
    xor (ix+4)
    rla
    sbc a,a
    ld b,a                  ; ... or the other?
    and c
    jr nz,ENMA              ; both: the corner it is cutting is asked as well
    ld a,b
    or c
    jr z,ENMS1              ; neither: the map has no say
    call FREEAT
    jr nz,ENMA
ENMS1
    call EMEETS             ; you are in the way as much as a wall is
    jr nz,ENMA
    call ESEP               ; and so is another machine
    jr nz,ENMA
    ld hl,(enx)
    ld (ix+2),l
    ld (ix+3),h
    ld hl,(enz)
    ld (ix+4),l
    ld (ix+5),h
    ld a,(enfx)
    ld (iy+E_FX),a
    ld a,(enfz)
    ld (iy+E_FZ),a
    jr ENM6
ENMA                        ; --- x on its own ---
    ld hl,(enz)
    ld (enzw),hl            ; the z it wanted is kept for its turn
    ld e,(ix+4)
    ld d,(ix+5)
    ld (enz),de
    ld hl,(enx)
    call FREEAT
    jr nz,ENMA1
    call EMEETS
    jr nz,ENMA2
    call ESEP
    jr nz,ENMA2
    ld hl,(enx)
    ld (ix+2),l
    ld (ix+3),h
    ld a,(enfx)
    ld (iy+E_FX),a
    jr ENMA2
ENMA1
    set AV_BUMPB,(iy+E_AVOID)   ; it has driven into something
ENMA2                       ; --- and z ---
    ld l,(ix+2)
    ld h,(ix+3)
    ld (enx),hl
    ld de,(enzw)
    ld (enz),de
    call FREEAT
    jr nz,ENMA3
    call EMEETS
    jr nz,ENM6
    call ESEP
    jr nz,ENM6
    ld hl,(enz)
    ld (ix+4),l
    ld (ix+5),h
    ld a,(enfz)
    ld (iy+E_FZ),a
    jr ENM6
ENMA3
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

enx     defw 0              ; where a step, or a look ahead, would put it
enz     defw 0
enzw    defw 0
enfx    defb 0
enfz    defb 0

; ---------------------------------------------------------------------------
; You and the machines are solid to each other.  A machine takes up a square
; a cell wider all round than the thing itself -- which is also what keeps it
; out past the near plane, so it is never seen cut through -- and neither of
; you may step into the other.  Two that are already on top of each other
; may always move, or they could never part.  A Drone is not in the way of
; anything: it is a shell, and meeting you is what it is for.
;
; Neither side asks unless ENNEAR, below, has noted that you are near.
;
;   MEETS    you, at (HL, DE): NZ if that is inside a machine
;   EMEETS   the machine IX/IY, at (HL, DE): NZ if that is on top of you;
;            HL and DE come back as they went in
; ---------------------------------------------------------------------------
; A difference doubled has its half-cells in its top byte, and -B <= d < B
; is then one unsigned compare: carry if {where} is within B half-cells of
; the machine IX along that axis.  C is twice B.
    macro WITHIN where,field
    ld hl,({where})
    ld e,(ix+{field})
    ld d,(ix+{field}+1)
    or a
    sbc hl,de
    add hl,hl
    ld a,h
    add a,b
    cp c
    mend

; The same for one machine by name, which is how you ask: no pointer to set
; up, and how far out it keeps you worked out on the spot.
    macro MEETONE n
    ld a,(ESTATE+{n}*ESZ+E_NEAR)
    and 8
    jr z,@no                ; ENNEAR did not find you anywhere near it
    ld a,(ENEMYDAT+{n}*OBJSZ+7)
    ld hl,ENEMYDAT+{n}*OBJSZ+8
    cp (hl)
    jr nc,@longer
    ld a,(hl)
@longer
    add a,2                 ; its longer half and a cell, in half-cells
    ld b,a
    add a,a
    ld c,a
    ld hl,(mtx)
    ld de,(ENEMYDAT+{n}*OBJSZ+2)
    or a
    sbc hl,de
    add hl,hl
    ld a,h
    add a,b
    cp c
    jr nc,@no
    ld hl,(mtz)
    ld de,(ENEMYDAT+{n}*OBJSZ+4)
    or a
    sbc hl,de
    add hl,hl
    ld a,h
    add a,b
    cp c
    jr nc,@no
    ld ix,ENEMYDAT+{n}*OBJSZ
    call MEETWAS            ; inside it: unless you are already
    ret nz
@no
    mend

MEETS
    ld (mtx),hl
    ld (mtz),de
    MEETONE 0
    MEETONE 1
    MEETONE 2
    xor a
    ret

MEETWAS                     ; NZ, unless you are inside the machine IX now
    WITHIN camx,2
    jr nc,MEET9
    WITHIN camz,4
    jr c,MEET0              ; on top of it already
MEET9
    or 1
    ret
MEET0
    xor a
    ret

EMEETS
    bit 3,(iy+E_NEAR)
    jr z,EMT0               ; you are nowhere near, or it is a Drone
    ld a,(camx+1)
    sub h
    add a,2
    cp 5
    jr nc,EMT0
    ld a,(camz+1)
    sub d
    add a,2
    cp 5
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
    ld a,(ix+7)             ; longer half and a cell, in half-cells -- B,
    cp (ix+8)               ; and twice that in C
    jr nc,MTR1
    ld a,(ix+8)
MTR1
    add a,2
    ld b,a
    add a,a
    ld c,a
    ret

; Carry if (HL, DE) is within B half-cells of (mbx, mbz) both ways; C is
; twice B.  A difference doubled has its half-cells in its top byte, and
; -B <= d < B is then one unsigned compare.  B and C are left alone.
INBOX
    push de
    ld de,(mbx)
    or a
    sbc hl,de
    add hl,hl
    ld a,h
    add a,b
    cp c
    pop hl
    ret nc
    ld de,(mbz)
    or a
    sbc hl,de
    add hl,hl
    ld a,h
    add a,b
    cp c
    ret

mtx     defw 0
mtz     defw 0
mbx     defw 0
mbz     defw 0

; ---------------------------------------------------------------------------
; And the machines are solid to each other.  No two of them may come nearer
; than two cells, both ways at once: a Tank is two cells long.  As with you,
; two that are already that near may always move, or they could never part;
; and a Drone is in nobody's way and nobody is in its.
;
; Asking costs something, and three machines are usually nowhere near each
; other, or you.  So once every four ticks ENNEAR goes through the three
; pairs and notes in E_NEAR, a bit a machine, which are close to which --
; within three cells, which is the two they keep and as far as two of them
; can close in four ticks -- and, in the top half, which are near: within
; five, which is as far again as a look ahead reaches.  Bit 3 is you:
; within four cells, which is the two they keep you off and as far as you
; and a machine can close in four ticks with the best engine there is.  A
; machine with nothing noted asks nothing, and is asked nothing.
;
;   ESEP     the machine IX/IY, at (enx, enz): NZ if that is too near another
;   ESEPF    the same for a look ahead, which asks about the near ones; and
;            which a Scout does not ask at all
; ---------------------------------------------------------------------------
    macro NEARPAIR one,two
    ld a,(ESTATE+{one}*ESZ+E_ALIVE)
    dec a
    jr nz,@no
    ld a,(ESTATE+{two}*ESZ+E_ALIVE)
    dec a
    jr nz,@no
    ld a,(ENEMYDAT+{one}*OBJSZ+3)
    ld hl,ENEMYDAT+{two}*OBJSZ+3
    sub (hl)
    add a,5
    cp 11
    jr nc,@no
    ld d,a
    ld a,(ENEMYDAT+{one}*OBJSZ+5)
    ld hl,ENEMYDAT+{two}*OBJSZ+5
    sub (hl)
    add a,5
    cp 11
    jr nc,@no
    ld e,a
    ld a,(ESTATE+{one}*ESZ+E_TYPE)
    cp ETDRONE
    jr z,@no
    ld a,(ESTATE+{two}*ESZ+E_TYPE)
    cp ETDRONE
    jr z,@no
    ld hl,ESTATE+{one}*ESZ+E_NEAR
    set {two}+4,(hl)
    ld hl,ESTATE+{two}*ESZ+E_NEAR
    set {one}+4,(hl)
    ld a,d
    sub 2
    cp 7
    jr nc,@no
    ld a,e
    sub 2
    cp 7
    jr nc,@no
    set {one},(hl)
    ld hl,ESTATE+{one}*ESZ+E_NEAR
    set {two},(hl)
@no
    mend

    macro NEARYOU n
    ld a,(ESTATE+{n}*ESZ+E_ALIVE)
    dec a
    jr nz,@no
    ld a,(ENEMYDAT+{n}*OBJSZ+3)
    ld hl,camx+1
    sub (hl)
    add a,4
    cp 9
    jr nc,@no
    ld a,(ENEMYDAT+{n}*OBJSZ+5)
    ld hl,camz+1
    sub (hl)
    add a,4
    cp 9
    jr nc,@no
    ld a,(ESTATE+{n}*ESZ+E_TYPE)
    cp ETDRONE
    jr z,@no
    ld hl,ESTATE+{n}*ESZ+E_NEAR
    set 3,(hl)
@no
    mend

ENNEAR
    xor a
    ld (ESTATE+E_NEAR),a
    ld (ESTATE+ESZ+E_NEAR),a
    ld (ESTATE+2*ESZ+E_NEAR),a
    NEARPAIR 0,1
    NEARPAIR 0,2
    NEARPAIR 1,2
    NEARYOU 0
    NEARYOU 1
    NEARYOU 2
    ret

    macro SEPFROM n
    bit {n},c
    jr z,@no
    ld hl,(enx)
    ld de,(ENEMYDAT+{n}*OBJSZ+2)
    or a
    sbc hl,de
    ld a,h                  ; within two cells is -512 <= d < 512, and that
    add a,2                 ; is the top byte alone
    cp 4
    jr nc,@no
    ld hl,(enz)
    ld de,(ENEMYDAT+{n}*OBJSZ+4)
    or a
    sbc hl,de
    ld a,h
    add a,2
    cp 4
    jr nc,@no
    ld hl,ENEMYDAT+{n}*OBJSZ+2
    call SEPWAS
    ret nz
@no
    mend

ESEPF
    ld a,(iy+E_TYPE)        ; a Scout does not go round the others: it is
    or a                    ; never still long enough to be stuck behind one,
    ret z                   ; and it slides past as it would past a wall
    ld a,(iy+E_NEAR)
    rrca
    rrca
    rrca
    rrca
    jr ESEP1
ESEP
    ld a,(iy+E_NEAR)
ESEP1
    and 7
    ret z
    ld c,a
    SEPFROM 0
    SEPFROM 1
    SEPFROM 2
    xor a
    ret

SEPWAS                      ; it would be too near the machine at HL.  NZ --
    ld a,(sepnew)           ; unless that is where it is already
    or a
    ret nz
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    push hl
    ld l,(ix+2)
    ld h,(ix+3)
    or a
    sbc hl,de
    ld a,h
    add a,2
    cp 4
    pop hl
    jr nc,SEPW1
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld l,(ix+4)
    ld h,(ix+5)
    or a
    sbc hl,de
    ld a,h
    add a,2
    cp 4
    jr nc,SEPW1
    xor a
    ret
SEPW1
    or 1
    ret

sepnew  defb 0              ; set for a machine coming in: it is nowhere yet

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
    ld (eidx),a
    ld ix,ENEMYDAT
    ld iy,ESTATE
    or a
    jr z,ENTH0
    ld ix,ENEMYDAT+OBJSZ
    ld iy,ESTATE+ESZ
    dec a
    jr z,ENTH0
    ld ix,ENEMYDAT+2*OBJSZ
    ld iy,ESTATE+2*ESZ
ENTH0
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
    jp nz,ENT3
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
    call ENUNHOLD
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
    call ENUNHOLD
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
    ; Which way to turn is the dearest thing a think does, and a machine
    ; that had its quarry dead ahead a think ago has it there still, or a
    ; step to one side: so that answer is kept for the one think after, and
    ; asked again on the think after that.  E_TIM says there is one kept.
    ld a,(iy+E_TIM)
    or a
    jr z,ENTK1
    ld (iy+E_TIM),0
    jr ENTK2
ENTK1
    call ENAIM
    ld a,(ealign)
    or a
    jp nz,ENGO
    inc (iy+E_TIM)
ENTK2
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
; A step depends on the heading and on nothing else, and a machine that is
; coming straight on, or standing, has the same heading think after think:
; so the heading the step was worked out for is kept beside it.
ENGO
    ld a,(emove)
    or a
    jr nz,ENGO1
    ld a,(iy+E_VYAW)
    or a
    ret z                   ; standing, and it was
ENSTOP
    xor a
    ld (iy+E_VYAW),a
    ld (iy+E_VX),a
    ld (iy+E_VX+1),a
    ld (iy+E_VZ),a
    ld (iy+E_VZ+1),a
    ret
ENGO1
    ld a,(ix+6)
    inc a
    cp (iy+E_VYAW)
    ret z                   ; the heading it had: the step it had
    ld (iy+E_VYAW),a
    dec a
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

; HL = a unit step -> HL = this machine's step: the two shifts of it, added.
; The lesser shift is done once for both: (v << (n-m)) + v, then << m.
ENSPEED
    ld a,(iy+E_SPEED)
    and 15
    ld c,a                  ; the lesser
    ld a,(iy+E_SPEED)
    rrca
    rrca
    rrca
    rrca
    and 15
    ld d,h
    ld e,l
    sub c
    jr z,ENS15
    ld b,a
ENS1
    add hl,hl
    djnz ENS1
ENS15
    add hl,de
    ld a,c
    or a
    ret z
    ld b,a
ENS2
    add hl,hl
    djnz ENS2
    ret

; A think that went round something never asked where the quarry was, and
; has turned since: a Tank or a Heavy -- the odd kinds -- has no answer to
; keep for the next one.  (The others use E_TIM for something else.)
ENUNHOLD
    bit 0,(iy+E_TYPE)
    ret z
    ld (iy+E_TIM),0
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

; ENFEEL -- is the way open ahead of this machine, on the heading in A?
; Z if it is.  Two looks, half a cell out and a cell and a half: cover is a
; cell thick at the least, so nothing nearer than that slips between them.
; The fence counts as something in the way, and so does another machine:
; they go round each other as they go round a wall.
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
    ld (enx),hl
    ld l,(ix+4)
    ld h,(ix+5)
    ld de,(vdz)
    add hl,de
    push hl
    add hl,de
    add hl,de
    ld (enz),hl
    ex de,hl
    ld hl,(enx)
    call FREEAT             ; the far look
    call z,ESEPF
    pop de
    pop hl
    ret nz
    ld (enx),hl
    ld (enz),de
    call FREEAT             ; and the near one
    ret nz
    jp ESEPF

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
    jr nz,ENSP45
    ld (enx),hl             ; nor on top of a machine: and here it is asked
    ld (enz),de             ; about every one that is out, and nowhere is
    push hl                 ; where it is already
    push de
    ld hl,ESTATE+2*ESZ
    ld de,-ESZ
    ld bc,NENEMY*256
ENSP44
    ld a,(hl)
    dec a
    cp 1                    ; carry for one that is driving
    rl c
    add hl,de
    djnz ENSP44
    ld (iy+E_NEAR),c
    ld a,1
    ld (sepnew),a
    call ESEP
    ld a,0
    ld (sepnew),a
    ld (iy+E_NEAR),a
    pop de
    pop hl
    jr z,ENSP5
ENSP45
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
    call ENSTOP
    ld (iy+E_MODE),a
    ld (iy+E_TIM),a
    ld (iy+E_AVOID),a
    ld (iy+E_NEAR),a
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
    call ENTYPE
    ld de,7
    add hl,de
    ld d,(hl)               ; what it was worth
    ld e,0
    call ADDSCORE
; fall through

ENKILL                      ; it comes apart, whoever did it
    ld (iy+E_ALIVE),2
    ld (iy+E_BLAST),BLASTLEN
    ld (ix+1),K_WRECK
    ld a,14
    ld (sboom),a
    call ENSTOP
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
