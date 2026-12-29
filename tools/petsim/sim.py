import random,re,sys
from py65.devices.mpu6502 import MPU
L={}
for l in open('/tmp/up/pp.lbl'):
    m=re.match(r'\s*(\S+)\s*= \$([0-9a-f]+)',l)
    if m: L[m[1]]=int(m[2],16)
prg=open('/tmp/up/pp.prg','rb').read(); reu=open('/tmp/up/pp.img','rb').read()
ker=open('/tmp/sax/handoff/vice-roms/C64/kernal-901227-03.bin','rb').read()
class Mem(list):
    r=0; reu=None
    def __getitem__(s,a):
        if a==0xd012: s.r=(s.r+1)&255; return s.r
        return list.__getitem__(s,a)
    def __setitem__(s,a,v):
        if isinstance(a,int):
            if a>=0xe000: return
            if a==0xdf01:
                g=lambda x:list.__getitem__(s,x)
                c=g(0xdf02)|g(0xdf03)<<8; e=g(0xdf04)|g(0xdf05)<<8|(g(0xdf06)&7)<<16; n=g(0xdf07)|g(0xdf08)<<8 or 65536
                for i in range(n):
                    if v&3==0: s.reu[e]=g(c)
                    elif v&3==1: list.__setitem__(s,c,s.reu[e])
                    c=(c+1)&65535; e=(e+1)&0x7ffff
                for x,y in((0xdf02,c&255),(0xdf03,c>>8),(0xdf04,e&255),(0xdf05,e>>8&255),(0xdf06,e>>16),(0xdf07,1),(0xdf08,0)): list.__setitem__(s,x,y)
                return
        list.__setitem__(s,a,v)
def mk():
    m=Mem([0]*65536); m.reu=bytearray(reu)
    b=prg[0]|prg[1]<<8
    for i,v in enumerate(prg[2:]):
        if b+i<0xc000: list.__setitem__(m,b+i,v)
    for i,v in enumerate(ker): list.__setitem__(m,0xe000+i,v)
    g=list.__getitem__
    for i in range(L['hiend']-L['hitail']): list.__setitem__(m,0xc600+i,g(m,L['hitail']+i))
    c=MPU(memory=m)
    for a,v in((1,0x37),(0x288,0xc0),(0x286,1),(0xd018,0x0a),(0x326,0xca),(0x327,0xf1),(0x99,0),(0x9a,3),(0xcc,1),(L['ok_reu'],1),(L['smax'],0),(L['smax']+1,0)): m[a]=v
    m[L['amode']]=0; m[L['cview']]=0
    call(c,0xe544); return c
def call(c,a,A=0,X=0,Y=0,lim=4000000):
    c.a,c.x,c.y=A,X,Y; c.sp=0xfd; m=c.memory; m[0x1ff]=0x02; m[0x1fe]=0xff; c.pc=a; n=0
    while c.pc!=0x300:
        c.step(); n+=1
        if n>lim: raise Exception('hang at %04x'%c.pc)
def snap(c):
    m=c.memory; g=list.__getitem__; d3,d6=g(m,0xd3),g(m,0xd6)
    return bytes(g(m,slice(0xc000,0xc3e8))),bytes(x&15 for x in g(m,slice(0xd800,0xdbe8))),d3%40,d6,g(m,0xc7)!=0,g(m,0x286)&15
def run(seq,every=1):
    A,B=mk(),mk(); m=B.memory
    i0=0x8000+0x900; 
    for i in range(0x900): list.__setitem__(m,0x8600+i,m.reu[i0+i])
    call(B,L['PFAST'])          # pfinit
    for i in range(0,len(seq),every):
        ch=seq[i:i+every]
        for b in ch: call(A,L['telnet'],A=b)
        for k,b in enumerate(ch): m[L['RXBUF']+2+k]=b
        m[L['rxlen']]=len(ch); call(B,L['PFAST']+3)
        a,b=snap(A),snap(B)
        if a!=b:
            j=[n for n,(x,y) in enumerate(zip(a,b)) if x!=y]
            return i,ch,j,a[2:],b[2:],[A.memory[x] for x in(0xd1,0xd2,0xd3,0xd5)],[B.memory[x] for x in(0xd1,0xd2,0xd3,0xd5)],B.memory[0x7000]
    return None
if __name__=='__main__':
    for n in sys.argv[1:]:
        s=open(f'/tmp/up/{n}.bin','rb').read(); r=run(s); print(n,r); 
        if r: print(s[max(0,r[0]-12):r[0]+1].hex(' '))
