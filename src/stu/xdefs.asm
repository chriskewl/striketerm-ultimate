; StrikeTerm Ultimate - file transfers: what the core and the protocols share
; by Chris Kewl
;
; st-ultimate.xfr holds the core (8K: the transfer pages, the line, the
; files) and four protocol parts (4K each). Start-up keeps them in the
; REU's bank 1 from $4000. The session page's F7 (xfer, in xfer.asm) keeps
; $8000-$97ff, $9c00-$9fff and $a000-$bfff in bank 1 meanwhile and runs
; the core at $a000; the core brings the protocol part it needs to $8000.

XCORE   = $a000                 ; the core runs here: $a000-$bfff
XCSIZE  = $2000
XPROT   = $8000                 ; a protocol part runs here: $8000-$8fff
XPSIZE  = $1000                 ; (code and its own buffers; = 4K, the
                                ; start-up reads the file 4K at a time)

; the core's buffers, $9000-$97ff
CRCLO   = $9000                 ; CRC-16 (XMODEM) table, low bytes
CRCHI   = $9100                 ;   and high bytes
TXBUF   = $9200                 ; bytes to the line (256)
WBUF    = $9300                 ; bytes to the file (256)
RBUF    = $9400                 ; bytes from the file (256)
PICKS   = $9500                 ; the files picked to send: 8 x 32
NPICK   = 8
RESULTS = $9600                 ; the done page: 8 x 32 (name 26, size 3,
NRES    = 8                     ; OK 1, pad)
FOLDER  = $9700                 ; the folder (64, 0-terminated)
XNAME   = $9740                 ; the file being sent or received (64)
XTEMP   = $9780                 ; (128 more: scratch)

; the picker's list (no protocol part in at $8000 yet): 33 bytes a name
DIRBUF  = XPROT
DIRMAX  = 120                   ; ($8000-$8f77)

; protocol numbers (xproto)
P_PUNT  = 0
P_MULTI = 1
P_XMOD  = 2
P_XCRC  = 3
P_X1K   = 4
P_YMOD  = 5
P_ZMOD  = 6
P_KERM  = 7

; zero page the transfers may use (BASIC's: BASIC never runs)
xp      = $22
xq      = $24
xr      = $26
xt      = $28                   ; (two bytes)

; a protocol part's entry points
PRECV   = XPROT                 ; receive (download); carry set: failed
PSEND   = XPROT + 3             ; send (upload)
