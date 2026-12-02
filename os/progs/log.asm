; BUILT-IN LOGARITHM PROGRAMS
; Functions for computing logarithms of values in any base.

PROGS_LN
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_LN_INST		; PROG_H_IBASE
	!word	PROGS_LN_DATA		; PROG_H_DBASE
	!byte	$52			; PROG_H_ICOUNT
	!byte	$0B			; PROG_H_DCOUNT
	!word	$0000

PROGS_LN_INST
	; The first step is to determine whether the input is within the domain
	; of the logarithm function (which is X > 0).

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$07	; If X = infinity, then return infinity
	!byte	PROG_OP_EQU,	$00
	!byte	PROG_OP_GOIF,	$FF

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$00	; Push 0
	!byte	PROG_OP_GTN,	$00
	!byte	PROG_OP_GOIF,	$0B	; If X > 0, then continue

	!byte	PROG_OP_DROP,	$00	; Otherwise return NaN
	!byte	PROG_OP_PUSH,	$06
	!byte	PROG_OP_RETURN,	$00

	; The next step is to reduce the range of the input (X), since the
	; approximation for LN(X) is the most accurate in the range
	; [1 / SQRT(2), SQRT(2)]. This is achieved by repeatedly multiplying or
	; dividing the input by 2 until it is within the range, with local k
	; incremented or decremented such that the in-range value multiplied
	; by 2 ^ k is equal to the original mantissa. We also need to ensure
	; that the range reduction method does not take O(LOG2(X)) time to
	; process, since repeated division by 2 will be very slow for
	; significantly large numbers, and the same for multiplication for small
	; numbers. This is addressed using the identity
	; LN(A * (10 ^ B)) = LN(A) + (B * LN(10)), whereby we compute LN for the
	; mantissa and then add the exponent scaled by LN(10).

	!byte	PROG_OP_FSPLIT,	$00	; Split float into mantissa and exponent
	!byte	PROG_OP_SWAP,	$00	; Swap to save exponent for later

	!byte	PROG_OP_PUSH,	$00	; Initialise local k to be 0
	!byte	PROG_OP_SET,	'k'

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$04	; If current value < 1 / SQRT(2), then
	!byte	PROG_OP_GEQ,	$00	; multiply to get in range
	!byte	PROG_OP_GOIF,	$1A

	!byte	PROG_OP_PUSH,	$02	; Multiply current value by 2
	!byte	PROG_OP_MUL,	$00

	!byte	PROG_OP_GET,	'k'	; Decrement local k by 1
	!byte	PROG_OP_PUSH,	$01
	!byte	PROG_OP_SUB,	$00
	!byte	PROG_OP_SET,	'k'

	!byte	PROG_OP_GOTO,	$0F

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_PUSH,	$05	; If current value > SQRT(2), then
	!byte	PROG_OP_LEQ,	$00	; divide to get in range
	!byte	PROG_OP_GOIF,	$25

	!byte	PROG_OP_PUSH,	$02	; Divide current value by 2
	!byte	PROG_OP_DIV,	$00

	!byte	PROG_OP_GET,	'k'	; Increment local k by 1
	!byte	PROG_OP_PUSH,	$01
	!byte	PROG_OP_ADD,	$00
	!byte	PROG_OP_SET,	'k'

	!byte	PROG_OP_GOTO,	$1A

	; Now that the range is reduced, we can use the fact that
	; LN(X) = LN(reduced input) + (k * LN(2)) to evaluate the final result.
	; We can push k * LN(2) now, add it to the Taylor series approximation
	; result later, and free up local k for use with the approximation
	; process.

	!byte	PROG_OP_GET,	'k'	; Multiply local k by LN(2)
	!byte	PROG_OP_PUSH,	$08
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_SWAP,	$00	; Swap so range-reduced input is on top

	; Next, we will use the Taylor series approximation of ATANH(X) combined
	; with the identity LN(X) = 2 * ATANH((X - 1) / (X + 1)). The series in
	; use is
	; ATANH(X) = X + ((X ^ 3) / 3) + ((X ^ 5) / 5) + ((X ^ 7) / 7) + ...,
	; which can be used as a LN approximation where z = (X - 1) / (X + 1),
	; and LN(X) = 2 * ATANH(z).

	!byte	PROG_OP_DUP,	$00	; Duplicate since X is used twice
	!byte	PROG_OP_PUSH,	$01	; Push 1
	!byte	PROG_OP_SUB,	$00	; Subtract 1 from X
	!byte	PROG_OP_SWAP,	$00	; Swap to get X again
	!byte	PROG_OP_PUSH,	$01	; Push 1
	!byte	PROG_OP_ADD,	$00	; Add 1 to X
	!byte	PROG_OP_DIV,	$00	; Divide X - 1 by X + 1

	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_MUL,	$00	; Multiply z by itself to square
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'z'	; Store as local z
	!byte	PROG_OP_MUL,	$00	; Multiply again to get z ^ 3
	!byte	PROG_OP_SET,	'n'	; Store as local n (current numerator)

	!byte	PROG_OP_PUSH,	$03	; Push 3
	!byte	PROG_OP_SET,	'k'	; Store as local k (current denominator)

	!byte	PROG_OP_GET,	'n'	; Get current numerator
	!byte	PROG_OP_GET,	'k'	; Get current denominator
	!byte	PROG_OP_DIV,	$00	; Divide numerator by denominator
	!byte	PROG_OP_ADD,	$00	; Add to result

	!byte	PROG_OP_GET,	'k'	; Increment local k (denominator) by 2
	!byte	PROG_OP_PUSH,	$02
	!byte	PROG_OP_ADD,	$00
	!byte	PROG_OP_DUP,	$00
	!byte	PROG_OP_SET,	'k'

	!byte	PROG_OP_PUSH,	$09	; If k > 11, then finish approximation
	!byte	PROG_OP_GTN,	$00
	!byte	PROG_OP_GOIF,	$4B

	!byte	PROG_OP_GET,	'n'	; Get current numerator
	!byte	PROG_OP_GET,	'z'	; Get z as squared factor
	!byte	PROG_OP_MUL,	$00	; Multiply to increment power by 2
	!byte	PROG_OP_SET,	'n'	; Store back as current numerator

	!byte	PROG_OP_GOTO,	$3A

	; Finally, we need to multiply the result by 2 and add on the
	; previously-computed k * LN(2) in addition to the original input
	; exponent multiplied by LN(10).

	!byte	PROG_OP_PUSH,	$02	; Multiply result by 2, since
	!byte	PROG_OP_MUL,	$00	; LN(X) = 2 * ATANH(z)

	!byte	PROG_OP_ADD,	$00	; Add k * LN(2) from stack

	!byte	PROG_OP_SWAP,	$00	; Get exponent from stack
	!byte	PROG_OP_PUSH,	$0A	; Add exponent * LN(10)
	!byte	PROG_OP_MUL,	$00
	!byte	PROG_OP_ADD,	$00

PROGS_LN_DATA
	!byte	$00, $00, $00, $00, $00, $00, $00, $00		; 0
	!byte	$10, $00, $00, $00, $00, $00, $00, $00		; 1
	!byte	$20, $00, $00, $00, $00, $00, $00, $00		; 2
	!byte	$30, $00, $00, $00, $00, $00, $00, $00		; 3
	!byte	$70, $71, $06, $78, $11, $87, $01, $00		; 1 / SQRT(2)
	!byte	$14, $14, $21, $35, $62, $37, $00, $00		; SQRT(2)
	!byte	$00, $00, $00, $00, $00, $00, $00, FLOAT_S_NAN	; NaN
	!byte	$00, $00, $00, $00, $00, $00, $00, FLOAT_S_INF	; Inf
	!byte	$69, $31, $47, $18, $05, $60, $01, FLOAT_S_ENEG	; LN(2)
	!byte	$11, $00, $00, $00, $00, $00, $01, $00		; 11
	!byte	$23, $02, $58, $50, $92, $99, $00, $00		; LN(10)

PROGS_LOG
	!raw	"X>A", 0, 0, 0, 0, 0	; PROG_H_SIG
	!word	PROGS_LOG_INST		; PROG_H_IBASE
	!word	PROGS_LOG_DATA		; PROG_H_DBASE
	!byte	$03			; PROG_H_ICOUNT
	!byte	$02			; PROG_H_DCOUNT
	!word	$0000

PROGS_LOG_INST
	!byte	PROG_OP_CALL,	$00	; Compute LN(X)
	!byte	PROG_OP_PUSH,	$01	; Divide by LN(10)
	!byte	PROG_OP_DIV,	$00

PROGS_LOG_DATA
	!raw	"LN", 0, 0, 0, 0, 0, 0
	!byte	$23, $02, $58, $50, $92, $99, $00, $00		; LN(10)