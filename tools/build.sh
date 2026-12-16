#!/bin/sh
# StrikeTerm Ultimate - build the program and the release zip.
# by Chris Kewl
# needs: acme, zip
#   tools/build.sh          -> build/striketerm-ultimate-vX.zip (folder for the C64U)
#   tools/build.sh vice     -> build/stu-vice.prg and .ovl (no machine check, a
#                              pretend board instead of the network, for VICE)
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
VER=0.4
B="$HERE/build"
mkdir -p "$B"
# the release date for the start-up screen: today, American style
TZ=America/Chicago LC_ALL=C date +'t_date  !raw "%B %-d, %Y", 0' > "$HERE/src/stu/date.asm"
# ov3: overlay 3 (About, Help), a file of its own: assembled with the
# program's labels, which ACME writes as ACME source
ov3() {
    ( cd "$HERE/src/stu" && cp "$1" stusyms.asm \
      && acme -f plain -DO3SET=0 -o "$2.a" ov3.asm && acme -f plain -DO3SET=1 -o "$2.h" ov3.asm \
      && acme -f plain -DO3SET=2 -o "$2.c" ov3.asm \
      && cat "$2.a" "$2.h" "$2.c" > "$2"; s=$?; rm -f stusyms.asm "$2.a" "$2.h" "$2.c"; exit $s )
}
if [ "$1" = "vice" ]; then
    ( cd "$HERE/src/stu" && acme -f cbm -DNOCHECK=1 -l "$B/stu-vice.lbl" -o "$B/stu-vice.prg" stu.asm )
    ov3 "$B/stu-vice.lbl" "$B/stu-vice.ovl"
    echo "wrote $B/stu-vice.prg and stu-vice.ovl"
    exit 0
fi
R="$B/release/st-ultimate"
rm -rf "$B/release"
mkdir -p "$R"
( cd "$HERE/src/stu" && acme -f cbm -l "$B/stu.lbl" -o "$R/st-ultimate.prg" stu.asm )
ov3 "$B/stu.lbl" "$R/st-ultimate.ovl"
cp "$HERE/dist/st-ultimate.cfg" "$R/"
cp "$HERE/dist/st-ultimate.ini" "$R/"
cp "$HERE/dist/readme.txt" "$R/readme.txt"
mkdir -p "$R/downloads"                 # the default folder for downloads
cp "$HERE/dist/downloads.txt" "$R/downloads/downloads.txt"
( cd "$B/release" && rm -f "../striketerm-ultimate-v$VER.zip" && zip -q -r "../striketerm-ultimate-v$VER.zip" st-ultimate )
echo "wrote $B/striketerm-ultimate-v$VER.zip"
