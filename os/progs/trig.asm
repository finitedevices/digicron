; BUILT-IN TRIGONOMETRY PROGRAMS
; Trigonometry functions for computing the sine, cosine and tangent of values.

PROGS_SIN
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_SIN_INST		; PROG_H_IBASE
	!word	PROGS_SIN_DATA		; PROG_H_DBASE
	!byte	$04			; PROG_H_ICOUNT
	!byte	$02			; PROG_H_DCOUNT
	!word	$0000

PROGS_SIN_INST
	; SIN(X) is computed using the identity SIN(X) = COS((PI / 2) - X),
	; since COS is the primary function used for trigonometric computation,
	; as it is an even function.

	!byte	PROG_OP_PUSH,	$00	; Push PI / 2
	!byte	PROG_OP_SWAP,	$00
	!byte	PROG_OP_SUB,	$00	; Subtract input from PI / 2
	!byte	PROG_OP_CALL,	$01	; Call COS function

PROGS_SIN_DATA
	!byte	$15, $70, $79, $63, $26, $80, $00, $00		; PI / 2
	!raw	"COS", 0, 0, 0, 0, 0

PROGS_COS
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_COS_INST		; PROG_H_IBASE
	!word	PROGS_COS_DATA		; PROG_H_DBASE
	!byte	$3C			; PROG_H_ICOUNT
	!byte	$0F			; PROG_H_DCOUNT
	!word	$0000

PROGS_COS_INST
	; The first step is to reduce the range of the input (X), since COS(X)
	; results in a periodic wave that repeats at 2 * PI, and is mirrored at
	; PI. We do this by computing the input modulo 2 * PI, and if the result
	; is >= PI, then we subtract the result from PI, since this results in
	; greater accuracy for our Taylor series approximation.

	!byte	PROG_OP_ABS,	$00	; Get absolute value of input
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$0A	; Push 2 * PI
	!byte	PROG_OP_DIV,	$00	; Divide input by 2 * PI to get turns
	!byte	PROG_OP_FLOOR,	$00	; Compute floor to get nearest turn
	!byte	PROG_OP_PUSH,	$0A	; Push 2 * PI
	!byte	PROG_OP_MUL,	$00	; Multiply to convert back into radians
	!byte	PROG_OP_SUB,	$00	; Subtract from original to get modulo

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$0B	; Push PI
	!byte	PROG_OP_LTN,	$00	; If modulo result < PI
	!byte	PROG_OP_GOIF,	$0F	; Then don't mirror at point of symmetry

	!byte	PROG_OP_PUSH,	$0A	; Push 2 * PI
	!byte	PROG_OP_SWAP,	$00	; Swap with modulo result
	!byte	PROG_OP_SUB,	$00	; Subtract modulo from 2 * PI

	; We pre-compute X ^ 2 and store this as local x, since each subsequent
	; term of the Taylor series approximation is multiplied by X ^ 2. This
	; value is also stored in local n (which holds the current X term) since
	; the first term of the Taylor series (bar 1) is X ^ 2.

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_MUL,	$00	; Multiply input by itself to square
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'x'	; Store squared input into x
	!byte	PROG_OP_SET,	'n'	; Store in n

	!byte	PROG_OP_PUSH,	$09	; Use i as count of iterations remaining
	!byte	PROG_OP_SET,	'i'

	; The next step is to push the pre-computed coefficient denominators for
	; the Taylor series approximation of COS(X) onto the stack. Each
	; subsequent term pops the next denominator from the stack.

	!byte	PROG_OP_PUSH,	$08	; Push factorials of even numbers from
	!byte	PROG_OP_PUSH,	$07	; 16! to 2! alternating in sign
	!byte	PROG_OP_PUSH,	$06
	!byte	PROG_OP_PUSH,	$05
	!byte	PROG_OP_PUSH,	$04
	!byte	PROG_OP_PUSH,	$03
	!byte	PROG_OP_PUSH,	$02
	!byte	PROG_OP_PUSH,	$01
	!byte	PROG_OP_PUSH,	$00	; Push starting value of 1

	; Now we divide the current value of n (X to the relevant power in the
	; Taylor series) by the current denominator.

	!byte	PROG_OP_SWAP,	$00	; Swap result with factorial to use
	!byte	PROG_OP_GET,	'n'	; Get current numerator
	!byte	PROG_OP_SWAP,	$00	; Swap to divide numerator by factorial
	!byte	PROG_OP_DIV,	$00
	!byte	PROG_OP_ADD,	$00	; Add to result

	; Then we update n by multiplying it by local x (which is X ^ 2). This
	; means that each subseqeunt term has increasing powers (X ^ 4, X ^ 6,
	; X ^ 8, X ^ 10 ...)

	!byte	PROG_OP_GET,	'n'	; Get current numerator
	!byte	PROG_OP_GET,	'x'	; Get input as squared factor
	!byte	PROG_OP_MUL,	$00	; Multiply to increment power by 2
	!byte	PROG_OP_SET,	'n'	; Store back as current numerator

	!byte	PROG_OP_GET,	'i'	; Decrement iteration count
	!byte	PROG_OP_PUSH,	$00
	!byte	PROG_OP_SUB,	$00
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'i'

	!byte	PROG_OP_GOIF,	$1F	; If nonzero then process next term

	; Since the range of COS(X) is [-1, 1], we finally clamp the result, as
	; the approximation may result in values that slightly fall outside this
	; range. We also return a clean 0 value if the result is significantly
	; small and can reasonably be expected to come to 0 within the precision
	; parameters.

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_ABS,	$00
	!byte	PROG_OP_PUSH,	$0D	; Push 1E-11 (epsilon)
	!byte	PROG_OP_LTN,	$00	; If result < epsilon
	!byte	PROG_OP_GOIF,	$3A	; Then return 0

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$0C	; Push -1
	!byte	PROG_OP_GEQ,	$00	; If result >= -1
	!byte	PROG_OP_GOIF,	$FF	; Then return result

	!byte	PROG_OP_DROP,	$00	; Otherwise bound result to -1
	!byte	PROG_OP_PUSH,	$0C
	!byte	PROG_OP_RETURN,	$00

	!byte	PROG_OP_DROP,	$00	; Otherwise bound result to 0
	!byte	PROG_OP_PUSH,	$0E

PROGS_COS_DATA
	!byte	$10, $00, $00, $00, $00, $00, $00, $00		; 1
	!byte	$20, $00, $00, $00, $00, $00, $00, FLOAT_S_MNEG	; -2!
	!byte	$24, $00, $00, $00, $00, $00, $01, $00		; 4!
	!byte	$72, $00, $00, $00, $00, $00, $02, FLOAT_S_MNEG	; -6!
	!byte	$40, $32, $00, $00, $00, $00, $04, $00		; 8!
	!byte	$36, $28, $80, $00, $00, $00, $06, FLOAT_S_MNEG	; -10!
	!byte	$47, $90, $01, $60, $00, $00, $08, $00		; 12!
	!byte	$87, $17, $82, $91, $20, $00, $10, FLOAT_S_MNEG	; -14!
	!byte	$20, $92, $27, $89, $88, $80, $13, $00		; 16!
	!byte	$80, $00, $00, $00, $00, $00, $00, $00		; 8
	!byte	$62, $83, $18, $53, $07, $18, $00, $00		; 2 * PI
	!byte	$31, $41, $59, $26, $53, $59, $00, $00		; PI
	!byte	$10, $00, $00, $00, $00, $00, $00, FLOAT_S_MNEG	; -1
	!byte	$10, $00, $00, $00, $00, $00, $11, FLOAT_S_ENEG	; 1E-11
	!byte	$00, $00, $00, $00, $00, $00, $00, $00		; 0

PROGS_TAN
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_TAN_INST		; PROG_H_IBASE
	!word	PROGS_TAN_DATA		; PROG_H_DBASE
	!byte	$05			; PROG_H_ICOUNT
	!byte	$02			; PROG_H_DCOUNT
	!word	$0000

PROGS_TAN_INST
	; TAN(X) is computed using the identity TAN(X) = SIN(X) / COS(X). We
	; could use a Taylor series approximation for TAN(X) or COT(X) here,
	; since it would be quicker; however, it is much less accurate near the
	; asymptotes compared to when using this identity.

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_CALL,	$00	; Compute sine of input
	!byte	PROG_OP_SWAP,	$00
	!byte	PROG_OP_CALL,	$01	; Compute cosine of input
	!byte	PROG_OP_DIV,	$00	; Divide sine by cosine to get tangent

PROGS_TAN_DATA
	!raw	"SIN", 0, 0, 0, 0, 0
	!raw	"COS", 0, 0, 0, 0, 0

PROGS_ASIN
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_ASIN_INST		; PROG_H_IBASE
	!word	PROGS_ASIN_DATA		; PROG_H_DBASE
	!byte	$46			; PROG_H_ICOUNT
	!byte	$10			; PROG_H_DCOUNT
	!word	$0000

PROGS_ASIN_INST
	; The first step is to determine whether the input is within the domain
	; of the arcsine function (which is [-1, 1]), and to additionally
	; determine whether to perform range reduction to improve accuracy
	; towards -1 and 1 (where |X| >= 1 / SQRT(2)), since the approximation
	; in use is less accurate near the asymptotes of ASIN(X).

	!byte	PROG_OP_DUP,	$00	; Keep original input on stack
	!byte	PROG_OP_ABS,	$00	; Compute using absolute value of input
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$0B
	!byte	PROG_OP_EQU,	$00	; If |X| = 1
	!byte	PROG_OP_GOIF,	$12	; Then compute identity approximation
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$0D
	!byte	PROG_OP_LTN,	$00	; If |X| < 1 / SQRT(2)
	!byte	PROG_OP_GOIF,	$18	; Then compute regular approximation
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$0B
	!byte	PROG_OP_LTN,	$00	; If |X| < 1
	!byte	PROG_OP_GOIF,	$12	; Then compute identity approximation

	; If the input falls outside the domain of [-1, 1], then return NaN.

	!byte	PROG_OP_DROP,	$00
	!byte	PROG_OP_DROP,	$00
	!byte	PROG_OP_PUSH,	$0C	; Return NaN instead (outside of domain
	!byte	PROG_OP_RETURN, $00	; [-1, 1])

	; When range reduction is required, it is performed using the identity
	; ASIN(X) = (PI / 2) - ASIN(SQRT(1 - (X ^ 2))) (where X >= 0) or
	; ASIN(X) = ASIN(SQRT(1 - (X ^ 2))) - (PI / 2) (where X < 0). The
	; subtraction to or from PI / 2 is performed towards the end of this
	; program after the Chebyshev approximation has been computed.

	!byte	PROG_OP_DUP,	$00	; Square input
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_PUSH,	$0B	; Push 1
	!byte	PROG_OP_SWAP,	$00	; Swap 1 with squared input
	!byte	PROG_OP_SUB,	$00	; Compute 1 - (input ^ 2)
	!byte	PROG_OP_CALL,	$0E	; Call square root function

	; Local n holds the value for the current power of X (range-reduced as
	; appropriate) in the Chebyshev polynomial used for appoximation. We
	; also store the first power of X in local x, since each subsequent term
	; of the Chebyshev polynomial approximation is multiplied by X.

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'n'	; Store input into n
	!byte	PROG_OP_SET,	'x'	; Also store into x

	!byte	PROG_OP_PUSH,	$0A	; Use i as count of iterations remaining
	!byte	PROG_OP_SET,	'i'

	; The next step is to push the pre-computed coefficients for the
	; Chebyshev polynomial approximation of ASIN(X) onto the stack. Each
	; subsequent term pops the next coefficient from the stack.

	!byte	PROG_OP_PUSH,	$09	; Push coefficients for ASIN(X)
	!byte	PROG_OP_PUSH,	$08	; Chebyshev polynomial
	!byte	PROG_OP_PUSH,	$07
	!byte	PROG_OP_PUSH,	$06
	!byte	PROG_OP_PUSH,	$05
	!byte	PROG_OP_PUSH,	$04
	!byte	PROG_OP_PUSH,	$03
	!byte	PROG_OP_PUSH,	$02
	!byte	PROG_OP_PUSH,	$01
	!byte	PROG_OP_PUSH,	$00	; Push starting value of 0

	; Now we multiply the current value of n (X to the relevant power in the
	; Chebyshev polynomial) by the current coefficient.

	!byte	PROG_OP_SWAP,	$00	; Swap result with coefficient to use
	!byte	PROG_OP_GET,	'n'	; Get current numerator
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_ADD,	$00	; Add to result

	; Then we update n by multiplying it by local x (which is input X). This
	; means that each subsequent term has increasing powers (X, X ^ 2,
	; X ^ 3, X ^ 4 ...)

	!byte	PROG_OP_GET,	'n'	; Get current numerator
	!byte	PROG_OP_GET,	'x'	; Get input as squared factor
	!byte	PROG_OP_MUL,	$00	; Multiply to increment power
	!byte	PROG_OP_SET,	'n'	; Store back as current numerator

	!byte	PROG_OP_GET,	'i'	; Decrement iteration count
	!byte	PROG_OP_PUSH,	$0B
	!byte	PROG_OP_SUB,	$00
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'i'

	!byte	PROG_OP_GOIF,	$27	; If nonzero then process next term

	; Once the Chebyshev approximation is computed, then we need to
	; determine whether to apply the subtraction of PI / 2 as part of range
	; reduction. We do this by checking if the original input indeed fell in
	; the range that requires range reduction again.

	!byte	PROG_OP_SWAP,	$00	; Get original input
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'n'	; Now use n to store original input
	!byte	PROG_OP_ABS,	$00	; Get absolute value of input
	!byte	PROG_OP_PUSH,	$0D
	!byte	PROG_OP_LTN,	$00	; If |X| < 1 / SQRT(2)
	!byte	PROG_OP_GOIF,	$3F	; Then return non range reduced

	!byte	PROG_OP_PUSH,	$0F	; Push PI / 2
	!byte	PROG_OP_SWAP,	$00	; Swap PI / 2 with result
	!byte	PROG_OP_SUB,	$00	; Subtract result from PI / 2

	; Finally, we negate the result if required to match the sign of the
	; original input.

	!byte	PROG_OP_GET,	'n'	; Get original input
	!byte	PROG_OP_PUSH,	$00	; Push 0
	!byte	PROG_OP_GEQ,	$00	; If original input is positive
	!byte	PROG_OP_GOIF,	$FF	; Then return as is

	!byte	PROG_OP_PUSH,	$00	; Push 0
	!byte	PROG_OP_SWAP,	$00	; Swap result with 0
	!byte	PROG_OP_SUB,	$00	; Subtract to make result negative

PROGS_ASIN_DATA
	!byte	$00, $00, $00, $00, $00, $00, $00, $00		; 0
        !byte   $10, $00, $01, $75, $56, $57, $00, $00          ; 1.0000176
        !byte   $80, $59, $52, $73, $89, $77, $04, FLOAT_S_MNEG | FLOAT_S_ENEG
        !byte   $18, $08, $09, $66, $11, $24, $01, FLOAT_S_ENEG ; 0.18080966
        !byte   $12, $38, $51, $31, $14, $05, $01, FLOAT_S_MNEG | FLOAT_S_ENEG
        !byte   $68, $39, $45, $93, $02, $01, $01, FLOAT_S_ENEG ; 0.68394593
        !byte   $17, $64, $47, $34, $08, $36, $00, FLOAT_S_MNEG ; -1.7644734
        !byte   $30, $48, $80, $44, $94, $83, $00, $00          ; 3.0488045
        !byte   $28, $02, $53, $06, $59, $63, $00, FLOAT_S_MNEG ; -2.8025307
        !byte   $11, $55, $16, $66, $62, $99, $00, $00          ; 1.1551667
	!byte	$90, $00, $00, $00, $00, $00, $00, $00		; 9
	!byte	$10, $00, $00, $00, $00, $00, $00, $00		; 1
	!byte	$00, $00, $00, $00, $00, $00, $00, FLOAT_S_NAN	; NaN
	!byte	$70, $71, $06, $78, $11, $87, $01, FLOAT_S_ENEG	; 1 / SQRT(2)
	!raw	'R' | $80, "X", 0, 0, 0, 0, 0, 0
	!byte	$15, $70, $79, $63, $26, $80, $00, $00		; PI / 2

PROGS_ACOS
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_ACOS_INST		; PROG_H_IBASE
	!word	PROGS_ACOS_DATA		; PROG_H_DBASE
	!byte	$04			; PROG_H_ICOUNT
	!byte	$02			; PROG_H_DCOUNT
	!word	$0000

PROGS_ACOS_INST
	; ACOS(X) is computed using the identity ACOS(X) = (PI / 2) - ASIN(X),
	; since ASIN is the primary function used for inverse trigonometric
	; computation.

	!byte	PROG_OP_CALL,	$00	; Compute ASIN(X)
	!byte	PROG_OP_PUSH,	$01	; Push PI / 2
	!byte	PROG_OP_SWAP,	$00	; Swap PI / 2 with result
	!byte	PROG_OP_SUB,	$00	; Subtract result from PI / 2

PROGS_ACOS_DATA
	!raw	"ASIN", 0, 0, 0, 0
	!byte	$15, $70, $79, $63, $26, $80, $00, $00		; PI / 2

PROGS_ATAN
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_ATAN_INST		; PROG_H_IBASE
	!word	PROGS_ATAN_DATA		; PROG_H_DBASE
	!byte	$08			; PROG_H_ICOUNT
	!byte	$03			; PROG_H_DCOUNT
	!word	$0000

PROGS_ATAN_INST
	; ATAN(X) is computed using the identity
	; ATAN(X) = ASIN(X / SQRT(1 + (X ^ 2))) since ASIN is the primary
	; function used for inverse trigonometric computation.

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_DUP,	$00	; Square input
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_PUSH,	$00	; Add 1
	!byte	PROG_OP_ADD,	$00
	!byte	PROG_OP_CALL,	$01	; Compute square root of (X ^ 2) + 1
	!byte	PROG_OP_DIV,	$00	; Divide original input by square root
	!byte	PROG_OP_CALL,	$02	; Compute ASIN(X)

PROGS_ATAN_DATA
	!byte	$10, $00, $00, $00, $00, $00, $00, $00		; 1
	!raw	'R' | $80, "X", 0, 0, 0, 0, 0, 0
	!raw	"ASIN", 0, 0, 0, 0