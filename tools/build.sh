#!/bin/sh
# StrikeTerm Ultimate - build the program and the release zip.
# by Chris Kewl
# needs: acme, zip
#   tools/build.sh          -> build/striketerm-ultimate-vX.zip (folder for the C64U)
#   tools/build.sh vice     -> build/stu-vice.prg and .ovl (no machine check, a
#                              pretend board instead of the network, for VICE)
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
VER=0.45
B="$HERE/build"
mkdir -p "$B"
# the build's date and time for the start-up screen (American style), so a
# test build is easy to tell apart
TZ=America/Chicago LC_ALL=C date +'t_date  !raw "%B %-d, %Y, %-I:%M %p", 0' > "$HERE/src/stu/date.asm"
# a test build: STU_HOME=/ftp/... makes it try that folder first (start-up)
if [ -n "$STU_HOME" ]; then
    printf 'HOMEHINT = 1\n!macro hintraw { !raw "%s" }\n' "$STU_HOME" > "$HERE/src/stu/hint.asm"
else
    echo '; (no STU_HOME: a release build)' > "$HERE/src/stu/hint.asm"
fi
# ovlparts: stu.ovl, the parts file (About, Help, CONFIG, the
# editor, the writer, two fonts, the VT area's code): assembled with the
# program's labels, which ACME writes as ACME source
ovlparts() {
    ( cd "$HERE/src/stu" && cp "$1" stusyms.asm \
      && acme -f plain -DPART=0 -o "$2.a" ovlparts.asm && acme -f plain -DPART=1 -o "$2.h" ovlparts.asm \
      && acme -f plain -DPART=2 -o "$2.c" ovlparts.asm && acme -f plain -DPART=3 -o "$2.e" ovlparts.asm \
      && acme -f plain -DPART=4 -o "$2.w" ovlparts.asm && acme -f plain -DPART=5 -o "$2.f" ovlparts.asm \
      && acme -f plain -DPART=6 -o "$2.g" ovlparts.asm && acme -f plain -DPART=7 -o "$2.v" ovlparts.asm \
      && acme -f plain -DPART=8 -o "$2.p" ovlparts.asm && acme -f plain -DPART=9 -o "$2.m" ovlparts.asm && acme -f plain -DPART=10 -o "$2.d" ovlparts.asm && acme -f plain -DPART=11 -o "$2.s" ovlparts.asm && acme -f plain -DPART=12 -o "$2.u" ovlparts.asm \
      && cat "$2.a" "$2.h" "$2.c" "$2.e" "$2.w" "$2.f" "$2.g" "$2.v" "$2.p" "$2.m" "$2.d" "$2.s" "$2.u" > "$2"; s=$?
      rm -f stusyms.asm "$2.a" "$2.h" "$2.c" "$2.e" "$2.w" "$2.f" "$2.g" "$2.v" "$2.p" "$2.m" "$2.d" "$2.s" "$2.u"; exit $s )
}
# xfr: stu.xfr, the file transfers: the core, then the protocol
# parts, $1800 each; assembled with the main build's labels (and the
# protocols with the core's too)
xfr() {
    ( cd "$HERE/src/stu" && cp "$1" stusyms.asm \
      && printf '!source "stusyms.asm"\n!source "macros.asm"\n!source "xcore.asm"\n' > xcw.asm \
      && acme -f plain -l xcsyms.asm -o "$2.0" xcw.asm \
      && for p in xpunter xxmodem xzmodem xkermit; do \
           printf '!source "xcsyms.asm"\n!source "macros.asm"\n!source "%s.asm"\n' "$p" > xpw.asm \
           && acme -f plain -l "$(dirname "$1")/$p.lbl" -o "$2.$p" xpw.asm || exit 1; done \
      && cp xcsyms.asm "$(dirname "$1")/xcore.lbl" && cat "$2.0" "$2.xpunter" "$2.xxmodem" "$2.xzmodem" "$2.xkermit" > "$2"; s=$?
      rm -f stusyms.asm xcsyms.asm xcw.asm xpw.asm "$2.0" "$2.xpunter" "$2.xxmodem" "$2.xzmodem" "$2.xkermit"; exit $s )
}

if [ "$1" = "vice" ]; then
    ( cd "$HERE/src/stu" && acme -f cbm -DNOCHECK=1 -l "$B/stu-vice.lbl" -o "$B/stu-vice.prg" stu.asm )
    ovlparts "$B/stu-vice.lbl" "$B/stu-vice.ovl"
    xfr "$B/stu-vice.lbl" "$B/stu-vice.xfr"
    echo "wrote $B/stu-vice.prg and stu-vice.ovl"
    exit 0
fi
R="$B/release/stu"
rm -rf "$B/release"
mkdir -p "$R"
( cd "$HERE/src/stu" && acme -f cbm -l "$B/stu.lbl" -o "$R/stu.reu" stu.asm )
# stu.prg: the loader, which starts stu.reu (this build's: its stamp)
STAMP=$(sed -n 's/^[[:space:]]*end_of_program[[:space:]]*= \$\([0-9a-f]*\).*/\1/p' "$B/stu.lbl")
( cd "$HERE/src/stu" && acme -f cbm "-DSTAMP=\$$STAMP" -l "$B/loader.lbl" -o "$R/stu.prg" loader.asm )
ovlparts "$B/stu.lbl" "$R/stu.ovl"
xfr "$B/stu.lbl" "$R/stu.xfr" || exit 1
cp "$HERE/dist/stu.cfg" "$R/"
cp "$HERE/dist/stu.ini" "$R/"
cp "$HERE/dist/boardlist.ini" "$R/"
cp "$HERE/dist/readme.txt" "$R/readme.txt"
mkdir -p "$R/downloads"                 # the default folder for downloads
cp "$HERE/dist/downloads.txt" "$R/downloads/downloads.txt"
mkdir -p "$R/modules"                   # add-on modules (.stm): downloads of
cp "$HERE/dist/modules.txt" "$R/modules/modules.txt"   # their own
# the modules: each src/modules/<name>.asm (not the API or its tables) to
# build/modules/<name>.stm, and a zip each (modules/<name>.stm)
M="$B/modules"
rm -rf "$M"
mkdir -p "$M"
for f in "$HERE"/src/modules/*.asm; do
    n=$(basename "$f" .asm)
    case "$n" in stmapi|*tab) continue ;; esac
    ( cd "$HERE/src/modules" && acme -f plain -o "$M/$n.stm" "$n.asm" ) || exit 1
    mkdir -p "$M/z/modules"
    cp "$M/$n.stm" "$M/z/modules/"
    if [ -f "$HERE/src/modules/$n.txt" ]; then cp "$HERE/src/modules/$n.txt" "$M/z/modules/"; fi
    ( cd "$M/z" && zip -q -r "../stu-$n.zip" modules )
    rm -rf "$M/z"
done
( cd "$B/release" && rm -f "../striketerm-ultimate-v$VER.zip" && zip -q -r "../striketerm-ultimate-v$VER.zip" stu )
echo "wrote $B/striketerm-ultimate-v$VER.zip"
