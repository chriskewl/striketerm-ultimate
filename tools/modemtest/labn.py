import http.client,time,os,sys
IP='192.168.0.250'; CLK=985248
def rq(m,p,b=None):
    for t in range(4):
        try:
            c=http.client.HTTPConnection(IP,timeout=12); c.request(m,p,b,{'Content-Type':'application/octet-stream'} if b else {}); r=c.getresponse(); d=r.read(); c.close(); return d
        except Exception as e: time.sleep(.5)
    raise Exception('no answer')
rd=lambda a,n: rq('GET',f'/v1/machine:readmem?address={a:04X}&length={n}')
wr=lambda a,b: rq('PUT',f'/v1/machine:writemem?address={a:04X}&data={bytes(b).hex()}')
def go(f,w=.05):
    wr(0x4000,[f]); t=time.time()
    while rd(0x4000,1)[0] and time.time()-t<20: time.sleep(.03)
LAT=60
def spd(b,lat=None):
    global BAUD; BAUD=b; n=round(CLK/b)-1; f=round(CLK/b*1.5)-(LAT if lat is None else lat)
    wr(0x4006,[n&255,n>>8,f&255,f>>8]); go(2)
def scr(on,trb=0xff): wr(0x4003,[0x1b if on else 0x0b]); wr(0x400a,[trb]); go(3)
def start(b=300):
    print(rq('POST','/v1/runners:run_prg',open(os.path.expanduser('~/mnt/cbm/stutest/labn.prg'),'rb').read())); time.sleep(6); spd(b)
def ptr(): d=rd(0x4004,2); return d[0]+256*d[1]
def since(p):
    e=ptr(); return b'' if e==p else b'(wrap)' if e<p else b''.join(rd(a,min(0x1000,e-a)) for a in range(p,e,0x1000))
def send(s,show=True,quiet=1.0,limit=30):
    p=ptr(); wr(0x4100,s); wr(0x4001,[len(s)]); go(1); t=time.time(); L=-1; q=time.time()
    while time.time()-q<max(quiet,30/BAUD*3) and time.time()-t<limit:
        time.sleep(.15); e=ptr()
        if e!=L: L=e; q=time.time()
    g=since(p)
    if show: print(s,'->',len(g),g if len(g)<330 else g[:100]+b'...'+g[-60:],flush=True)
    return g
def frm(): return rd(0x400b,1)[0]
