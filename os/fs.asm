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

; Filesystem block count
BLOCK_COUNT	= 6

; Block size constant
BLOCK_SIZE	= $1000

; Block header value offsets
BLOCK_H_MAGIC	= $00			; Magic number
BLOCK_H_VERSION	= $04			; Version number
BLOCK_H_PURPOSE	= $05			; Assigned purpose

; Block purposes (enum)
BLOCK_P_GENERAL	= $00			; General file storage
BLOCK_P_STATE	= $01			; System state storage
BLOCK_P_CONFIG	= $02			; Configuration storage
BLOCK_P_MODE	= $03			; Mode code storage
BLOCK_P_EPHEM	= $04			; Ephemeral file storage

; Block header size constant
BLOCK_H_SIZE	= $08

; File header value offsets
FILE_H_MAGIC	= $00			; Magic number
FILE_H_STATES	= $01			; States bit field
FILE_H_AUTHOR	= $02			; Mode author ID
FILE_H_TYPE	= $04			; File type ID
FILE_H_CONTINUE	= $05			; Continuation block index
FILE_H_CHECKSUM	= $06			; Checksum
FILE_H_SIZE16	= $07			; Size / 16 for current entry

; File header size constant
FILE_H_SIZE	= $08

; File states (bit field)
FILE_S_CURRENT	= $01			; Clear if file is deleted
FILE_S_COMMIT	= $02			; Clear if file is committed
FILE_S_CONTINUE	= $04			; Clear if file continues in another blk