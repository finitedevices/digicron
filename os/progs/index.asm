; BUILT-IN PROGRAM INDEX
; A table of names of built-in programs and addresses to their contents.

PROGS
PROGS_POW2_IDX
	!raw	"X", '2' | $80, 0, 0, 0, 0, 0, 0
	!word	PROGS_POW2
PROGS_POW3_IDX
	!raw	"X", '3' | $80, 0, 0, 0, 0, 0, 0
	!word	PROGS_POW3
PROGS_POW_IDX
	!raw	"B^X", 0, 0, 0, 0, 0
	!word	PROGS_POW
PROGS_EXP_IDX
	!raw	"e^X", 0, 0, 0, 0, 0
	!word	PROGS_EXP
PROGS_INV_IDX
	!raw	"1/X", 0, 0, 0, 0, 0
	!word	PROGS_INV
PROGS_SQRT_IDX
	!raw	'R' | $80, "X", 0, 0, 0, 0, 0, 0
	!word	PROGS_SQRT
PROGS_CBRT_IDX
	!raw	'3' | $80, 'R' | $80, "X", 0, 0, 0, 0, 0
	!word	PROGS_ROOT
PROGS_ROOT_IDX
	!raw	"Y", 'R' | $80, "X", 0, 0, 0, 0, 0
	!word	PROGS_ROOT
PROGS_LOG_IDX
	!raw	"LOG", 0, 0, 0, 0, 0
	!word	PROGS_LOG
PROGS_LN_IDX
	!raw	"LN", 0, 0, 0, 0, 0, 0
	!word	PROGS_LN
PROGS_FLOOR_IDX
	!raw	"FLOOR", 0, 0, 0
	!word	PROGS_FLOOR
PROGS_SIN_IDX
	!raw	"SIN", 0, 0, 0, 0, 0
	!word	PROGS_SIN
PROGS_COS_IDX
	!raw	"COS", 0, 0, 0, 0, 0
	!word	PROGS_COS
PROGS_TAN_IDX
	!raw	"TAN", 0, 0, 0, 0, 0
	!word	PROGS_TAN
PROGS_ASIN_IDX
	!raw	"ASIN", 0, 0, 0, 0
	!word	PROGS_ASIN
PROGS_ACOS_IDX
	!raw	"ACOS", 0, 0, 0, 0
	!word	PROGS_ACOS
PROGS_ATAN_IDX
	!raw	"ATAN", 0, 0, 0, 0
	!word	PROGS_ATAN
	!byte	$00