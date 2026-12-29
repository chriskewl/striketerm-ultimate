import sys,time,http.client,os; sys.path.insert(0,'/tmp')
from u2 import rq,rd,wr,rev
def start():
    b=open(os.path.expanduser('~/mnt/cbm/stutest/lab.prg'),'rb').read()
    c=http.client.HTTPConnection('192.168.0.182',timeout=15); c.request('POST','/v1/runners:run_prg',b,{'Content-Type':'application/octet-stream'}); print(c.getresponse().read()); time.sleep(7); print('flg..',rd(0x4000,6).hex(' '))
def ptr(): d=rd(0x4004,2); return d[0]+256*d[1]
def since(p):
    e=ptr()
    if e==p: return b''
    if e<p: return b'(wrapped)'
    return bytes(rev(x) for x in b''.join(rd(a,min(0x1000,e-a)) for a in range(p,e,0x1000)))
def send(s,w=1.5,show=True):
    p=ptr(); wr(0x4100,s); wr(0x4001,[len(s)]); wr(0x4000,[1]); time.sleep(w); g=since(p)
    if show: print(s,'->',len(g),g if len(g)<400 else g[:120]+b' ... '+g[-160:],flush=True)
    return g
def rts(v): wr(0x4002,[v]); time.sleep(.1)
def spd(v): wr(0x4003,[v]); wr(0x4000,[2]); time.sleep(.3)
