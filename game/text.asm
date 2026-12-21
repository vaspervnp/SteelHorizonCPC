; ---------------------------------------------------------------------------
; text.asm -- two faces.  A four by five bitmap for the panel, where speed
; matters, and a stroke face drawn with the line routine for the title,
; because a game made of lines should be named in lines.
;
; M and W are five wide: in four columns they are the same letter.  PUTCH
; draws whatever the face holds; PUTCHA draws it and moves along, six for
; those two and five for the rest.
; ---------------------------------------------------------------------------

    include "font.inc"

CHIDX                       ; A = a character -> A = its place in F35
    ld hl,CHSET
    ld b,CHSETN
    ld c,a
    xor a
CHI1
    ld e,(hl)
    ld d,a
    ld a,c
    cp e
    ld a,d
    ret z
    inc a
    inc hl
    djnz CHI1
    xor a                   ; anything unknown comes out as a nought
    ret

PUTCH                       ; A = character, at (txx),(txy) in pen (txpen)
    call CHIDX
    ld l,a
    ld h,0
    ld d,h
    ld e,l
    add hl,hl
    add hl,hl
    add hl,de               ; five bytes a glyph
    ld de,F35
    add hl,de
    ld a,(txy)
    ld (txry),a
    ld b,5
PC1
    push bc
    ld c,(hl)
    inc hl
    push hl
    ld b,5
PC2
    rr c
    jr nc,PC3
    push bc
    ld a,(txx)
    add a,b
    dec a
    ld b,a
    ld a,(txry)
    ld c,a
    ld a,(txpen)
    call PLOT
    pop bc
PC3
    djnz PC2
    pop hl
    ld a,(txry)
    inc a
    ld (txry),a
    pop bc
    djnz PC1
    ret

PUTCHA                      ; A = a character: draw it, and along to where
    push hl                 ; the next one goes.  HL is kept.
    push af
    call PUTCH
    pop af
    ld c,5
    cp "M"
    jr z,PCA1
    cp "W"
    jr nz,PCA2
PCA1
    inc c                   ; the two that are five wide
PCA2
    ld a,(txx)
    add a,c
    ld (txx),a
    pop hl
    ret

PUTSTR                      ; HL -> a string ended by zero, at (txx),(txy)
    ld a,(hl)
    or a
    ret z
    inc hl
    call PUTCHA
    jr PUTSTR

; PUTI -- a string that always goes in the same place: which pen, the column,
; the row and where the string is follow the call, five bytes in all.
PUTI
    ex (sp),hl              ; HL -> what follows the call
    ld e,(hl)
    inc hl
    ld d,0
    push hl
    ld hl,PENTAB
    add hl,de
    ld a,(hl)
    ld (txpen),a
    pop hl
    ld a,(hl)
    inc hl
    ld (txx),a
    ld a,(hl)
    inc hl
    ld (txy),a
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ex (sp),hl              ; and back to what follows that
    ex de,hl
    jr PUTSTR

PUTAT                       ; B = x, C = y, A = pen mask, HL -> the string
    ld (txpen),a
    ld a,b
    ld (txx),a
    ld a,c
    ld (txy),a
    jp PUTSTR

; ---------------------------------------------------------------------------
; VPUTSTR -- the title face: each glyph a handful of line segments.
;   HL -> the string, (vtx),(vty) the top left, (vts) the scale
; ---------------------------------------------------------------------------
VPUTSTR
    ld a,(hl)
    or a
    ret z
    inc hl
    push hl
    push af
    ; find it in VSET
    ld hl,VSET
    ld b,VSETN
    ld c,a
    ld e,0
VP1
    ld a,(hl)
    cp c
    jr z,VP2
    inc e
    inc hl
    djnz VP1
    ld e,0                  ; unknown: leave a gap
VP2
    ld d,0
    ld hl,VTAB
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a                  ; HL -> the segments
VP3
    ld a,(hl)
    inc a
    jr z,VP9
    dec a
    call VPSX
    ld (cx0),de
    inc hl
    ld a,(hl)
    call VPSY
    ld (cy0),de
    inc hl
    ld a,(hl)
    call VPSX
    ld (cx1),de
    inc hl
    ld a,(hl)
    call VPSY
    ld (cy1),de
    inc hl
    push hl
    ld a,(vtpen)
    ld (lpen),a
    call CLIPLINE
    pop hl
    jr VP3
VP9
    pop af
    ld a,(vts)              ; six wide and two of air
    add a,a
    add a,a
    add a,a
    ld b,a
    ld a,(vtx)
    add a,b
    ld (vtx),a
    pop hl
    jr VPUTSTR

VPSX                        ; A = a grid column -> DE = a screen column
    ld b,a
    ld a,(vts)
    call VPMUL
    ld a,(vtx)
    add a,e
    ld e,a
    ld d,0
    ret
VPSY                        ; A = a grid row -> DE = a screen row
    ld b,a
    ld a,(vts)
    call VPMUL
    ld a,(vty)
    add a,e
    ld e,a
    ld d,0
    ret
VPMUL                       ; E = A times B, both small
    ld e,0
    or a
    ret z
VPM1
    ld c,a
    ld a,e
    add a,b
    ld e,a
    ld a,c
    dec a
    jr nz,VPM1
    ret

txx     defb 0
txy     defb 0
txry    defb 0
txpen   defb 0
vtx     defb 0
vty     defb 0
vts     defb 1
vtpen   defb 0
