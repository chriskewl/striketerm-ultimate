; StrikeTerm Ultimate - stu.ini's [config]: each setting's place in cfset
; (config.asm), its key, and its values' words in order (0, 1, 2 ...); the
; reader (cfkey) and the writer (saving.asm's cwrite) both go by it
; by Chris Kewl
cfitab
        !byte 0
        !raw "connect", 0, "network", 0, "de00", 0, "df80", 0, "up9600", 0, "zimodem", 0, "normal", 0, 0
        !byte cfspd - cfset
        !raw "speed", 0, "auto", 0, "38400", 0, "19200", 0, "9600", 0, "2400", 0, "1200", 0, "300", 0, 0
        !byte cfmflow - cfset
        !raw "flowcontrol", 0, "rtscts", 0, "none", 0, 0
        !byte cfmnoc - cfset
        !raw "nocarrier", 0, "hide", 0, "show", 0, 0
        !byte cffall - cfset
        !raw "fallback", 0, "off", 0, "on", 0, 0
        !byte cfstin - cfset
        !raw "startin", 0, "list", 0, "terminal", 0, 0
        !byte cfcur - cfset
        !raw "cursor", 0, "off", 0, "steady", 0, "blink", 0, 0
        !byte cfbar - cfset
        !raw "statusbar", 0, "on", 0, "horizontal", 0, "vertical", 0, "rows", 0, "off", 0, 0
        !byte cfgap - cfset
        !raw "bargap", 0, "none", 0, "half", 0, "full", 0, 0
        !byte cfbst - cfset
        !raw "barstart", 0, "show", 0, "hide", 0, 0
        !byte cf80f - cfset
        !raw "font80", 0, "striketerm", 0, "ccgms", 0, 0
        !byte cfview - cfset
        !raw "view", 0, "ultimate", 0, "standard", 0, 0
        !byte cfpal - cfset
        !raw "colors", 0, "pc", 0, "c64", 0, 0
        !byte cfaft - cfset
        !raw "after", 0, "board", 0, "results", 0, 0
        !byte cfauto - cfset
        !raw "autostart", 0, "on", 0, "off", 0, 0
        !byte cflist - cfset
        !raw "list", 0, "all", 0, "favorites", 0, 0
        !byte cfcols - cfset
        !raw "columns", 0, "1", 0, "2", 0, 0
        !byte cfaskr - cfset
        !raw "askremove", 0, "yes", 0, "no", 0, 0
        !byte cfhpos - cfset
        !raw "hintposition", 0, "centered", 0, "left", 0, 0
        !byte cfhsty - cfset
        !raw "hintstyle", 0, "plain", 0, "inverted", 0, 0
        !byte cftop - cfset
        !raw "cpuandreu", 0, "off", 0, "on", 0, 0
        !byte cfsav - cfset
        !raw "saver", 0, "logo", 0, "rainbow64", 0, "clock", 0, "none", 0, 0
        !byte cfdel - cfset
        !raw "delay", 0, "off", 0, "1", 0, "2", 0, "5", 0, "10", 0, "30", 0, 0
        !byte cfsvt - cfset
        !raw "terminalsaver", 0, "off", 0, "on", 0, 0
        !byte cftim - cfset
        !raw "time", 0, "12", 0, "24", 0, 0
        !byte cfdat - cfset
        !raw "date", 0, "mdy", 0, "ymd", 0, 0
        !byte cfsto - cfset
        !raw "saveto", 0, "flash", 0, "both", 0, 0
        !byte cfaskn - cfset
        !raw "asknewer", 0, "off", 0, "on", 0, 0
        !byte $ff
