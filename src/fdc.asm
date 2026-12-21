; ---------------------------------------------------------------------------
; fdc.asm -- one sector of the disc in drive A, read or written, without the
; firmware.
;
; By the time there is a score worth keeping, AMSDOS has been dead for a long
; while: its workspace and the firmware's jump blocks sit where the second
; screen is.  So the 765 is talked to directly, which is not much: bring the
; motor up, find track nought and then the track wanted, send nine bytes,
; move 512, and read back seven that say how it went.
;
; Nothing here knows about files.  The caller says which track and which
; sector, and must be sure of them -- see HISSAVE, which reads the sector
; first and writes it only if it finds its own mark there.
;
;   FDON     motor on, and the head over track D.  Carry if it would not go.
;   FDREAD   sector E of that track into SECBUF.  Carry if it could not be.
;   FDWRITE  SECBUF onto it.  Carry if it could not be.
;   FDOFF    motor off.  Flags as they were.
; ---------------------------------------------------------------------------
FDCST   equ #FB7E           ; the 765's main status register
FDMOTOR equ #FA7E
SECBUF  equ DLIST           ; 512 bytes that nobody uses between frames

FDON
    ld a,d
    ld (fdtrk),a
    ld bc,FDMOTOR
    ld a,1
    out (c),a
    ld b,2                  ; most of a second for it to come up to speed
FDN1
    ld de,0
FDN2
    dec de
    ld a,d
    or e
    jr nz,FDN2
    djnz FDN1
    ld a,#07                ; recalibrate: out to track nought
    call FDOUT
    ret c
    xor a
    call FDOUT
    ret c
    call FDSEEKW
    ret c
    ld a,#0F                ; and seek the one wanted
    call FDOUT
    ret c
    xor a
    call FDOUT
    ret c
    ld a,(fdtrk)
    call FDOUT
    ret c
; fall through

FDSEEKW                     ; wait for the head to get there
    ld b,0
FSK1
    push bc
    ld bc,800               ; a few milliseconds between asking
FSK0
    dec bc
    ld a,b
    or c
    jr nz,FSK0
    pop bc
    ld a,#08                ; sense interrupt status
    call FDOUT
    ret c
    call FDIN
    ret c
    ld c,a
    cp #80
    jr z,FSK2               ; nothing to report yet
    call FDIN               ; the track it is over
    ret c
    bit 5,c
    jr z,FSK2               ; not the end of a seek
    ld a,c
    and #C0
    ret z                   ; and it ended as it should
    scf
    ret
FSK2
    djnz FSK1
    scf
    ret

FDOFF
    push af
    push bc
    ld bc,FDMOTOR
    xor a
    out (c),a
    pop bc
    pop af
    ret

FDREAD
    ld a,#66                ; read data, MFM, stepping over deleted ones
    jr FDXFER
FDWRITE
    ld a,#45                ; write data, MFM
FDXFER
    ld (fdcmd),a
    ld a,e
    ld (fdcmd+4),a          ; the sector, and it is also the last one wanted:
    ld (fdcmd+6),a          ; the 765 has no other way of being told to stop
    ld a,(fdtrk)
    ld (fdcmd+2),a
    ld hl,fdcmd
    ld b,9
FDX1
    ld a,(hl)
    inc hl
    call FDOUT
    ret c
    djnz FDX1
    ld hl,SECBUF
    ld de,0                 ; how long it may be kept waiting, in all
    ld bc,FDCST
    di                      ; a byte every 32 microseconds, and none to spare
    ld a,(fdcmd)
    cp #45
    jr z,FDWL
FDRL
    in a,(c)
    jp m,FDRB
    dec e
    jr nz,FDRL
    dec d
    jr nz,FDRL
    jr FDXTO
FDRB
    and #20
    jr z,FDXE               ; out of the execution phase: that was all of it
    inc c
    in a,(c)
    ld (hl),a
    inc hl
    dec c
    jr FDRL
FDWL
    in a,(c)
    jp m,FDWB
    dec e
    jr nz,FDWL
    dec d
    jr nz,FDWL
    jr FDXTO
FDWB
    and #20
    jr z,FDXE
    inc c
    ld a,(hl)
    out (c),a
    inc hl
    dec c
    jr FDWL
FDXTO
    ei
    scf
    ret
FDXE
    ei
    ld hl,fdres             ; seven bytes of how it went
    ld b,7
FDX2
    call FDIN
    ret c
    ld (hl),a
    inc hl
    djnz FDX2
    ; With no terminal count wired, every transfer on this machine ends in
    ; "end of cylinder", which is not an error.  These are:
    ld a,(fdres)
    and #08                 ; the drive was not ready
    jr nz,FDXBAD
    ld a,(fdres+1)
    and %00110111           ; data error, overrun, no data, write protected,
    jr nz,FDXBAD            ; missing address mark
    ld a,(fdres+2)
    and %00110011
    ret z
FDXBAD
    scf
    ret

FDOUT                       ; A to the 765, when it will take it
    ld (fdbyte),a
    push bc
    push hl
    ld hl,0
    ld bc,FDCST
FDO1
    in a,(c)
    add a,a
    jr c,FDO2
    dec hl
    ld a,h
    or l
    jr nz,FDO1
    scf                     ; it never would
    jr FDO9
FDO2
    add a,a
    jr c,FDO9               ; ready, but to talk and not to listen
    ld a,(fdbyte)
    inc c
    out (c),a
    or a
FDO9
    pop hl
    pop bc
    ret

FDIN                        ; a byte from the 765, when it has one
    push bc
    push hl
    ld hl,0
    ld bc,FDCST
FDI1
    in a,(c)
    add a,a
    jr c,FDI2
    dec hl
    ld a,h
    or l
    jr nz,FDI1
    scf
    jr FDI9
FDI2
    inc c
    in a,(c)
    or a
FDI9
    pop hl
    pop bc
    ret

fdtrk   defb 0
fdbyte  defb 0
fdcmd   defb 0,0,0,0,0,2,0,#2A,#FF      ; command, drive, C, H, R, N, EOT, gap, DTL
fdres   defs 7
