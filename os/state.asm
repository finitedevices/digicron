; SYSTEM STATE MANAGEMENT
; Loads the last saved system state from flash storage into memory and stores
; changes to system state back into flash storage to ensure that user
; configuration values persist during power loss.

; System state file data offsets:
; RANGE		DESCRIPTION				SYMBOLIC NAME
; $0000 - $0007	File header				FILE_H_* struct
; $0008 - $0008	System state file version
; $0010 - $0010	User-configured time format		TIME_FORMAT
; $0011 - $0011	User's preferred weekday order		DATE_WKDYORDER (conv)
; $0018 - $0018	Calculator input entry mode		CALC_ENTRY

; System state file version
STATE_VERSION	= 0

; System state file size (for new state files)
STATE_SIZE	= $0020

!zone	state_load
; Load the saved system state from flash storage into memory.
; INPUT:	None
; OUTPUT:	None
;		A, X, GP0, GP1, FLASH_BLKPTR, FLASH_BLKIDX = Trashed
; VARIABLES:	GP1 = Version of saved system state file
state_load
	stz	FLASH_BLKPTR		; Set block pointer and index to 0
	stz	FLASH_BLKPTR + 1
	stz	FLASH_BLKIDX

	stz	STATE_CHANGED		; Clear state changed flag

.find_state_file
	jsr	file_next		; Go to next file
	bcs	.done			; If no file found then don't load state

	lda	FLASH_WINDOW + FILE_H_AUTHOR
	ora	FLASH_WINDOW + FILE_H_AUTHOR + 1
	bne	.find_state_file	; If author not $0000 then next file

	lda	FLASH_WINDOW + FILE_H_TYPE
	cmp	#SYSFT_STATE		; If file type is not system state file
	bne	.find_state_file	; Then go to next file

	lda	FLASH_WINDOW + FILE_H_SIZE
	sta	GP1			; Store state version in GP1

	jsr	flash_fwdwindow		; Advance block pointer to $0010

	lda	FLASH_WINDOW + $00	; Load user-configured time format
	sta	TIME_FORMAT

	lda	#<DATE_WO_MONDAY	; Use week starting as Monday as default
	sta	DATE_WKDYORDER		; weekday order
	lda	#>DATE_WO_MONDAY
	sta	DATE_WKDYORDER + 1

	lda	FLASH_WINDOW + $01	; Load user's preferred weekday order
	beq	.finish_wkdyorder	; If = 0 then don't change

	lda	#<DATE_WO_SUNDAY	; Use week starting as Sunday if order
	sta	DATE_WKDYORDER		; nonzero
	lda	#>DATE_WO_SUNDAY
	sta	DATE_WKDYORDER + 1

.finish_wkdyorder
	lda	FLASH_WINDOW + $08	; Load calculator input entry mode
	sta	CALC_ENTRY

.done
	rts

!zone	state_save
; Save the current system state from memory into flash storage.
; INPUT:	None
; OUTPUT:	C = Set if unable to save current system state to flash storage
;		A, X, GP0-3, FLASH_BLKPTR, FLASH_BLKIDX = Trashed
; VARIABLES:	GP3 = Whether existing state file was found
state_save
	lda	STATE_CHANGED		; If no changes to state then don't save
	bne	.changes

	clc
	rts

.changes
	stz	FLASH_BLKPTR		; Set block pointer and index to 0
	stz	FLASH_BLKPTR + 1
	stz	FLASH_BLKIDX

	stz	GP3			; Mark existing state file as not found

.find_state_file
	jsr	file_next		; Go to next file
	bcs	.new_state_file		; If no file found then don't mark file

	lda	FLASH_WINDOW + FILE_H_AUTHOR
	ora	FLASH_WINDOW + FILE_H_AUTHOR + 1
	bne	.find_state_file	; If author not $0000 then next file

	lda	FLASH_WINDOW + FILE_H_TYPE
	cmp	#SYSFT_STATE		; If file type is not system state file
	bne	.find_state_file	; Then go to next file

	lda	FLASH_BLKPTR		; Save block pointer of found existing
	pha				; file to stack
	lda	FLASH_BLKPTR + 1
	pha

	lda	FLASH_BLKIDX		; Save block index to stack
	pha

	lda	#1			; Mark existing state file as found
	sta	GP3

.new_state_file
	lda	#<STATE_SIZE		; Store file size in GP0
	sta	GP0
	lda	#>STATE_SIZE
	sta	GP0 + 1

	lda	#SYSFT_STATE		; Store file type in GP1
	sta	GP1

	stz	GP2			; Set file author to $0000 (system)
	stz	GP2 + 1

	ldx	#BLOCK_P_STATE		; Set block purpose to state storage
	clc				; Entry is not continuation of another
	jsr	file_newentry		; Create new entry in storage
	bcc	.write_state_file	; If unable to create then early return

	pla				; Pop old state file location from stack
	pla
	pla

	sec
	rts

.write_state_file
	lda	FLASH_BLKPTR		; Save block pointer to stack so it can
	pha				; be used to commit file after writing
	lda	FLASH_BLKPTR + 1
	pha

	jsr	flash_fwdout		; Advance block pointer to $0008
	jsr	flash_fwdout

	lda	#STATE_VERSION		; Write state version
	sta	FLASH_OUT

	lda	#FLASH_C_WRITE		; Write bytes $0008-$000B
	sta	FLASH_COMMAND

	jsr	flash_fwdout		; Advance block pointer to $0010
	jsr	flash_fwdout

	lda	TIME_FORMAT		; Write user-configured time format
	sta	FLASH_OUT + $00

	lda	#0			; Write user's preferred weekday order
	sta	FLASH_OUT + $01		; (0) by default

	lda	DATE_WKDYORDER		; Check if weekday order starts with
	cmp	#<DATE_WO_SUNDAY	; Sunday
	bne	.finish_wkdyorder
	lda	DATE_WKDYORDER + 1
	cmp	#>DATE_WO_SUNDAY
	bne	.finish_wkdyorder

	lda	#1			; If so then write as 1
	sta	FLASH_OUT + $01

.finish_wkdyorder
	lda	#FLASH_C_WRITE		; Write bytes $0010-$0013
	sta	FLASH_COMMAND

	jsr	flash_fwdout		; Advance block pointer to $0018
	jsr	flash_fwdout

	lda	CALC_ENTRY		; Write calculator input entry mode
	sta	FLASH_OUT + $00

	lda	#FLASH_C_WRITE		; Write bytes $0018-$001B
	sta	FLASH_COMMAND

	pla				; Restore block pointer of start of file
	sta	FLASH_BLKPTR + 1	; entry from stack
	pla
	sta	FLASH_BLKPTR

	jsr	file_commit		; Commit file to storage

	stz	STATE_CHANGED		; Clear state changed flag

	lda	GP3			; If old state file was not found
	beq	.done			; Then don't delete it

	pla				; Restore block index from stack
	sta	FLASH_BLKIDX

	pla				; Restore block pointer of found old
	sta	FLASH_BLKPTR + 1	; old state file from stack
	pla
	sta	FLASH_BLKPTR

	jsr	file_delentry		; Delete old state file entry

.done
	clc
	rts