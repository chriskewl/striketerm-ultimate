import http.client,time
def rq(m,p):
    for t in range(4):
        try:
            c=http.client.HTTPConnection('192.168.0.182',timeout=10); c.request(m,p); r=c.getresponse(); d=r.read(); c.close(); return d
        except Exception as e: time.sleep(.5)
rd=lambda a,n: rq('GET',f'/v1/machine:readmem?address={a:04X}&length={n}')
wr=lambda a,b: rq('PUT',f'/v1/machine:writemem?address={a:04X}&data={bytes(b).hex()}')
rev=lambda b:int(f'{b:08b}'[::-1],2)
def key(bs,w=.15):
    for b in bs:
        for i in range(40):
            if rd(0xc6,1)[0]==0: break
            time.sleep(.05)
        wr(0x277,[b]); wr(0xc6,[1]); time.sleep(w)
def rx(): return int.from_bytes(rd(0x1d66,3),'little')
def wp(): return rd(0x7033,1)[0]
def got(p0):
    p=wp(); r=rd(0x9900,256); return bytes(rev(r[(p0+i)&255]) for i in range((p-p0)&255))
def cmd(s,w=1.5):
    p=wp(); key(s.encode()+b'\r'); time.sleep(w); g=got(p); print(repr(s),'->',g,flush=True); return g
def st(): return dict(mon=rd(0x7031,1).hex(),online=rd(0x1a0b,1).hex(),sel=rd(0x19a4,1).hex(),name=rd(0x19ab,24))
from urllib.parse import quote
def run(): print(rq('PUT','/v1/runners:run_prg?file='+quote('/ftp/CBM Folder/stu/stu.prg')))
def scr(a=0xc000): 
    s=rd(a,1000); return '\n'.join(''.join((lambda v: chr(96+v) if 1<=v<=26 else chr(v) if 32<=v<91 else '#')(c&127) for c in s[y*40:y*40+40]).rstrip() for y in range(25))
def call(n):
    s=rd(0x19a4,1)[0]
    k=[0x11]*(n-s) if n>=s else [0x91]*(s-n); key(k,.35); s=rd(0x19a4,1)[0]
    if s!=n: print('sel',s,'want',n); return False
    key([13]); return True
def watch(secs):
    L=-1
    for i in range(int(secs)):
        time.sleep(1); n=rx()
        if n!=L: print(i,n,rd(0x7031,3).hex(),end=' | ',flush=True); L=n
    print()
import re,os
def clear():
    from ftplib import FTP
    f=FTP('192.168.0.182',timeout=10); f.login()
    def go():
        f.cwd('/')
        for x in ('Temp','cache','ftp'): f.cwd(x)
    try:
        go(); L=[]; f.retrlines('LIST',L.append)
        for l in L:
            n=l.split(None,8)[8]
            if n.startswith('_stu_'): go(); f.delete(n)
        print('cleared',len(L))
    except Exception as e: print('clear',e)
    f.quit()
names=[l[5:].strip() for l in open(os.path.expanduser('~/mnt/cbm/stu/boardlist.ini')) if l.startswith('name=')]
def dial(name,wait=45):
    print('call',name,call(names.index(name))); t=time.time()
    while time.time()-t<wait:
        time.sleep(.7)
        if rd(0x1a0b,1)[0]: print('online after %.0f s'%(time.time()-t)); return True
        if time.time()-t>4 and b'ould not' in bytes((c&127)+64 if (c&127)<32 else c&127 for c in rd(0xc000,1000)).lower(): break
    print(scr()); return False
def hang():
    m=b''.join(rd(a,0x1000) for a in range(0,0x9000,0x1000)); 
    i=[x.start() for x in re.finditer(re.escape(bytes([0xad,0x8d,0x02,0x29,0x02,0xf0])),m)]
    a=[x+3 for x in i if m[x+7]==0x8a and m[x+8]==0xc9 and m[x+9]==0x89]
    if len(a)!=1: print('hang?',a); return
    wr(a[0],[0x09]); key([0x8c],1); wr(a[0],[0x29]); key([0x59],1); time.sleep(4); print('after hang: online',rd(0x1a0b,1).hex(),'ring',got((wp()+1)&255)[-22:])
def back(): key([0x8c],2.5); print(scr()[42:78].strip(),st()['sel'])
def alive():
    a=rd(0xa2,1)[0]; time.sleep(.3); s=scr().lower(); return 'CRASHED' if 'ready.' in s[:200] else 'ok'
