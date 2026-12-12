#!/bin/sh
# Build a D81 disk: the main program first, then any extra files, then every
# module listed in modules/manifest.csv under its exact C64 name.
# Usage: tools/mkdisk.sh OUTPUT.d81 MAIN.prg MAINNAME [FILE NAME]...
# Needs c1541 from VICE.
set -e
out=$1; main=$2; mainname=$3; shift 3

# Turn the extra FILE NAME pairs into c1541 write commands
extra=""
while [ $# -ge 2 ]; do
  extra="$extra -write '$1' '$2'"
  shift 2
done

dir=$(dirname "$0")/../modules
cmd="c1541 -format 'striketerm ult,su' d81 '$out' -write '$main' '$mainname' $extra"
# manifest columns: file,c64_name,... (no names contain commas or quotes)
while IFS=, read -r file name rest; do
  [ "$file" = "file" ] && continue
  cmd="$cmd -write '$dir/$file' '$name'"
done < "$dir/manifest.csv"

eval "$cmd"
