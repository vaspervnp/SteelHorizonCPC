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

    org #2000
LOADADR
    jp START

    include "vec3d.asm"
    include "line.asm"
    include "render.asm"
    include "cpc.asm"
    include "text.asm"
    include "cockpit.asm"
    include "flow.asm"
    include "world.asm"
    include "enemy.asm"
    include "shots.asm"
    include "hud.asm"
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
; only the sign matters and a byte multiply is a table lookup.  Dead astern
; has no side, so the dot product is looked at too: a target behind turns
; the same way as one a hair to the right.
; ---------------------------------------------------------------------------
BEARING
    ld b,1
    call VEC                ; the forward vector of that heading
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
    ld a,l
    ld (afx),a
    ld b,a
    ld a,(abz)
    ld c,a
    call SMUL8
    push hl
    ld hl,(vdz)
    sra h
    rr l
    ld a,l
    ld (afz),a
    ld b,a
    ld a,(abx)
    ld c,a
    call SMUL8
    pop de
    ex de,hl
    or a
    sbc hl,de               ; the cross product of forward with the target
    ld a,h
    or l
    jr z,BRDOT
    bit 7,h
    ld a,1
    ret z
    ld a,#FF
    ret
BRDOT                       ; dead ahead, or dead astern?
    ld a,(afx)
    ld b,a
    ld a,(abx)
    ld c,a
    call SMUL8
    push hl
    ld a,(afz)
    ld b,a
    ld a,(abz)
    ld c,a
    call SMUL8
    pop de
    add hl,de
    bit 7,h
    ld a,0
    ret z
    inc a
    ret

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
; The stick is one more row of the same matrix, already in this order.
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
    and %00011111
    ld c,a
    ld a,(KEYS+0)
    bit 0,a
    jr nz,IN1
    set I_UP,c
IN1
    bit 2,a
    jr nz,IN2
    set I_DOWN,c
IN2
    bit 1,a
    jr nz,IN3
    set I_RIGHT,c
IN3
    ld a,(KEYS+1)
    bit 0,a
    jr nz,IN4
    set I_LEFT,c
IN4
    ld a,(KEYS+5)
    bit 7,a
    jr nz,IN5
    set I_FIRE,c
IN5
    ld a,(KEYS+3)
    bit 3,a
    jr nz,IN6
    set I_PAUSE,c
IN6
    ld a,(KEYS+8)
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
    jr z,PL4
    cp %00000011
    jr z,PL4
    ld (pmove),a
    ld a,(camyaw)
    ld hl,ppage
    ld b,(hl)
    call VEC
    ld hl,(vdx)
    call SAR3               ; an eighth of the radius a tick
    ld (vdx),hl
    ld hl,(vdz)
    call SAR3
    ld (vdz),hl
    ld a,(pmove)
    bit I_DOWN,a
    jr z,PL3
    ld hl,(vdx)
    call NEG16
    ld (vdx),hl
    ld hl,(vdz)
    call NEG16
    ld (vdz),hl
PL3
    ; each axis on its own, so a wall met at an angle is slid along
    ld hl,(camx)
    ld de,(vdx)
    add hl,de
    ld de,(camz)
    call FREEAT
    jr nz,PL31
    ld (camx),hl
PL31
    ld hl,(camz)
    ld de,(vdz)
    add hl,de
    ex de,hl
    ld hl,(camx)
    call FREEAT
    jr nz,PL4
    ld (camz),de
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
    xor a                   ; S_MINE
    ld (fkind),a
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
; and on open ground.  HL and DE come back as they went in.
FREEAT
    push hl
    push de
    call INARENA
    jr c,FRA1
    ex de,hl
    call INARENA
    ex de,hl
    jr c,FRA1
    call OCCAT
    pop de
    pop hl
    ret
FRA1
    pop de
    pop hl
    or 1                    ; NZ: no
    ret

INARENA                     ; carry if HL is outside the fence
    ld a,h
    add a,ARENA/256
    cp 2*ARENA/256
    ccf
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
; ---------------------------------------------------------------------------
NSCEN   equ 10
OBJS
SCENDAT
    repeat NSCEN
    OBJ #FF,      K_SCENERY,  0,   0, 0, 1, 1,  1,  6, 0
    rend
SUPPLYDAT
    OBJ #FF,      K_SCENERY,  0,   0, 0, 1, 1,  1, 14, 0
BEACONDAT
    OBJ #FF,      K_SCENERY,  0,   0, 0, 1, 1,  3,  8, 0
ENEMYDAT
    repeat NENEMY
    OBJ #FF,      K_ENEMY,    0,   0, 0, 1, 2,  1,  3, 0
    rend
TURRETDAT
    OBJ #FF,      K_SCENERY,  0,   0, 0, 1, 2,  1,  8, 4
SHOTDAT
    repeat NSHOT
    OBJ #FF,      K_SHOT,     0,   0, 0, 1, 1,  1,  7, 1
    rend
    defb #FE

; --- state ----------------------------------------------------------------
vdx     defw 0
vdz     defw 0
adx     defw 0
adz     defw 0
abx     defb 0
abz     defb 0
afx     defb 0
afz     defb 0
smneg   defb 0
seed    defw #A55A
inp     defb 0
tcnt    defb 0              ; ticks played, which is what paces everything
lastf   defb 0              ; the clock when the last frame's ticks were played
pturn   defb 1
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
fkind   defb 0
flife   defb 0

; ---------------------------------------------------------------------------
START
    di
    ld sp,STACK
    call SCRINIT
    call SNDINIT
    call INTON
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
    jr GAME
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
    jr GAME

; ---------------------------------------------------------------------------
; One sector.  Returns A = 1 if the orders were carried out, 0 if you were
; not there at the end to say so, 2 if you gave it up.
; ---------------------------------------------------------------------------
SECTOR
    call SECSETUP
    call BOTHCLR            ; the briefing must not show through the hull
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
; fourth is for the sector itself: the supply post, the clock, the sound.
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
    ld a,(PENTAB+8)
    ld b,52
    ld c,188
    ld hl,T_PAUSED
    call PUTAT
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
    ld a,52
    ld (crx0),a
    ld a,82
    ld (crx1),a
    ld a,188
    ld (cry0),a
    ld a,193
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
