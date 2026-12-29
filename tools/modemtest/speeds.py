import re,labn
from labn import *
start(9600); scr(0)
def find():
    for b in (9600,4800,2400,1200,300,19200,38400):
        spd(b,45 if b<9600 else 60); send(b'\r',False,.3); g=send(b'AT\r',False,.3)
        if b'\nOK\r' in g: print('modem at',b); return b
def norm(g): return re.sub(rb'Baud:\d+',b'Baud:X',g)
def to(b,lat=None):
    send(b'AT*B%d\r'%b,False,.6); time.sleep(.6); spd(b,lat); send(b'\r',False,.4); a=send(b'AT\r',False,.4); print(b,a,flush=True); return b'\nOK\r' in a
def test(n):
    ok=0; bad=[]
    for i in range(n):
        g=norm(send(b'ATI\r',False,.5))
        if g==REF: ok+=1
        else: bad.append((len(g),sum(x!=y for x,y in zip(g,REF))))
    return ok,n,bad[:4]
find(); to(2400); REF=norm(send(b'ATI\r',False,1.0)); print('ref',len(REF))
scr(1,0x8f); last=2400
for b in (9600,19200,38400,57600):
    lat=15 if b<38400 else 8
    if not to(b,lat): break
    last=b; print(b,'turbo, screen on',test(12),flush=True)
spd(last,15 if last<38400 else 8); send(b'\r',False); print('end',last,send(b'AT\r',False))
