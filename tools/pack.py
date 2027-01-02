# pack.py: StrikeTerm Ultimate's packer for disks (src/stu/drvload.asm unpacks it)
# by Chris Kewl
# A stream of: $00 the end; $01-$7f so many bytes as they are; else a copy of
# what came before: 1LLL LLoo: near: length L+2 (2-33) ... see pack()
#   $80-$bf  2 bytes: length ((t>>2)&15)+3 (3-18), offset ((t&3)<<8 | next)+1 (1-1024)
#   $c0-$df  2 bytes: length (t&31)+2 (2-33), offset next+1 (1-256)
#   $e0-$ff  3 bytes: length (t&31)+4 (4-34; 31: one more byte, +35), offset next two +1 (to 65536)
import sys
def pack(d, start=0):
    """d[start:] packed, able to copy from d[:start] (what's in memory before it)"""
    n=len(d); tab={}; M=[None]*(n+1)
    def matches(i):
        # longest match at each offset class
        best={}
        k=d[i:i+2]
        if len(k)<2: return best
        L=tab.get(k)
        if not L: return best
        c=0
        for j in reversed(L):
            o=i-j
            m=2
            mx=min(n-i,255)
            while m<mx and d[j+m]==d[i+m]: m+=1
            cl=0 if o<=256 else 1 if o<=1024 else 2
            if m>best.get(cl,(0,0))[0]: best[cl]=(m,o)
            c+=1
            if c>400 or best.get(cl,(0,0))[0]>=255: break
        return best
    A=[]
    for i in range(n):
        A.append(matches(i) if i>=start else None)
        if i+1<n: tab.setdefault(d[i:i+2],[]).append(i)
    INF=10**9; cost=[INF]*(n+1); cost[n]=1; ch=[None]*(n+1)
    lit=[INF]*(n+2)
    # dynamic programming from the end; literal runs: cost of a run = 1 + length
    for i in range(n-1,start-1,-1):
        b=INF; c=None
        # a run of r literals, then something else
        for r in range(1,min(127,n-i)+1):
            x=1+r+cost[i+r]
            if x<b: b=x; c=('l',r)
            if r>40 and x>b+8: break
        for cl,(m,o) in A[i].items():
            def t(l,s):
                nonlocal b,c
                if cost[i+l]+s<b: b=cost[i+l]+s; c=('m',l,o)
            for l in range(2,min(m,255)+1):
                if o<=256 and l<=33: t(l,2)
                elif o<=1024 and 3<=l<=18: t(l,2)
                elif l>=4: t(l,3 if l<35 else 4)
        cost[i]=b; ch[i]=c
    out=bytearray(); i=start
    while i<n:
        c=ch[i]
        if c[0]=='l': out.append(c[1]); out+=d[i:i+c[1]]; i+=c[1]
        else:
            l,o=c[1],c[2]-1
            if o<256 and l<=33: out+=bytes([0xc0|l-2,o])
            elif o<1024 and 3<=l<=18: out+=bytes([0x80|(l-3)<<2|o>>8,o&255])
            elif l<35: out+=bytes([0xe0|l-4,o&255,o>>8])
            else: out+=bytes([0xff,o&255,o>>8,l-35])
            i+=l
    out.append(0); return bytes(out)
def unpack(p,base=b''):
    o=bytearray(base); i=0
    while p[i]:
        t=p[i]; i+=1
        if t<128: o+=p[i:i+t]; i+=t; continue
        if t<0xc0: l=((t>>2)&15)+3; f=((t&3)<<8|p[i])+1; i+=1
        elif t<0xe0: l=(t&31)+2; f=p[i]+1; i+=1
        else:
            l=(t&31)+4; f=(p[i]|p[i+1]<<8)+1; i+=2
            if t==0xff: l=p[i]+35; i+=1
        for _ in range(l): o.append(o[-f])
    return bytes(o[len(base):]),i+1

# python3 pack.py DIR STAMPHEX SYMS: DIR's stu.reu, stu.ovl, stu.xfr as the disk's stu.pk1-3
# (src/stu/drvload.asm reads them: what's in them is said there)
def main(dr,stamp,out):
    rd=lambda f: open(dr+'/'+f,'rb').read()
    PB=0x3a00; TOP=0xa000; P=2304; st=bytes([stamp&255,stamp>>8])
    o,x,m=rd('stu.ovl'),rd('stu.xfr'),rd('stu.reu'); RPH=0xff
    ch=[]                                       # bank, page, what
    for a,b in ((0,5),(5,10),(10,12),(12,17),(17,22),(22,26)):
        bk,pg=(0,0x80+a*9) if a<12 else (RPH,(a-12)*9)
        ch.append((bk,pg,o[a*P:b*P]))
    for a,b in ((0,3),(3,6)): ch.append((1,0x40+a*16,x[a*4096:b*4096]))
    ch.append((RPH,0x80,x[6*4096:]))
    pk=[]
    for bk,pg,d in ch:
        d=d+bytes(-len(d)%256); assert len(d)<=PB-0x0a00
        q=pack(d); assert unpack(q)[0]==d; pk.append(bytes([bk,pg,len(d)//256])+q)
    room=TOP-PB-3; k=len(pk); tot=sum(map(len,pk))      # the two files as even as can be (the pieces don't need each other)
    b1=min(range(1,2**k-1),key=lambda z: abs(tot-2*sum(len(pk[i]) for i in range(k) if z>>i&1)))
    if not b1&1: b1=2**k-1-b1
    for n,l in ((1,[pk[i] for i in range(k) if b1>>i&1]),(2,[pk[i] for i in range(k) if not b1>>i&1])):
        b=b''.join(l); assert len(b)<=room,(n,len(b),room)
        open('%s/stu.pk%d'%(out,n),'wb').write(bytes([PB&255,PB>>8])+st+b+b'\xfe')
    m=m[2:]; q=pack(m); assert unpack(q)[0]==m
    a=0x2c00; assert a+len(q)<=TOP              # unpacked over itself: the writing must stay behind the reading
    w=0x801; r=a; i=0
    while q[i]:
        t=q[i]; z=i+1
        if t<128: l=t; z+=t
        elif t<0xc0: l=((t>>2)&15)+3; z+=1
        elif t<0xe0: l=(t&31)+2; z+=1
        else:
            l=(t&31)+4; z+=2
            if t==0xff: l=q[z]+35; z+=1
        w+=l; i=z; assert w<=a+i,'the main program would run over its packed self'
    open(out+'/stu.pk3','wb').write(bytes([a&255,a>>8])+q)
if __name__=='__main__': main(sys.argv[1],int(sys.argv[2],16),sys.argv[3])
