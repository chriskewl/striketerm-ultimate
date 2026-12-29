# zimode.py 9600 | 57600: the Zimodem on the stock C64 (U2+) put in one mode
# or the other, not saved in it (never AT&W): its saved settings, 57600 with
# F4, come back when it loses power. Needs raw.prg (labraw.py).
import sys; sys.path.insert(0,'/tmp')
from labraw import *
want=int(sys.argv[1]); flow={9600:'ATF0',57600:'ATF4'}[want]
def ask(s,B,E=None,delays=(0,20)):
    out=b''
    for d in delays:
        wave(s.encode()+b'\r',B); out+=bytes(v for v,o in dec(cap(d),E or B))
        if b'OK' in out: break
    return out
start()
now=0
for B in (57600,9600):
    if any(b'OK' in ask('\rAT',B) for i in range(3)): now=B; break
print('now at',now)
if now:
    print(flow,ask(flow,now))
    if now!=want: wave(b'ATB%d\r'%want,now); cap(); time.sleep(1)
    ok=[ask('\rAT',want) for i in range(3)]; print('now at',want if any(b'OK' in x for x in ok) else '?',ok)
