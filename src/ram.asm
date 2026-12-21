; ---------------------------------------------------------------------------
; ram.asm -- scratch that needs no first value, kept out of the binary.
;
; With both ROMs paged out everything below the program is plain RAM, and
; tables that are filled in at run time have no business taking up room in
; the file.  The ones that are indexed by a byte each get a page to
; themselves, so that an index is the low byte of an address and costs
; nothing to form.
; ---------------------------------------------------------------------------
    org #0100
    nocode

ROWL    defs 256            ; low byte of the address of x=0 on each line
ROWH    defs 256            ; and the high byte, exactly one page above

; one page of vertex arrays, each indexed by the vertex number
VTXP
VSXL    defs 16             ; screen column, low byte
VSXH    defs 16
VSYL    defs 16             ; screen row, low byte
VSYH    defs 16
VCODE   defs 16             ; which edges of the window it is outside of
FVIS    defs 16             ; and, per face, whether it is turned this way
        defs 160

; one page of corner records, sixteen bytes each: what a corner of the
; footprint costs is paid once, however many vertices stand on it
CORN    defs 256
CR_GEN  equ 0               ; the object it was last worked out for
CR_ST   equ 1               ; 0 projected, #80 behind the near plane
CR_SX   equ 2               ; screen column, sixteen bits
CR_XC   equ 4               ; the outcode of that column
CR_F    equ 5               ; mantissa of the reciprocal of its depth
CR_SH   equ 6               ; and the shift, as the jump PROJM takes
CR_CX   equ 7               ; where it is in camera space
CR_CZ   equ 9

; per character row, the first and last word column drawn in: one table for
; each buffer and one for the frame that is being worked out
BANDS   defs 192
NBANDS  equ 25

; the frame that is being worked out, as a list of lines: four bytes a line,
; and two for a change of pen.  No line is added once the list is past its
; third page, which is 768 bytes; the fullest it has been seen, with a monkey
; at the controls of every sector, is 194.
    align 256
DLIST   defs 1024
DLFULL  equ (DLIST>>8)+3    ; the page no line is begun in: the fourth is left
                            ; for the last line and the changes of pen after it

; It used to be twice that, and the half it never reached is where the
; picture of the hull is kept, packed.  That comes in with the program but
; not inside it: it is loaded where the second screen is going to be, and
; START brings it down here before either screen is cleared.
HULLAT  equ DLIST+1024
HULLHI  equ #8000

; What is left under the stack is for whatever else starts as nought and has
; no need to be in the file: the objects, what is kept about each machine and
; each shell, and the panel's memory of itself.  Each is declared where it is
; used, between RAM and ENDRAM, and lands here; START clears the lot.  The
; stack has never been seen to go deeper than 48 bytes, and is left 128.
RAMVARS equ #0E00
RAMLIM  equ #0F80
ramat = RAMVARS
    macro RAM
codeat = $
    org ramat
    nocode
    mend
    macro ENDRAM
ramat = $
    org codeat
    code
    mend

STACK   equ #1000           ; the stack sits on top of all of that ...

; ... and above the stack, the map of what stands where: the battlefield in
; half-cells, 64 by 64, a byte each.  Driving, a shell in flight and a
; machine closing on you all ask it the same question with one read.
    org #1000
OCC     defs 4096

    code
