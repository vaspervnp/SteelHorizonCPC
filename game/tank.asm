; ---------------------------------------------------------------------------
; tank.asm -- a 3D tank battle on an Amstrad CPC, out of the tables in
; src/gen_tab3d.inc.  Mode 0, 160x200, two screens, no firmware.
;
;   cursor keys or the stick    turn, drive
;   space or fire               fire
;   P                           pause
;   ESC                         give the sector up
;
; Everything the game needs of trigonometry it takes from RSC: the tank's
; own step, the shells' flight, the enemies' heading -- all of them are one
; entry of the same table, read at a heading and added.
;
; The game runs on a clock, not on the frame.  The gate array's interrupt
; counts fiftieths of a second; however long a frame took to draw, that many
; ticks of the game are played before the next one is drawn.  A tick is
; cheap -- a few hundred microseconds -- so a slow frame costs smoothness and
; never speed: a shell crosses the plain in the same time whether there is
; one machine in front of you or three.
;
; And a frame is not held to a whole number of the display's frames.  Its
; picture is worked out as a list of lines while the last one is still
; waiting to be shown, and only the drawing waits for the buffer.
; ---------------------------------------------------------------------------

    include "ram.asm"

NENEMY  equ 3
NSHOT   equ 4               ; shells in the air at once, yours and theirs
ARENA   equ 3840            ; how far from the middle anything may drive
FENCE   equ 4096            ; and where the fence stands
TURNT   equ 3               ; ticks to a step of heading: a turn in 3.8 seconds

; The tables and the catalogue of shapes: thirty-two bytes of heights, which
; end on a page, sixteen pages of tables, and the shapes behind them -- 4893
; bytes that end three short of the second screen.
V3D_TABLES equ #6CE0

    org #2000
LOADADR
    jp START
; Where on the disc the roll of honour is kept: the sector's number, then its
; track.  Noughts, as assembled, mean there is no disc to keep it on; the
; tool that writes the disc fills them in, in the copy it puts there.
HISCLOC defb 0,0

    include "vec3d.asm"
    include "line.asm"
    include "render.asm"
    include "cpc.asm"
    include "fdc.asm"
    include "text.asm"
    include "cockpit.asm"
    include "flow.asm"
    include "world.asm"
    include "enemy.asm"
    include "shots.asm"
    include "hud.asm"
    include "music.asm"
    include "sound.asm"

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
    ld a,b
    xor c
    push af                 ; the sign of the answer
    ld a,b
    or a
    jp p,SM1
    neg
    ld b,a
SM1
    ld a,c
    or a
    jp p,SM2
    neg
    ld c,a
SM2
    QMUL8
    pop af
    ret p
NEG16
    xor a
    sub l
    ld l,a
    sbc a,a
    sub h
    ld h,a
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
    add a,a
    add a,a
    ld (brfwd),a            ; where that heading's forward vector is
    ld hl,(adx)
    ld de,(adz)
    ; Squeeze both down until each fits a signed byte, both by as much.  How
    ; much is read off the two top bytes with their signs folded out, rather
    ; than found by halving and looking.
    ld a,h
    rla
    sbc a,a
    xor h
    ld c,a
    ld a,d
    rla
    sbc a,a
    xor d
    or c
    jr nz,BRBIG
    ld a,l                  ; nine bits at the most: one halving, or none
    xor h
    ld c,a
    ld a,e
    xor d
    or c
    rla
    jr nc,BRFIT
    sra h
    rr l
    sra d
    rr e
    jr BRFIT
BRBIG
    cp 8
    jr nc,BRFAR
    sra h                   ; under eight cells: two halvings, three or four
    rr l
    sra d
    rr e
    sra h
    rr l
    sra d
    rr e
    cp 2
    jr c,BRFIT
    sra h
    rr l
    sra d
    rr e
    cp 4
    jr c,BRFIT
    sra h
    rr l
    sra d
    rr e
    jr BRFIT
BRFAR                       ; further: quicker to double it up to the top
    cp #40                  ; byte and take that
    jr nc,BRTOP
    add a,a
    add hl,hl
    ex de,hl
    add hl,hl
    ex de,hl
    jr BRFAR
BRTOP
    ld l,h
    ld e,d
BRFIT
    ld h,e
    ld (abx),hl             ; abx and abz
brfwd equ $+1
    ld hl,RSC               ; page one: the unit steps, cos then sin
    ld c,(hl)
    inc l
    ld b,(hl)
    inc l
    sra b
    rr c                    ; page one reaches 128, which a byte cannot
    ld a,(hl)
    inc l
    ld h,(hl)
    ld l,a
    sra h
    rr l
    ld h,c
    ld (afx),hl             ; afx and afz
    ld b,l
    ld a,(abz)
    ld c,a
    call SMUL8
    push hl
    ld a,(afz)
    ld b,a
    ld a,(abx)
    ld c,a
    call SMUL8
    pop de
    ex de,hl
    or a
    sbc hl,de               ; the cross product of forward with the target:
    ld (brc),hl             ; the sine of how far the heading is PAST it
    ; A heading is one of 64, so the target is hardly ever exactly on one:
    ; turned by the sign alone, a machine would rock a step either side of
    ; it for ever and never once be facing it.  So there is a dead band,
    ; three degrees or so, which is more than half a step: about five times
    ; the target's longer side, the forward vector being 64 long.
    ld a,(abx)
    or a
    jp p,BRM1
    neg
BRM1
    ld b,a
    ld a,(abz)
    or a
    jp p,BRM2
    neg
BRM2
    cp b
    jr nc,BRM3
    ld a,(afx)              ; it lies more to one side: do the x's agree?
    ld hl,abx
    xor (hl)
    ld c,a
    ld a,b
    jr BRM4
BRM3
    ld b,a
    ld a,(afz)              ; more ahead or behind: do the z's?
    ld hl,abz
    xor (hl)
    ld c,a
    ld a,b
BRM4                        ; A = the longer side, C bit 7 set if it is behind
    ld l,a
    ld h,0
    ld d,h
    ld e,l
    add hl,hl
    add hl,hl
    add hl,de
    ex de,hl
    ld hl,(brc)
    call ABSHL
    or a
    sbc hl,de
    jr c,BRM5
    ld a,(brc+1)
    rla
    ld a,#FF
    ret nc                  ; past it: turn back down
    ld a,1
    ret
BRM5
    bit 7,c
    ld a,0
    ret z                   ; dead ahead, near enough: hold
    inc a                   ; dead astern has no side: come about
    ret

brc     defw 0

; ---------------------------------------------------------------------------
; RAND -- a sixteen bit shift register, good enough to scatter tanks with.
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
; PLOT -- one pixel, for the panel and the scanner.
;   in   B = x, C = y, A = pen mask
; UNPLOT puts the same pixel back to black.
; ---------------------------------------------------------------------------
PLADDR                      ; B = x, C = y -> HL = the byte, A = which half
    ld l,c
    ld h,ROWL/256
    ld a,(hl)
    inc h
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
    jr nc,PLA1
    ld a,#55
PLA1
    add hl,de
    ret

PLOT
    ld (plpen),a
    call PLADDR
plpen equ $+1
    and 0
    or (hl)
    ld (hl),a
    ret

UNPLOT
    call PLADDR
    cpl
    and (hl)
    ld (hl),a
    ret

; ---------------------------------------------------------------------------
; INPUT -- the keys and the stick, folded into one byte, a bit a control.
; The stick is one more row of the same matrix, already in this order; the
; keys are whichever six have been chosen, in KMAP.
; ---------------------------------------------------------------------------
I_UP    equ 0
I_DOWN  equ 1
I_LEFT  equ 2
I_RIGHT equ 3
I_FIRE  equ 4
I_PAUSE equ 5
I_QUIT  equ 6

INPUT
    call KEYSCAN
    ld a,(KEYS+9)
    cpl
    and %00111111
    ld c,a
    bit 5,c                 ; either of the stick's two buttons is the trigger
    jr z,IN0
    res 5,c
    set I_FIRE,c
IN0
    ld hl,KMAP
    ld b,1                  ; the bit this control sets
IN1
    ld a,(hl)
    inc hl
    add a,KEYS&255
    ld e,a
    ld d,KEYS>>8
    ld a,(de)
    and (hl)
    inc hl
    jr nz,IN2               ; a key that is up reads as a one
    ld a,c
    or b
    ld c,a
IN2
    sla b
    bit 6,b
    jr z,IN1                ; six of them
    ld a,(KEYS+8)           ; ESC is not one that can be chosen
    bit 2,a
    jr nz,IN7
    set I_QUIT,c
IN7
    ld a,c
    ld (inp),a
    ret

; ---------------------------------------------------------------------------
; The player, one tick of him.
; ---------------------------------------------------------------------------
PLAYER
    ld hl,pcool
    ld a,(hl)
    or a
    jr z,PL0
    dec (hl)
PL0
    ld hl,pflash
    ld a,(hl)
    or a
    jr z,PL00
    dec (hl)
PL00
    ; --- turning: a step of heading every few ticks, the first at once ---
    ld a,(inp)
    and %00001100
    jr z,PLT0
    cp %00001100
    jr z,PLT0               ; both at once is neither
    ld hl,pturn
    dec (hl)
    jr nz,PL2
    ld (hl),TURNT
    bit I_LEFT,a
    ld a,(camyaw)
    jr z,PLT1
    dec a
    dec a
PLT1
    inc a
    and 63
    ld (camyaw),a
    ld (mcam),a
    jr PL2
PLT0
    ld a,1
    ld (pturn),a
PL2
    ; --- driving ---
    xor a
    ld (pmove),a
    ld a,(inp)
    and %00000011
    jp z,PL4
    cp %00000011
    jp z,PL4
    ld (pmove),a
    ; The step belongs to the heading and to which way you are going, and
    ; you hold both for many ticks at a time: so it is worked out when one
    ; of them changes, and kept.
    rrca
    rrca                    ; forward #40, back #80: never nought
    ld hl,camyaw
    or (hl)
    ld hl,pstepk
    cp (hl)
    jr z,PL3
    ld (hl),a
    ld a,(camyaw)
    ld hl,ppage
    ld b,(hl)
    call VEC
    ld hl,(vdx)
    call SAR3               ; an eighth of the radius a tick
    ld (psx),hl
    ld hl,(vdz)
    call SAR3
    ld (psz),hl
    ld a,(pmove)
    bit I_DOWN,a
    jr z,PL3
    ld hl,(psx)
    call NEG16
    ld (psx),hl
    ld hl,(psz)
    call NEG16
    ld (psz),hl
PL3
    ; Each axis on its own, so a wall met at an angle is slid along.  A
    ; step is less than half a cell, so the map is only asked when the low
    ; byte's top bit says a half-cell has been left: one tick in four.
    ld hl,(camx)
    ld de,(psx)
    add hl,de
    ld a,(camx)
    xor l
    rla
    jr nc,PL31
    ld de,(camz)
    call FREEAT
    jr z,PL31
    ld hl,(camx)
PL31
    ld (pnx),hl
    ld hl,(camz)
    ld de,(psz)
    add hl,de
    ld a,(camz)
    xor l
    rla
    ex de,hl
    ld hl,(pnx)             ; HL, DE = where that would put you
    jr nc,PL32
    call FREEAT
    jr z,PL32
    ld de,(camz)
PL32
    ld (pnz),de
    ; and a machine is as solid as a wall: the whole step if it may be
    ; taken, or else whichever half of it may
    call MEETS
    jr z,PL33
    ld hl,(pnx)
    ld de,(camz)
    ld (pnz),de
    call MEETS
    jr z,PL33
    ld hl,(camx)
    ld (pnx),hl
    ld de,(psz)
    ld hl,(camz)
    add hl,de
    ex de,hl
    ld hl,(camx)
    call FREEAT
    jr nz,PL4
    ld (pnz),de
    call MEETS
    jr nz,PL4
PL33
    ld hl,(pnx)
    ld (camx),hl
    ld hl,(pnz)
    ld (camz),hl
PL4
    ld a,(inp)
    bit I_FIRE,a
    ret z
; fall through

FIRE
    ld a,(pcool)
    or a
    ret nz
    ld a,(pgun)
    ld (pcool),a
    ld a,4
    ld (sfire),a
    ld hl,(camx)
    ld (fx),hl
    ld hl,(camz)
    ld (fz),hl
    ld a,(camyaw)
    ld (fyaw),a
    ld a,(pshell)
    ld (flife),a
    xor a                   ; S_MINE, and nobody's but yours
    ld (fkind),a
    ld (fown),a
    jp SPAWNSHOT

SAR3
    sra h
    rr l
SAR2
    sra h
    rr l
    sra h
    rr l
    ret

; FREEAT -- may something stand at (HL, DE)?  Z if it may: inside the fence
; and on open ground.  HL and DE come back as they went in: the map is read
; here as OCCAT reads it, but through BC, so that neither has to be saved.
FREEAT
    ld a,h
    add a,ARENA/256
    cp 2*ARENA/256
    jr nc,FRA1              ; outside the fence
    ld a,d
    add a,ARENA/256
    cp 2*ARENA/256
    jr nc,FRA1
    ld a,l
    add a,a                 ; the half-cell is the top bit of the low byte
    ld a,h
    adc a,a
    add a,32                ; the map starts sixteen cells west of the middle
    and 63
    ld c,a                  ; C = the column
    ld a,e
    add a,a
    ld a,d
    adc a,a
    add a,32                ; A = the row
    rrca
    rrca                    ; times 64: its low two bits go to the top
    ld b,a
    and #C0
    or c
    ld c,a
    ld a,b
    and #0F
    or OCC/256
    ld b,a
    ld a,(bc)
    or a
    ret
FRA1
    or 1                    ; NZ: no
    ret

PHIT                        ; the player has been struck, A = how hard
    ld b,a
    xor a
    ld (pclean),a
    ld a,40
    ld (pflash),a
    ld a,12
    ld (sboom),a
    ld a,(plives)
    sub b
    jr nc,PH1
    xor a
PH1
    ld (plives),a
    ret

; ---------------------------------------------------------------------------
; The objects.  Scenery that each sector scatters for itself, then the things
; the game moves: the supply post and the beacon, the machines and the
; Dreadnought's turret, and the shells.
;
; They are kept below the program, where nothing has a first value, so what
; each starts as is written out when the game does: no shape, its kind, and
; the size and pen of whatever it is going to be.  The rest is nought.
; ---------------------------------------------------------------------------
NSCEN   equ 10
    RAM
OBJS
SCENDAT     defs NSCEN*OBJSZ
SUPPLYDAT   defs OBJSZ
BEACONDAT   defs OBJSZ
ENEMYDAT    defs NENEMY*OBJSZ
TURRETDAT   defs OBJSZ
SHOTDAT     defs NSHOT*OBJSZ
            defs 1          ; and the mark that ends the list
    ENDRAM

; how many of a kind; then the kind, half-width, half-depth, height, pen, base
OBJKINDS
    defb NSCEN,  K_SCENERY, 1, 1, 1,  6, 0
    defb 1,      K_SCENERY, 1, 1, 1, 14, 0     ; the supply post
    defb 1,      K_SCENERY, 1, 1, 3,  8, 0     ; the beacon
    defb NENEMY, K_ENEMY,   1, 2, 1,  3, 0
    defb 1,      K_SCENERY, 1, 2, 1,  8, 4     ; the Dreadnought's turret
    defb NSHOT,  K_SHOT,    1, 1, 1,  7, 1
    defb 0

RAMINIT
    ld hl,RAMVARS           ; everything kept down there starts as nought
    ld de,RAMVARS+1
    ld bc,RAMTOP-RAMVARS-1
    ld (hl),0
    ldir
    ld hl,OBJKINDS
    ld de,OBJS
RI1
    ld a,(hl)
    or a
    jr z,RI9
    ld b,a
    inc hl
RI2
    push hl
    ld c,6                  ; so that six LDIs leave B alone
    ld a,#FF
    ld (de),a               ; no shape yet
    inc de
    ldi                     ; its kind
    inc de                  ; where it is and which way it faces: nought
    inc de
    inc de
    inc de
    inc de
    ldi
    ldi
    ldi
    ldi
    ldi
    pop hl
    djnz RI2
    ld c,6
    add hl,bc
    jr RI1
RI9
    ld a,#FE
    ld (de),a
    ret

; --- state ----------------------------------------------------------------
vdx     defw 0
vdz     defw 0
adx     defw 0
adz     defw 0
abx     defb 0
abz     defb 0
afx     defb 0
afz     defb 0
seed    defw #A55A
inp     defb 0
tcnt    defb 0              ; ticks played, which is what paces everything
lastf   defb 0              ; the clock when the last frame's ticks were played
pturn   defb 1
pstepk  defb 0              ; which heading and gear the step below is for
psx     defw 0
psz     defw 0
pmove   defb 0
pcool   defb 0
pflash  defb 0
plives  defb 4
pmaxl   defb 4
pgun    defb 56
ppage   defb 2
pshell  defb 40
score   defw 0
fx      defw 0
fz      defw 0
fyaw    defb 0
pnx     defw 0              ; where the step being tried would put you
pnz     defw 0
fkind   defb 0
fown    defb 0              ; which machine is firing, from one; nought is you
flife   defb 0

; ---------------------------------------------------------------------------
START
    di
    ld sp,STACK
    ld hl,HULLHI            ; the hull's picture, from where it was loaded
    ld de,HULLPK            ; to where it is kept
    ld bc,HULLEND-HULLPK
    ldir
    call RAMINIT
    call SCRINIT
    call SNDINIT
    call INTON
    call HISLOAD            ; the roll, if this came off a disc that has one
GAME
    call MUSON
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
    call MUSOFF             ; in the sector the AY is the engine and the gun
    call SECTOR
    push af
    call MUSON
    pop af
    or a
    jr z,GMDEAD
    cp 2
    jr z,GAME               ; given up: back to the title
    call DEBRIEF
    ld a,(msec)
    inc a
    ld (msec),a
    cp NMISSION
    jr c,GMBASE
    ld hl,T_WON
    call ENDSCR
    call HISCORE
    jp GAME
GMBASE
    call BASE
    jr GMLOOP
GMDEAD
    ld hl,T_OVER
    ld a,(objfail)
    or a
    jr z,GMD1
    ld hl,T_FELL
GMD1
    call ENDSCR
    call HISCORE
    jp GAME

; ---------------------------------------------------------------------------
; One sector.  Returns A = 1 if the orders were carried out, 0 if you were
; not there at the end to say so, 2 if you gave it up.
; ---------------------------------------------------------------------------
SECTOR
    call BOTHCLR            ; the briefing must not show through the slit
    call HULL               ; unpacked in the map, so before there is one
    call SECSETUP
    call PANELNEW
    xor a
    ld (lbase),a
    call COCKPIT
    ld a,#C0
    ld (lbase),a
    call COCKPIT
    xor a
    ld (lbase),a
    ld a,(frames)
    ld (lastf),a
GLOOP
    ; --- the first half: the game, and the next picture as a list of lines.
    ; None of it touches the screen, so it does not wait for the buffer.
    call INPUT
    ld a,(inp)
    bit I_QUIT,a
    jr nz,GQUIT
    bit I_PAUSE,a
    call nz,PAUSE
    ; however long the last frame took, play that much of the game
    ld hl,frames
    ld a,(lastf)
    ld b,a
    ld a,(hl)
    ld (lastf),a
    sub b
    jr nz,GL1
    inc a                   ; never none at all
GL1
    cp 9
    jr c,GL2
    ld a,8                  ; and never a lurch
GL2
    ld b,a
GL3
    push bc
    call TICK
    pop bc
    ld a,(gover)
    or a
    jr nz,GL4
    djnz GL3
GL4
    call VIEW
    ; --- the second half: pixels, once the buffer is no longer on show
    call WAITFLIP
    call CLSBANDS
    call DLPLAY
    call HUD
    call FLIPREQ
    ld a,(gover)
    or a
    jp z,GLOOP
    cp 1
    jr z,GWON
    xor a
    jr GEND
GWON
    ld a,1
GEND
    push af
    call SNDOFF
    call WAITFLIP           ; leave the buffers as the still screens expect
    pop af
    ret
GQUIT
    call SNDOFF
    call WAITFLIP
    ld a,2
    ret

; ---------------------------------------------------------------------------
; TICK -- a fiftieth of a second of the game.
;
; Not everything happens every tick.  You move on all of them; the machines
; move on the even ones and the shells on the odd ones, twice as far, which
; halves what a tick costs and cannot be seen at twenty-five frames a second.
; One machine does its thinking on each of three ticks in four, and the
; fourth is for the sector itself: the supply post, the clock, the sound,
; and which machines have come near each other.
; ---------------------------------------------------------------------------
TICK
    ld hl,tcnt
    inc (hl)
    call PLAYER
    ld a,(tcnt)
    rra
    jr c,TK1
    call ENMOVE
    jr TK2
TK1
    call SHOTS
TK2
    ld a,(tcnt)
    and 3
    cp 3
    jp nz,ENTHINK           ; A = which machine
    call ENNEAR
    call WORLD
    call SOUND
    ld a,(plives)
    or a
    jr nz,TK3
    ld a,2                  ; destroyed
    ld (gover),a
    ret
TK3
    jp OBJCHK

; ---------------------------------------------------------------------------
; PAUSE -- hold everything until P is let go and pressed again.
; ---------------------------------------------------------------------------
T_PAUSED defb "PAUSED",0

PAUSE
    call SNDOFF
    ld a,(lbase)            ; write on the buffer that is on show
    xor #C0
    ld (lbase),a
    call PUTI               ; across the top of the scanner, which puts
    defb 8,115,144          ; its own dots back
    defw T_PAUSED
PAU1
    call INPUT
    ld a,(inp)
    bit I_PAUSE,a
    jr nz,PAU1
PAU2
    call INPUT
    ld a,(inp)
    bit I_QUIT,a
    jr nz,PAU4
    bit I_PAUSE,a
    jr z,PAU2
PAU3
    call INPUT
    ld a,(inp)
    bit I_PAUSE,a
    jr nz,PAU3
PAU4
    ld a,114
    ld (crx0),a
    ld a,145
    ld (crx1),a
    ld a,144
    ld (cry0),a
    ld a,148
    ld (cry1),a
    call CLSRECT
    ld a,(lbase)
    xor #C0
    ld (lbase),a
    ld a,(frames)           ; the clock did not stop; the game did
    ld (lastf),a
    ret

; ---------------------------------------------------------------------------
; SECSETUP -- everything a sector starts with.
; ---------------------------------------------------------------------------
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
    ld (gover),a
    ld (objfail),a
    ld (tcnt),a
    ld (pstepk),a           ; the engine may have changed: no step is kept
    ld a,1
    ld (pclean),a
    ld (pturn),a
    ; what the upgrades bought
    ld a,(upg)
    ld e,a
    ld d,0
    ld hl,UPARMOUR
    add hl,de
    ld a,(hl)
    ld (plives),a
    ld (pmaxl),a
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
    ld a,(objpar)           ; a timed sector counts its seconds down
    ld (objsec),a
    xor a
    ld (objtick),a
    call SECGEN             ; the ground, and what stands on it
    call ENINIT
    jp SHINIT

; ---------------------------------------------------------------------------
; OBJCHK -- have the orders been carried out?  Sets (gover) to 1 if so.
; ---------------------------------------------------------------------------
OBJCHK
    ld a,(objkind)
    cp OB_SURVIVE
    jr z,OBCS
    cp OB_DEFEND
    jr z,OBCS
    cp OB_HUNT
    jr z,OBCH
    ld a,(objpar)           ; CLEAR: enough of them destroyed
    ld hl,objk
    cp (hl)
    jr z,OBCDONE
    jr c,OBCDONE
    ret
OBCS
    ld hl,objtick           ; SURVIVE and DEFEND: long enough
    ld a,(hl)
    add a,4                 ; this is looked at one tick in four
    ld (hl),a
    cp 50
    ret c
    sub 50                  ; a second has gone by
    ld (hl),a
    ld hl,objsec
    dec (hl)
    ret nz
    jr OBCDONE
OBCH
    ld a,(ehunt)            ; HUNT: the marked one is gone
    cp 2
    ret nz
OBCDONE
    ld a,1
    ld (gover),a
    ret

objkind defb 0
objpar  defb 0
objmax  defb 0
objt1   defb 0
objt2   defb 0
objk    defb 0
objsec  defb 0
objtick defb 0
objfail defb 0              ; the beacon fell: that is how the sector was lost
gover   defb 0              ; 0 playing, 1 the orders are carried out, 2 lost

; --- how much of the room under the stack has been taken, and where the ----
; --- program stops: the tables start at V3D_TABLES --------------------------
RAMTOP  equ ramat
    assert RAMTOP <= RAMLIM
CODEEND
    assert CODEEND <= V3D_TABLES

; --- and last, what is kept at HULLAT and loaded at HULLHI ------------------
    org HULLAT,HULLHI
    include "hull.inc"
HULLEND
    assert HULLEND <= RAMVARS
