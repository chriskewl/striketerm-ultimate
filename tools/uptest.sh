#!/bin/sh
# UP9600 in VICE: STU with no Ultimate, its parts in the REU's image, every
# board called by modem. -> /tmp/up/stu.prg, reu.img, stu.lbl
set -e
cd "$(dirname "$0")/../src/stu"; O=/tmp/up; mkdir -p $O
X="-DUPTEST=1 $UPX"
acme $X -f cbm -l $O/stu.lbl -o $O/stu.prg stu.asm
cp $O/stu.lbl stusyms.asm
grep -v "^[[:space:]]*UPTEST" $O/stu.lbl > stusyms.asm
for p in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19; do acme -DUPTEST=1 -f plain -DPART=$p -o $O/p$p ovlparts.asm; done
rm -f stusyms.asm
python3 - <<'P'
r=bytearray(512*1024)
for p in range(20):
    d=open(f'/tmp/up/p{p}','rb').read()[:2304]; a=0x8000+p*0x900 if p<12 else 0x40000+(p-12)*0x900; r[a:a+len(d)]=d
open('/tmp/up/reu0.img','wb').write(r)
P
