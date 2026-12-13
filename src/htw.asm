.8051
.include "8051.inc"

	LFSR_H	equ 0x79
	LFSR_L	equ 0x78
	PLAYER	equ 0x7A
	WUMPUS	equ 0x7B
	BAT1	equ 0x7C
	BAT2	equ 0x7D
	PIT1	equ 0x7E
	PIT2	equ 0x7F
	PTR		equ R1
	ARROW   equ 0x37
	ROOMS   equ 0x36
	ROOM_TMP equ 0x61				; scratch: room number used by get_rooms
	WUMPUS_DIR equ 0x63				; scratch: tunnel picked by wake_wumpus
 
.org 0
		sjmp main

.org 0x002b
main:
		; setup
		; serial port mode 1
		MOV SCON, 	#0x52
		; baud rate generator timer 1, free run timer 0
		MOV TMOD, 	#0x21				; mode 2 autoreload timer 1, mode 1 timer 0
		MOV TH1, 	#0xFD				; 9600
		SETB TR1
		SETB TR0
		MOV PLAYER, #0x77
		MOV WUMPUS, #0x76
		MOV BAT1, 	#0x75
		MOV BAT2, 	#0x74
		MOV PIT1, 	#0x73
		MOV PIT2, 	#0x72
		MOV ARROW, 	#5					; amount of arrows
		
		JNB RI, $
		CLR RI
		
		MOV LFSR_H, TH0
		MOV LFSR_L, TL0
		MOV A, LFSR_H
		JNZ ins
		MOV A, LFSR_L
		JNZ ins
		MOV LFSR_L, #1

ins:	MOV DPTR, #str_ins
		LCALL print
		JNB RI, $
		CLR RI
		MOV A, SBUF
		CJNE A, #"Y", ins1
		JNB TI, $
		CLR TI
		MOV SBUF, A
		MOV DPTR, #str_nlcr
		LCALL print
		MOV DPTR, #str_ins_1
		LCALL print
		MOV DPTR, #str_ins_2
		LCALL print
		MOV DPTR, #str_ins_3
		LCALL print
		MOV DPTR, #str_ins_4
		LCALL print
		MOV DPTR, #str_ins_5
		LCALL print
		MOV DPTR, #str_ins_6
		LCALL print
		MOV DPTR, #str_ins_7
		LCALL print
		MOV DPTR, #str_ins_8
		LCALL print
		MOV DPTR, #str_ins_9
		LCALL print
		LJMP start
ins1:	CJNE A, #"N", go_to_retry
		JNB TI, $
		CLR TI
		MOV SBUF, A
		SJMP start
		
go_to_retry:
		LJMP ins
		
start:	
		MOV DPTR, #str_welcome
		LCALL print
		MOV DPTR, #str_nlcr
		LCALL print
		
		JB F0, skip_init
		LCALL init
		LCALL store
skip_init:		
		;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
		; debug init
		MOV PTR, PLAYER
		MOV A, @PTR
		MOV R6, A
		LCALL print_int
		
		MOV DPTR, #str_nlcr
		LCALL print
		
		MOV PTR, WUMPUS
		MOV A, @PTR
		MOV R6, A 
		LCALL print_int
		
		MOV DPTR, #str_nlcr
		LCALL print
		
		MOV PTR, BAT1
		MOV A, @PTR
		MOV R6, A 
		LCALL print_int
		
		MOV DPTR, #str_nlcr
		LCALL print
		
		MOV PTR, BAT2
		MOV A, @PTR
		MOV R6, A 
		LCALL print_int
		
		MOV DPTR, #str_nlcr
		LCALL print
		
		MOV PTR, PIT1
		MOV A, @PTR
		MOV R6, A 
		LCALL print_int
		
		MOV DPTR, #str_nlcr
		LCALL print
		
		MOV PTR, PIT2
		MOV A, @PTR
		MOV R6, A 
		LCALL print_int
		
		MOV DPTR, #str_nlcr
		LCALL print
		;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
		
game_loop:
		MOV R0, PLAYER
		MOV A, @R0
		ACALL get_rooms
		
		; hazard warnings and current location
		ACALL wumpus_check
		ACALL pits_check
		ACALL bats_check
		ACALL location
		
		; shot or move
input1:	MOV DPTR, #str_nlcr
		LCALL print
		MOV DPTR, #str_shoot_or_move
		LCALL print
		JNB RI, $
		CLR RI
		MOV A, SBUF
		CJNE A, #"M", i1
		JNB TI, $
		CLR TI
		MOV SBUF, A
		MOV DPTR, #str_nlcr
		LCALL print
		; move
move:	MOV DPTR, #str_move
		LCALL get_input
		MOV B, R7
		MOV DPTR, #str_nlcr
		LCALL print
		MOV A, B
		; check if legal move
		XRL A, R3
		JZ valid_move
		MOV A, B
		XRL A, R4
		JZ valid_move
		MOV A, B
		XRL A, R5
		JZ valid_move
invalid_move:
		MOV DPTR, #str_invalid_move
		LCALL print
		SJMP move
valid_move:
		MOV PTR, PLAYER
		MOV @PTR, B
		
		; check for hazards
		; wumpus
		MOV R0, WUMPUS
		MOV A, @R0
		XRL A, B
		JZ jump_move_wumpus
		SJMP pits
jump_move_wumpus:
		LJMP bumped
		
		; pits
pits:	MOV R0, PIT1
		MOV A, @R0
		XRL A, B
		JZ jump_to_fell
		MOV R0, PIT2
		MOV A, @R0
		XRL A, B
		JZ jump_to_fell
		SJMP bat
jump_to_fell:
		LJMP fell

		; bats
bat:	MOV R0, BAT1
		MOV A, @R0
		XRL A, B
		JZ jump_to_bats
		MOV R0, BAT2
		MOV A, @R0
		XRL A, B
		JZ jump_to_bats
		
		; safe room
		LJMP game_loop
		
jump_to_bats:
		LJMP bats
		
i1:		CJNE A, #"S", jump_to_input
		SJMP skipi1
jump_to_input:
		LJMP input1

skipi1:	JNB TI, $
		CLR TI
		MOV SBUF, A
		MOV DPTR, #str_nlcr
		LCALL print
		; shoot
		MOV DPTR, #str_rooms
		LCALL get_input5	; get how many rooms 1 - 5
		MOV ROOMS, R7
		MOV DPTR, #str_nlcr
		LCALL print

		MOV R2, ROOMS
		MOV A, R2
loop:	JZ end_loop
		MOV DPTR, #str_room
		LCALL get_input ; get room number
		
		; crooked arrow check: from the 3rd room on, the room
		; can't be the same as the one entered two steps before
		MOV A, ROOMS
		CLR C
		SUBB A, R2		; A = rooms entered so far (0,1,2,...)
		CLR C
		SUBB A, #2		; C = 1 if fewer than 2 entered
		JC continue		; 1st or 2nd room: nothing to check

val:	MOV A, #0x49
		ADD A, #2
		ADD A, R2		; A = address of the room two steps back
		MOV R0, A
		MOV A, @R0
		XRL A, R7
		JZ repeat
		SJMP continue

repeat:	MOV DPTR, #str_error
		LCALL print
		MOV A, R2
		SJMP loop
		
continue:
		MOV A, #0x49    ; base address to store rooms for arrow
		ADD A, R2
		MOV R0, A
		MOV A, R7
		MOV @R0, A
		MOV A, R2
		DEC A
		MOV R2, A
		SJMP loop
end_loop:
		
		MOV R2, ROOMS
		MOV A, R2
arrow_loop:
		JZ check_arrows
		
		MOV A, #0x49	; base address of the arrow rooms
		ADD A, R2
		MOV R0, A
		MOV A, @R0
		MOV R1, A
		
		; initially the current rooms are based on the player position
		XRL A, R3
		JZ 	move_to_room1
		
		MOV A, R1
		XRL A, R4
		JZ move_to_room2
		
		MOV A, R1
		XRL A, R5
		JZ move_to_room3
		
		; generate a random number betwewen 1 and 3
		MOV R7, #3
		LCALL rnd
		ADD A, #0x2	; base address of R2
		MOV R0, A
		MOV A, @R0
		MOV R6, A
		sjmp	check_hit
		
move_to_room1:
		MOV A, R3
		MOV R6, A
		SJMP	check_hit
		
move_to_room2:
		MOV A, R4
		MOV R6, A
		SJMP	check_hit
		
move_to_room3:
		MOV A, R5
		MOV R6, A
		SJMP	check_hit

check_hit:
		MOV R0, WUMPUS			; hit the wumpus ?
		MOV A, @R0
		
		XRL A, R6
		JZ win
		
		MOV R0, PLAYER			; hit the player ?
		MOV A, @R0
		
		XRL A, R6
		JZ hit_yourself
		
		MOV A, R6				; get next rooms for the arrow
		ACALL get_rooms
		
		MOV A, R2				; update iterator
		DEC A
		MOV R2, A
		
		LJMP arrow_loop			; next arrow
		

win:	MOV DPTR, #std_win1
		LCALL print
		MOV DPTR, #std_win2
		LCALL print
		SJMP retry

hit_yourself:
		MOV DPTR, #std_hit_player
		LCALL print
		SJMP game_over

check_arrows: 
		MOV DPTR, #std_missed
		LCALL print
		; the shot wakes the wumpus (no message)
		LCALL wake_wumpus
		JC eaten
		; then ammo check
		DEC ARROW
		MOV A, ARROW
		JZ no_more_arrows
		LJMP game_loop

no_more_arrows:
		SJMP game_over

fell:	MOV DPTR, #str_fell_pit
		LCALL print
		SJMP game_over

		; player walked into the wumpus's room
bumped:
		MOV DPTR, #str_bump_wumpus
		LCALL print
		LCALL wake_wumpus
		JC eaten
		MOV R0, PLAYER		; rnd overwrote B, reload player room
		MOV B, @R0
		LJMP pits			; wumpus moved away: still check pits/bats

eaten:	MOV DPTR, #str_end_wumpus
		LCALL print
		SJMP game_over

bats:	MOV DPTR, #str_bump_bat
		LCALL print
		MOV R7, #20
		ACALL rnd
		MOV B, A
		LJMP valid_move

game_over:
		MOV DPTR, #str_game_over
		LCALL print
retry:	MOV ARROW, #5
		MOV DPTR, #str_retry
		LCALL print
		JNB RI, $
		CLR RI
		MOV A, SBUF
		CJNE A, #"Y", re1
		JNB TI, $
		CLR TI
		MOV SBUF, A
		MOV DPTR, #str_nlcr
		LCALL print
		LCALL load
		SETB F0
		LJMP start
re1:	CJNE A, #"N", retry
		JNB TI, $
		CLR TI
		MOV SBUF, A
		MOV DPTR, #str_nlcr
		LCALL print
		CLR F0
		LJMP start

; subroutines

; get_input between 1 and 5 -> returns in R7
get_input5:
		LCALL print
gi1:	JNB RI, $
		CLR RI
		MOV A, SBUF
ck1:	CLR C
		SUBB A, #49
		JC get_input5
		CJNE A, #5, ck1b
		SJMP get_input5
ck1b:	JNC get_input5
		INC A
		MOV R0, A
		ACALL print_digit
		MOV A, R0
		MOV R7, A
		RET
		
; get_input between 1 and 20 -> returns in R7
get_input:
		LCALL print
m1:		JNB RI, $
		CLR RI
		MOV A, SBUF
check1:	CLR C
		SUBB A, #48
		JC get_input
		CJNE A, #10, check1b
		SJMP get_input
check1b:
		JNC get_input
		MOV R0, A
		ACALL print_digit
		
		JNB RI, $
		CLR RI
		MOV A, SBUF
		CJNE A, #0x0D, check2
		MOV A, R0
		JZ get_input
		MOV R7, A
		RET
		
check2:	CLR C
		SUBB A, #48
		JC get_input
		CJNE A, #10, check2b
		SJMP get_input
check2b:
		JNC get_input
		MOV R1, A
		ACALL print_digit

		MOV A, R0
		MOV B, #10
		MUL AB
		
		MOV A,B
		JNZ get_input
		
		MOV A, R0
		MOV B, #10
		MUL AB
		ADD A, R1
		
		JZ get_input
		CLR C
		SUBB A, #20
		JNC check20
valid:	MOV A, R0
		MOV B, #10
		MUL AB
		ADD A, R1
		MOV R7, A
		RET
check20:
		JZ valid
		SJMP get_input

; print the current player location and the next rooms
location: 
		MOV R0, PLAYER
		MOV DPTR, #str_location1
		LCALL print
		MOV A, @R0
		MOV R6, A
		LCALL print_int
		MOV DPTR, #str_nlcr
		LCALL print
		
		MOV DPTR, #str_location2
		LCALL print
		MOV A, R3
		MOV R6, A
		LCALL print_int
		MOV DPTR, #blankspace
		LCALL print
		MOV A, R4
		MOV R6, A
		LCALL print_int
		MOV DPTR, #blankspace
		LCALL print
		MOV A, R5
		MOV R6, A
		LCALL print_int
		MOV DPTR, #str_nlcr
		LCALL print
		RET

; bats check
bats_check:
		MOV A, R3
		CJNE A, 0x75, bc1
		SJMP print_bat
bc1:	CJNE A, 0x74, bc2
		SJMP print_bat
bc2:	MOV A, R4
		CJNE A, 0x75, bc3
		SJMP print_bat
bc3:	CJNE A, 0x74, bc4
		SJMP print_bat
bc4:	MOV A, R5
		CJNE A, 0x75, bc5
		SJMP print_bat
bc5:	CJNE A, 0x74, bc6
print_bat:
		MOV DPTR, #str_bats1
		LCALL print
bc6:	RET

; pits check
pits_check:
		MOV A, R3
		CJNE A, 0x73, pc1
		SJMP print_pit
pc1:	CJNE A, 0x72, pc2
		SJMP print_pit
pc2:	MOV A, R4
		CJNE A, 0x73, pc3
		SJMP print_pit
pc3:	CJNE A, 0x72, pc4
		SJMP print_pit
pc4:	MOV A, R5
		CJNE A, 0x73, pc5
		SJMP print_pit
pc5:	CJNE A, 0x72, pc6
print_pit:
		MOV DPTR, #str_pits1
		LCALL print
pc6:	RET
		
; wumpus check
wumpus_check:
		MOV A, R3
		CJNE A, 0x76, wc1
		SJMP print_wumpus
wc1:	MOV A, R4
		CJNE A, 0x76, wc2
		SJMP print_wumpus
wc2:	MOV A, R5
		CJNE A, 0x76, wc3
print_wumpus:
		MOV DPTR, #str_wumpus1
		LCALL print
wc3:	RET

; wumpus moves through a random tunnel (p=.75)
; or stays put (p=.25). Returns C=1 if he is now in the
; player's room , C=0 otherwise.
wake_wumpus:
		MOV R7, #4
		ACALL rnd			; A = 1..4
		CJNE A, #4, ww_move
		SJMP ww_check		; 4: stays put
ww_move:
		MOV WUMPUS_DIR, A	; 1..3: tunnel to take
		MOV R0, WUMPUS
		MOV A, @R0
		ACALL get_rooms		; R3..R5 = tunnels from wumpus room
		MOV A, WUMPUS_DIR
		ADD A, #0x02		; address of R3..R5 (bank 0)
		MOV R1, A
		MOV A, @R1
		MOV R0, WUMPUS
		MOV @R0, A			; wumpus moves
ww_check:
		MOV R0, WUMPUS
		MOV A, @R0
		MOV R1, PLAYER
		XRL A, @R1
		CLR C
		JNZ ww_done
		SETB C				; same room as the player
ww_done:
		RET

; get next rooms in R3 R4 R5 next to A (only depends on A)
get_rooms:
		MOV ROOM_TMP, A		; keep the room, MOVC overwrites A
		MOV DPTR, #row_1
		MOVC A, @A + DPTR
		MOV R3, A
		MOV A, ROOM_TMP
		MOV DPTR, #row_2
		MOVC A, @A + DPTR
		MOV R4, A
		MOV A, ROOM_TMP
		MOV DPTR, #row_3
		MOVC A, @A + DPTR
		MOV R5, A
		RET

; print_int (R6) R6 between 0 and 99
print_int:
		MOV A, R6
		MOV B, #10
		DIV AB
		JZ rest
		ACALL print_digit
rest:	MOV A, B
		ACALL print_digit
		RET
		
; print_digit (A) A between 0 and 9
print_digit:
		ADD A, #48
		JNB TI, $
		CLR TI
		MOV SBUF, A
		RET

; print (DPTR -> string)
print:	MOV R7, #0
S1:		MOV A, R7
		MOVC A, @A + DPTR
		JZ ENDCH
		JNB TI, $
		CLR TI
		MOV SBUF, A
		INC R7
		SJMP S1
ENDCH:	RET

; swap (RAM[R0] and RAM[R1])
swap:	MOV A, @R0
		XCH A, @R1
		XCH A, @R0
		RET

; initialization using Fisher-Yates
init:	MOV PTR, #0x64
		MOV A, #1
loop1:	MOV @PTR, A
		INC PTR
		INC A
		CJNE A, #21, loop1
    	MOV R7, #20
loop2:	DEC PTR
		ACALL rnd
		ADD A, #0x63
		MOV R0, A
		ACALL swap
		CJNE PTR, #0x72, sp2  ; 6 items
		RET
sp2:	DEC R7
		SJMP loop2
		
; store (todo use more legant solutiion) positions todo use ptr here
store:	SETB RS1
		MOV R0, PLAYER
		MOV A, @R0
		MOV R7, A
		MOV R0, WUMPUS
		MOV A, @R0
		MOV R6, A
		CLR RS1
		RET
		
; load (todo use more legant solutiion) positions todo use ptr here
load:   SETB RS1
        MOV A, R7
        MOV R0, PLAYER
        MOV @R0, A
        MOV A, R6
        MOV R0, WUMPUS
        MOV @R0, A
        CLR RS1
		RET
	
; rnd (R7 :: upper range inclusive)	returns in A a random number betwewen 1 and R7
; mask 0xB400
rnd:
		CLR C
		MOV A, LFSR_H
		RRC A
		MOV LFSR_H, A
		MOV A, LFSR_L
		RRC A
		MOV LFSR_L, A
		JNC END_RND
		MOV A, LFSR_H
		XRL A, #0xB4
		MOV LFSR_H, A
END_RND:
		MOV A, LFSR_L
		MOV B, R7
		DIV AB
		MOV A, B
		INC A
		RET

; map

row_1: db 0, 2,  1,  2,  3,  1,  5,  6,  1, 10,  2,  8,  3, 12,  4,  6, 15,  7, 13,  9, 11
row_2: db 0, 5,  3,  4,  5,  4,  7,  8,  7, 12,  9, 10,  9, 14, 13, 14, 17, 16, 16, 18, 17
row_3: db 0, 8, 10, 12, 14,  6, 15, 17, 11, 19, 11, 20, 13, 18, 15, 16, 18, 20, 19, 20, 19
		
; strings

blankspace: .asciiz " "
str_nlcr: .asciiz "\n\r"

str_wumpus1: .asciiz "I SMELL A WUMPUS!\n\r"
str_pits1: .asciiz "I FEEL A DRAFT\n\r"
str_bats1: .asciiz "BATS NEARBY!\n\r"
str_location1: .asciiz "YOU ARE IN ROOM "
str_location2: .asciiz "TUNNELS LEAD TO "

str_welcome: .asciiz "\n\rHUNT THE WUMPUS\n\r"

str_shoot_or_move: .asciiz "SHOOT OR MOVE (S-M)?"
str_move: .asciiz "\n\rWHERE TO?"
str_invalid_move: .asciiz "NOT POSSIBLE -\n\r"
str_bump_wumpus: .asciiz "... OOPS! BUMPED A WUMPUS!\n\r"
str_fell_pit: .asciiz "YYYIIIIEEEE . . . FELL IN PIT\n\r"
str_bump_bat: .asciiz "ZAP--SUPER BAT SNATCH! ELSEWHEREVILLE FOR YOU!\n\r"
str_end_wumpus: .asciiz "TSK TSK TSK- WUMPUS GOT YOU!\n\r"
str_game_over: .asciiz "HA HA HA - YOU LOSE!\n\r"
str_retry: .asciiz "SAME SET-UP (Y-N)?"

str_rooms: .asciiz "\n\rNO. OF ROOMS(1-5)?"
str_room: .asciiz "\n\rROOM #?"
str_error: .asciiz "\n\rARROWS AREN'T THAT CROOKED - TRY ANOTHER ROOM"
std_win1: .asciiz "\n\rAHA! YOU GOT THE WUMPUS!\n\r"
std_win2: .asciiz "HEE HEE HEE - THE WUMPUS'LL GETCHA NEXT TIME!!\n\r" 
std_hit_player: .asciiz "\n\rOUCH! ARROW GOT YOU!\n\r"
std_missed: .asciiz "\n\rMISSED\n\r"

str_ins:   .asciiz "\n\rINSTRUCTIONS (Y-N)?"

str_ins_1: .asciiz "WELCOME TO 'HUNT THE WUMPUS'\n\r  THE WUMPUS LIVES IN A CAVE OF 20 ROOMS. EACH ROOM\n\rHAS 3 TUNNELS LEADING TO OTHER ROOMS. (LOOK AT A\n\rDODECAHEDRON TO SEE HOW THIS WORKS-IF YOU DON'T KNOW\n\rWHAT A DODECAHEDRON IS, ASK SOMEONE)\n\r"
str_ins_2: .asciiz "\n\r     HAZARDS:\n\r BOTTOMLESS PITS - TWO ROOMS HAVE BOTTOMLESS PITS IN THEM\n\r     IF YOU GO THERE, YOU FALL INTO THE PIT (& LOSE!)\n\r SUPER BATS - TWO OTHER ROOMS HAVE SUPER BATS. IF YOU\n\r"
str_ins_3: .asciiz "     GO THERE, A BAT GRABS YOU AND TAKES YOU TO SOME OTHER\n\r     ROOM AT RANDOM. (WHICH MIGHT BE TROUBLESOME)\n\r\n\r"
str_ins_4: .asciiz "     WUMPUS:\n\r THE WUMPUS IS NOT BOTHERED BY THE HAZARDS (HE HAS SUCKER\n\r FEET AND IS TOO BIG FOR A BAT TO LIFT).  USUALLY\n\r HE IS ASLEEP. TWO THINGS WAKE HIM UP: YOUR ENTERING\n\r"
str_ins_5: .asciiz " HIS ROOM OR YOUR SHOOTING AN ARROW.\n\r     IF THE WUMPUS WAKES, HE MOVES (P=.75) ONE ROOM\n\r OR STAYS STILL (P=.25). AFTER THAT, IF HE IS WHERE YOU\n\r ARE, HE EATS YOU UP (& YOU LOSE!)\n\r"
str_ins_6: .asciiz "\n\r\n\r     YOU:\n\r EACH TURN YOU MAY MOVE OR SHOOT A CROOKED ARROW\n\r   MOVING: YOU CAN GO ONE ROOM (THRU ONE TUNNEL)\n\r   ARROWS: YOU HAVE 5 ARROWS. YOU LOSE WHEN YOU RUN OUT.\n\r"
str_ins_7: .asciiz "   EACH ARROW CAN GO FROM 1 TO 5 ROOMS. YOU AIM BY TELLING\n\r   THE COMPUTER THE ROOM#S YOU WANT THE ARROW TO GO TO.\n\r   IF THE ARROW CAN'T GO THAT WAY (IE NO TUNNEL) IT MOVES\n\r"
str_ins_8: .asciiz "   AT RAMDOM TO THE NEXT ROOM.\n\r     IF THE ARROW HITS THE WUMPUS, YOU WIN.\n\r     IF THE ARROW HITS YOU, YOU LOSE.\n\r\n\r    WARNINGS:\n\r     WHEN YOU ARE ONE ROOM AWAY FROM WUMPUS OR HAZARD,\n\r"
str_ins_9: .asciiz "    THE COMPUTER SAYS:\n\r WUMPUS-  'I SMELL A WUMPUS'\n\r BAT   -  'BATS NEARBY'\n\r PIT   -  'I FEEL A DRAFT'\n\r"