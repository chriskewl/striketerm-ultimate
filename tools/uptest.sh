#!/bin/sh
# UP9600 in VICE: STU with no Ultimate, its parts in the REU's image, every
# board called by modem. -> /tmp/up/stu.prg, reu.img, stu.lbl
set -e
cd "$(dirname "$0")/../src/stu"; O=/tmp/up; mkdir -p $O
X="-DUPTEST=1 $UPX"
acme $X -f cbm -l $O/stu.lbl -o $O/stu.prg stu.asm
cp $O/stu.lbl stusyms.asm
grep -v "^[[:space:]]*UPTEST" $O/stu.lbl > stusyms.asm
for p in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 25; do acme -DUPTEST=1 -f plain -DTESTKEY=1 -DPART=$p -o $O/p$p ovlparts.asm; done
../../tools/crsyms.sh $O/stu.lbl > crsyms.asm; acme -DTESTKEY=1 -f plain -l $O/crash.lbl -o $O/crash crash.asm; rm -f crsyms.asm
head -c 2304 $O/crash > $O/p23; tail -c 2304 $O/crash > $O/p24
printf '!source "stusyms.asm"\n!source "macros.asm"\n!source "xcore.asm"\n' > xcw.asm
acme -DUPTEST=1 -f plain -l xcsyms.asm -o $O/xp0 xcw.asm; grep -v "^[[:space:]]*UPTEST" xcsyms.asm > xcs2.asm
n=1; for p in xpunter xxmodem xzmodem xkermit xpage xpick; do
printf '!source "xcs2.asm"\n!source "macros.asm"\n!source "%s.asm"\n' $p > xpw.asm; acme -DUPTEST=1 -f plain -l $O/$p.lbl -o $O/xp$n xpw.asm; n=$((n+1)); done
rm -f stusyms.asm xcw.asm xcsyms.asm xcs2.asm xpw.asm
python3 - <<'P'
r=bytearray(512*1024)
for p in range(26):
    d=open(f'/tmp/up/p{p}','rb').read()[:2304]; a=0x8000+p*0x900 if p<12 else 0x40000+(p-12)*0x900; r[a:a+len(d)]=d
x=b''.join(open(f'/tmp/up/xp{i}','rb').read() for i in range(7))
r[0x14000:0x14000+0x6000]=x[:0x6000]; r[0x48000:0x48000+0x2000]=x[0x6000:0x8000]
import re
n=[int(v[1:],16) if v[0]=='$' else int(v) for l in open('logo.asm') if '!byte' in l for v in re.findall(r'[$]?\w+',l.split('!byte')[1])]
c=bytearray(b' '*170); k=bytearray([1]*170)
for i in range(40): c[i//8*34+i%8]=n[i]; k[i//8*34+i%8]=n[40+i]
def t(y,x,s,q):
    for i,h in enumerate(s): c[y*34+x+i]=ord(h)-64 if ord(h)>63 else ord(h); k[y*34+x+i]=q
t(0,9,'STRIKETERM',1); t(0,20,'ULTIMATE',7); t(0,29,'V0.45',15); t(1,9,'A TERMINAL FOR THE C64',14); t(2,9,'BY CHRIS KEWL',15); t(4,9,'BUILD 1 2026-12-31 00:00',11)
r[0x40000+14*0x900:0x40000+14*0x900+340]=c+k
open('/tmp/up/reu0.img','wb').write(r)
P
