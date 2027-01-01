; StrikeTerm Ultimate - saving.asm's questions: part 0 of stu.ovl, 128 bytes
; each from OVL + 8 on; it gets them from the REU, one at a time
; by Chris Kewl
        !fill 3, 0
sgq0    !byte 7, 9, WHITE, 0, 1, 2
        !raw "First Save", 0, "Save Backup", 0, "Flash Only", 0
        !byte 9, 5, WHITE
        !raw "There is no backup yet.", 0
        !byte 10, 5, LGREY
        !raw "Save one too? You're only", 0
        !byte 11, 5, LGREY
        !raw "asked this once.", 0, $ff
        !if * > OVL + 8 + 128 { !error "a question is over 128 bytes" }
        !fill OVL + 8 + 128 - *, 0
sgq1    !byte 7, 9, WHITE, 1, 1, 2
        !raw "Save Backup", 0, "Replace", 0, "Cancel", 0
        !byte 9, 5, WHITE
        !raw "Replace the backup settings?", 0
        !byte 10, 5, LGREY
        !raw "Your current settings take", 0
        !byte 11, 5, LGREY
        !raw "their place.", 0, $ff
        !if * > OVL + 8 + 256 { !error "a question is over 128 bytes" }
        !fill OVL + 8 + 256 - *, 0
sgq2    !byte 7, 9, WHITE, 1, 1, 2
        !raw "Newer Settings", 0, "Use Newer", 0, "Keep Current", 0
        !byte 9, 5, WHITE
        !raw "A newer save has been found.", 0
        !byte 10, 5, LGREY
        !raw "Use it, or keep your current", 0
        !byte 11, 5, LGREY
        !raw "settings?", 0, $ff
        !if * > OVL + 8 + 384 { !error "a question is over 128 bytes" }
        !fill OVL + 8 + 384 - *, 0
sgq3    !byte 7, 9, WHITE, 0, 1, 2
        !raw "Settings Found", 0, "Use Saved", 0, "Use Defaults", 0
        !byte 9, 5, WHITE
        !raw "Saved settings were found.", 0
        !byte 10, 5, LGREY
        !raw "Use them, or start with the", 0
        !byte 11, 5, LGREY
        !raw "defaults?", 0, $ff
        !if * > OVL + 8 + 512 { !error "a question is over 128 bytes" }
        !fill OVL + 8 + 512 - *, 0
sgq4    !byte 7, 9, WHITE, 1, 1, 2
        !raw "Load Backup", 0, "Load", 0, "Cancel", 0
        !byte 9, 5, WHITE
        !raw "Load the backup settings?", 0
        !byte 10, 5, LGREY
        !raw "They replace your current", 0
        !byte 11, 5, LGREY
        !raw "settings.", 0, $ff
        !if * > OVL + 8 + 640 { !error "a question is over 128 bytes" }
        !fill OVL + 8 + 640 - *, 0
