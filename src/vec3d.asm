; ---------------------------------------------------------------------------
; vec3d.asm -- the runtime that reads the tables in gen_tab3d.inc
;
; Nothing here multiplies in a loop and nothing here divides.  A frame's work
; is: one rotation per object (two multiplies and two adds, from SC), then the
; footprint straight out of RSC, then one reciprocal per vertex (one multiply
; and a shift, from NRM/RCPF/RCPS).  The tables carry the trigonometry.
;
; Conventions
;   units      1 cell = 256, half a cell = 128
;   headings   0..63, a turn of 5.625 degrees each, mask with 63
;   axes       x right, y up, z forward; heading 0 looks down +z
;   16-bit     signed throughout, two's complement
;   24-bit     C:HL, L low, H middle, C high
; ---------------------------------------------------------------------------

; ---------------------------------------------------------------------------
; QMUL8 -- B times C, both unsigned, into HL.  B and C come out untouched.
;
; a*b = f(a+b) - f(|a-b|) with f(n) = n*n/4.  The sum needs nine bits, so the
; quarter-square table is two pages and the ninth bit is the carry out of the
; add -- which lands in the page number for free.
;
; It is a macro and not a subroutine because MULS calls it twice and nothing
; else calls it at all: inlined, the two halves of a 16 by 8 keep their
; operands in registers and the call and return go away.
; ---------------------------------------------------------------------------
    macro QMUL8
    ld a,b
    add a,c
    ld l,a
    ld a,QSQL/256
    adc a,0                 ; the ninth bit of the sum picks the page
    ld h,a
    ld e,(hl)
    inc h
    inc h                   ; QSQH sits exactly two pages above QSQL
    ld d,(hl)               ; DE = f(a+b)
    ld a,b
    sub c
    jr nc,@qm8d
    neg
@qm8d
    ld l,a
    ld h,QSQL/256
    ld a,(hl)
    inc h
    inc h
    ld h,(hl)
    ld l,a                  ; HL = f(|a-b|)
    ex de,hl
    or a
    sbc hl,de
    mend

; MUL8 -- the macro with a ret on it, for anything that wants to call it.
MUL8
    QMUL8
    ret

; ---------------------------------------------------------------------------
; MULS -- DE signed sixteen times A unsigned eight, into C:HL.
; ---------------------------------------------------------------------------
MULS
    ld c,a                  ; the multiplier stays in C the whole way
    xor a
    ld (v3neg),a
    bit 7,d
    jr z,MULSP
    dec a
    ld (v3neg),a            ; remember to flip the answer
    ld a,e
    cpl
    ld e,a
    ld a,d
    cpl
    ld d,a
    inc de
MULSP
    push de
    ld b,e
    QMUL8                   ; HL = low byte of x times m
    pop de
    push hl
    ld b,d
    QMUL8                   ; HL = high byte of x times m
    pop de
    ld a,d
    add a,l
    ld d,a                  ; middle
    ld a,h
    adc a,0
    ld c,a                  ; high
    ld h,d
    ld l,e
    ld a,(v3neg)
    or a
    ret z
; fall through

; ---------------------------------------------------------------------------
; NEG24 -- negate C:HL in place.
; ---------------------------------------------------------------------------
NEG24
    ld a,l
    cpl
    ld l,a
    ld a,h
    cpl
    ld h,a
    ld a,c
    cpl
    ld c,a
    inc l
    ret nz
    inc h
    ret nz
    inc c
    ret

; ---------------------------------------------------------------------------
; MULW -- DE signed sixteen times the signed word at HL, into C:HL.
; The factor comes from SC, where nothing is bigger than 255 in magnitude --
; that is the whole reason SC is scaled by 255 and not by 256.
; ---------------------------------------------------------------------------
MULW
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld b,0
    bit 7,h
    jr z,MULWP
    neg                     ; the low byte of -k is 256-k, so this is k
    ld b,1
MULWP
    push bc
    call MULS
    pop af                  ; A takes what was in B
    or a
    ret z
    jp NEG24

; ---------------------------------------------------------------------------
; ACCADD -- v3acc (three bytes) += C:HL.
; ---------------------------------------------------------------------------
ACCADD
    ld a,(v3acc)
    add a,l
    ld (v3acc),a
    ld a,(v3acc+1)
    adc a,h
    ld (v3acc+1),a
    ld a,(v3acc+2)
    adc a,c
    ld (v3acc+2),a
    ret

; ---------------------------------------------------------------------------
; ACCRS8 -- HL = (v3acc + 128) >> 8, rounded, arithmetic.
; ---------------------------------------------------------------------------
ACCRS8
    ld a,(v3acc)
    add a,128
    ld a,(v3acc+1)
    adc a,0
    ld l,a
    ld a,(v3acc+2)
    adc a,0
    ld h,a
    ret

; ---------------------------------------------------------------------------
; UN255 -- HL += HL>>8, which undoes the 255/256 that SC is scaled by.
; Twice per object, not once per vertex.
; ---------------------------------------------------------------------------
UN255
    ld a,h
    ld e,a
    rla
    sbc a,a
    ld d,a                  ; DE = H sign-extended, which is HL>>8
    add hl,de
    ret

; ---------------------------------------------------------------------------
; ROTXZ -- rotate a position into camera space.
;   in   DE = dx, BC = dz, A = heading
;   out  (v3ox), (v3oz)
;
; Each coordinate is two multiplies accumulated at 24 bits and shifted ONCE.
; Shifting the two products separately costs two units of depth, and two units
; of depth is a pixel when the thing is close.
; ---------------------------------------------------------------------------
ROTXZ
    add a,a
    add a,a
    ld l,a
    ld h,SC/256
    ld (v3sc),hl
    ld (v3dx),de
    ld (v3dz),bc
    ; ox = dx*cos - dz*sin
    call MULW
    ld (v3acc),hl
    ld a,c
    ld (v3acc+2),a
    ld hl,(v3sc)
    inc l
    inc l
    ld de,(v3dz)
    call MULW
    call NEG24
    call ACCADD
    call ACCRS8
    call UN255
    ld (v3ox),hl
    ; oz = dx*sin + dz*cos
    ld hl,(v3sc)
    inc l
    inc l
    ld de,(v3dx)
    call MULW
    ld (v3acc),hl
    ld a,c
    ld (v3acc+2),a
    ld hl,(v3sc)
    ld de,(v3dz)
    call MULW
    call ACCADD
    call ACCRS8
    call UN255
    ld (v3oz),hl
    ret

; ---------------------------------------------------------------------------
; FOOTQ -- the four corners of a rectangular footprint.
;   in   A = heading, B = half-width in half-cells 1..8, C = half-depth 1..8
;   out  v3foot, four (x,z) pairs
;
; No multiply and no trigonometry: the two basis vectors ARE two entries of
; RSC, one of them read swapped and negated, and the corners are their sums.
; ---------------------------------------------------------------------------
FOOTQ
    add a,a
    add a,a
    ld (v3off),a
    ld l,a
    ld a,RSC/256
    add a,b
    dec a                   ; one page per radius: page = RSC + r - 1
    ld h,a
    ld e,(hl)
    inc l
    ld d,(hl)
    inc l
    ld (v3ax),de
    ld e,(hl)
    inc l
    ld d,(hl)
    ld (v3az),de
    ld a,(v3off)
    ld l,a
    ld a,RSC/256
    add a,c
    dec a
    ld h,a
    ld e,(hl)
    inc l
    ld d,(hl)
    inc l
    ld (v3bz),de            ; the cos field of B is its z
    ld e,(hl)
    inc l
    ld d,(hl)
    ld a,e
    cpl
    ld e,a
    ld a,d
    cpl
    ld d,a
    inc de
    ld (v3bx),de            ; and minus its sin field is its x
    ; corner 1 = A+B, corner 3 = -(A+B), corner 2 = A-B, corner 0 = -(A-B)
    ld hl,(v3ax)
    ld de,(v3bx)
    add hl,de
    ld (v3foot+4),hl
    call V3NEGHL
    ld (v3foot+12),hl
    ld hl,(v3az)
    ld de,(v3bz)
    add hl,de
    ld (v3foot+6),hl
    call V3NEGHL
    ld (v3foot+14),hl
    ld hl,(v3ax)
    ld de,(v3bx)
    or a
    sbc hl,de
    ld (v3foot+8),hl
    call V3NEGHL
    ld (v3foot+0),hl
    ld hl,(v3az)
    ld de,(v3bz)
    or a
    sbc hl,de
    ld (v3foot+10),hl
    call V3NEGHL
    ld (v3foot+2),hl
    ret

V3NEGHL
    ld a,l
    cpl
    ld l,a
    ld a,h
    cpl
    ld h,a
    inc hl
    ret

; ---------------------------------------------------------------------------
; FOOTN -- the corners of a regular n-gon footprint.
;   in   A = heading, B = radius in half-cells 1..8, C = n (3,4,6,8,16),
;        HL -> the phase list for that n
;   out  v3foot, n (x,z) pairs
;
; Still no table of its own: vertex i is RSC at heading (phase[i] - yaw), read
; sin-field-first.  A sixteen-sided drum costs the same per corner as a box.
; ---------------------------------------------------------------------------
FOOTN
    ld (v3off),a
    ld a,RSC/256
    add a,b
    dec a
    ld (v3pg),a
    ld de,v3foot
FOOTNL
    ld a,(hl)               ; phase
    inc hl
    push hl
    ld b,a
    ld a,(v3off)
    neg
    add a,b
    and 63
    add a,a
    add a,a
    ld l,a
    ld a,(v3pg)
    ld h,a
    inc l
    inc l
    ld a,(hl)               ; sin field is x
    ld (de),a
    inc de
    inc l
    ld a,(hl)
    ld (de),a
    inc de
    dec l
    dec l
    dec l
    ld a,(hl)               ; cos field is z
    ld (de),a
    inc de
    inc l
    ld a,(hl)
    ld (de),a
    inc de
    pop hl
    dec c
    jr nz,FOOTNL
    ret

; ---------------------------------------------------------------------------
; PROJXY -- both screen coordinates of one vertex, for one normalised depth.
;   in   (v3vx), (v3vy), BC = depth
;   out  (v3sx) = x*FOCAL/z, (v3sy) = y*FOCAL/z, in pixels from the centre
;
; The normalisation, the two table reads and the shift count belong to the
; depth, not to the coordinate, so a vertex pays for them once and not twice.
; ---------------------------------------------------------------------------
PROJXY
    call PROJZ              ; f into v3f, total shift into v3s
    ld de,(v3vx)
    call PROJM
    ld (v3sx),hl
    ld de,(v3vy)
    call PROJM
    ld (v3sy),hl
    ret

; ---------------------------------------------------------------------------
; PROJ -- one perspective divide, without dividing.
;   in   DE = coordinate in units, BC = depth in units, at least V3D_NEAR
;   out  HL = the offset from the centre of the screen, in pixels
;
; The depth is normalised into 256..511 so that one 256-entry table covers
; every depth out to the horizon.  The mantissa is 256+f, nine bits out of
; one byte, so x*(256+f) is (x<<8) plus a single multiply.
; ---------------------------------------------------------------------------
PROJ
    push de
    call PROJZ
    pop de
    jp PROJM

; the depth half: normalise, then read the mantissa and the shift
PROJZ
    ld h,NRM/256
    ld l,b
    ld a,(hl)
    ld (v3k),a
    or a
    jr z,PROJN
PROJS
    srl b
    rr c
    dec a
    jr nz,PROJS
PROJN
    ld h,RCPF/256
    ld l,c                  ; the low byte of the normalised depth IS the index
    ld a,(hl)
    ld (v3f),a
    ld h,RCPS/256
    ld c,(hl)
    ld a,(v3k)
    add a,c
    ld (v3s),a              ; the shift the table asks for, plus the one we did
    ret

; the coordinate half: one multiply, one shift
PROJM
    ld (v3xx),de
    ld a,(v3f)
    call MULS               ; C:HL = x*f
    ld (v3acc),hl
    ld a,c
    ld (v3acc+2),a
    ld hl,(v3acc+1)
    ld a,(v3xx)
    add a,l
    ld l,a
    ld a,(v3xx+1)
    adc a,h
    ld h,a
    ld (v3acc+1),hl         ; plus x<<8, and the mantissa's leading one is paid
    ld a,(v3s)              ; round to nearest: add 1<<(s-1)
    ld l,a
    ld h,0
    add hl,hl
    ld e,a
    ld d,0
    add hl,de               ; three bytes an entry
    ld de,RND
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    ex de,hl
    call ACCADD
    ld hl,(v3acc+1)         ; the shift is never less than eight, so drop a byte
    ld a,(v3s)
    sub 8
    ret z
PROJR
    sra h
    rr l
    dec a
    jr nz,PROJR
    ret

; ---------------------------------------------------------------------------

    include "gen_tab3d.inc"

    assert QSQH == QSQL + 512
    assert RSC2 == RSC1 + 256

; --- scratch ---------------------------------------------------------------
v3m     defb 0
v3neg   defb 0
v3t     defw 0
v3p     defw 0
v3acc   defb 0,0,0
v3sc    defw 0
v3dx    defw 0
v3dz    defw 0
v3ox    defw 0
v3oz    defw 0
v3off   defb 0
v3pg    defb 0
v3ax    defw 0
v3az    defw 0
v3bx    defw 0
v3bz    defw 0
v3xx    defw 0
v3k     defb 0
v3s     defb 0
v3f     defb 0
v3vx    defw 0
v3vy    defw 0
v3sx    defw 0
v3sy    defw 0
v3foot  defs 32
