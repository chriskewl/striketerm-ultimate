import sys; sys.path.insert(0,'/tmp')
from labraw import *
def ask(s,B=57600,maxd=200,step=16):
    out=b''; wave(s,B)
    for d in range(0,maxd,step):
        best=b''
        S=cap(d); g=bytes(v for v,o in dec(S,B))
        if not out: out=g; time.sleep(.25); continue
        if not g and d>100: break
        # join where the end of what we have meets this piece
        for k in range(min(len(g),40),7,-1):
            j=-1
            for off in range(0,6):
                t=g[off:off+14]
                if len(t)<14: break
                j=out.rfind(t)
                if j>=0: out=out[:j]+g[off:]; break
            break
        if j<0 and g: out+=b'<?>'+g
        time.sleep(.25)
    return out
if __name__=='__main__':
    for s in sys.argv[1:]:
        g=ask(s.encode()+b'\r'); print('==',s); print(g.decode('latin1').replace('\r','')); print(repr(g[-60:]))
