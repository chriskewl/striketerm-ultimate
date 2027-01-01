#!/usr/bin/env python3
# mkd64.py: a .d64 with its files' blocks laid out for stu.drv's own loader (src/stu/drvload.asm)
# by Chris Kewl
#   mkd64.py OUT.d64 "DISK NAME" ID INTERLEAVE FILE=NAME[,s] ...
import sys
SEC=lambda t: 21 if t<18 else 19 if t<25 else 18 if t<31 else 17
OFF=lambda t,s: (sum(SEC(i) for i in range(1,t))+s)*256
def pet(s): return bytes(ord(c)-32 if 'a'<=c<='z' else ord(c)+128 if 'A'<=c<='Z' else ord(c) for c in s)
def make(name,id_,files,il):
    d=bytearray(683*256); free={t:set(range(SEC(t))) for t in range(1,36)}
    free[18]-={0,1}; order=[17-i//2 if i%2==0 else 19+i//2 for i in range(34)]
    order=[t for t in range(17,0,-1)]+[t for t in range(19,36)]
    cur=[0,0]                                   # (track's place in order, sector)
    def take():
        t=order[cur[0]]
        while not free[t]:
            cur[0]+=1; t=order[cur[0]]; cur[1]+=il//2+2     # (the head's step: where it can go on)
        s=cur[1]%SEC(t)
        while s not in free[t]: s=(s+1)%SEC(t)
        free[t].discard(s); cur[1]=s+il; return t,s
    ents=[]
    for data,nm,ty in files:
        n=max(1,-(-len(data)//254)); bl=[take() for _ in range(n)]
        for i,(t,s) in enumerate(bl):
            c=data[i*254:i*254+254]; o=OFF(t,s)
            d[o:o+2]=bytes(bl[i+1]) if i+1<n else bytes([0,len(c)+1]); d[o+2:o+2+len(c)]=c
        ents.append(bytes([ty,*bl[0]])+pet(nm).ljust(16,b'\xa0')+bytes(9)+bytes([n&255,n>>8]))
    ds=1
    for k in range(0,len(ents),8):
        o=OFF(18,ds)
        for j,e in enumerate(ents[k:k+8]): d[o+j*32+2:o+j*32+32]=e
        if k+8<len(ents): d[o:o+2]=bytes([18,ds+3]); ds+=3; free[18].discard(ds)
        else: d[o:o+2]=b'\0\xff'
    b=OFF(18,0); d[b:b+4]=bytes([18,1,0x41,0])
    for t in range(1,36):
        m=sum(1<<s for s in free[t]); d[b+t*4:b+t*4+4]=bytes([len(free[t])])+m.to_bytes(3,'little')
    d[b+144:b+171]=pet(name).ljust(16,b'\xa0')+b'\xa0\xa0'+pet(id_)+b'\xa02A'+b'\xa0'*4
    return bytes(d)
if __name__=='__main__':
    f=[]
    for a in sys.argv[5:]:
        p,n=a.rsplit('=',1); s=n.endswith(',s'); f.append((open(p,'rb').read(),n[:-2] if s else n,0x81 if s else 0x82))
    open(sys.argv[1],'wb').write(make(sys.argv[2],sys.argv[3],f,int(sys.argv[4])))
