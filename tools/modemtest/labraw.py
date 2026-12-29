import sys; sys.path.insert(0,'/tmp')
import labn,time,os; from labn import rq,rd,wr
labn.IP='192.168.0.182'; CLK=985248
def start(): print(rq('POST','/v1/runners:run_prg',open(os.path.expanduser('~/mnt/cbm/stutest/raw.prg'),'rb').read())); time.sleep(6); 
def wave(s,baud):
    cyc=CLK/baud; pad=max(0,round(cyc-17)); hi,lo=None,None
    base=rd(0xdd00,1)[0]|4
    code=[]; p=pad
    if p==1: p=0
    while p>0:
        if p==3: code+=[0x24,0x02]; p-=3     # bit zp
        elif p%2==1 and p>=3: code+=[0x24,0x02]; p-=3
        else: code+=[0xea]; p-=2
    n=len(code); wr(0x90a,code+[0xd0,(0x900-(0x90a+n+2))&255,0x60])
    bits=[1,1]
    for c in s: bits+=[0]+[(c>>i)&1 for i in range(8)]+[1]
    bits+=[1]
    assert len(bits)<256
    for i in range(0,len(bits),64): wr(0xd00+i,[(base if b else base&~4) for b in bits[i:i+64]])
    wr(0xc02,[len(bits)]); return len(bits)
def cap(dly=0):
    wr(0xc01,[dly]); wr(0xc00,[1]); t=time.time()
    while rd(0xc00,1)[0] and time.time()-t<4: time.sleep(.03)
    return [x&1 for x in rd(0x9000,0x1000)]
def dec(S,baud):
    sp=CLK/baud/8; o=[]; i=1; L=len(S)
    while i<L-int(sp*10):
        if S[i]==0 and S[i-1]==1:
            t=i-.5; v=0; ok=1
            if S[min(L-1,int(t+sp*.5+.5))]!=0 and sp>3: i+=1; continue
            for b in range(8): v|=S[int(t+sp*(1.5+b)+.5)]<<b
            if not S[int(t+sp*9.5+.5)]: ok=0
            o.append((v,ok)); i=int(t+sp*9.3)
        else: i+=1
    return o
