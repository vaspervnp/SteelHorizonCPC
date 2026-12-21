; ---------------------------------------------------------------------------
; cpc.asm -- the machine itself: screen, palette, keyboard, page flipping.
; No firmware and no interrupts; the gate array and the PPI are addressed
; directly, so all 64K is RAM and the timing is ours.
;
; Two screens, #C000 and #8000.  `lbase` says which one is being drawn into:
; #00 for #C000, #C0 for #8000, which is simply what to add to the high byte
; of an address out of ROWL and ROWH.
; ---------------------------------------------------------------------------

SETPAL                      ; sixteen pens and a border, straight to the gate array
    ld hl,PALETTE
    ld bc,#7F00
SP1
    out (c),c
    ld a,(hl)
    or #40
    out (c),a
    inc hl
    inc c
    ld a,c
    cp 16
    jr nz,SP1
    ld bc,#7F10             ; and the border
    out (c),c
    ld a,#54
    out (c),a
    ret

; --- clearing a screen -----------------------------------------------------
; With the stack pointer as the write head: two bytes a push, three
; microseconds a push, which is as fast as a Z80 can blank 16K.
CLS                         ; the whole 16K, for the two frames at the start
    ld (clssp),sp
    ld a,(lbase)
    or a
    ld a,#00                ; one past #C000, wrapped
    jr z,CLS1
    ld a,#C0                ; one past #8000
CLS1
    ld h,a
    ld l,0
    ld sp,hl
    ld hl,0
    ld d,h
    ld e,l
    ld b,h
    ld c,l
    ld a,64                 ; 64 times 128 pushes is 16384 bytes
CLSL
    repeat 42
    push hl
    push de
    push bc
    rend
    push hl
    push de
    dec a
    jp nz,CLSL
clssp equ $+1
    ld sp,0
    ret

; Only the rectangle that was drawn into needs clearing.  The stack pointer
; is the write head, so nothing inside may touch the stack -- and that
; includes the clock interrupt, which is held off for the length of one row
; and no longer.  The run of pushes is unrolled and entered part way down,
; so a short row still costs four microseconds for every two bytes.
CLSRECT                     ; the box (crx0,cry0) to (crx1,cry1), in the
    ld (clsbsp),sp          ; buffer lbase points at
    ld a,(cry0)
    ld c,a
    ld a,(cry1)
    sub c
    ret c
    inc a
    ld b,a                  ; how many rows
    ld a,(crx0)
    srl a                   ; two pixels to the byte
    ld e,a
    ld a,(crx1)
    srl a
    sub e
    ret c
    inc a                   ; how many bytes
    inc a
    srl a                   ; how many pushes, each of them two bytes
    ld d,a
    add a,a
    add a,e
    ld (clbend),a           ; one past the last byte, counted from the left
    ld a,40
    sub d
    ld l,a
    ld h,0
    ld de,CLRUN
    add hl,de
    ld (clbentry),hl        ; where to drop into the unrolled run
CLBR
    ld l,c
    ld h,ROWL/256
    ld a,(hl)
    inc h
    ld h,(hl)
    ld l,a
    ld a,(lbase)
    add a,h
    ld h,a
clbend equ $+1
    ld de,0
    add hl,de
    ld de,0
    di
    ld sp,hl
clbentry equ $+1
    jp CLRUN
CLRUN
    repeat 40
    push de
    rend
clsbsp equ $+1
    ld sp,0
    ei
    inc c
    djnz CLBR
    ret

crx0    defb 0
cry0    defb 0
crx1    defb 0
cry1    defb 0

; ---------------------------------------------------------------------------
; The frame's own clear.  Each row of characters remembers, per buffer, the
; span of columns that anything was drawn in -- every object folds the box it
; was drawn in into the rows it covers -- and only those spans are blanked.
; A scene seen through a slit is a wedge, wide at the horizon and narrow
; above and below, and a single rectangle round it is mostly black already.
;
; Eight lines of a character row sit 2K apart, so the address is looked up
; once a row and the seven lines under it are an add.
;
; The horizon never moves, so it is never redrawn: the one line it is on is
; "cleared" to the horizon's own colour instead of to black.
; ---------------------------------------------------------------------------
BANDRESET                   ; nothing is drawn anywhere, in either buffer
    ld hl,BANDS
    ld b,96
BRS1
    ld (hl),255
    inc hl
    ld (hl),0
    inc hl
    djnz BRS1
    ld hl,BANDS
    ld (bandc),hl           ; the table of the buffer at #C000 ...
    ld hl,BANDS+64
    ld (band8),hl           ; ... of the one at #8000 ...
    ld hl,BANDS+128
    ld (bandp),hl           ; ... and of the frame being worked out
    ld (flbt),hl
    ret

bandc   defw BANDS
band8   defw BANDS+64
bandp   defw BANDS+128
flbt    defw BANDS+128      ; the table a box is folded into just now

FLUSHBB                     ; fold the box just drawn in into the rows it covers
    ld a,(dnear)
    or a
    jr z,FLB1
    ld a,(clipx0)           ; cut by the near plane: it can be anywhere
    ld (fxmin),a
    ld a,(clipx1)
    ld (fxmax),a
    ld a,(clipy0)
    ld (fymin),a
    ld a,(clipy1)
    ld (fymax),a
FLB1
    ld bc,(fxmin)           ; C = the first column, B = the last
    ld a,b
    sub c
    ret c                   ; nothing was drawn
    ld de,(fymin)
    ld a,d
    sub e
    ret c
    srl c
    srl c                   ; four pixels to the word, which is what a push is
    srl b
    srl b
    ld a,e
    rrca
    rrca
    rrca
    and 31
    ld e,a                  ; the first row of characters
    ld a,d
    rrca
    rrca
    rrca
    and 31
    sub e
    inc a
    ld d,a                  ; and how many
    ld hl,(flbt)
    ld a,e
    add a,a
    add a,l
    ld l,a
FLB2
    ld a,c
    cp (hl)
    jr nc,FLB3
    ld (hl),a
FLB3
    inc l
    ld a,(hl)
    cp b
    jr nc,FLB4
    ld (hl),b
FLB4
    inc l
    dec d
    jr nz,FLB2
    ret

; This buffer's table says what was drawn in it two frames ago, and it is
; emptied as it is read.  The table of the frame that has just been worked
; out then becomes this buffer's -- that is what is about to be drawn in it
; -- and the emptied one is handed on to the next frame.
CLSBANDS                    ; blank what this buffer was drawn on last time
    ld a,(lbase)
    or a
    ld hl,bandc
    jr z,CBS0
    ld hl,band8
CBS0
    ld e,(hl)
    inc hl
    ld d,(hl)               ; DE = this buffer's table
    push de
    ld bc,(bandp)
    ld (hl),b
    dec hl
    ld (hl),c               ; the new frame's is this buffer's from now on
    ld (flbt),bc            ; and the sights will be folded into it
    ld (bandp),de
    pop hl
    ld a,(clipy0)
    rrca
    rrca
    rrca
    and 31
    ld c,a                  ; the first row of characters in the window
    ld a,(clipy1)
    rrca
    rrca
    rrca
    and 31
    sub c
    inc a
    ld b,a                  ; and how many
    ld a,c
    add a,a
    add a,l
    ld l,a
CBL
    ld e,(hl)               ; the first word drawn in
    ld (hl),255
    inc l
    ld d,(hl)               ; and the last
    ld (hl),0
    inc l
    ld a,d
    sub e
    jr c,CBN                ; nothing was
    inc a
    push hl
    push bc
    ld b,a                  ; B = how many pushes
    ld a,c
    add a,a
    add a,a
    add a,a                 ; the row's first scan line
    ld l,a
    ld h,ROWL/256
    ld a,(hl)
    inc h
    ld h,(hl)
    ld l,a
    ld a,(lbase)
    add a,h
    ld h,a
    ld a,d
    inc a
    add a,a                 ; one past the last byte: two bytes to the word
    ld e,a
    ld d,0
    add hl,de
    ld a,40
    sub b
    ld e,a
    ld ix,CLRUN2
    add ix,de               ; where to drop into the run
    ld a,(hzrow)
    cp c
    jr z,CBHZ
    ld b,8
    ld de,0
    call CB8
    jr CBD
CBHZ                        ; the row the horizon runs through
    ld a,(hzline)
    or a
    jr z,CBHZ1
    ld b,a
    ld de,0
    call CB8
CBHZ1
    ld b,1
    ld de,(hzfill)
    call CB8
    ld a,(hzline)
    ld b,a
    ld a,7
    sub b
    jr z,CBD
    ld b,a
    ld de,0
    call CB8
CBD
    pop bc
    pop hl
CBN
    inc c
    djnz CBL
    ret

; The stack pointer is the write head for the whole of a row of characters,
; eight lines at most, so the clock is held off for that long: under a
; millisecond and a half at the very widest, where the interrupts are more
; than three apart.  One that falls in it is taken late, not lost, and the
; one that counts the frame is known by being the sixth if it comes too late
; to see the flyback for itself.
CB8                         ; B lines from HL down, each entered at IX
    ld (cb8sp),sp
    di
CB8L
    ld sp,hl
    jp (ix)
CLRUN2
    repeat 40
    push de
    rend
    ld a,h
    add a,8
    ld h,a
    djnz CB8L
cb8sp equ $+1
    ld sp,0
    ei
    ret

hzrow   defb #FF            ; the character row the horizon is in, if any
hzline  defb 0              ; which of its eight lines
hzfill  defw #C0C0          ; and what that line is made of

; ---------------------------------------------------------------------------
; A clock.  The gate array interrupts 300 times a second, six to a frame of
; the display, and that is the only thing in the machine that says how long
; a frame took to draw -- which the game has to know, or it runs at whatever
; speed the scene happens to allow.
;
; The interrupt that falls inside the frame flyback is told apart from the
; other five by looking at the flyback bit, and that one counts the fiftieth
; of a second.  It also marks the one stretch of the frame in which nothing
; is being shown: see FLIPREQ.
; ---------------------------------------------------------------------------
INTON
    di
    ld a,#C3
    ld (#0038),a
    ld hl,ISR
    ld (#0039),hl
    xor a
    ld (flwait),a
    im 1
    ei
    ret

ISR
    push af                 ; the flags too: this lands between any two
    push hl                 ; instructions, a compare and its jump included
    ld hl,iphase
    inc (hl)
    ld a,#F5
    in a,(0)                ; port B of the PPI: bit 0 is the frame flyback
    rra
    jr c,ISR0
    ld a,(hl)
    cp 6
    jr c,ISR1               ; (and if it is never seen, six is a frame anyway)
ISR0
    xor a
    ld (hl),a               ; the first interrupt of the flyback
    ld (flwait),a           ; whatever was asked to be shown is about to be
    inc hl
    inc (hl)                ; and a fiftieth of a second has gone by
    ld a,(musgo)
    or a
    call nz,MUSTICK         ; which is also the tune's clock, when there is one
ISR1
    pop hl
    pop af
    ei
    ret

iphase  defb 0              ; interrupts since the flyback began
frames  defb 0
flwait  defb 0              ; a buffer has been asked for and is not free yet

; ---------------------------------------------------------------------------
; FLIPREQ -- show what was just drawn, and turn to the other buffer.
;
; The CRTC takes its new address at the top of the next frame, whenever it
; is told, so this does not wait.  What has to wait is the next thing that
; writes to the buffer that was on show, because until the display has
; finished with it, it still is.  It is free from the flyback after the
; request -- or at once, if the request was made inside the flyback, when
; nothing is being shown and the new address has not yet been taken.
; WAITFLIP is that wait, and the frame spends it doing the next frame's
; arithmetic instead of doing nothing.
; ---------------------------------------------------------------------------
FLIPREQ
    di
    call FLIP
    ld a,(iphase)
    or a
    jr z,FLR1               ; inside the flyback: the other buffer is free now
    ld a,1
FLR1
    ld (flwait),a
    ei
    ret

WAITFLIP
    ld a,(flwait)
    or a
    jr nz,WAITFLIP
    ret

; --- the keyboard, straight off the PPI ---------------------------------
; Only the rows that have a key the game uses on them are read.  Which those
; are depends on the keys that have been chosen: KROWSET makes the list.
KEYSCAN
    di                      ; the tune writes to the AY from the interrupt,
    ld bc,#F782             ; and the AY is behind this same port
    out (c),c
    ld bc,#F40E
    out (c),c
    ld bc,#F6C0
    out (c),c
    ld bc,#F600
    out (c),c
    ld bc,#F792             ; port A in, to read the row back
    out (c),c
    ld hl,KROWS
KSL
    ld a,(hl)
    or a
    jr z,KSX
    inc hl
    ld e,a
    and 15
    add a,KEYS&255
    ld c,a                  ; where that row is kept (KEYS does not straddle
    ld b,#F6                ; a page: see the assert below)
    out (c),e
    ld b,#F4
    in a,(c)
    ld b,KEYS>>8
    ld (bc),a
    jr KSL
KSX
    ld bc,#F782
    out (c),c
    ei
    ret

KROWS   defb #44,#48,#49,#40,#41,#43,#45,0,0,0,0     ; room for all ten

; KROWSET -- the rows to read, from the keys in KMAP: K's row, for the
; title, ESC's and the stick's always, and then whichever the six are on.
KROWSET
    ld hl,KROWS
    ld (hl),#44
    inc hl
    ld (hl),#48
    inc hl
    ld (hl),#49
    inc hl
    ld (hl),0
    ld de,KMAP
    ld b,6
KRS1
    ld a,(de)
    or #40
    ld c,a
    ld hl,KROWS
KRS2
    ld a,(hl)
    or a
    jr z,KRS3
    cp c
    jr z,KRS4
    inc hl
    jr KRS2
KRS3
    ld (hl),c               ; a row that is not being read yet
    inc hl
    ld (hl),0
KRS4
    inc de
    inc de
    djnz KRS1
    ret

; The six controls, in the order of the bits INPUT sets for them: forward,
; back, left, right, fire, pause.  Each is a row of the matrix and a mask.
KMAP    defb 0,#01, 0,#04, 1,#01, 0,#02, 5,#80, 3,#08

WAITVS                      ; hold until the frame flies back
    ld b,#F5
WVS
    in a,(c)
    rra
    jr nc,WVS
    ret

FLIP                        ; show what was drawn, and draw into the other one
    ld a,(lbase)
    xor #C0
    ld (lbase),a
    or a
    ld a,#30                ; now drawing into #8000, so show #C000
    jr nz,FL1
    ld a,#20                ; now drawing into #C000, so show #8000
FL1
    ld bc,#BC0C
    out (c),c
    ld b,#BD
    out (c),a
    ret

SCRINIT                     ; mode 0, no ROM in the way, both screens blank
    di
    ld bc,#7F8C
    out (c),c
    call SETPAL
    call MKROWS
    xor a
    ld (lbase),a
    call CLS
    ld a,#C0
    ld (lbase),a
    call CLS
    xor a
    ld (lbase),a
    call BANDRESET
    jp V3INIT

KEYS    defs 10,#FF
    assert (KEYS&255) < 246
