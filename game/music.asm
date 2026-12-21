; ---------------------------------------------------------------------------
; music.asm -- the piece that plays wherever there is no engine to hear: the
; title, the briefing, the base, the roll.  In a sector the three voices of
; the AY are the engine, the gun and the blast, and there is no music.
;
; It is played off the clock: the interrupt that counts the fiftieths calls
; MUSTICK, so the tune keeps its time whatever the screen in front of it is
; doing.  That puts an AY write inside an interrupt, and the AY sits behind
; the same port as the keyboard -- which is why KEYSCAN holds the interrupt
; off for the length of its scan.
;
; A step is MUSSPEED fiftieths.  On a step each voice starts a note, lets
; the one it has ring, or stops; between steps a note that is sounding
; dies away towards the level its voice holds at.
; ---------------------------------------------------------------------------
MUSSPEED equ 7

MUSON                       ; from the top, on the next fiftieth
    xor a
    ld (musgo),a
    ld hl,0
    ld (musstep),hl         ; the step, and the bar
    ld (musvol),hl
    ld (musvol+2),a
    inc a
    ld (muscnt),a
    ld (musgo),a
    ret

MUSOFF                      ; and quiet, with the chip as the sector wants it
    xor a
    ld (musgo),a
    jp SNDINIT

; Called by the interrupt, which has saved AF and HL and nothing else.
MUSTICK
    push bc
    push de
    push ix
    ld hl,muscnt
    dec (hl)
    jp nz,MUSENV
    ld (hl),MUSSPEED
    ; --- a step: where the three voices' bars are ---
    ld a,(musbarn)
    ld e,a
    add a,a
    add a,e                 ; three bytes a bar of the tune
    ld e,a
    ld d,0
    ld ix,MUSORD
    add ix,de
    ld a,(ix+0)
    inc a
    jr nz,MUS1
    xor a                   ; the end: round again
    ld (musbarn),a
    ld ix,MUSORD
MUS1
    xor a                   ; the voice
MUS2
    push af
    ld l,(ix+0)             ; its bar: sixteen bytes each
    inc ix
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,(musstep)
    ld d,0
    add hl,de
    ld de,MUSBAR
    add hl,de
    ld a,(hl)
    or a
    jr z,MUS5               ; let it ring
    dec a
    jr nz,MUS3
    pop af                  ; stop it
    push af
    ld e,a
    ld d,0
    ld hl,musvol
    add hl,de
    ld (hl),0
    jr MUS5
MUS3
    dec a                   ; a note: A = semitones above C1
    ld b,0
MUS4
    cp 12
    jr c,MUS45
    sub 12
    inc b                   ; B = the octave
    jr MUS4
MUS45
    add a,a
    ld e,a
    ld d,0
    ld hl,MUSPER
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)               ; the period in the lowest octave
    inc b
    jr MUS47
MUS46
    srl d
    rr e                    ; and an octave up is half of it
MUS47
    djnz MUS46
    pop af
    push af
    push de
    add a,a                 ; registers 0,1 / 2,3 / 4,5
    ld d,a
    pop hl
    ld e,l
    push hl
    call MUSAY
    pop hl
    inc d
    ld e,h
    call MUSAY
    pop af                  ; which voice it was
    push af
    ld e,a
    ld d,0
    ld hl,MUSLOUD
    add hl,de
    ld a,(hl)
    ld hl,musvol
    add hl,de
    ld (hl),a               ; as loud as that voice starts
MUS5
    pop af
    inc a
    cp 3
    jr c,MUS2
    ld hl,musstep
    inc (hl)
    ld a,(hl)
    cp 16
    jr c,MUSENV
    ld (hl),0
    inc hl
    inc (hl)                ; the next bar
MUSENV
    ; --- every fiftieth: each voice dies away to where it holds ---
    ld d,7
    ld e,%00111000          ; three tones, no noise
    call MUSAY
    ld bc,#0300
MUE1
    ld hl,musvol
    ld e,c
    ld d,0
    add hl,de
    ld a,(hl)
    push hl
    ld hl,MUSHOLD
    add hl,de
    cp (hl)
    pop hl
    jr c,MUE2
    jr z,MUE2
    dec (hl)
MUE2
    ld e,(hl)
    ld a,c
    add a,8
    ld d,a
    push bc
    call MUSAY
    pop bc
    inc c
    djnz MUE1
    pop ix
    pop de
    pop bc
    ret

MUSAY                       ; D = register, E = value; BC is used
    ld b,#F4
    out (c),d
    ld bc,#F6C0
    out (c),c
    ld bc,#F600
    out (c),c
    ld b,#F4
    out (c),e
    ld bc,#F680
    out (c),c
    ld bc,#F600
    out (c),c
    ret

MUSLOUD defb 12,13,10       ; how loud a note starts: bass, lead, arpeggio
MUSHOLD defb 9,8,4          ; and what it dies away to

musgo   defb 0
muscnt  defb 1
musstep defb 0              ; the step in the bar ...
musbarn defb 0              ; ... and the bar: kept together
musvol  defb 0,0,0

    include "tune.inc"
