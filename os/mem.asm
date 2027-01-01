; MEMORY LAYOUT DEFINITIONS
; Layout information, including constants containing addresses to use to access
; common variables.

; General-purpose 16-bit variables in zero page
; RANGE:	$0010 - $001F
; SIZE:		$10
GP0		= $10
GP1		= $12
GP2		= $14
GP3		= $16
GP4		= $18
GP5		= $1A
GP6		= $1C
GP7		= $1E

; 8-byte BCD floating-point variables in zero page
; RANGE:	$0020 - $003F
; SIZE:		$20
FP0		= $20
FP1		= $28
FP2		= $30
FP3		= $38

; Abstract definitions to reference current date and time data structures
CT_DATE		= $40
CT_TIME		= $44

; Current date, stored as BCD
; RANGE:	$0040 - $0043
; SIZE:		$04
CT_DATE_YEAR	= CT_DATE + DATE_YEAR	; 2-byte BCD for 4-digit
CT_DATE_MONTH	= CT_DATE + DATE_MONTH
CT_DATE_DAY	= CT_DATE + DATE_DAY

; Current time, stored as BCD
; RANGE:	$0044 - $0047
; SIZE:		$04
CT_TIME_HOUR	= CT_TIME + TIME_HOUR	; 24-hour format
CT_TIME_MINUTE	= CT_TIME + TIME_MINUTE
CT_TIME_SECOND	= CT_TIME + TIME_SECOND
CT_TIME_TICK	= CT_TIME + TIME_TICK	; Hundredths of a second

; Monotonic clock value at start of current second
; RANGE:	$0048 - $0049
; SIZE:		$02
CLOCK_SEC_TOP	= $48			; Hundredths of a second

; Monotonic clock value when the input state last changed
; RANGE:	$004A - $004B
; SIZE:		$02
CLOCK_INPUT_CHG	= $4A			; Hundredths of a second

; General-purpose string buffers
; RANGE:	$0050 - $006F
; SIZE:		$20
STRBUF0		= $50
STRBUF1		= $60

; Current mode index
; RANGE:	$0070 - $0070
; SIZE:		$01
CT_MODE		= $70

; Behaviour of KEY_DIV in switching modes
; RANGE:	$0071 - $0071
; SIZE:		$01
KEY_DIV_BEHAV	= $71

; Font write X and Y position offsets
; RANGE:	$0072 - $0073
; SIZE:		$02
FONT_WO_X	= $72
FONT_WO_Y	= $73

; User-configured time format — $00 for 24-hour; $01 for 12-hour (AM/PM); $02
; for 12-hour with midnight showing 00:00 (used for time editor)
; RANGE:	$0074 - $0074
; SIZE:		$01
TIME_FORMAT	= $74

; Time format to use when calling display routines — typically set to same value
; as TIME_FORMAT
; RANGE:	$0075 - $0075
; SIZE:		$01
TIME_DSP_FORMAT	= $75

; Context switching address, current highest priority and in-use flag
; RANGE:	$0076 - $0079
; SIZE:		$04float
ISR_CTXSW_ADDR	= $76
ISR_CTXSW_PRIO	= $78
ISR_CTXSW_INUSE = $79

; Index of alarm currently being viewed
; RANGE:	$007A - $007A
; SIZE:		$01
ALARM_IDX	= $7A

; Time remaining on snoozed alarm, stored as BCD
; RANGE:	$007B - $007D
; SIZE:		$03
ALM_ZZZ_MINUTE	= $7B
ALM_ZZZ_SECOND	= $7C
ALM_ZZZ_STATE	= $7D

; Index of timer currently being viewed
; RANGE:	$007F - $007F
; SIZE:		$01
TIMER_IDX	= $7F

; Address of array containing user's preferred weekday order
; RANGE:	$0080 - $0081
; SIZE:		$02
DATE_WKDYORDER	= $80

; Program contents address
; RANGE:	$00A0 - $00A1
; SIZE:		$02
PROG_ADDR	= $A0

; Program value stack pointer
; RANGE:	$00A2 - $00A3
; SIZE:		$02
PROG_VSTKPTR	= $A2

; Program execution context stack pointer
; RANGE:	$00A4 - $00A5
; SIZE:		$02
PROG_ESTKPTR	= $A4

; Current program instruction base address
; RANGE:	$00A6 - $00A7
; SIZE:		$02
PROG_IBASE	= $A6

; Current program data base address
; RANGE:	$00A8 - $00A9
; SIZE:		$02
PROG_DBASE	= $A8

; Count of instructions in program
; RANGE:	$00AA - $00AA
; SIZE:		$01
PROG_ICOUNT	= $AA

; Count of data values in program
; RANGE:	$00AB - $00AB
; SIZE:		$01
PROG_DCOUNT	= $AB

; Current program instruction counter
; RANGE:	$00AC - $00AC
; SIZE:		$01
PROG_CTR	= $AC

; Opcode for current program instruction
; RANGE:	$00AD - $00AD
; SIZE:		$01
PROG_OPCODE	= $AD

; Operand index for current program instruction
; RANGE:	$00AE - $00AE
; SIZE:		$01
PROG_OPERAND	= $AE

; Program exit code
; RANGE:	$00AF - $00AF
; SIZE:		$01
PROG_EXIT	= $AF

; Array of modes, with each entry address pointing to mode info struct
; RANGE:	$7000 - $701F
; SIZE:		$20
MODE_LIST	= $7000
MODE_LIST_SIZE	= $20

; Current duration value (time format) measured by the stopwatch
; RANGE:	$7020 - $7023
; SIZE:		$08
STOPW		= $7020

; Monotonic clock value when the stopwatch was last updated
; RANGE:	$7024 - $7025
; SIZE:		$02
STOPW_UPDATED	= $7024

; Whether the stopwatch is active or not
; RANGE:	$7026 - $7026
; SIZE:		$01
STOPW_ACTIVE	= $7026

; Whether the system state has been changed but not saved yet
; RANGE:	$7030 - $7030
; SIZE:		$01
STATE_CHANGED	= $7030

; Array of alarm states
; RANGE:	$7040 - $705F
; SIZE:		$20
ALARMS		= $7040

; Array of timer states
; RANGE:	$7060 - $709F
; SIZE:		$40
TIMERS		= $7060

; Calculator stack
; RANGE:	$70A0 - $70BF
; SIZE:		$20
CALC_STACK	= $70A0
CALC_STACK_X	= CALC_STACK
CALC_STACK_Y	= CALC_STACK_X + $08
CALC_STACK_Z	= CALC_STACK_Y + $08
CALC_STACK_T	= CALC_STACK_Z + $08

; Calculator infix registers
; RANGE:	$70C0 - $70CF
; SIZE:		$10
CALC_REG_A	= $70C0
CALC_REG_B	= $70C8

; Calculator general state
; RANGE:	$70D0 - $70D0
; SIZE:		$01
CALC_STATE	= $70D0

; Calculator input state for float I/O routines
; RANGE:	$70D1 - $70D1
; SIZE:		$01
CALC_FIOSTATE	= $70D1

; Calculator input digit count
; RANGE:	$70D2 - $70D2
; SIZE:		$01
CALC_FIODIGITS	= $70D2

; Calculator input entry mode
; RANGE:	$70D3 - $70D3
; SIZE:		$01
CALC_ENTRY	= $70D3

; Calculator input operation
; RANGE:	$70D4 - $70D4
; SIZE:		$01
CALC_OP		= $70D4

; Calculator subsequent input operation
; RANGE:	$70D5 - $70D5
; SIZE:		$01
CALC_NEXT_OP	= $70D5

; Count of calculator stack values to use as program input
; RANGE:	$70D6 - $70D6
; SIZE:		$01
CALC_INCOUNT	= $70D6

; Count of number of program output values to put on calculator stack
; RANGE:	$70D7 - $70D7
; SIZE:		$01
CALC_OUTCOUNT	= $70D7

; Binary operation function chosen from the calculator function menu
; RANGE:	$70D8 - $70D8
; SIZE:		$01
CALC_BINOPFUNC	= $70D8

; Floating-point input state
; RANGE:	$70E0 - $70E0
; SIZE:		$01
FIO_STATE	= $70E0

; Floating-point input digit count
; RANGE:	$70E1 - $70E1
; SIZE:		$01
FIO_DIGITS	= $70E1

; Current program local labels
; RANGE:	$7100 - $7102
; SIZE:		$03
PROG_LOCLBL0	= $7100
PROG_LOCLBL1	= $7101
PROG_LOCLBL2	= $7102

; Current program local values
; RANGE:	$7110 - $7127
; SIZE:		$18
PROG_LOCALS	= $7110
PROG_LOCAL0	= PROG_LOCALS
PROG_LOCAL1	= PROG_LOCAL0 + $08
PROG_LOCAL2	= PROG_LOCAL1 + $08

; Program stack
; RANGE:	$7E00 - $7EFF
; SIZE:		$0100
PROG_STACK	= $7E00
PROG_STACK_END	= $7E00 + $0100

; Mapped display memory
; RANGE:	$7F00 - $7F27
; SIZE:		$28
DISPLAY		= $7F00

; Mapped interrupt flag
; RANGE:	$7F80 - $7F80
; SIZE:		$01
INT_FLAG	= $7F80

; Mapped keyboard input
; RANGE:	$7F81 - $7F81
; SIZE:		$01
INPUT		= $7F81

; Monotonic clock
; RANGE:	$7F82 - $7F83
; SIZE:		$02
CLOCK		= $7F82			; Hundredths of a second

; Clock update signal handle; all code requesting the current monotonic clock
; value must increment this value before reading CLOCK and decrement it after
; reading CLOCK; it also serves a purpose of resetting CT_TIME_TICK to zero to
; accurately set the current time when $80 is written to it
; RANGE:	$7F84 - $7F84
; SIZE:		$01
CLOCK_UPDHNDL	= $7F84

; Flash block pointer
; RANGE:	$7FE0 - $7FE1
; SIZE:		$02
FLASH_BLKPTR	= $7FE0

; Flash block index
; RANGE:	$7FE2 - $7FE2
; SIZE:		$01
FLASH_BLKIDX	= $7FE2

; Flash command
; RANGE:	$7FE3 - $7FE3
; SIZE:		$01
FLASH_COMMAND	= $7FE3

; Flash output data
; RANGE:	$7FE4 - $7FE7
; SIZE:		$04
FLASH_OUT	= $7FE4

; Flash data window
; RANGE:	$7FF0 - $7FFF
; SIZE:		$10
FLASH_WINDOW	= $7FF0

; Font array definition — must be aligned to start of page (LSB = 0)
; RANGE:	$F000 - $F7FF
; SIZE:		$0800
FONT		= $F000