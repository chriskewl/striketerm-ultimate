from PIL import Image, ImageDraw, ImageFont
F=open('/mnt/user-data/uploads/cbm/mailbox/shared/gui-standard/font/ck.fnt','rb').read()[2:]
P=[(0,0,0),(248,248,248),(142,49,54),(106,214,206),(150,54,166),(76,180,66),(44,41,177),(239,239,93),(152,78,32),(91,56,0),(209,103,109),(74,74,74),(123,123,123),(159,239,147),(109,106,239),(178,178,178)]
BLK,WHT,RED,CYN,PUR,GRN,BLU,YEL,ORG,BRN,LRED,DG,MG,LGRN,LBLU,LG=range(16)
CK,DN,RT,BK,HT,UP='\x01','\x04','\x05','\x06','\x08','\x07'
def sc(ch):
    m={CK:0x7a,DN:0x60,RT:0x5b,BK:0x1f,HT:0x74,UP:0x1e,'[':0x1b,']':0x1d,"'":0x27}
    if ch in m: return m[ch]
    o=ord(ch)
    return o-96 if 97<=o<=122 else o
class S:
    X,Y=32,35
    def __init__(s,bg=None):
        s.c=[[0x20]*40 for _ in range(25)]; s.k=[[LG]*40 for _ in range(25)]; s.bg=bg; s.on=[[bg is None]*40 for _ in range(25)]; s.bars=[]
    def put(s,r,c,t,k,rev=False):
        for i,ch in enumerate(t):
            v=sc(ch) if isinstance(ch,str) else ch
            s.cell(r,c+i,v|0x80 if rev else v,k)
    def cell(s,r,c,v,k): s.c[r][c]=v; s.k[r][c]=k; s.on[r][c]=True
    def bar(s,r,items):            # items: (where 'l','c','r', text, color)
        pos=[]
        for w,t,k in items:
            t=' '+t+' '; x={'l':3,'c':20-(len(t)+1)//2,'r':38-len(t)}[w]; pos.append((x,t,k))
        for c in range(1,39):
            d=min([min(abs(c-x),abs(c-(x+len(t)-1))) for x,t,k in pos] or [99]); s.cell(r,c,0x40,LG if d<=2 else MG if d<=4 else DG)
        for x,t,k in pos: s.put(r,x,t,k,True)
    def keys(s,rows):
        for r,l in zip((23,24),rows):
            for x,cap,t,on in l:
                s.put(r,x,cap,CYN if on else DG,True); s.put(r,x+len(cap)+1,t,WHT if on else DG)
    def top(s,name='Config'):
        s.put(0,1,'64 MHz',DG); s.put(0,8,'StrikeTerm ',WHT); s.put(0,19,'Ultimate ',YEL); s.put(0,28,'v0.5',WHT); s.put(0,35,'16MB',DG)
        s.bar(1,[('c',name,WHT)])
    def img(s):
        im=s.bg.copy() if s.bg else Image.new('RGB',(384,272)); p=im.load()
        for r in range(25):
            for c in range(40):
                if not s.on[r][c]: continue
                g=F[s.c[r][c]*8:s.c[r][c]*8+8]; k=P[s.k[r][c]]
                for y in range(8):
                    for x in range(8): p[s.X+c*8+x,s.Y+r*8+y]=k if g[y]>>(7-x)&1 else (0,0,0)
        return im
def scroll(s,top,n,first,total):
    a=round(first*n/total); h=max(1,round(n*n/total))
    for i in range(n): s.cell(top+i,39,0xa0 if a<=i<a+h else 0x66,LG if a<=i<a+h else MG)
def bottombar(im):            # STU's own bar in the border, from the Gold
    src=Image.open('/tmp/barsrc.png').convert('RGB'); im.paste(src,(0,0+BARY)); return im
KEYS=[[(1,'F1','Connect',1),(12,'F3','Quick',1),(21,'F5','Config',1),(31,'F7','Help',1)],[(1,'F2','Edit',1),(12,'F4','Favs',1),(21,'F6','About',1),(31,'F8','Quit',1)]]
B=[('Cottonwood BBS',6502,'C64',40,0,'cottonwoodbbs.dyndns.org'),('Particles! BBS',6400,'C64',40,0,''),('The Oasis BBS',6400,'C64',40,0,''),('The Cabin BBS',6400,'C64',40,0,''),('Citadel 64',6400,'C64',40,0,''),('C64U Club',6400,'C64',40,0,''),('Taco Pronto',2064,'C64',40,0,''),('RetroBBS',6402,'C64',40,0,''),('RetroCampus ANSI',8088,'ANSI',80,1,''),('RetroCampus PETSCII',6510,'C64',40,1,''),('RetroCampus Linux',8086,'UTF8',80,1,''),('Clutch BBS',23,'ANSI',80,0,''),('WORD BBS',64128,'C64',40,0,'wordbbs.hopto.org'),('STU Board 1',6464,'C64',40,1,''),('STU Board 2',6465,'C64',40,1,''),('Taco Pronto 80',2128,'C64',80,0,''),('Cottonwood Modem',6502,'C64',40,0,''),('RetroCampus Modem',6510,'C64',40,0,''),('STU Board Modem',6464,'C64',40,0,'')]
def listA(sel=12):
    s=S(); s.top('Board List'); s.put(2,3,'Name',DG); s.put(2,25,'Port',DG); s.put(2,30,'Type',DG); s.put(2,35,'Col',DG)
    for i,b in enumerate(B[:17]):
        r=3+i; line=f"{HT if b[4] else ' '} {b[0]:<20} {b[1]:>5} {b[2]:<4} {b[3]:>3} "
        if i==sel: s.put(r,1,line,CYN,True)
        else:
            s.put(r,1,line,LG)
            if b[4]: s.put(r,1,HT,RED)
    scroll(s,3,17,0,20)
    s.put(21,1,'wordbbs.hopto.org:64128',WHT); s.put(21,30,'C64, 40 C'[:0],LG)
    s.bar(22,[('l','All Boards',LBLU),('r','Board 13/19',LBLU)]); s.keys(KEYS); return s.img()
def listB(sel=12):
    s=S(); s.top('Board List')
    n=sorted(range(len(B)))
    for i,b in enumerate(B):
        r=2+i//2; c=1 if i%2==0 else 20; w=18 if i%2==0 else 19
        t=((HT+' ') if b[4] else '  ')+b[0]; t=t[:w].ljust(w)
        if i==sel: s.put(r,c,t,CYN,True)
        else:
            s.put(r,c,t,LG)
            if b[4]: s.put(r,c,HT,RED)
    s.put(11,20,'  + Add a Board'.ljust(19),LBLU)
    s.put(21,1,'wordbbs.hopto.org:64128',WHT); s.put(21,32,'C64, 40',LG)
    s.bar(22,[('l','All Boards',LBLU),('r','Page 1/1',LBLU)]); s.keys(KEYS); return s.img()
def config():
    s=S(); s.top('Config'); W=16
    rows=[('Terminal',),('Cursor','d','Off'),('Status Bar','e','Edit'),('Bars at Start','c',1),('Display Speed','d','Full'),(),('Ultimate',),('View','d','Ultimate (Turbo)'),('ANSI Colors','d','PC Colors'),(),('Modem',),('Interface','d','ACIA at $DE00'),('Baud Rate','d','9600'),('Flow Control','d','RTS/CTS'),('NO CARRIER','d','Hide'),(),('Transfers',)]
    for i,q in enumerate(rows):
        r=3+i if False else 2+i+1
        if len(q)==1: s.put(r,1,q[0],WHT)
        if len(q)<2: continue
        sel=q[0]=='Display Speed'; s.put(r,3,q[0],WHT if sel else LG); v=17
        if sel: s.put(r,1,'*',YEL)
        if q[1]=='c': s.put(r,v,'[ ]',MG); s.put(r,v+1,CK if q[2] else ' ',GRN)
        else:
            a=DN if q[1]=='d' else RT; w=W if q[1]=='d' else len(q[2]); f='['+q[2].ljust(w)+' '+a+']'
            if sel: s.put(r,v,f,CYN,True)
            else: s.put(r,v,f,MG); s.put(r,v+1,q[2],LG); s.put(r,v+w+2,a,DG)
    scroll(s,3,17,0,36)
    s.put(21,1,'Slower: art plays as on a modem.',LG); s.bar(22,[('l','Terminal',LBLU),('r','Group 1/8',LBLU)])   # (Standard v1.12: no About or Quit on inner screens)
    s.keys([[(1,'F1','Save',1),(11,'F3','Undo',1),(21,'F5','Back',1),(31,'F7','Help',1)],[]]); return s.img()
def dialog():
    bg=Image.open('/mnt/user-data/outputs/word-bbs-in-stu.png').convert('RGB').resize((384,272),0); p=bg.load()
    for y in range(272):
        for x in range(384): p[x,y]=P[DG] if max(p[x,y])>30 else (0,0,0)
    s=S(bg); r0=8
    for r in range(r0,r0+9): s.put(r,3,' '*34,LG)
    for c in range(4,36): s.cell(r0,c,0x40,WHT); s.cell(r0+8,c,0x40,WHT)
    for r in range(r0+1,r0+8): s.cell(r,3,0x5d,WHT); s.cell(r,36,0x5d,WHT)
    for (r,c,v) in ((r0,3,0x70),(r0,36,0x6e),(r0+8,3,0x6d),(r0+8,36,0x7d)): s.cell(r,c,v,WHT)
    s.put(r0,15,' Hang Up ',WHT,True); s.put(r0+2,5,'Hang up this call?',WHT); s.put(r0+3,5,'This ends your WORD BBS call.',LG)
    s.put(r0+6,6,'Hang Up'.center(13),LG,True); s.put(r0+6,21,'Stay'.center(13),CYN,True); return s.img()
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',24)
def sheet(ims,out,cols=2):
    w,h,q=768,544,20; rows=-(-len(ims)//cols)
    o=Image.new('RGB',(cols*(w+q)+q,rows*(h+64)+q),(70,70,70)); d=ImageDraw.Draw(o)
    for i,(t,m) in enumerate(ims):
        x=q+(i%cols)*(w+q); y=(i//cols)*(h+64); d.text((x,y+20),t,font=font,fill=(255,255,255)); o.paste(m.resize((w,h),0),(x,y+60))
    o.save(out)
if __name__=='__main__':
    sheet([('A. Board List, as a table (like today)',listA()),('B. Board List, in two columns',listB()),('CONFIG',config()),('A question during a call',dialog())],'/mnt/user-data/outputs/stu-gui-first-look.png')
