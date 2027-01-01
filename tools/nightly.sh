#!/bin/sh
# StrikeTerm Ultimate - a nightly build for the testers, as a .d81: the last
# build's number, with version and number in its name and on the disk
# by Chris Kewl
#   tools/build.sh, then tools/nightly.sh DIR
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
unset STU_HOME BOARDS INI PUBLIC
SAMENO=1 NIGHTLY=1 "$HERE/tools/build.sh" > /dev/null
read V N < "$HERE/tools/buildno"
mkdir -p "$1"
O="$1/StrikeTerm-Ultimate-v$V-Nightly-Build-$N.d81"
TITLE="stu v$V b$N" "$HERE/tools/disk.sh" "$O"
echo "$O"
