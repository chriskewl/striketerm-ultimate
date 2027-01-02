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
# the build line (GUI Standard, The logo): a test build has its number in
# front, a public one (PUBLIC=1) the date and time alone. The number goes up
# with every build, and on through steps like 0.45; from 1 again for a new
# minor or major version, 0.5 or 1.0 (tools/buildno: VER N)
read BV BN < "$HERE/tools/buildno" 2>/dev/null || true
if [ "$1" != "vice" ]; then
    if [ -n "$SAMENO" ]; then :    # (SAMENO=1: the last build's number again)
    elif [ "$(echo "$BV" | sed 's/\(\..\).*/\1/')" = "$(echo "$VER" | sed 's/\(\..\).*/\1/')" ]; then BN=$((BN + 1)); else BN=1; fi
    echo "$VER $BN" > "$HERE/tools/buildno"
fi
BD=$(TZ=America/Chicago date +'%Y-%m-%d %H:%M')
BT="$BD"
TK=
if [ -z "$PUBLIC" ]; then BT="BUILD $BN $BD"; [ -n "$NIGHTLY" ] || TK=-DTESTKEY=1; fi
cat > "$HERE/src/stu/date.asm" <<END
; written by tools/build.sh
!macro buildtext { !raw "$BT" }
!macro builddate { !raw "$BD" }
!macro buildnum { !raw "$BN" }
!macro vertext { !raw "V$VER" }
!macro vertextl { !raw "v$VER" }
!macro vernum { !raw "$VER" }
BUILDNO = $BN
!macro buildbyte { !byte $((BN % 256)) }
END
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
    ( cd "$HERE/src/stu" && cp "$1" stusyms.asm && : > "$2"; s=$?
      for n in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22; do
          [ $s = 0 ] && acme -f plain $TK -DPART=$n -o "$2.p" ovlparts.asm && head -c 2304 "$2.p" >> "$2" || s=1; done
      # the last two: the crash screen. (Test builds: @ on the board list shows it)
      [ $s = 0 ] && "$HERE/tools/crsyms.sh" "$1" > crsyms.asm && acme -f plain $TK -o "$2.p" crash.asm && cat "$2.p" >> "$2" \
          && acme -f plain -DPART=25 -o "$2.p" ovlparts.asm && head -c 2304 "$2.p" >> "$2" || s=1
      rm -f stusyms.asm crsyms.asm "$2.p"; exit $s )
}
# xfr: stu.xfr, the file transfers: the core, then the protocol
# parts, the Files page and the list of files, 4K each; assembled with the main build's labels (and the
# protocols with the core's too)
xfr() {
    ( cd "$HERE/src/stu" && cp "$1" stusyms.asm \
      && printf '!source "stusyms.asm"\n!source "macros.asm"\n!source "xcore.asm"\n' > xcw.asm \
      && acme -f plain -l xcsyms.asm -o "$2.0" xcw.asm \
      && for p in xpunter xxmodem xzmodem xkermit xpage xpick; do \
           printf '!source "xcsyms.asm"\n!source "macros.asm"\n!source "%s.asm"\n' "$p" > xpw.asm \
           && acme -f plain -l "$(dirname "$1")/$p.lbl" -o "$2.$p" xpw.asm || exit 1; done \
      && cp xcsyms.asm "$(dirname "$1")/xcore.lbl" && cat "$2.0" "$2.xpunter" "$2.xxmodem" "$2.xzmodem" "$2.xkermit" "$2.xpage" "$2.xpick" > "$2"; s=$?
      rm -f stusyms.asm xcsyms.asm xcw.asm xpw.asm "$2.0" "$2.xpunter" "$2.xxmodem" "$2.xzmodem" "$2.xkermit" "$2.xpage" "$2.xpick"; exit $s )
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
STAMP=$(sed -n 's/^[[:space:]]*BSTAMP[[:space:]]*= \$\([0-9a-f]*\).*/\1/p' "$B/stu.lbl")
( cd "$HERE/src/stu" && acme -f cbm "-DSTAMP=\$$STAMP" -DMAINEND=$((2049 + $(wc -c < "$R/stu.reu") - 2)) -l "$B/loader.lbl" -o "$R/stu.prg" loader.asm )
( cd "$HERE/src/stu" && acme -f cbm -DDISK=1 "-DSTAMP=\$$STAMP" -DMAINEND=$((2049 + $(wc -c < "$R/stu.reu") - 2)) -l "$B/loaderd.lbl" -o "$B/stu-disk.prg" loader.asm )
[ "$(grep -v DISK "$B/loaderd.lbl" | sed 's/;.*//')" = "$(sed 's/;.*//' "$B/loader.lbl")" ] || { echo "the disk's stu.prg isn't laid out as the other"; exit 1; }
# stu.drv: files on a disk drive, with the program's labels and the loader's
( cd "$HERE/src/stu" && cp "$B/stu.lbl" stusyms.asm \
  && sed -n 's/^[[:space:]]*\(line\|nl\|putzd\|nomain\|badmain\|loaded\|oldspd\|spin\|brow\|rowzd\|reusz\|more\|halt\)[[:space:]]*= \(\$[0-9a-f]*\).*/L_\1 = \2/p' "$B/loader.lbl" > ldsyms.asm \
  && printf 'L_mainid = $0810\nL_hand = $0340\n' >> ldsyms.asm \
  && acme -f cbm -l "$B/drv.lbl" -o "$R/stu.drv" drv.asm; s=$?; rm -f stusyms.asm ldsyms.asm; exit $s )
ovlparts "$B/stu.lbl" "$R/stu.ovl"
xfr "$B/stu.lbl" "$R/stu.xfr" || exit 1
cp "$HERE/dist/stu.cfg" "$R/"
cp "$HERE/dist/boardlist.ini" "$R/"
cp "$HERE/dist/readme.txt" "$R/readme.txt"
cp "$HERE/third-party/ccgms/LICENSE.txt" "$R/ccgms-license.txt"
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
