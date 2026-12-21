; StrikeTerm Ultimate - the module API, version 1: what a module (a .stm
; file in modules/) can count on. Fixed for every build of StrikeTerm, so
; a module keeps working when StrikeTerm is updated; StrikeTerm refuses a
; module built for a newer API than its own.
; by Chris Kewl
;
; The file:
;   0   "STM"
;   3   the API version it was built for (STMAPI)
;   4   flags: bit 0 a slot image (it keeps running during calls),
;       bit 1 a page image (its own settings page, [Config] in CONFIG)
;   5   its version: major, minor
;   7   its name, 16 bytes (0 after it)
;   23  what it does, a line for CONFIG's tooltip (37 at most, then 0)
;   61  the slot image's length (a word; 0: none)
;   63  the page image's length (a word; 0: none)
;   65  its settings' first values, 8 bytes (STMSET holds them while it
;       runs; CONFIG saves them in modules/modules.ini)
;   73  0 to 127
;   128 the slot image (for MSLOT), then the page image (for STMPAGE)

STMAPI  = 1

; the slot image: at MSLOT, entries 3 bytes apart
MSLOT   = $7300                 ; to $76ff (1K)
MS_INIT = MSLOT                 ; start-up, once, after it's loaded
MS_STOP = MSLOT + 3             ; a new call, a hang-up, a transfer: quiet
MS_TICK = MSLOT + 6             ; the raster interrupt, once a frame
MS_TUNE = MSLOT + 9             ; an ANSI tune begins (ESC[M, ESC[N, ESC[|)
MS_BYTE = MSLOT + 12            ; a byte of the tune in A ($0e: it ends)
MBUF    = $8f00                 ; the slot module's own 256 bytes

; the page image: its settings page ([Config] on CONFIG's Modules page),
; at STMPAGE while it shows (2K at most); its entry at STMPAGE. Its
; settings are at STMSET while it runs: it changes them there, CONFIG keeps
; them (F1 there writes modules.ini). It returns when it's done (F8 or
; <- by convention). The Modules page's services, while it does:
STMPAGE = $9000                 ; to $97ff (what's there is kept meanwhile)
STMSET  = $72f0                 ; its 8 settings (the slot module's too)
S_TEXT  = $8605                 ; the text at ($fb) (ASCII, 0 after it) at
                                ; row X, column Y, color A
S_KEY   = $8608                 ; a key: waits, then A (PETSCII)
S_CLEAR = $860b                 ; rows 2-20 blank (the page's own room)
S_TIP   = $860e                 ; the text at ($fb) as the tooltip (row 21)
S_REV   = $8611                 ; S_TEXT reversed (a bar, a highlighted
                                ; value)
