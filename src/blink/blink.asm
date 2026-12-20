.8051
.include "8051.inc"

.org 0
	SJMP MAIN

MAIN:
    MOV TMOD, #0x01
    MOV P0, #0xFF

START:
     MOV R0, #5

LOOP:
    CLR TR0
    CLR TF0

    MOV TH0, #0x3C
    MOV TL0, #0xB0

    SETB TR0

WAIT:
    JNB TCON.5, WAIT

    CLR TR0

    DJNZ R0, LOOP

    CPL P0.1
    SJMP START
