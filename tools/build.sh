#!/bin/sh
# StrikeTerm Ultimate - build the program and the release zip.
# by Chris Kewl
# needs: acme, zip
#   tools/build.sh          -> build/striketerm-ultimate-vX.zip (folder for the C64U)
#   tools/build.sh vice     -> build/stu-vice.prg (no machine check, a pretend
#                              board instead of the network, for VICE)
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
VER=0.4
B="$HERE/build"
mkdir -p "$B"
if [ "$1" = "vice" ]; then
    ( cd "$HERE/src/stu" && acme -f cbm -DNOCHECK=1 -o "$B/stu-vice.prg" stu.asm )
    echo "wrote $B/stu-vice.prg"
    exit 0
fi
R="$B/release/striketerm-ultimate"
rm -rf "$B/release"
mkdir -p "$R"
( cd "$HERE/src/stu" && acme -f cbm -o "$R/st-ultimate.prg" stu.asm )
cp "$HERE/dist/striketerm-ultimate.cfg" "$R/st-ultimate.cfg"
cp "$HERE/dist/striketerm-ultimate.ini" "$R/"
cp "$HERE/dist/readme.txt" "$R/readme.txt"
mkdir -p "$R/downloads"                 # the default folder for downloads
cp "$HERE/dist/downloads.txt" "$R/downloads/downloads.txt"
( cd "$B/release" && rm -f "../striketerm-ultimate-v$VER.zip" && zip -q -r "../striketerm-ultimate-v$VER.zip" striketerm-ultimate )
echo "wrote $B/striketerm-ultimate-v$VER.zip"
