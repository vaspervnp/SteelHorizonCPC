; ---------------------------------------------------------------------------
; cpc.asm -- the machine itself: screen, palette, keyboard, page flipping.
; No firmware and no interrupts; the gate array and the PPI are addressed
; directly, so all 64K is RAM and the timing is ours.
;
; Two screens, #C000 and #8000.  `lbase` says which one is being drawn into:
; #00 for #C000, #C0 for #8000, which is simply what to add to the high byte
; of an address out of ROWTAB.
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

; Only the rows that were drawn into need clearing, and in a scene that sits
; around the horizon that is half the screen.  The stack pointer is the write
; head again, so nothing inside the loop may touch the stack.
; Only the rectangle that was drawn into needs clearing.  The stack pointer
; is the write head, so nothing inside may touch the stack; and the run of
; pushes is unrolled and entered part way down, so a short row still costs
; three microseconds for every two bytes instead of seven.
CLSRECT                     ; the box (crx0,cry0) to (crx1,cry1), in the
    ld (clsbsp),sp          ; buffer lbase points at
    ld a,(cry0)
    ld c,a
    ld a,(cry1)
    sub c
    jp c,CLBX
    inc a
    ld b,a                  ; how many rows
    ld a,(crx0)
    srl a                   ; two pixels to the byte
    ld e,a
    ld (clbx0),a
    ld a,(crx1)
    srl a
    sub e
    jp c,CLBX
    inc a                   ; how many bytes
    inc a
    srl a                   ; how many pushes, each of them two bytes
    ld (clbn),a
    add a,a
    ld (clbd),a
    ld a,(clbn)
    neg
    add a,40
    ld l,a
    ld h,0
    ld de,CLRUN
    add hl,de
    ld (clbentry),hl        ; where to drop into the unrolled run
CLBR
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
clbx0 equ $+1
    ld e,0
    ld d,0
    add hl,de               ; the first byte of the row
clbd equ $+1
    ld e,0
    ld d,0
    add hl,de               ; and one past the last
    ld sp,hl
    ld de,0
clbentry equ $+1
    ld hl,0
    jp (hl)
CLRUN
    repeat 40
    push de
    rend
    inc c
    djnz CLBR
CLBX
clsbsp equ $+1
    ld sp,0
    ret

clbn    defb 0
crx0    defb 0
cry0    defb 0
crx1    defb 0
cry1    defb 0

CLSBAND                     ; whatever this buffer was drawn on last time
    ld a,(lbase)
    or a
    ld hl,BAND
    jr z,CLB0
    ld de,4
    add hl,de
CLB0
    ld a,(hl)
    ld (cry0),a
    inc hl
    ld a,(hl)
    ld (cry1),a
    inc hl
    ld a,(hl)
    ld (crx0),a
    inc hl
    ld a,(hl)
    ld (crx1),a
    jp CLSRECT

SAVEBAND                    ; what this buffer will need clearing next time
    ld a,(lbase)
    or a
    ld hl,BAND
    jr z,SVB0
    ld de,4
    add hl,de
SVB0
    ld a,(fymin)
    ld (hl),a
    inc hl
    ld a,(fymax)
    ld (hl),a
    inc hl
    ld a,(fxmin)
    ld (hl),a
    inc hl
    ld a,(fxmax)
    ld (hl),a
    ret

BAND    defb 0,LH-1,0,LW-1,0,LH-1,0,LW-1

; --- the keyboard, straight off the PPI ---------------------------------
KEYSCAN
    ld bc,#F782             ; port A out, so the PSG can be told a register
    out (c),c
    ld bc,#F40E
    out (c),c
    ld bc,#F6C0
    out (c),c
    ld bc,#F600
    out (c),c
    ld bc,#F792             ; port A in, to read the row back
    out (c),c
    ld hl,KEYS
    ld a,#40
KSL
    ld b,#F6
    ld c,a
    out (c),c
    ld b,#F4
    in a,(c)
    ld (hl),a
    inc hl
    ld a,c
    inc a
    cp #4A
    jr nz,KSL
    ld bc,#F782
    out (c),c
    ret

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
    ret

KEYS    defs 10
