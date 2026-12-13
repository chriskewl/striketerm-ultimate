#!/bin/sh
# StrikeTerm Ultimate - build the program and the release zip.
# by Chris Kewl
# needs: acme, zip
#   tools/build.sh          -> build/striketerm-ultimate-vX.zip (folder for the C64U)
#   tools/build.sh vice     -> build/stu-vice.prg (no machine check, a pretend
#                              board instead of the network, for VICE)
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
VER=0.1
B="$HERE/build"
mkdir -p "$B"
if [ "$1" = "vice" ]; then
    acme -f cbm -DNOCHECK=1 -o "$B/stu-vice.prg" "$HERE/src/stu/stu.asm"
    echo "wrote $B/stu-vice.prg"
    exit 0
fi
R="$B/release/striketerm-ultimate"
rm -rf "$B/release"
mkdir -p "$R"
acme -f cbm -o "$R/striketerm-ultimate.prg" "$HERE/src/stu/stu.asm"
cp "$HERE/dist/striketerm-ultimate.cfg" "$R/"
cp "$HERE/dist/readme.txt" "$R/readme.txt"
( cd "$B/release" && rm -f "../striketerm-ultimate-v$VER.zip" && zip -q -r "../striketerm-ultimate-v$VER.zip" striketerm-ultimate )
echo "wrote $B/striketerm-ultimate-v$VER.zip"
