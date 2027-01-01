#!/bin/sh
# StrikeTerm Ultimate - the disks (a C64 and a drive): the packed program
# by Chris Kewl
#   tools/build.sh, then tools/disk.sh OUT.d64 (or .d81)
# needs: c1541 (VICE), python3
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
B="$HERE/build"; R="$B/release/stu"; O=$1
STAMP=$(sed -n 's/^[[:space:]]*end_of_program[[:space:]]*= \$\([0-9a-f]*\).*/\1/p' "$B/stu.lbl")
mkdir -p "$B/disk"
python3 "$HERE/tools/pack.py" "$R" "$STAMP" "$B/disk"
rm -f "$O"
BL="${BOARDS:-$R/boardlist.ini}"
case "$O" in
*.d64)  # its own layout: a block every 14th, what the loader in stu.drv keeps up with
    set -- "$B/stu-disk.prg=stu" "$R/stu.drv=stu.drv" "$B/disk/stu.pk1=stu.pk1" "$B/disk/stu.pk2=stu.pk2" \
        "$B/disk/stu.pk3=stu.pk3" "$BL=boardlist.ini,s" "$R/ccgms-license.txt=ccgms license,s"
    [ -z "$INI" ] || set -- "$@" "$INI=stu.ini,s"
    python3 "$HERE/tools/mkd64.py" "$O" "${TITLE:-striketerm}" cw 14 "$@" ;;
*)
    c1541 -format "${TITLE:-striketerm},cw" "${O##*.}" "$O" > /dev/null
    c1541 "$O" -write "$B/stu-disk.prg" stu -write "$R/stu.drv" stu.drv -write "$B/disk/stu.pk1" stu.pk1 \
        -write "$B/disk/stu.pk2" stu.pk2 -write "$B/disk/stu.pk3" stu.pk3 -write "$BL" "boardlist.ini,s" \
        -write "$R/ccgms-license.txt" "ccgms license,s" > /dev/null
    [ -z "$INI" ] || c1541 "$O" -write "$INI" "stu.ini,s" > /dev/null ;;
esac
