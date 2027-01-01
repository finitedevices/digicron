; FILESYSTEM
; Routines for managing the filesystem and creating, reading, writing and
; deleting files.

; The DIGICRON's flash memory is organised into 4 KiB blocks. Due to hardware
; limitations, prior to being written to, all blocks are initially set with all
; bits set to 1. Blocks can only be written to by blowing bits to 0, and writes
; can only occur at a 4-byte aligned word level. Once bits are blown to 0, they
; cannot be individually returned to being set to 1; the only way to achieve
; this is to erase a block, which sets all bits in a block back to 1.

; Files are written using an append-only approach. If a file needs to be
; overwritten or deleted, then a bit will be blown to 0 in the file metadata to
; indicate that the file contents are now outdated. Once all the files that
; reside in a block are marked as outdated/erased, then the block itself can
; then be erased to reclaim space.

; Blocks start with their own header to indicate that they constitute a valid
; block containing files, and to additionally indicate their 'purpose'. A block
; may be assigned a specific purpose to reserve it for specific types of file,
; so that files that are more permanent in mutability are not stored in the same
; block as files that are more ephemeral; thereby preventing cases where a block
; cannot be erased if it mostly contains files that were very quickly erased but
; also contains a limited number of files that are unlikely to be erased or
; updated.

; Block header byte layout:
;    0     1     2     3     4     5     6     7
; +===============================================+	"DCFS" = Magic number
; | 'D' | 'C' | 'F' | 'S' | V V | P P | $FF | $FF |	V = Version
; +===============================================+	P = Purpose

; File header byte layout:
;    0     1     2     3     4     5     6     7
; +===============================================+	'F' = File magic number
; | 'F' | S S | A A | A A | T T | N N | C C | Z Z |	S = States bit field
; +===============================================+	A = Mode author ID
;							T = File type ID
;							N = Continuation blk idx
;							C = Checksum
;							Z = Size / 16

; Should a file exceed the size of a block, its contents may overflow into the
; first entry of another block. The block's first file entry that contains the
; rest of the overflowing data shall have a magic number of '+' to indicate that
; it is not an entry for a regular file. The original file entry must store the
; index of the overflowing data's block in byte 6 and its states bit field set
; accordingly to indicate overflowing data.

; Filesystem version
FS_VERSION	= 0

; Filesystem block count
BLOCK_COUNT	= 6

; Block size constant
BLOCK_SIZE	= $1000

; Block purposes (enum)
BLOCK_P_GENERAL	= $00			; General file storage
BLOCK_P_STATE	= $01			; System state storage
BLOCK_P_CONFIG	= $02			; Configuration storage
BLOCK_P_MODE	= $03			; Mode code storage
BLOCK_P_EPHEM	= $04			; Ephemeral file storage
BLOCK_P_ANY	= $FF			; Special value to find any block

; File states (bit field)
FILE_S_CURRENT	= $01			; Clear if file is deleted
FILE_S_COMMIT	= $02			; Clear if file is committed
FILE_S_CONTINUE	= $04			; Clear if file continues in another blk

; Flash commands
FLASH_C_WRITE	= $01			; Write bytes from FLASH_OUT
FLASH_C_ERASE	= $02			; Erase block at FLASH_BLKIDX

; System file types (for files with FILE_H_AUTHOR = $0000)
SYSFT_STATE	= $01			; System state file

!zone	flash_fwdout
; Advance the flash block pointer forward by 4 bytes.
; INPUT:	None
; OUTPUT:	None
;		A = Trashed
flash_fwdout
	clc

	lda	FLASH_BLKPTR		; Add 4 to advance block pointer
	adc	#4
	sta	FLASH_BLKPTR

	lda	FLASH_BLKPTR + 1	; Add carried result into MSB
	adc	#0
	sta	FLASH_BLKPTR + 1

	rts

!zone	flash_fwdwindow
; Advance the flash block pointer forward by 16 bytes.
; INPUT:	None
; OUTPUT:	None
;		A = Trashed
flash_fwdwindow
	clc

	lda	FLASH_BLKPTR		; Add 16 to advance block pointer
	adc	#16
	sta	FLASH_BLKPTR

	lda	FLASH_BLKPTR + 1	; Add carried result into MSB
	adc	#0
	sta	FLASH_BLKPTR + 1

	rts

!zone	block_isvalid
; Check if the specified block contains a valid header. If it does, then C will
; be set.
; INPUT:	FLASH_BLKIDX = Index of block to check the validity of
; OUTPUT:	C = Set if block contains a valid header, clear otherwise
;		GP0 = Version number of block (if valid) (LSB) and block's
;		assigned purpose (if valid) (MSB)
;		FLASH_BLKPTR = Pointer to first byte after block's header (if
;		valid); otherwise set to 0
;		A = Trashed
block_isvalid
	stz	FLASH_BLKPTR		; Set block pointer to 0
	stz	FLASH_BLKPTR + 1

	lda	FLASH_WINDOW + BLOCK_H_MAGIC
	cmp	#'D'			; Compare first 4 bytes of magic number
	bne	.invalid
	lda	FLASH_WINDOW + BLOCK_H_MAGIC + 1
	cmp	#'C'
	bne	.invalid
	lda	FLASH_WINDOW + BLOCK_H_MAGIC + 2
	cmp	#'F'
	bne	.invalid
	lda	FLASH_WINDOW + BLOCK_H_MAGIC + 3
	cmp	#'S'
	bne	.invalid

	lda	FLASH_WINDOW + BLOCK_H_VERSION
	sta	GP0			; Store version number in GP0 LSB

	lda	FLASH_WINDOW + BLOCK_H_PURPOSE
	sta	GP0 + 1			; Store purpose in GP0 MSB

	lda	#BLOCK_H_SIZE		; Set block pointer to after header
	sta	FLASH_BLKPTR

	sec
	rts

.invalid
	clc
	rts

!zone	block_findvalid
; Find the first valid block, from the current value of FLASH_BLKIDX onwards
; (meaning that if FLASH_BLKIDX points to a valid block, it will remain
; unchanged), matching the block purpose in A.
; INPUT:	X = Purpose of block to match (or BLOCK_P_ANY if not required)
;		FLASH_BLKIDX = Index of the first block to check when finding a
;		valid block
; OUTPUT:	C = Set if unable to find a valid block
;		FLASH_BLKPTR = Pointer to first byte after found valid block's
;		header (if found)
;		FLASH_BLKIDX = Index of the the first valid block found (if
;		found); trashed otherwise
;		GP0 = Version number of found valid block (if found) (LSB) and
;		found valid block's assigned purpose (if found) (MSB)
;		A = Trashed
;		X = Kept
block_findvalid
	jsr	block_isvalid		; Check if block is valid
	bcc	.next			; If not then go to next block

	cpx	#$FF			; If matching any purpose
	beq	.found			; Then report found block
	cpx	GP0 + 1			; If match purpose = that of valid block
	bne	.not_found		; Then report found block

.found
	clc
	rts

.next
	lda	FLASH_BLKIDX		; Get current block index
	inc				; Increment index
	cmp	#BLOCK_COUNT		; If incremented index >= block count
	bcs	.not_found		; Then report unable to find valid block
	sta	FLASH_BLKIDX		; Store back into current index

	bra	block_findvalid

.not_found
	sec
	rts

!zone	block_canerase
; Determine if the specified block can be erased; that is, it does not contain
; any file entries that are considered current.
; INPUT:	FLASH_BLKIDX = Index of block to determine if can erase
; OUTPUT:	C = Set if block can be erased
;		A, GP0 = Trashed
block_canerase
	jsr	block_isvalid		; Check block header is valid
	bcc	.can_erase		; If is invalid then can erase block

	lda	FLASH_WINDOW + FILE_H_MAGIC
	cmp	#'F'			; If first file exists then check files
	beq	.loop
	cmp	#'C'			; If first file is continuation then chk
	beq	.loop

	bra	.can_erase		; Otherwise can erase block

.loop
	lda	FLASH_WINDOW + FILE_H_STATES
	and	#FILE_S_CURRENT		; Check file current bit
	bne	.cannot_erase		; If set then cannot erase block

	jsr	file_nextentry		; Get next file entry
	bcs	.can_erase		; If does not exist then can erase block

	bra	.loop

.can_erase
	sec
	rts

.cannot_erase
	clc
	rts

!zone	block_erase
; Erase the specified block and initialise the block with a valid block header.
; This routine does not check whether the block is suitable to be erased first
; (in that it does not check that there are no current file entries inside the
; block first); block_canerase should be called before this routine to determine
; this first.
; INPUT:	X = Purpose to assign to the erased block
;		FLASH_BLKIDX = Index of the block to erase
; OUTPUT:	FLASH_BLKPTR = Pointer to first byte after the erased block's
;		header
;		A = Trashed
;		FLASH_BLKIDX = Kept
block_erase
	stz	FLASH_BLKPTR		; Set block pointer to 0
	stz	FLASH_BLKPTR + 1

	lda	#FLASH_C_ERASE		; Erase block
	sta	FLASH_COMMAND

	lda	#BLOCK_H_VERSION
	sta	FLASH_BLKPTR

	lda	#FS_VERSION		; Store filesystem version in header
	sta	FLASH_OUT
	stx	FLASH_OUT + 1		; Store purpose in header

	lda	#$FF			; Store all bits set in reserved bytes
	sta	FLASH_OUT + 2		; of header
	sta	FLASH_OUT + 3

	lda	#FLASH_C_WRITE		; Write bytes 4-7 to header
	sta	FLASH_COMMAND

	lda	#BLOCK_H_MAGIC		; Set block pointer to start of magic
	sta	FLASH_BLKPTR		; number

	lda	#'D'			; Store magic number in header
	sta	FLASH_OUT
	lda	#'C'
	sta	FLASH_OUT + 1
	lda	#'F'
	sta	FLASH_OUT + 2
	lda	#'S'
	sta	FLASH_OUT + 3

	lda	#FLASH_C_WRITE		; Write bytes 0-3 to header
	sta	FLASH_COMMAND

	lda	#BLOCK_H_SIZE		; Set block pointer to after header
	sta	FLASH_BLKPTR

	rts

!zone	block_erasefirst
; Erase the first block that can be erased as determined by block_canerase, from
; the current value of FLASH_BLKIDX onwards. This routine will also initialise
; the block with a valid block header.
; INPUT:	X = Purpose to assign to the erased block
;		FLASH_BLKIDX = Index of the first block to check when finding a
;		block to erase
; OUTPUT:	C = Set if unable to find a block to erase
;		FLASH_BLKPTR = Pointer to first byte after the erased block's
;		header (if found a block that can be erased)
;		FLASH_BLKIDX = Index of the block that was erased (if found a
;		block that can be erased); trashed otherwise
;		A, GP0 = Trashed
block_erasefirst
	jsr	block_canerase		; Check if block can be erased
	bcc	.next			; If not then go to next block

	jsr	block_erase		; Erase current block

	clc
	rts

.next
	lda	FLASH_BLKIDX		; Get current block index
	inc				; Increment index
	cmp	#BLOCK_COUNT		; If incremented index >= block count
	bcs	.not_found		; Then report unable to find erasable
	sta	FLASH_BLKIDX		; Store back into current index

	bra	block_erasefirst

.not_found
	sec
	rts

!zone	file_nextentry
; Go to the next file entry in the specified block. If FLASH_BLKPTR is set to
; the byte after the block header and no file entry is present, then
; FLASH_BLKPTR will be returned as is with C set. Otherwise, this routine will
; find the next file entry location after the one pointed to by FLASH_BLKPTR,
; and clear C if a file entry exists there. When C is unset, then FLASH_BLKPTR
; points to the next vacant space for a new file entry to be created.
; INPUT:	FLASH_BLKPTR = Pointer to current file entry location in block
;		FLASH_BLKIDX = Index of block to find next file entry inside
; OUTPUT:	C = Set if no file entry exists
;		FLASH_BLKPTR = Pointer to next file entry location in block
;		GP0 = Count of bytes remaining in block from current
;		location onwards (if no file entry is present); trashed
;		otherwise
;		A = Trashed
;		FLASH_BLKIDX = Kept
file_nextentry
	lda	FLASH_WINDOW + FILE_H_MAGIC
	cmp	#'F'			; If valid file then go to next file
	beq	.valid
	cmp	#'C'			; If valid continuation then go to next
	beq	.valid

	sec

.invalid
	lda	#<BLOCK_SIZE		; Subtract block pointer from block size
	sbc	FLASH_BLKPTR		; to get remaining bytes in block
	sta	GP0

	lda	#>BLOCK_SIZE		; Subtract carried result into MSB
	sbc	FLASH_BLKPTR + 1
	sta	GP0 + 1

	sec
	rts

.valid
	lda	FLASH_WINDOW + FILE_H_SIZE16
	sta	GP0			; Store file size / 16 in GP0
	stz	GP0 + 1

	asl	GP0			; Multiply size by 16 to get entry size
	rol	GP0 + 1			; in bytes
	asl	GP0
	rol	GP0 + 1
	asl	GP0
	rol	GP0 + 1
	asl	GP0
	rol	GP0 + 1

	clc

	lda	GP0			; Add file header size to data size so
	adc	#<FILE_H_SIZE		; GP0 contains count of bytes to skip
	sta	GP0

	lda	GP0 + 1			; Add carried result into MSB
	adc	#>FILE_H_SIZE
	sta	GP0 + 1

	clc

	lda	FLASH_BLKPTR		; Add count of bytes to skip to pointer
	adc	GP0
	sta	FLASH_BLKPTR

	lda	FLASH_BLKPTR + 1	; Add carried result into MSB
	adc	GP0 + 1
	sta	FLASH_BLKPTR + 1
	cmp	#>BLOCK_SIZE		; If MSB >= block size MSB
	bcs	.end_of_block		; Then is invalid

	lda	FLASH_WINDOW + FILE_H_MAGIC
	cmp	#'F'			; If valid file then is found
	beq	.found
	cmp	#'C'			; If valid continuation then is found
	beq	.found

	bra	.invalid

.found
	clc
	rts

.end_of_block
	stz	GP0			; Report no bytes remaining in block
	stz	GP0 + 1

	sec
	rts

!zone	file_next
; Go to the next file entry that is for the start of a current and committed
; file. If attempting to find the first matching file entry (in that there is no
; previous file entry to start finding the next entry from), then set
; FLASH_BLKPTR to $0000 and FLASH_BLKIDX to $00.
; INPUT:	FLASH_BLKPTR = Pointer to current file entry location in block
;		FLASH_BLKIDX = Index of block containing current file entry
; OUTPUT:	C = Set if no file exists
;		FLASH_BLKPTR = Pointer to location in block where next file
;		has been found (if found)
;		FLASH_BLKIDX = Index of block where next file has been found (if
;		found)
;		A, X, GP0 = Trashed
file_next
	lda	FLASH_BLKPTR		; Check if block pointer is past header
	ora	FLASH_BLKPTR + 1
	bne	.find_loop		; If not (set to zero) then find first

	ldx	#BLOCK_P_ANY		; Find the first valid block matching
	jsr	block_findvalid		; any purpose

	bra	.check_entry		; Check if can return first entry

.find_loop
	jsr	file_nextentry		; Get next file entry in current block
	bcs	.next_block

.check_entry
	lda	FLASH_WINDOW + FILE_H_MAGIC
	cmp	#'F'			; If file entry is not start of file
	bne	.find_loop		; Then go to next file entry

	lda	FLASH_WINDOW + FILE_H_STATES
	and	#FILE_S_CURRENT | FILE_S_COMMIT
	cmp	#FILE_S_CURRENT		; If not current or not committed
	bne	.find_loop		; Then go to next file entry

	clc
	rts

.next_block
	lda	FLASH_BLKIDX		; Get current block index
	inc				; Increment index
	cmp	#BLOCK_COUNT		; If incremented index >= block count
	bcs	.not_found		; Then report not found
	sta	FLASH_BLKIDX		; Store back into current index

	jsr	block_isvalid		; Check if block is valid
	bcc	.next_block		; If not then go to next block

	bra	.find_loop

.not_found
	sec
	rts

!zone	file_findfree
; Find free block space where a new file entry of a specified size can be
; created. If there is no current free space large enough to admit the file
; entry, then C will be set, indicating that blocks may need to be erased in
; order to create space (C may also be set when no valid blocks have been
; created yet).
; INPUT:	X = Purpose of block where file entry is to be created
;		GP0 = Desired file entry byte size (including file header size)
; OUTPUT:	C = Set if flash storage is too full to admit file entry of
;		specified size (block erasure must be performed if not already
;		completed)
;		FLASH_BLKPTR = Pointer to location in block where new file entry
;		can be created (if space found)
;		FLASH_BLKIDX = Index of block where new file entry can be
;		created (if space found)
;		A, GP1 = Trashed
;		X = Kept
; VARIABLES:	GP1 = Saved desired file entry size
file_findfree
	stz	FLASH_BLKIDX		; Set current block index to start

	lda	GP0			; Save desired file entry size into GP1
	sta	GP1
	lda	GP0 + 1
	sta	GP1 + 1

.block_loop
	jsr	block_findvalid		; Find next valid block matching purpose
	bcs	.no_space		; If none found then report no space

.entry_loop
	jsr	file_nextentry		; Keep finding next entry until vacant
	bcc	.entry_loop		; space found

	lda	GP0 + 1			; Get available size MSB
	cmp	GP1 + 1			; Compare to desired size MSB
	bcc	.next_block		; If less than then find next block
	bne	.found			; If greater than then report found
	lda	GP0			; Get available size LSB
	cmp	GP1			; Compare to desired size LSB
	bcc	.next_block		; If less than then find next block

.found
	clc
	rts

.next_block
	lda	FLASH_BLKIDX		; Get current block index
	inc				; Increment index
	cmp	#BLOCK_COUNT		; If incremented index >= block count
	bcs	.no_space		; Then report no space
	sta	FLASH_BLKIDX		; Store back into current index

	bra	.block_loop

.no_space
	sec
	rts

!zone	file_newentry
; Create a new file entry with a specified file type and size.
; INPUT:	C = Set if file entry is continuation of another file entry;
;		clear for starting file entry
;		X = Purpose of block to store file in
;		GP0 = Desired file contents size (excluding file header size)
;		GP1 = Type of file to create
;		GP2 = Author ID of mode the file is originating from
; OUTPUT:	C = Set if unable to create new file entry
;		FLASH_BLKPTR = Pointer to location in block where new file entry
;		has been created (if created)
;		FLASH_BLKIDX = Index of block where new file entry has been
;		created (if created)
;		A, GP0, GP1, FLASH_OUT = Trashed
file_newentry
	php				; Save continuation flag to stack

	lda	GP1			; Save file type to stack
	pha

	clc

	lda	GP0			; Add file header size and round to next
	adc	#FILE_H_SIZE + 15	; multiple of 16
	and	#$F0
	sta	GP0
	pha				; Also save LSB to stack

	lda	GP0 + 1			; Add carried result into MSB
	adc	#0
	sta	GP0 + 1
	pha				; Also save MSB to stack

	clc

	lda	GP0			; Add block header size to total size
	adc	#BLOCK_H_SIZE

	lda	GP0 + 1			; Add carried result into MSB
	adc	#0
	cmp	#>BLOCK_SIZE		; Check if exceeds block size
	bcs	.no_space		; If so then report no space

	jsr	file_findfree		; Find free space in flash
	bcc	.found_space		; If none found then try erasing a block

	stz	FLASH_BLKIDX		; Set current block index to start

	jsr	block_erasefirst	; Erase first block that can be erased
	bcc	.found_space		; If none found then report no space

.no_space
	pla				; Drop saved stack items
	pla
	pla
	pha

	sec
	rts

.found_space
	pla				; Restore file size from stack
	sta	GP0 + 1
	pla
	sta	GP0

	pla				; Restore file type from stack
	sta	GP1

	lda	#'F'			; Store magic number in header
	sta	FLASH_OUT

	plp				; Restore continuation flag from stack
	bcc	.store_states

	lda	#'C'			; Store continuation magic instead
	sta	FLASH_OUT

.store_states
	lda	#$FF			; Store unset states bit field in header
	sta	FLASH_OUT + 1

	lda	GP2			; Store mode author ID in header
	sta	FLASH_OUT + 2
	lda	GP2 + 1
	sta	FLASH_OUT + 3

	lda	#FLASH_C_WRITE		; Write bytes 0-3 to header
	sta	FLASH_COMMAND

	lda	FLASH_BLKPTR		; Save block pointer to stack
	pha
	lda	FLASH_BLKPTR + 1
	pha

	jsr	flash_fwdout		; Advance block pointer by 4 bytes

	lda	GP1			; Store file type in header
	sta	FLASH_OUT

	lda	#$FF			; Store unset continuation block index
	sta	FLASH_OUT + 1		; and checksum in header
	sta	FLASH_OUT + 2

	lsr	GP0 + 1			; Divide file size by 16
	ror	GP0
	lsr	GP0 + 1
	ror	GP0
	lsr	GP0 + 1
	ror	GP0
	lsr	GP0 + 1
	ror	GP0

	lda	GP0			; Store file size / 16 in header
	sta	FLASH_OUT + 3

	lda	#FLASH_C_WRITE		; Write bytes 4-7 to header
	sta	FLASH_COMMAND

	pla				; Restore block pointer from stack
	sta	FLASH_BLKPTR + 1
	pla
	sta	FLASH_BLKPTR

	clc
	rts

!zone	file_checksum
; Compute the checksum for the specified file entry based on its data.
; INPUT:	FLASH_BLKPTR = Pointer to location in block at the start of the
;		file entry to compute the checksum of
;		FLASH_BLKIDX = Index of block where file entry to compute the
;		checksum of resides
; OUTPUT:	C = Set if computed checksum matches that claimed in file
;		entry's header
;		X = Computed checksum of file entry
;		A, Y, GP0, GP1, FLASH_BLKPTR = Trashed
file_checksum
	lda	FLASH_WINDOW + FILE_H_SIZE16
	sta	GP0			; Store file size / 16 into GP0 LSB

	lda	FLASH_WINDOW + FILE_H_CHECKSUM
	sta	GP0 + 1			; Store claimed checksum into GP0 MSB

	clc

	lda	FLASH_BLKPTR		; Skip over file header by adding size
	adc	#FILE_H_SIZE		; to block pointer
	sta	FLASH_BLKPTR

	lda	FLASH_BLKPTR + 1	; Add carried result to MSB
	adc	#0
	sta	FLASH_BLKPTR + 1

	ldx	#0			; Use X as checksum accumulator

	lda	#<FLASH_WINDOW		; Use GP1 as base pointer into flash
	sta	GP1			; window
	lda	#>FLASH_WINDOW
	sta	GP1 + 1

.file_loop
	ldy	#0			; Use Y as window byte index

.window_loop
	clc
	txa
	adc	(GP1),y			; Increment X by byte from flash window
	tax
	iny

	cpy	#16			; Repeat for 16 bytes
	bcc	.window_loop

	lda	GP0			; Get current size
	dec				; Decrement by 1 (16 bytes)
	beq	.done			; If nonzero then continue counting
	sta	GP0

	jsr	flash_fwdwindow		; Advance block pointer by 16 bytes

	bra	.file_loop

.done
	cpx	GP0 + 1			; Compare computed to claimed checksum
	bne	.no_match

	sec
	rts

.no_match
	clc
	rts

!zone	file_commit
; Mark the specified file entry as committed, calculating the checksum.
; INPUT:	FLASH_BLKPTR = Pointer to location in block at the start of the
;		file entry to commit
;		FLASH_BLKIDX = Index of block where file entry to commit resides
; OUTPUT:	None
;		A, Y, GP0, GP1, FLASH_BLKPTR, FLASH_OUT = Trashed
file_commit
	lda	FLASH_BLKPTR		; Save current block pointer to stack
	pha
	lda	FLASH_BLKPTR + 1
	pha

	jsr	file_checksum		; Compute file checksum

	pla				; Restore block pointer from stack
	sta	FLASH_BLKPTR + 1
	pla
	sta	FLASH_BLKPTR

	lda	FLASH_WINDOW		; Copy magic number
	sta	FLASH_OUT

	lda	FLASH_WINDOW + 1	; Copy states bit field
	and	#!FILE_S_COMMIT		; Clear commit bit in states bit field
	sta	FLASH_OUT + 1

	lda	FLASH_WINDOW + 2	; Copy author ID
	sta	FLASH_OUT + 2
	lda	FLASH_WINDOW + 3
	sta	FLASH_OUT + 3

	lda	#FLASH_C_WRITE		; Write bytes 0-3 to header
	sta	FLASH_COMMAND

	jsr	flash_fwdout		; Advance block pointer by 4 bytes

	lda	FLASH_WINDOW		; Copy file type
	sta	FLASH_OUT

	lda	FLASH_WINDOW + 1	; Copy continuation block index
	sta	FLASH_OUT + 1

	stx	FLASH_OUT + 2		; Store computed file checksum

	lda	FLASH_WINDOW + 3	; Copy file size / 16
	sta	FLASH_OUT + 3

	lda	#FLASH_C_WRITE		; Write bytes 4-7 to header
	sta	FLASH_COMMAND

	rts

!zone	file_delentry
; Delete the specified file entry by marking the file entry as no longer current
; in its states bit field.
; INPUT:	FLASH_BLKPTR = Pointer to location in block at the start of the
;		file entry to delete
;		FLASH_BLKIDX = Index of block where file entry to delete resides
; OUTPUT:	None
;		A = Trashed
file_delentry
	lda	FLASH_WINDOW		; Copy magic number
	sta	FLASH_OUT

	lda	FLASH_WINDOW + 1	; Copy states bit field
	and	#!FILE_S_CURRENT	; Clear current bit in states bit field
	sta	FLASH_OUT + 1

	lda	FLASH_WINDOW + 2	; Copy author ID
	sta	FLASH_OUT + 2
	lda	FLASH_WINDOW + 3
	sta	FLASH_OUT + 3

	lda	#FLASH_C_WRITE		; Write bytes 0-3 to header
	sta	FLASH_COMMAND

	rts