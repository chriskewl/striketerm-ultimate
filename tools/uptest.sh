#!/bin/sh
# UP9600 in VICE: STU with no Ultimate, its parts in the REU's image, every
# board called by modem. -> /tmp/up/stu.prg, reu.img, stu.lbl
set -e
cd "$(dirname "$0")/../src/stu"; O=/tmp/up; mkdir -p $O
X="-DUPTEST=1 $UPX"
acme $X -f cbm -l $O/stu.lbl -o $O/stu.prg stu.asm
cp $O/stu.lbl stusyms.asm
grep -v "^[[:space:]]*UPTEST" $O/stu.lbl > stusyms.asm
for p in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22; do acme -DUPTEST=1 -f plain -DPART=$p -o $O/p$p ovlparts.asm; done
printf '!source "stusyms.asm"\n!source "macros.asm"\n!source "xcore.asm"\n' > xcw.asm
acme -DUPTEST=1 -f plain -l xcsyms.asm -o $O/xp0 xcw.asm; grep -v "^[[:space:]]*UPTEST" xcsyms.asm > xcs2.asm
n=1; for p in xpunter xxmodem xzmodem xkermit xpage xpick; do
printf '!source "xcs2.asm"\n!source "macros.asm"\n!source "%s.asm"\n' $p > xpw.asm; acme -DUPTEST=1 -f plain -l $O/$p.lbl -o $O/xp$n xpw.asm; n=$((n+1)); done
rm -f stusyms.asm xcw.asm xcsyms.asm xcs2.asm xpw.asm
python3 - <<'P'
r=bytearray(512*1024)
for p in range(23):
    d=open(f'/tmp/up/p{p}','rb').read()[:2304]; a=0x8000+p*0x900 if p<12 else 0x40000+(p-12)*0x900; r[a:a+len(d)]=d
x=b''.join(open(f'/tmp/up/xp{i}','rb').read() for i in range(7))
r[0x14000:0x14000+0x6000]=x[:0x6000]; r[0x48000:0x48000+0x2000]=x[0x6000:0x8000]
open('/tmp/up/reu0.img','wb').write(r)
P
