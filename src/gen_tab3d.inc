; gen_tab3d.inc -- WRITTEN BY tools/gen3d.py, DO NOT EDIT
; MODE 0, 160x200, centre (80,100), focal 128
; 64 headings of 5.625 degrees; one cell = 256 units (8.8)

V3D_ANG     equ 64
V3D_CELL    equ 256
V3D_HALF    equ 128
V3D_VHALF   equ 213
V3D_W       equ 160
V3D_H       equ 200
V3D_CX      equ 80
V3D_CY      equ 100
V3D_FOCAL   equ 128
V3D_RMAX    equ 8
V3D_NEAR    equ 256

; n half-cells of height, in units
VH
    defw 0
    defw 213
    defw 426
    defw 639
    defw 852
    defw 1065
    defw 1278
    defw 1491
    defw 1704
    defw 1917
    defw 2130
    defw 2343
    defw 2556
    defw 2769
    defw 2982
    defw 3195

    align 256
; cos,sin of each heading, 8.8 signed.  Index: heading*4.
SC
    defw #00FF,#0000,#00FE,#0019
    defw #00FA,#0032,#00F4,#004A
    defw #00EC,#0062,#00E1,#0078
    defw #00D4,#008E,#00C5,#00A2
    defw #00B4,#00B4,#00A2,#00C5
    defw #008E,#00D4,#0078,#00E1
    defw #0062,#00EC,#004A,#00F4
    defw #0032,#00FA,#0019,#00FE
    defw #0000,#00FF,#FFE7,#00FE
    defw #FFCE,#00FA,#FFB6,#00F4
    defw #FF9E,#00EC,#FF88,#00E1
    defw #FF72,#00D4,#FF5E,#00C5
    defw #FF4C,#00B4,#FF3B,#00A2
    defw #FF2C,#008E,#FF1F,#0078
    defw #FF14,#0062,#FF0C,#004A
    defw #FF06,#0032,#FF02,#0019
    defw #FF01,#0000,#FF02,#FFE7
    defw #FF06,#FFCE,#FF0C,#FFB6
    defw #FF14,#FF9E,#FF1F,#FF88
    defw #FF2C,#FF72,#FF3B,#FF5E
    defw #FF4C,#FF4C,#FF5E,#FF3B
    defw #FF72,#FF2C,#FF88,#FF1F
    defw #FF9E,#FF14,#FFB6,#FF0C
    defw #FFCE,#FF06,#FFE7,#FF02
    defw #0000,#FF01,#0019,#FF02
    defw #0032,#FF06,#004A,#FF0C
    defw #0062,#FF14,#0078,#FF1F
    defw #008E,#FF2C,#00A2,#FF3B
    defw #00B4,#FF4C,#00C5,#FF5E
    defw #00D4,#FF72,#00E1,#FF88
    defw #00EC,#FF9E,#00F4,#FFB6
    defw #00FA,#FFCE,#00FE,#FFE7

; RSC: the same turned by a radius of 1..8 half-cells, one page each,
; so the page IS the radius and the offset IS heading*4.
    align 256
RSC
RSC1 ; radius 1 half-cells = 128 units
    defw #0080,#0000,#007F,#000D
    defw #007E,#0019,#007A,#0025
    defw #0076,#0031,#0071,#003C
    defw #006A,#0047,#0063,#0051
    defw #005B,#005B,#0051,#0063
    defw #0047,#006A,#003C,#0071
    defw #0031,#0076,#0025,#007A
    defw #0019,#007E,#000D,#007F
    defw #0000,#0080,#FFF3,#007F
    defw #FFE7,#007E,#FFDB,#007A
    defw #FFCF,#0076,#FFC4,#0071
    defw #FFB9,#006A,#FFAF,#0063
    defw #FFA5,#005B,#FF9D,#0051
    defw #FF96,#0047,#FF8F,#003C
    defw #FF8A,#0031,#FF86,#0025
    defw #FF82,#0019,#FF81,#000D
    defw #FF80,#0000,#FF81,#FFF3
    defw #FF82,#FFE7,#FF86,#FFDB
    defw #FF8A,#FFCF,#FF8F,#FFC4
    defw #FF96,#FFB9,#FF9D,#FFAF
    defw #FFA5,#FFA5,#FFAF,#FF9D
    defw #FFB9,#FF96,#FFC4,#FF8F
    defw #FFCF,#FF8A,#FFDB,#FF86
    defw #FFE7,#FF82,#FFF3,#FF81
    defw #0000,#FF80,#000D,#FF81
    defw #0019,#FF82,#0025,#FF86
    defw #0031,#FF8A,#003C,#FF8F
    defw #0047,#FF96,#0051,#FF9D
    defw #005B,#FFA5,#0063,#FFAF
    defw #006A,#FFB9,#0071,#FFC4
    defw #0076,#FFCF,#007A,#FFDB
    defw #007E,#FFE7,#007F,#FFF3
RSC2 ; radius 2 half-cells = 256 units
    defw #0100,#0000,#00FF,#0019
    defw #00FB,#0032,#00F5,#004A
    defw #00ED,#0062,#00E2,#0079
    defw #00D5,#008E,#00C6,#00A2
    defw #00B5,#00B5,#00A2,#00C6
    defw #008E,#00D5,#0079,#00E2
    defw #0062,#00ED,#004A,#00F5
    defw #0032,#00FB,#0019,#00FF
    defw #0000,#0100,#FFE7,#00FF
    defw #FFCE,#00FB,#FFB6,#00F5
    defw #FF9E,#00ED,#FF87,#00E2
    defw #FF72,#00D5,#FF5E,#00C6
    defw #FF4B,#00B5,#FF3A,#00A2
    defw #FF2B,#008E,#FF1E,#0079
    defw #FF13,#0062,#FF0B,#004A
    defw #FF05,#0032,#FF01,#0019
    defw #FF00,#0000,#FF01,#FFE7
    defw #FF05,#FFCE,#FF0B,#FFB6
    defw #FF13,#FF9E,#FF1E,#FF87
    defw #FF2B,#FF72,#FF3A,#FF5E
    defw #FF4B,#FF4B,#FF5E,#FF3A
    defw #FF72,#FF2B,#FF87,#FF1E
    defw #FF9E,#FF13,#FFB6,#FF0B
    defw #FFCE,#FF05,#FFE7,#FF01
    defw #0000,#FF00,#0019,#FF01
    defw #0032,#FF05,#004A,#FF0B
    defw #0062,#FF13,#0079,#FF1E
    defw #008E,#FF2B,#00A2,#FF3A
    defw #00B5,#FF4B,#00C6,#FF5E
    defw #00D5,#FF72,#00E2,#FF87
    defw #00ED,#FF9E,#00F5,#FFB6
    defw #00FB,#FFCE,#00FF,#FFE7
RSC3 ; radius 3 half-cells = 384 units
    defw #0180,#0000,#017E,#0026
    defw #0179,#004B,#016F,#006F
    defw #0163,#0093,#0153,#00B5
    defw #013F,#00D5,#0129,#00F4
    defw #0110,#0110,#00F4,#0129
    defw #00D5,#013F,#00B5,#0153
    defw #0093,#0163,#006F,#016F
    defw #004B,#0179,#0026,#017E
    defw #0000,#0180,#FFDA,#017E
    defw #FFB5,#0179,#FF91,#016F
    defw #FF6D,#0163,#FF4B,#0153
    defw #FF2B,#013F,#FF0C,#0129
    defw #FEF0,#0110,#FED7,#00F4
    defw #FEC1,#00D5,#FEAD,#00B5
    defw #FE9D,#0093,#FE91,#006F
    defw #FE87,#004B,#FE82,#0026
    defw #FE80,#0000,#FE82,#FFDA
    defw #FE87,#FFB5,#FE91,#FF91
    defw #FE9D,#FF6D,#FEAD,#FF4B
    defw #FEC1,#FF2B,#FED7,#FF0C
    defw #FEF0,#FEF0,#FF0C,#FED7
    defw #FF2B,#FEC1,#FF4B,#FEAD
    defw #FF6D,#FE9D,#FF91,#FE91
    defw #FFB5,#FE87,#FFDA,#FE82
    defw #0000,#FE80,#0026,#FE82
    defw #004B,#FE87,#006F,#FE91
    defw #0093,#FE9D,#00B5,#FEAD
    defw #00D5,#FEC1,#00F4,#FED7
    defw #0110,#FEF0,#0129,#FF0C
    defw #013F,#FF2B,#0153,#FF4B
    defw #0163,#FF6D,#016F,#FF91
    defw #0179,#FFB5,#017E,#FFDA
RSC4 ; radius 4 half-cells = 512 units
    defw #0200,#0000,#01FE,#0032
    defw #01F6,#0064,#01EA,#0095
    defw #01D9,#00C4,#01C4,#00F1
    defw #01AA,#011C,#018C,#0145
    defw #016A,#016A,#0145,#018C
    defw #011C,#01AA,#00F1,#01C4
    defw #00C4,#01D9,#0095,#01EA
    defw #0064,#01F6,#0032,#01FE
    defw #0000,#0200,#FFCE,#01FE
    defw #FF9C,#01F6,#FF6B,#01EA
    defw #FF3C,#01D9,#FF0F,#01C4
    defw #FEE4,#01AA,#FEBB,#018C
    defw #FE96,#016A,#FE74,#0145
    defw #FE56,#011C,#FE3C,#00F1
    defw #FE27,#00C4,#FE16,#0095
    defw #FE0A,#0064,#FE02,#0032
    defw #FE00,#0000,#FE02,#FFCE
    defw #FE0A,#FF9C,#FE16,#FF6B
    defw #FE27,#FF3C,#FE3C,#FF0F
    defw #FE56,#FEE4,#FE74,#FEBB
    defw #FE96,#FE96,#FEBB,#FE74
    defw #FEE4,#FE56,#FF0F,#FE3C
    defw #FF3C,#FE27,#FF6B,#FE16
    defw #FF9C,#FE0A,#FFCE,#FE02
    defw #0000,#FE00,#0032,#FE02
    defw #0064,#FE0A,#0095,#FE16
    defw #00C4,#FE27,#00F1,#FE3C
    defw #011C,#FE56,#0145,#FE74
    defw #016A,#FE96,#018C,#FEBB
    defw #01AA,#FEE4,#01C4,#FF0F
    defw #01D9,#FF3C,#01EA,#FF6B
    defw #01F6,#FF9C,#01FE,#FFCE
RSC5 ; radius 5 half-cells = 640 units
    defw #0280,#0000,#027D,#003F
    defw #0274,#007D,#0264,#00BA
    defw #024F,#00F5,#0234,#012E
    defw #0214,#0164,#01EF,#0196
    defw #01C5,#01C5,#0196,#01EF
    defw #0164,#0214,#012E,#0234
    defw #00F5,#024F,#00BA,#0264
    defw #007D,#0274,#003F,#027D
    defw #0000,#0280,#FFC1,#027D
    defw #FF83,#0274,#FF46,#0264
    defw #FF0B,#024F,#FED2,#0234
    defw #FE9C,#0214,#FE6A,#01EF
    defw #FE3B,#01C5,#FE11,#0196
    defw #FDEC,#0164,#FDCC,#012E
    defw #FDB1,#00F5,#FD9C,#00BA
    defw #FD8C,#007D,#FD83,#003F
    defw #FD80,#0000,#FD83,#FFC1
    defw #FD8C,#FF83,#FD9C,#FF46
    defw #FDB1,#FF0B,#FDCC,#FED2
    defw #FDEC,#FE9C,#FE11,#FE6A
    defw #FE3B,#FE3B,#FE6A,#FE11
    defw #FE9C,#FDEC,#FED2,#FDCC
    defw #FF0B,#FDB1,#FF46,#FD9C
    defw #FF83,#FD8C,#FFC1,#FD83
    defw #0000,#FD80,#003F,#FD83
    defw #007D,#FD8C,#00BA,#FD9C
    defw #00F5,#FDB1,#012E,#FDCC
    defw #0164,#FDEC,#0196,#FE11
    defw #01C5,#FE3B,#01EF,#FE6A
    defw #0214,#FE9C,#0234,#FED2
    defw #024F,#FF0B,#0264,#FF46
    defw #0274,#FF83,#027D,#FFC1
RSC6 ; radius 6 half-cells = 768 units
    defw #0300,#0000,#02FC,#004B
    defw #02F1,#0096,#02DF,#00DF
    defw #02C6,#0126,#02A5,#016A
    defw #027F,#01AB,#0252,#01E7
    defw #021F,#021F,#01E7,#0252
    defw #01AB,#027F,#016A,#02A5
    defw #0126,#02C6,#00DF,#02DF
    defw #0096,#02F1,#004B,#02FC
    defw #0000,#0300,#FFB5,#02FC
    defw #FF6A,#02F1,#FF21,#02DF
    defw #FEDA,#02C6,#FE96,#02A5
    defw #FE55,#027F,#FE19,#0252
    defw #FDE1,#021F,#FDAE,#01E7
    defw #FD81,#01AB,#FD5B,#016A
    defw #FD3A,#0126,#FD21,#00DF
    defw #FD0F,#0096,#FD04,#004B
    defw #FD00,#0000,#FD04,#FFB5
    defw #FD0F,#FF6A,#FD21,#FF21
    defw #FD3A,#FEDA,#FD5B,#FE96
    defw #FD81,#FE55,#FDAE,#FE19
    defw #FDE1,#FDE1,#FE19,#FDAE
    defw #FE55,#FD81,#FE96,#FD5B
    defw #FEDA,#FD3A,#FF21,#FD21
    defw #FF6A,#FD0F,#FFB5,#FD04
    defw #0000,#FD00,#004B,#FD04
    defw #0096,#FD0F,#00DF,#FD21
    defw #0126,#FD3A,#016A,#FD5B
    defw #01AB,#FD81,#01E7,#FDAE
    defw #021F,#FDE1,#0252,#FE19
    defw #027F,#FE55,#02A5,#FE96
    defw #02C6,#FEDA,#02DF,#FF21
    defw #02F1,#FF6A,#02FC,#FFB5
RSC7 ; radius 7 half-cells = 896 units
    defw #0380,#0000,#037C,#0058
    defw #036F,#00AF,#0359,#0104
    defw #033C,#0157,#0316,#01A6
    defw #02E9,#01F2,#02B5,#0238
    defw #027A,#027A,#0238,#02B5
    defw #01F2,#02E9,#01A6,#0316
    defw #0157,#033C,#0104,#0359
    defw #00AF,#036F,#0058,#037C
    defw #0000,#0380,#FFA8,#037C
    defw #FF51,#036F,#FEFC,#0359
    defw #FEA9,#033C,#FE5A,#0316
    defw #FE0E,#02E9,#FDC8,#02B5
    defw #FD86,#027A,#FD4B,#0238
    defw #FD17,#01F2,#FCEA,#01A6
    defw #FCC4,#0157,#FCA7,#0104
    defw #FC91,#00AF,#FC84,#0058
    defw #FC80,#0000,#FC84,#FFA8
    defw #FC91,#FF51,#FCA7,#FEFC
    defw #FCC4,#FEA9,#FCEA,#FE5A
    defw #FD17,#FE0E,#FD4B,#FDC8
    defw #FD86,#FD86,#FDC8,#FD4B
    defw #FE0E,#FD17,#FE5A,#FCEA
    defw #FEA9,#FCC4,#FEFC,#FCA7
    defw #FF51,#FC91,#FFA8,#FC84
    defw #0000,#FC80,#0058,#FC84
    defw #00AF,#FC91,#0104,#FCA7
    defw #0157,#FCC4,#01A6,#FCEA
    defw #01F2,#FD17,#0238,#FD4B
    defw #027A,#FD86,#02B5,#FDC8
    defw #02E9,#FE0E,#0316,#FE5A
    defw #033C,#FEA9,#0359,#FEFC
    defw #036F,#FF51,#037C,#FFA8
RSC8 ; radius 8 half-cells = 1024 units
    defw #0400,#0000,#03FB,#0064
    defw #03EC,#00C8,#03D4,#0129
    defw #03B2,#0188,#0387,#01E3
    defw #0353,#0239,#0318,#028A
    defw #02D4,#02D4,#028A,#0318
    defw #0239,#0353,#01E3,#0387
    defw #0188,#03B2,#0129,#03D4
    defw #00C8,#03EC,#0064,#03FB
    defw #0000,#0400,#FF9C,#03FB
    defw #FF38,#03EC,#FED7,#03D4
    defw #FE78,#03B2,#FE1D,#0387
    defw #FDC7,#0353,#FD76,#0318
    defw #FD2C,#02D4,#FCE8,#028A
    defw #FCAD,#0239,#FC79,#01E3
    defw #FC4E,#0188,#FC2C,#0129
    defw #FC14,#00C8,#FC05,#0064
    defw #FC00,#0000,#FC05,#FF9C
    defw #FC14,#FF38,#FC2C,#FED7
    defw #FC4E,#FE78,#FC79,#FE1D
    defw #FCAD,#FDC7,#FCE8,#FD76
    defw #FD2C,#FD2C,#FD76,#FCE8
    defw #FDC7,#FCAD,#FE1D,#FC79
    defw #FE78,#FC4E,#FED7,#FC2C
    defw #FF38,#FC14,#FF9C,#FC05
    defw #0000,#FC00,#0064,#FC05
    defw #00C8,#FC14,#0129,#FC2C
    defw #0188,#FC4E,#01E3,#FC79
    defw #0239,#FCAD,#028A,#FCE8
    defw #02D4,#FD2C,#0318,#FD76
    defw #0353,#FDC7,#0387,#FE1D
    defw #03B2,#FE78,#03D4,#FED7
    defw #03EC,#FF38,#03FB,#FF9C

    align 256
; shift that normalises a depth: index with the HIGH byte of z
NRM
    defb #00,#00,#01,#01,#02,#02,#02,#02,#03,#03,#03,#03,#03,#03,#03,#03
    defb #04,#04,#04,#04,#04,#04,#04,#04,#04,#04,#04,#04,#04,#04,#04,#04
    defb #05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05
    defb #05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05,#05
    defb #06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06
    defb #06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06
    defb #06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06
    defb #06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06,#06
    defb #07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07
    defb #07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07
    defb #07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07
    defb #07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07
    defb #07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07
    defb #07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07
    defb #07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07
    defb #07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07,#07

    align 256
; FOCAL/z: mantissa is 256+this; index is the LOW byte of z>>NRM
RCPF
    defb #00,#FE,#FC,#FA,#F8,#F6,#F4,#F2,#F0,#EF,#ED,#EB,#E9,#E7,#E5,#E4
    defb #E2,#E0,#DE,#DD,#DB,#D9,#D7,#D6,#D4,#D2,#D1,#CF,#CE,#CC,#CA,#C9
    defb #C7,#C6,#C4,#C2,#C1,#BF,#BE,#BC,#BB,#B9,#B8,#B6,#B5,#B3,#B2,#B1
    defb #AF,#AE,#AC,#AB,#AA,#A8,#A7,#A5,#A4,#A3,#A1,#A0,#9F,#9D,#9C,#9B
    defb #9A,#98,#97,#96,#95,#93,#92,#91,#90,#8E,#8D,#8C,#8B,#8A,#88,#87
    defb #86,#85,#84,#83,#82,#80,#7F,#7E,#7D,#7C,#7B,#7A,#79,#78,#76,#75
    defb #74,#73,#72,#71,#70,#6F,#6E,#6D,#6C,#6B,#6A,#69,#68,#67,#66,#65
    defb #64,#63,#62,#61,#60,#5F,#5E,#5E,#5D,#5C,#5B,#5A,#59,#58,#57,#56
    defb #55,#54,#54,#53,#52,#51,#50,#4F,#4E,#4E,#4D,#4C,#4B,#4A,#49,#49
    defb #48,#47,#46,#45,#44,#44,#43,#42,#41,#40,#40,#3F,#3E,#3D,#3D,#3C
    defb #3B,#3A,#3A,#39,#38,#37,#37,#36,#35,#34,#34,#33,#32,#32,#31,#30
    defb #2F,#2F,#2E,#2D,#2D,#2C,#2B,#2B,#2A,#29,#29,#28,#27,#27,#26,#25
    defb #25,#24,#23,#23,#22,#21,#21,#20,#1F,#1F,#1E,#1E,#1D,#1C,#1C,#1B
    defb #1A,#1A,#19,#19,#18,#17,#17,#16,#16,#15,#15,#14,#13,#13,#12,#12
    defb #11,#10,#10,#0F,#0F,#0E,#0E,#0D,#0D,#0C,#0B,#0B,#0A,#0A,#09,#09
    defb #08,#08,#07,#07,#06,#06,#05,#05,#04,#04,#03,#03,#02,#02,#01,#01

    align 256
; and its shift; add NRM's back: sx = CX + ((x*(256+f))>>s)
RCPS
    defb #09,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A
    defb #0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A,#0A

    align 256
; quarter squares n*n/4, low byte
QSQL
    defb #00,#00,#01,#02,#04,#06,#09,#0C,#10,#14,#19,#1E,#24,#2A,#31,#38
    defb #40,#48,#51,#5A,#64,#6E,#79,#84,#90,#9C,#A9,#B6,#C4,#D2,#E1,#F0
    defb #00,#10,#21,#32,#44,#56,#69,#7C,#90,#A4,#B9,#CE,#E4,#FA,#11,#28
    defb #40,#58,#71,#8A,#A4,#BE,#D9,#F4,#10,#2C,#49,#66,#84,#A2,#C1,#E0
    defb #00,#20,#41,#62,#84,#A6,#C9,#EC,#10,#34,#59,#7E,#A4,#CA,#F1,#18
    defb #40,#68,#91,#BA,#E4,#0E,#39,#64,#90,#BC,#E9,#16,#44,#72,#A1,#D0
    defb #00,#30,#61,#92,#C4,#F6,#29,#5C,#90,#C4,#F9,#2E,#64,#9A,#D1,#08
    defb #40,#78,#B1,#EA,#24,#5E,#99,#D4,#10,#4C,#89,#C6,#04,#42,#81,#C0
    defb #00,#40,#81,#C2,#04,#46,#89,#CC,#10,#54,#99,#DE,#24,#6A,#B1,#F8
    defb #40,#88,#D1,#1A,#64,#AE,#F9,#44,#90,#DC,#29,#76,#C4,#12,#61,#B0
    defb #00,#50,#A1,#F2,#44,#96,#E9,#3C,#90,#E4,#39,#8E,#E4,#3A,#91,#E8
    defb #40,#98,#F1,#4A,#A4,#FE,#59,#B4,#10,#6C,#C9,#26,#84,#E2,#41,#A0
    defb #00,#60,#C1,#22,#84,#E6,#49,#AC,#10,#74,#D9,#3E,#A4,#0A,#71,#D8
    defb #40,#A8,#11,#7A,#E4,#4E,#B9,#24,#90,#FC,#69,#D6,#44,#B2,#21,#90
    defb #00,#70,#E1,#52,#C4,#36,#A9,#1C,#90,#04,#79,#EE,#64,#DA,#51,#C8
    defb #40,#B8,#31,#AA,#24,#9E,#19,#94,#10,#8C,#09,#86,#04,#82,#01,#80
    defb #00,#80,#01,#82,#04,#86,#09,#8C,#10,#94,#19,#9E,#24,#AA,#31,#B8
    defb #40,#C8,#51,#DA,#64,#EE,#79,#04,#90,#1C,#A9,#36,#C4,#52,#E1,#70
    defb #00,#90,#21,#B2,#44,#D6,#69,#FC,#90,#24,#B9,#4E,#E4,#7A,#11,#A8
    defb #40,#D8,#71,#0A,#A4,#3E,#D9,#74,#10,#AC,#49,#E6,#84,#22,#C1,#60
    defb #00,#A0,#41,#E2,#84,#26,#C9,#6C,#10,#B4,#59,#FE,#A4,#4A,#F1,#98
    defb #40,#E8,#91,#3A,#E4,#8E,#39,#E4,#90,#3C,#E9,#96,#44,#F2,#A1,#50
    defb #00,#B0,#61,#12,#C4,#76,#29,#DC,#90,#44,#F9,#AE,#64,#1A,#D1,#88
    defb #40,#F8,#B1,#6A,#24,#DE,#99,#54,#10,#CC,#89,#46,#04,#C2,#81,#40
    defb #00,#C0,#81,#42,#04,#C6,#89,#4C,#10,#D4,#99,#5E,#24,#EA,#B1,#78
    defb #40,#08,#D1,#9A,#64,#2E,#F9,#C4,#90,#5C,#29,#F6,#C4,#92,#61,#30
    defb #00,#D0,#A1,#72,#44,#16,#E9,#BC,#90,#64,#39,#0E,#E4,#BA,#91,#68
    defb #40,#18,#F1,#CA,#A4,#7E,#59,#34,#10,#EC,#C9,#A6,#84,#62,#41,#20
    defb #00,#E0,#C1,#A2,#84,#66,#49,#2C,#10,#F4,#D9,#BE,#A4,#8A,#71,#58
    defb #40,#28,#11,#FA,#E4,#CE,#B9,#A4,#90,#7C,#69,#56,#44,#32,#21,#10
    defb #00,#F0,#E1,#D2,#C4,#B6,#A9,#9C,#90,#84,#79,#6E,#64,#5A,#51,#48
    defb #40,#38,#31,#2A,#24,#1E,#19,#14,#10,#0C,#09,#06,#04,#02,#01,#00

    align 256
; and high byte
QSQH
    defb #00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00
    defb #00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00,#00
    defb #01,#01,#01,#01,#01,#01,#01,#01,#01,#01,#01,#01,#01,#01,#02,#02
    defb #02,#02,#02,#02,#02,#02,#02,#02,#03,#03,#03,#03,#03,#03,#03,#03
    defb #04,#04,#04,#04,#04,#04,#04,#04,#05,#05,#05,#05,#05,#05,#05,#06
    defb #06,#06,#06,#06,#06,#07,#07,#07,#07,#07,#07,#08,#08,#08,#08,#08
    defb #09,#09,#09,#09,#09,#09,#0A,#0A,#0A,#0A,#0A,#0B,#0B,#0B,#0B,#0C
    defb #0C,#0C,#0C,#0C,#0D,#0D,#0D,#0D,#0E,#0E,#0E,#0E,#0F,#0F,#0F,#0F
    defb #10,#10,#10,#10,#11,#11,#11,#11,#12,#12,#12,#12,#13,#13,#13,#13
    defb #14,#14,#14,#15,#15,#15,#15,#16,#16,#16,#17,#17,#17,#18,#18,#18
    defb #19,#19,#19,#19,#1A,#1A,#1A,#1B,#1B,#1B,#1C,#1C,#1C,#1D,#1D,#1D
    defb #1E,#1E,#1E,#1F,#1F,#1F,#20,#20,#21,#21,#21,#22,#22,#22,#23,#23
    defb #24,#24,#24,#25,#25,#25,#26,#26,#27,#27,#27,#28,#28,#29,#29,#29
    defb #2A,#2A,#2B,#2B,#2B,#2C,#2C,#2D,#2D,#2D,#2E,#2E,#2F,#2F,#30,#30
    defb #31,#31,#31,#32,#32,#33,#33,#34,#34,#35,#35,#35,#36,#36,#37,#37
    defb #38,#38,#39,#39,#3A,#3A,#3B,#3B,#3C,#3C,#3D,#3D,#3E,#3E,#3F,#3F
    defb #40,#40,#41,#41,#42,#42,#43,#43,#44,#44,#45,#45,#46,#46,#47,#47
    defb #48,#48,#49,#49,#4A,#4A,#4B,#4C,#4C,#4D,#4D,#4E,#4E,#4F,#4F,#50
    defb #51,#51,#52,#52,#53,#53,#54,#54,#55,#56,#56,#57,#57,#58,#59,#59
    defb #5A,#5A,#5B,#5C,#5C,#5D,#5D,#5E,#5F,#5F,#60,#60,#61,#62,#62,#63
    defb #64,#64,#65,#65,#66,#67,#67,#68,#69,#69,#6A,#6A,#6B,#6C,#6C,#6D
    defb #6E,#6E,#6F,#70,#70,#71,#72,#72,#73,#74,#74,#75,#76,#76,#77,#78
    defb #79,#79,#7A,#7B,#7B,#7C,#7D,#7D,#7E,#7F,#7F,#80,#81,#82,#82,#83
    defb #84,#84,#85,#86,#87,#87,#88,#89,#8A,#8A,#8B,#8C,#8D,#8D,#8E,#8F
    defb #90,#90,#91,#92,#93,#93,#94,#95,#96,#96,#97,#98,#99,#99,#9A,#9B
    defb #9C,#9D,#9D,#9E,#9F,#A0,#A0,#A1,#A2,#A3,#A4,#A4,#A5,#A6,#A7,#A8
    defb #A9,#A9,#AA,#AB,#AC,#AD,#AD,#AE,#AF,#B0,#B1,#B2,#B2,#B3,#B4,#B5
    defb #B6,#B7,#B7,#B8,#B9,#BA,#BB,#BC,#BD,#BD,#BE,#BF,#C0,#C1,#C2,#C3
    defb #C4,#C4,#C5,#C6,#C7,#C8,#C9,#CA,#CB,#CB,#CC,#CD,#CE,#CF,#D0,#D1
    defb #D2,#D3,#D4,#D4,#D5,#D6,#D7,#D8,#D9,#DA,#DB,#DC,#DD,#DE,#DF,#E0
    defb #E1,#E1,#E2,#E3,#E4,#E5,#E6,#E7,#E8,#E9,#EA,#EB,#EC,#ED,#EE,#EF
    defb #F0,#F1,#F2,#F3,#F4,#F5,#F6,#F7,#F8,#F9,#FA,#FB,#FC,#FD,#FE,#FF

; ---- the primitives ------------------------------------------
; Each one: a vertex list, an edge list and a list of face tests.
; A vertex is (corner record, height): the offset of the corner's
; record in the renderer's scratch -- 128 is the axis, the middle of
; the footprint -- and twice the height in half-cells, which is the
; offset into the three heights the renderer works out.
; An edge is (vertex, vertex, face, face): the faces are offsets
; into the vertex page, and the edge is drawn if either is seen.

P_POLE     equ 0
P_QUAD     equ 1
P_FLOOR    equ 2
P_BOX      equ 3
P_WEDGE    equ 4
P_PYR      equ 5
P_TETRA    equ 6
P_OCTA     equ 7
P_PRISM6   equ 8
P_PRISM8   equ 9
P_MAST     equ 10

NPRIM       equ 11
V3D_CORNSZ  equ 16
V3D_AXIS    equ 128
V3D_FVIS    equ 80
V3D_ALWAYS  equ 95

; POLE: 2 vertices, (corner record, height)
PV_POLE
    defb #00,#00,#00,#04
; POLE: 1 edges, (vertex, vertex, face, face), #FF ends
PE_POLE
    defb #00,#01,#5F,#5F,#FF
; POLE: 0 face tests, #FD ends
PT_POLE
    defb #FD

; QUAD: 4 vertices, (corner record, height)
PV_QUAD
    defb #00,#00,#10,#00,#10,#04,#00,#04
; QUAD: 4 edges, (vertex, vertex, face, face), #FF ends
PE_QUAD
    defb #00,#01,#5F,#5F,#01,#02,#5F,#5F,#02,#03,#5F,#5F,#03,#00,#5F,#5F
    defb #FF
; QUAD: 0 face tests, #FD ends
PT_QUAD
    defb #FD

; FLOOR: 4 vertices, (corner record, height)
PV_FLOOR
    defb #00,#00,#10,#00,#20,#00,#30,#00
; FLOOR: 4 edges, (vertex, vertex, face, face), #FF ends
PE_FLOOR
    defb #00,#01,#5F,#5F,#01,#02,#5F,#5F,#02,#03,#5F,#5F,#03,#00,#5F,#5F
    defb #FF
; FLOOR: 0 face tests, #FD ends
PT_FLOOR
    defb #FD

; BOX: 8 vertices, (corner record, height)
PV_BOX
    defb #00,#00,#10,#00,#20,#00,#30,#00,#00,#04,#10,#04,#20,#04,#30,#04
; BOX: 12 edges, (vertex, vertex, face, face), #FF ends
PE_BOX
    defb #00,#01,#50,#52,#04,#05,#51,#52,#00,#04,#52,#55,#01,#02,#50,#53
    defb #05,#06,#51,#53,#01,#05,#52,#53,#02,#03,#50,#54,#06,#07,#51,#54
    defb #02,#06,#53,#54,#03,#00,#50,#55,#07,#04,#51,#55,#03,#07,#54,#55
    defb #FF
; BOX: 6 face tests, #FD ends
PT_BOX
    defb #FE,#00,#FF,#04,#10,#00,#20,#10,#30,#20,#00,#30,#FD

; WEDGE: 6 vertices, (corner record, height)
PV_WEDGE
    defb #00,#00,#10,#00,#20,#00,#30,#00,#00,#04,#10,#04
; WEDGE: 9 edges, (vertex, vertex, face, face), #FF ends
PE_WEDGE
    defb #00,#01,#50,#51,#01,#02,#50,#53,#02,#03,#50,#52,#03,#00,#50,#54
    defb #00,#04,#51,#54,#01,#05,#51,#53,#04,#05,#51,#52,#04,#03,#52,#54
    defb #05,#02,#52,#53,#FF
; WEDGE: 5 face tests, #FD ends
PT_WEDGE
    defb #FE,#00,#10,#00,#00,#10,#20,#10,#00,#30,#FD

; PYR: 5 vertices, (corner record, height)
PV_PYR
    defb #00,#00,#10,#00,#20,#00,#30,#00,#80,#04
; PYR: 8 edges, (vertex, vertex, face, face), #FF ends
PE_PYR
    defb #00,#01,#50,#51,#01,#02,#50,#52,#02,#03,#50,#53,#03,#00,#50,#54
    defb #00,#04,#51,#54,#01,#04,#51,#52,#02,#04,#52,#53,#03,#04,#53,#54
    defb #FF
; PYR: 5 face tests, #FD ends
PT_PYR
    defb #FE,#00,#10,#00,#20,#10,#30,#20,#00,#30,#FD

; TETRA: 4 vertices, (corner record, height)
PV_TETRA
    defb #00,#00,#10,#00,#20,#00,#80,#04
; TETRA: 6 edges, (vertex, vertex, face, face), #FF ends
PE_TETRA
    defb #00,#01,#50,#51,#01,#02,#50,#52,#02,#00,#50,#53,#00,#03,#51,#53
    defb #01,#03,#51,#52,#02,#03,#52,#53,#FF
; TETRA: 4 face tests, #FD ends
PT_TETRA
    defb #FE,#00,#10,#00,#20,#10,#00,#20,#FD

; OCTA: 6 vertices, (corner record, height)
PV_OCTA
    defb #00,#02,#10,#02,#20,#02,#30,#02,#80,#00,#80,#04
; OCTA: 12 edges, (vertex, vertex, face, face), #FF ends
PE_OCTA
    defb #00,#01,#50,#54,#01,#02,#51,#55,#02,#03,#52,#56,#03,#00,#53,#57
    defb #00,#04,#54,#57,#01,#04,#54,#55,#02,#04,#55,#56,#03,#04,#56,#57
    defb #00,#05,#50,#53,#01,#05,#50,#51,#02,#05,#51,#52,#03,#05,#52,#53
    defb #FF
; OCTA: 8 face tests, #FD ends
PT_OCTA
    defb #10,#00,#20,#10,#30,#20,#00,#30,#10,#00,#20,#10,#30,#20,#00,#30
    defb #FD

; PRISM6: 12 vertices, (corner record, height)
PV_PRISM6
    defb #00,#00,#10,#00,#20,#00,#30,#00,#40,#00,#50,#00,#00,#04,#10,#04
    defb #20,#04,#30,#04,#40,#04,#50,#04
; PRISM6: 18 edges, (vertex, vertex, face, face), #FF ends
PE_PRISM6
    defb #00,#01,#50,#52,#06,#07,#51,#52,#00,#06,#52,#57,#01,#02,#50,#53
    defb #07,#08,#51,#53,#01,#07,#52,#53,#02,#03,#50,#54,#08,#09,#51,#54
    defb #02,#08,#53,#54,#03,#04,#50,#55,#09,#0A,#51,#55,#03,#09,#54,#55
    defb #04,#05,#50,#56,#0A,#0B,#51,#56,#04,#0A,#55,#56,#05,#00,#50,#57
    defb #0B,#06,#51,#57,#05,#0B,#56,#57,#FF
; PRISM6: 8 face tests, #FD ends
PT_PRISM6
    defb #FE,#00,#FF,#04,#10,#00,#20,#10,#30,#20,#40,#30,#50,#40,#00,#50
    defb #FD

; PRISM8: 16 vertices, (corner record, height)
PV_PRISM8
    defb #00,#00,#10,#00,#20,#00,#30,#00,#40,#00,#50,#00,#60,#00,#70,#00
    defb #00,#04,#10,#04,#20,#04,#30,#04,#40,#04,#50,#04,#60,#04,#70,#04
; PRISM8: 24 edges, (vertex, vertex, face, face), #FF ends
PE_PRISM8
    defb #00,#01,#50,#52,#08,#09,#51,#52,#00,#08,#52,#59,#01,#02,#50,#53
    defb #09,#0A,#51,#53,#01,#09,#52,#53,#02,#03,#50,#54,#0A,#0B,#51,#54
    defb #02,#0A,#53,#54,#03,#04,#50,#55,#0B,#0C,#51,#55,#03,#0B,#54,#55
    defb #04,#05,#50,#56,#0C,#0D,#51,#56,#04,#0C,#55,#56,#05,#06,#50,#57
    defb #0D,#0E,#51,#57,#05,#0D,#56,#57,#06,#07,#50,#58,#0E,#0F,#51,#58
    defb #06,#0E,#57,#58,#07,#00,#50,#59,#0F,#08,#51,#59,#07,#0F,#58,#59
    defb #FF
; PRISM8: 10 face tests, #FD ends
PT_PRISM8
    defb #FE,#00,#FF,#04,#10,#00,#20,#10,#30,#20,#40,#30,#50,#40,#60,#50
    defb #70,#60,#00,#70,#FD

; MAST: 2 vertices, (corner record, height)
PV_MAST
    defb #80,#00,#80,#04
; MAST: 1 edges, (vertex, vertex, face, face), #FF ends
PE_MAST
    defb #00,#01,#5F,#5F,#FF
; MAST: 0 face tests, #FD ends
PT_MAST
    defb #FD

; footprint: 0 = rectangle (+-A +-B), n = regular n-gon
PFOOT
    defb #00,#00,#00,#00,#00,#00,#00,#04,#06,#08,#00
; where that n-gon's phases start
PPHASE_AT
    defb #00,#00,#00,#00,#00,#00,#00,#00,#04,#0A,#00
; heading offset of each n-gon vertex; add to the heading and mask 63
PPHASE
    defb #00,#10,#20,#30,#00,#0B,#15,#20,#2B,#35,#00,#08,#10,#18,#20,#28
    defb #30,#38

PVN_POLE     equ 2
PVN_QUAD     equ 4
PVN_FLOOR    equ 4
PVN_BOX      equ 8
PVN_WEDGE    equ 6
PVN_PYR      equ 5
PVN_TETRA    equ 4
PVN_OCTA     equ 6
PVN_PRISM6   equ 12
PVN_PRISM8   equ 16
PVN_MAST     equ 2

; how many vertices each primitive has
PVNTAB
    defb #02,#04,#04,#08,#06,#05,#04,#06,#0C,#10,#02
PVTAB
    defw PV_POLE
    defw PV_QUAD
    defw PV_FLOOR
    defw PV_BOX
    defw PV_WEDGE
    defw PV_PYR
    defw PV_TETRA
    defw PV_OCTA
    defw PV_PRISM6
    defw PV_PRISM8
    defw PV_MAST
PETAB
    defw PE_POLE
    defw PE_QUAD
    defw PE_FLOOR
    defw PE_BOX
    defw PE_WEDGE
    defw PE_PYR
    defw PE_TETRA
    defw PE_OCTA
    defw PE_PRISM6
    defw PE_PRISM8
    defw PE_MAST
PTTAB
    defw PT_POLE
    defw PT_QUAD
    defw PT_FLOOR
    defw PT_BOX
    defw PT_WEDGE
    defw PT_PYR
    defw PT_TETRA
    defw PT_OCTA
    defw PT_PRISM6
    defw PT_PRISM8
    defw PT_MAST
