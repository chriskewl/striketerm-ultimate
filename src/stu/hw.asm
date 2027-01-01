; StrikeTerm Ultimate - what the loader (stu.prg) and the program share
; by Chris Kewl

; ------------------------------------------------------------------ hardware
UCTL    = $df1c                 ; command interface: control / status
UCMD    = $df1d                 ; command bytes; reads $c9 when present
UDAT    = $df1e                 ; response data
USTA    = $df1f                 ; status text

RXBUF   = $9800                 ; 512
CMDBUF  = $9a00                 ; 256
STAT    = $9b00                 ; 64
TXB     = $9b40                 ; bytes to send (64)

; zero page ($fb-$fe are free for programs; $02 too)
dp      = $fb                   ; data pointer (command replies, text)
sp      = $fd                   ; screen pointer
cp      = $02                   ; (one byte) temp
; BASIC never runs, so its zero page is ours too
zs      = $10                   ; source pointer
zd      = $12                   ; destination pointer

irqj    = $0b                   ; a jump, 3 bytes (cview.asm's cvinit)

HAND    = $0340                 ; the loader to the program: 'S', then
                                ; StrikeTerm's folder (95 and a 0)
BHROW   = $0334                 ; the start-up screen's next row, and 1 if
BHWARN  = $0335                 ; there was a WARN
BHREU   = $0336                 ; the REU: 0 none, 1 64K, 2 128K ... 9 16 MB
