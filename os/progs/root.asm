; BUILT-IN ROOT FINDING PROGRAMS
; Functions to find the square root and other roots for use within the
; Calculator mode and other programs.

PROGS_SQRT
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_SQRT_INST		; PROG_H_IBASE
	!word	PROGS_SQRT_DATA		; PROG_H_DBASE
	!byte	$3D			; PROG_H_ICOUNT
	!byte	$0A			; PROG_H_DCOUNT
	!word	$0000

PROGS_SQRT_INST
	; The first step is to perform range reduction by splitting the mantissa
	; and exponent and using only the mantissa for Newton-Raphson iteration.
	; The exponent is then converted later on and used as part of the
	; result.

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$08	; Check if input is equal to 0
	!byte	PROG_OP_EQU,	$00
	!byte	PROG_OP_GOIF,	$FF	; If so then return 0

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$08	; Check if input is less than 0
	!byte	PROG_OP_LTN,	$00
	!byte	PROG_OP_GOIF,	$3B	; If so then return NaN

	!byte	PROG_OP_FSPLIT,	$00	; Split float into mantissa and exponent
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'e'	; Store exponent in e

	!byte	PROG_OP_ABS,	$00	; Find abs value in order to use floor
	!byte	PROG_OP_PUSH,	$03	; Divide exponent by 2
	!byte	PROG_OP_DIV,	$00
	!byte	PROG_OP_DUP,	$00	; Duplicate divided exponent
	!byte	PROG_OP_FLOOR,	$00	; Find floor of divided exponent
	!byte	PROG_OP_EQU,	$00	; Check if no remainder
	!byte	PROG_OP_GOIF,	$1F	; If so then is even; no change needed

	!byte	PROG_OP_GET,	'e'	; Get exponent
	!byte	PROG_OP_PUSH,	$04	; Decrement by 1
	!byte	PROG_OP_SUB,	$00
	!byte	PROG_OP_SET,	'e'

	!byte	PROG_OP_PUSH,	$05	; Push 10
	!byte	PROG_OP_MUL,	$00	; Multiply mantissa by 10
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'm'	; Store mantissa in m

	; The square root of X is computed using Newton-Raphson iteration. An
	; initial estimate is used as the starting value for the iterative
	; approximation process using a linear expression dependent on whether
	; the exponent is odd or even.

	!byte	PROG_OP_PUSH,	$06	; Find initial estimate using formula
	!byte	PROG_OP_MUL,	$00	; (m * 0.089) + 2.8
	!byte	PROG_OP_PUSH,	$07
	!byte	PROG_OP_ADD,	$00

	!byte	PROG_OP_GOTO,	$25	; Start estimate computation

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'm'	; Store mantissa in m

	!byte	PROG_OP_PUSH,	$01	; Find initial estimate using formula
	!byte	PROG_OP_MUL,	$00	; (m * 0.28) + 0.89
	!byte	PROG_OP_PUSH,	$02
	!byte	PROG_OP_ADD,	$00

	!byte	PROG_OP_PUSH,	$00	; Use i as count of iterations remaining
	!byte	PROG_OP_SET,	'i'

	!byte	PROG_OP_DUP,	$00	; Duplicate current estimate
	!byte	PROG_OP_GET,	'm'	; Get mantissa
	!byte	PROG_OP_SWAP,	$00	; Swap to divide mantissa by estimate
	!byte	PROG_OP_DIV,	$00
	!byte	PROG_OP_ADD,	$00	; Add current estimate
	!byte	PROG_OP_PUSH,	$03	; Divide by 2
	!byte	PROG_OP_DIV,	$00

	!byte	PROG_OP_GET,	'i'	; Decrement iteration count
	!byte	PROG_OP_PUSH,	$04
	!byte	PROG_OP_SUB,	$00
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'i'

	!byte	PROG_OP_GOIF,	$27	; If nonzero then compute next estimate

	; Now that we have a result from the approximation process, we then
	; scale the result with the initial exponent from the input divided by
	; 2.

	!byte	PROG_OP_FSPLIT,	$00	; Split result float
	!byte	PROG_OP_GET,	'e'	; Get input exponent
	!byte	PROG_OP_PUSH,	$03	; Divide exponent by 2
	!byte	PROG_OP_DIV,	$00
	!byte	PROG_OP_ADD,	$00	; Add input exponent to result
	!byte	PROG_OP_FJOIN,	$00	; Join to form scaled result float

	!byte	PROG_OP_RETURN,	$00	; Return result float

	!byte	PROG_OP_DROP,	$00
	!byte	PROG_OP_PUSH,	$09	; Push NaN for negative mantissa input

PROGS_SQRT_DATA
	!byte	$30, $00, $00, $00, $00, $00, $00, $00		; 3
	!byte	$28, $00, $00, $00, $00, $00, $01, FLOAT_S_ENEG	; 0.28
	!byte	$89, $00, $00, $00, $00, $00, $01, FLOAT_S_ENEG	; 0.89
	!byte	$20, $00, $00, $00, $00, $00, $00, $00		; 2
	!byte	$10, $00, $00, $00, $00, $00, $00, $00		; 1
	!byte	$10, $00, $00, $00, $00, $00, $01, $00		; 10
	!byte	$89, $00, $00, $00, $00, $00, $02, FLOAT_S_ENEG	; 0.089
	!byte	$28, $00, $00, $00, $00, $00, $00, $00		; 2.8
	!byte	$00, $00, $00, $00, $00, $00, $00, $00		; 0
	!byte	$00, $00, $00, $00, $00, $00, $00, FLOAT_S_NAN	; NaN

PROGS_CBRT
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_CBRT_INST		; PROG_H_IBASE
	!word	PROGS_CBRT_DATA		; PROG_H_DBASE
	!byte	$02			; PROG_H_ICOUNT
	!byte	$02			; PROG_H_DCOUNT
	!word	$0000

PROGS_CBRT_INST
	; To compute the cube root, we defer to using the general nth-root
	; function instead of calling POW with the power of 1 / 3, since the
	; former has better support for negative X.

	!byte	PROG_OP_PUSH,	$00
	!byte	PROG_OP_CALL,	$01

PROGS_CBRT_DATA
	!byte	$30, $00, $00, $00, $00, $00, $00, $00		; 3
	!raw	"Y", 'R' | $80, "X", 0, 0, 0, 0, 0

PROGS_ROOT
	!raw	"XY>A", 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_ROOT_INST		; PROG_H_IBASE
	!word	PROGS_ROOT_DATA		; PROG_H_DBASE
	!byte	$1A			; PROG_H_ICOUNT
	!byte	$05			; PROG_H_DCOUNT
	!word	$0000

PROGS_ROOT_INST
	; The nth root is computed by raising X to the power of 1 / Y. If Y is
	; odd, then negative X is accepted by using |X| ^ (1 / Y), and then
	; using the sign of X for the result.

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$01	; Add 1 to Y
	!byte	PROG_OP_ADD,	$00
	!byte	PROG_OP_PUSH,	$02	; If Y + 1 is even (Y is odd) and
	!byte	PROG_OP_DIV,	$00	; therefore if (Y + 1) / 2 is an
	!byte	PROG_OP_DUP,	$00	; integer, then allow handling of -ve X
	!byte	PROG_OP_FLOOR,	$00
	!byte	PROG_OP_EQU,	$00
	!byte	PROG_OP_GOIF,	$0C

	!byte	PROG_OP_CALL,	$03	; Compute X ^ (1 / Y)
	!byte	PROG_OP_CALL,	$04
	!byte	PROG_OP_RETURN,	$00

	!byte	PROG_OP_SWAP,	$00
	!byte	PROG_OP_DUP,	$00	; Store input X in local x and find |X|
	!byte	PROG_OP_SET,	'x'
	!byte	PROG_OP_ABS,	$00
	!byte	PROG_OP_SWAP,	$00

	!byte	PROG_OP_CALL,	$03	; Compute |X| ^ (1 / Y)
	!byte	PROG_OP_CALL,	$04

	!byte	PROG_OP_GET,	'x'	; If original X >= 0 (is positive)
	!byte	PROG_OP_PUSH,	$00
	!byte	PROG_OP_GEQ,	$00
	!byte	PROG_OP_GOIF,	$FF	; Then return as is

	!byte	PROG_OP_PUSH,	$00	; Negate result by subtracting from 0
	!byte	PROG_OP_SWAP,	$00
	!byte	PROG_OP_SUB,	$00

PROGS_ROOT_DATA
	!byte	$00, $00, $00, $00, $00, $00, $00, $00		; 0
	!byte	$10, $00, $00, $00, $00, $00, $00, $00		; 1
	!byte	$20, $00, $00, $00, $00, $00, $00, $00		; 2
	!raw	"1/X", 0, 0, 0, 0, 0
	!raw	"B^X", 0, 0, 0, 0, 0