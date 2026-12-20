; ---------------------------------------------------------------------------
; sound.asm -- the AY sits behind the same PPI as the keyboard, so writing a
; register is the same little dance: put the number on port A, strobe, put
; the value on port A, strobe again.
;
; Channel A is the engine, and it speaks: it idles low, rises as you drive
; and rises further with a better engine, and runs rough when the hull is
; down to its last point.  B is the gun as noise -- and, when one of their
; shells is in the air, a two-note warning in the gaps.  C is the blast as
; noise, and a chirp for the supply post and a shell that rang off armour.
; ---------------------------------------------------------------------------
; AYSET writes a register only if what is going into it has changed since
; the last time, which most of the eleven have not, most of the time.
AYSET                       ; A = register, E = value
    ld c,a
    ld b,0
    ld hl,ayshadow
    add hl,bc
    ld a,(hl)
    cp e
    ret z
    ld (hl),e
    ld a,c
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
    ld hl,ayshadow
    ld b,11
SNI1
    ld (hl),#EE             ; nothing is known about what the chip holds
    inc hl
    djnz SNI1
    xor a
    ld (sfire),a
    ld (sboom),a
    ld (schirp),a
    ld hl,#0300
    ld (sengp),hl
; fall through

SNDOFF                      ; everything quiet
    ld bc,#F782
    out (c),c
    ld a,8
    ld e,0
    call AYSET
    ld a,9
    ld e,0
    call AYSET
    ld a,10
    ld e,0
    jp AYSET

SOUND
    ld bc,#F782
    out (c),c
    ; --- the engine: where its note is heading, and a quarter of the way ---
    ld hl,#0300             ; idling
    ld a,(pmove)
    or a
    jr z,SN0
    ld a,(ppage)            ; driving: higher, and higher still with the
    add a,a                 ; engine you have bought
    add a,a
    add a,a
    add a,a
    ld e,a
    ld d,0
    ld hl,#0220
    or a
    sbc hl,de
SN0
    ld de,(sengp)
    or a
    sbc hl,de               ; how far off the note it is
    call SAR2
    add hl,de
    ld (sengp),hl
    ld a,(plives)
    dec a
    jr nz,SN00
    ld a,(tcnt)             ; the last hull point: it misses
    and 8
    jr z,SN00
    ld de,#0040
    add hl,de
SN00
    push hl
    ld e,l
    xor a
    call AYSET
    pop hl
    ld e,h
    ld a,1
    call AYSET
    ld a,(pmove)
    or a
    ld e,6
    jr z,SN01
    ld e,9
SN01
    ld a,8
    call AYSET
    ; --- the mixer: what each channel is being this time ---
    ld d,%00001110          ; tone on A, noise on B and C
    ld a,(sfire)
    or a
    jr nz,SN1
    ld a,(eshots)
    or a
    jr z,SN1
    ld d,%00011100          ; nothing of yours firing, one of theirs flying:
SN1                         ; B is a tone, and warns
    ld a,(schirp)
    or a
    jr z,SN2
    ld a,d
    and %11111011           ; C is a tone too, while something chirps
    or %00100000
    ld d,a
SN2
    ld e,d
    ld a,7
    push de
    call AYSET
    pop de
    ; --- B: the gun, or the warning ---
    bit 4,d
    jr z,SN3
    ld a,(tcnt)
    and 8
    ld e,#60
    jr z,SN21
    ld e,#48
SN21
    ld a,2
    call AYSET
    ld a,3
    ld e,0
    call AYSET
    ld e,8
    jr SN4
SN3
    ld a,(sfire)
    or a
    jr z,SN31
    dec a
    ld (sfire),a
SN31
    add a,a
    add a,a
    ld e,a
SN4
    ld a,9
    call AYSET
    ; --- C: the blast, or a chirp ---
    ld a,(schirp)
    or a
    jr z,SN5
    dec a
    ld (schirp),a
    add a,a
    add a,a
    add a,#18
    ld e,a
    ld a,4
    call AYSET
    ld a,5
    ld e,0
    call AYSET
    ld e,11
    jr SN6
SN5
    ld a,(sboom)            ; one noise generator, so the blast has first claim
    or a
    ld e,3
    jr z,SN51
    ld e,26
    dec a
    ld (sboom),a
SN51
    push af
    ld a,6
    call AYSET
    pop af
    cp 15
    jr c,SN52
    ld a,15
SN52
    ld e,a
SN6
    ld a,10
    jp AYSET

ayshadow defs 11,#EE        ; what each register was last given
sfire   defb 0
sboom   defb 0
schirp  defb 0
sengp   defw #0300
