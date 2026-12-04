; BUILT-IN EXPONENTIATION PROGRAMS
; Exponentiation/power functions for use within the Calculator mode and other
; programs.

PROGS_POW2
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_POW2_INST		; PROG_H_IBASE
	!word	$0000			; PROG_H_DBASE
	!byte	$03			; PROG_H_ICOUNT
	!byte	$00			; PROG_H_DCOUNT
	!word	$0000

PROGS_POW2_INST
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_RETURN,	$00

PROGS_POW3
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_POW3_INST		; PROG_H_IBASE
	!word	$0000			; PROG_H_DBASE
	!byte	$05			; PROG_H_ICOUNT
	!byte	$00			; PROG_H_DCOUNT
	!word	$0000

PROGS_POW3_INST
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_RETURN,	$00

PROGS_POW
	!raw	"BX>A", 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_POW_INST		; PROG_H_IBASE
	!word	PROGS_POW_DATA		; PROG_H_DBASE
	!byte	$13			; PROG_H_ICOUNT
	!byte	$01			; PROG_H_DCOUNT
	!word	$0000

; TODO: Make POW program compute non-integer powers

PROGS_POW_INST
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_GOIF,	$05
	!byte	PROG_OP_DROP,	$00
	!byte	PROG_OP_PUSH,	$00
	!byte	PROG_OP_RETURN, $00
	!byte	PROG_OP_SET,	'x'
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'b'
	!byte	PROG_OP_GET,	'x'
	!byte	PROG_OP_PUSH,	$00
	!byte	PROG_OP_EQU,	$00
	!byte	PROG_OP_GOIF,	$04
	!byte	PROG_OP_GET,	'b'
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_GET,	'x'
	!byte	PROG_OP_PUSH,	$00
	!byte	PROG_OP_SUB,	$00
	!byte	PROG_OP_SET,	'x'
	!byte	PROG_OP_GOTO,	$08

PROGS_POW_DATA
	!byte	$10, $00, $00, $00, $00, $00, $00, $00

PROGS_EXP
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_EXP_INST		; PROG_H_IBASE
	!word	PROGS_EXP_DATA		; PROG_H_DBASE
	!byte	$2D			; PROG_H_ICOUNT
	!byte	$0B			; PROG_H_DCOUNT
	!word	$0000

PROGS_EXP_INST
	; The first step is to perform range reduction to get an accurate result
	; when using the Chebyshev polynomial to estimate e ^ X. Here, we are
	; using e ^ X = (10 ^ k) * (e ^ r), where k = ROUND(X / LN(10)) and
	; r = x - (k * LN(10)). This will reduce the range to
	; [-LN(10) / 2, LN(10) / 2]. We will leave k on the stack and compute
	; e ^ r, and finally multiply by 10 ^ k by incrementing the result's
	; exponent by k.

	!byte	PROG_OP_DUP,	$00	; Store input X in local x
	!byte	PROG_OP_SET,	'x'

	!byte	PROG_OP_PUSH,	$09	; Divide X by LN(10)
	!byte	PROG_OP_DIV,	$00
	!byte	PROG_OP_ROUND,	$00	; Round result to obtain k
	!byte	PROG_OP_DUP,	$00	; Use k to obtain r too

	!byte	PROG_OP_GET,	'x'
	!byte	PROG_OP_SWAP,	$00	; Swap to get k
	!byte	PROG_OP_PUSH,	$09	; Multiply k by LN(10)
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_SUB,	$00	; Compute X - (k * LN(10))

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'n'	; Store range-reduced input r into n
	!byte	PROG_OP_SET,	'x'	; Also store into x (reusing local x)

	!byte	PROG_OP_PUSH,	$0A	; Use i as count of iterations remaining
	!byte	PROG_OP_SET,	'i'

	; The next step is to push the pre-computed coefficients for the
	; Chebyshev polynomial approximation of e ^ r onto the stack. Each
	; subsequent term pops the next coefficient from the stack.

	!byte	PROG_OP_PUSH,	$08	; Push coefficients for e ^ r Chebyshev
	!byte	PROG_OP_PUSH,	$07	; polynomial
	!byte	PROG_OP_PUSH,	$06
	!byte	PROG_OP_PUSH,	$05
	!byte	PROG_OP_PUSH,	$04
	!byte	PROG_OP_PUSH,	$03
	!byte	PROG_OP_PUSH,	$02
	!byte	PROG_OP_PUSH,	$01
	!byte	PROG_OP_PUSH,	$00	; Push starting value of 1

	; Now we multiply the current value of n (r to the relevant power in the
	; Chebyshev polynomial) by the current coefficient.

	!byte	PROG_OP_SWAP,	$00	; Swap result with coefficient to use
	!byte	PROG_OP_GET,	'n'	; Get current numerator
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_ADD,	$00	; Add to result

	; Then we update n by multiplying it by local x (which is range-reduced
	; input r). This means that each subsequent term has increasing powers
	; (X, X ^ 2, X ^ 3, X ^ 4 ...)

	!byte	PROG_OP_GET,	'n'	; Get current numerator
	!byte	PROG_OP_GET,	'x'	; Get input as squared factor
	!byte	PROG_OP_MUL,	$00	; Multiply to increment power
	!byte	PROG_OP_SET,	'n'	; Store back as current numerator

	!byte	PROG_OP_GET,	'i'	; Decrement iteration count
	!byte	PROG_OP_PUSH,	$00
	!byte	PROG_OP_SUB,	$00
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'i'

	!byte	PROG_OP_GOIF,	$19	; If nonzero then process next term

	; Finally, we multiply by 10 ^ k by adding k to the result's exponent.

	!byte	PROG_OP_SWAP,	$00	; Swap to get k
	!byte	PROG_OP_SET,	'x'	; Store in local x (reuse)

	!byte	PROG_OP_FSPLIT, $00	; Split e ^ r result mantissa and exp
	!byte	PROG_OP_GET,	'x'	; Get k again
	!byte	PROG_OP_ADD,	$00	; Add k to result exponent
	!byte	PROG_OP_FJOIN,	$00	; Combine mantissa and exponent

PROGS_EXP_DATA
	!byte	$10, $00, $00, $00, $00, $00, $00, $00		; 1
        !byte   $99, $99, $99, $69, $27, $51, $01, FLOAT_S_ENEG ; 0.99999969
        !byte   $49, $99, $99, $96, $94, $13, $01, FLOAT_S_ENEG ; 0.49999997
        !byte   $16, $66, $69, $75, $46, $00, $01, FLOAT_S_ENEG ; 0.16666975
        !byte   $41, $66, $69, $74, $11, $75, $02, FLOAT_S_ENEG ; 0.041666974
        !byte   $83, $24, $96, $68, $10, $92, $03, FLOAT_S_ENEG ; 0.0083249668
        !byte   $13, $88, $05, $55, $39, $53, $03, FLOAT_S_ENEG ; 0.0013880555
        !byte   $20, $67, $81, $31, $93, $06, $04, FLOAT_S_ENEG ; 0.00020678132
        !byte   $25, $63, $59, $27, $60, $93, $05, FLOAT_S_ENEG ; 2.5635928E-5
	!byte	$23, $02, $58, $50, $92, $99, $00, $00		; LN(10)
	!byte	$80, $00, $00, $00, $00, $00, $00, $00		; 8