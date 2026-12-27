; DATA STRUCTURE DEFINITIONS
; Defines data structures used by the operating system, and the sizes and
; offsets of their fields.

; Date (BCD)
; SIZE:		$04
DATE_YEAR	= $00			; 2-byte BCD for 4-digit
DATE_MONTH	= $02
DATE_DAY	= $03

; Time (BCD)
; SIZE:		$04
TIME_HOUR	= $00			; 24-hour format
TIME_MINUTE	= $01
TIME_SECOND	= $02
TIME_TICK	= $03			; Hundredths of a second

; Date and time (BCD)
; SIZE:		$08
DT_YEAR		= $00			; 2-byte BCD for 4-digit
DT_MONTH	= $02
DT_DAY		= $03
DT_HOUR		= $04			; 24-hour format
DT_MINUTE	= $05
DT_SECOND	= $06
DT_TICK		= $07			; Hundredths of a second

; Time delta (binary)
; SIZE:		$08
TDELTA_YEAR	= $00
TDELTA_WEEK	= $01
TDELTA_DAY	= $02			; 2-byte to cover range 0-366
TDELTA_HOUR	= $04
TDELTA_MINUTE	= $05
TDELTA_SECOND	= $06
TDELTA_TICK	= $07

; Block header
; SIZE:		$08
BLOCK_H_MAGIC	= $00			; Magic number
BLOCK_H_VERSION	= $04			; Version number
BLOCK_H_PURPOSE	= $05			; Assigned purpose

; Block header size constant
BLOCK_H_SIZE	= $08

; File header
; SIZE:		$08
FILE_H_MAGIC	= $00			; Magic number
FILE_H_STATES	= $01			; States bit field
FILE_H_AUTHOR	= $02			; Mode author ID
FILE_H_TYPE	= $04			; File type ID
FILE_H_CONTINUE	= $05			; Continuation block index
FILE_H_CHECKSUM	= $06			; Checksum
FILE_H_SIZE16	= $07			; Size / 16 for current entry

; File header size constant
FILE_H_SIZE	= $08

; Float value offsets
; SIZE:		$08
FLOAT_M		= $00			; Mantissa
FLOAT_E		= $06			; Exponent
FLOAT_S		= $07			; States bit field

; Float value size constant
FLOAT_SIZE	= $08

; Mode info
; SIZE:		$10
MODE_I_NAME	= $00			; Mode display name (string)
MODE_I_AUTHOR	= $08			; 2-byte author ID
MODE_I_VERSION	= $0A			; 2-byte version number
MODE_I_MAIN	= $0C			; Entry point address
MODE_I_ISR	= $0E			; ISR address, or $0000

; Program header
; SIZE:		$10
PROG_H_SIG	= $00			; Program function signature
PROG_H_IBASE	= $08			; Address of instruction base
PROG_H_DBASE	= $0A			; Address of data base
PROG_H_ICOUNT	= $0C			; Count of instructions
PROG_H_DCOUNT	= $0D			; Count of data values

; Program execution context frame
; SIZE:		$20
PROG_E_ADDR	= $00			; Program contents address
PROG_E_CTR	= $02			; Instruction counter
PROG_E_LOCLBL0	= $03			; Label for local 0
PROG_E_LOCLBL1	= $04			; Label for local 1
PROG_E_LOCLBL2	= $05			; Label for local 2
PROG_E_LOCAL0	= $08			; Value of local 0
PROG_E_LOCAL1	= $10			; Value of local 1
PROG_E_LOCAL2	= $18			; Value of local 2

; Alarm state (BCD)
; SIZE:		$04
ALARM_HOUR	= $00
ALARM_MINUTE	= $01
ALARM_STATE	= $02
ALARM_WEEKDAYS	= $03

; Timer state (BCD)
; SIZE:		$08
TIMER_HOUR	= $00
TIMER_MINUTE	= $01
TIMER_SECOND	= $02
TIMER_RUNNING	= $03
TIMER_RS_HOUR	= $04
TIMER_RS_MINUTE	= $05
TIMER_RS_SECOND	= $06
TIMER_RINGING	= $07			; Set when time is up but not handled