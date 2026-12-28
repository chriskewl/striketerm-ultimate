"""StrikeTerm Ultimate - bars for old TVs: the mockups, and the side border
tests' sprites. by Chris Kewl

python3 tools/sidebars.py writes docs/mockups/bars-*.png and, in src/test,
sidespr.bin / sidetab.bin (PAL) and sidesprn.bin / sidetabn.bin (NTSC: the
bars 7 lines lower). Needs Pillow. The letters are the status bar's own font
(tools/barfont.py); the vertical reading's are the same ones, turned.
"""
import os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, 'docs', 'mockups')
TST = os.path.join(ROOT, 'src', 'test')
src=open(os.path.join(HERE,'barfont.py')).read()
ns={}; exec(src[src.index('G = {'):src.index('\n}\n',src.index('G = {'))+3],ns); G=ns['G']
# NTSC VIC-II visible area: x 55 left / 53 right of the 320, 10 lines over / 25 under the 200
W,H,PX,PY=428,235,55,10
BLACK=(0,0,0);GRN=(88,141,67);LG=(154,210,132);GREY=(149,149,149);DG=(98,98,98);YEL=(184,199,111);CY=(103,182,189);RED=(154,103,89);WH=(255,255,255);BLUE=(53,40,121)
s=Image.open(os.path.join(OUT,'c64-40-online.png')).convert('RGB')
s=s.resize((384,256),Image.NEAREST).crop((32,28,352,228))
def width(t): return sum(max(map(len,G[c]))+1 for c in t)-1
def text(im,x,y,t,c):
    for ch in t:
        g=G[ch]
        for j,r in enumerate(g):
            for i,p in enumerate(r):
                if p=='#' and 0<=x+i<im.width and 0<=y+j<im.height: im.putpixel((x+i,y+j),c)
        x+=max(map(len,g))+1
def chip(im,x,y,t,c,w=None):
    w=w or width(t)+4
    ImageDraw.Draw(im).rectangle((x,y,x+w-1,y+8),fill=c)
    text(im,x+(w-width(t))//2,y+1,t,BLACK)
def ctext(im,x,w,y,t,c): text(im,x+(w-width(t))//2,y,t,c)
def base():
    im=Image.new('RGB',(W,H)); im.paste(s,(PX,PY)); return im
KEYS=[('C=F1','Menu'),('C=F3','Xfer'),('C=F5','Scroll'),('C=F7','End')]
def info(im,y):
    chip(im,PX+8,y,'The Example 64 BBS',GRN); chip(im,PX+185,y,'REC',RED); chip(im,PX+215,y,'PET',CY)
    t='0:12:40'; chip(im,PX+312-width(t)-4,y,t,GREY)
def keys(im,y):
    x=PX+20
    for k,w in KEYS:
        chip(im,x,y,k,GREY); x+=width(k)+7; text(im,x,y+1,w,GREY); x=x+80-width(k)-7
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',26)
def tv(im,title,fn):
    big=im.resize((W*3,H*4),Image.NEAREST)
    m=Image.new('L',big.size,150); mx,my=int(W*3*.05),int(H*4*.05)
    ImageDraw.Draw(m).rounded_rectangle((mx,my,W*3-mx,H*4-my),40,fill=0)
    big.paste(Image.new('RGB',big.size,(120,104,84)),(0,0),m)
    o=Image.new('RGB',(W*3,H*4+50),(24,24,24)); o.paste(big,(0,50)); ImageDraw.Draw(o).text((14,9),title,font=F,fill=(235,235,235))
    o.save(os.path.join(OUT,fn))
NAME='The Example 64 BBS'
def col_status(name=NAME):   # horizontal reading, 24 x 200, one color a line
    a=Image.new('RGB',(24,200)); y=6
    chip(a,0,y,'On',GRN,24); y+=13
    for l in ('The','Exam-','ple','64','BBS'): ctext(a,0,24,y,l,LG); y+=10
    y+=8; ctext(a,0,24,y,'Time',GREY); y+=10; ctext(a,0,24,y,'0:12',WH); y+=22
    chip(a,0,y,'PET',CY,24); y+=14; chip(a,0,y,'REC',RED,24); return a
def col_keys():
    a=Image.new('RGB',(24,200)); y=6
    for k,l in KEYS: chip(a,0,y,k,GREY,24); ctext(a,0,24,y+11,l,LG if 0 else WH); y+=48
    return a
def even(items,gap):         # chips and words spread along 200, centered
    a=Image.new('RGB',(200,24)); tot=sum(w for w,_ in items)+gap*(len(items)-1); x=(200-tot)//2
    for w,f in items: f(a,x); x+=w+gap
    return a
def strip_status():
    c=lambda t,k:(width(t)+4,lambda a,x:chip(a,x,8,t,k))
    return even([c(NAME,GRN),c('REC',RED),c('PET',CY),c('0:12:40',GREY)],7)
def strip_keys():
    def one(k,l):
        def f(a,x): chip(a,x,8,k,GREY); text(a,x+width(k)+6,9,l,WH)
        return (width(k)+6+width(l),f)
    return even([one(k,l) for k,l in KEYS],4)
def center(a):
    x0,y0,x1,y1=a.getbbox(); o=Image.new('RGB',a.size); o.paste(a.crop((0,y0,24,y1)),(0,(200-(y1-y0))//2)); return o
def cols(kind):
    if kind=='h': return center(col_status()),center(col_keys())
    return strip_status().rotate(90,expand=True),strip_keys().rotate(-90,expand=True)
def sides(kind,im=None):
    im=im or base(); l,r=cols(kind); im.paste(l,(PX-27,PY+7)); im.paste(r,(PX+323,PY+7)); return im
def rows():
    im=base(); d=ImageDraw.Draw(im)
    d.rectangle((PX,PY,PX+319,PY+7),fill=BLACK); d.rectangle((PX,PY+192,PX+319,PY+199),fill=BLACK)
    info(im,PY); keys(im,PY+191); return im
def demo():
    im=Image.new('RGB',(W,H)); im=sides('h',im); d=ImageDraw.Draw(im)
    def t(x,y,s,c): text(im,PX+x,PY+y,s,c)
    def mid(y,s,c): t((320-width(s))//2,y,s,c)
    mid(14,'Bar Demo',WH); mid(28,'These are the bars as a call shows them.',GREY)
    d.rectangle((PX+70,PY+44,PX+249,PY+118),outline=DG)
    for i,s in enumerate(['Top and Bottom','Sides, Horizontal','Sides, Vertical','First and Last Row','Off']):
        y=50+i*13
        if i==1: d.rectangle((PX+76,PY+y-2,PX+243,PY+y+8),fill=YEL); t(84,y,s,BLACK)
        else: t(84,y,s,LG if 0 else GREY)
    mid(130,'Can you read all of both bars?',WH); mid(142,'If your TV hides part of one, try the next choice.',GREY)
    x=52
    for k,l in (('CRSR','Try Another'),('RETURN','Keep It'),('<-','Back')):
        chip(im,PX+x,PY+168,k,GREY); t(x+width(k)+8,169,l,GREY); x+=width(k)+width(l)+30
    return im

PAL=[(0,0,0),(255,255,255),(154,103,89),(103,182,189),(140,63,151),(88,141,67),(53,40,121),(184,199,111),(142,80,41),(67,57,0),(154,103,89),(98,98,98),(108,108,108),(154,210,132),(108,94,181),(149,149,149)]
def sprites(SH,SFX,BASE):
    spr=b'';tab=b''
    n=0
    for k in 'hv':
        cc=[]
        for o in cols(k):
            im=Image.new('RGB',(24,200)); im.paste(o,(0,SH))
            rows_=[];cs=[0]
            for y in range(210):
                v=0;c=0
                for x in range(24):
                    p=im.getpixel((x,y)) if y<200 else (0,0,0)
                    if p!=(0,0,0): v|=1<<(23-x); c=min(range(1,16),key=lambda i:sum((a-b)**2 for a,b in zip(PAL[i],p)))
                rows_.append(v.to_bytes(3,'big'));cs.append(c)
            for i in range(10): spr+=b''.join(rows_[i*21:i*21+21])+b'\0'
            cc.append(bytes(cs)+bytes(256-211))
        tab+=cc[0]+cc[1]                # colors, left and right, by line
        for s in 0,1: tab+=bytes(BASE+n*20+s*10+min(l//21,9) for l in range(256)) # pointers
        n+=1
    tab+=bytes((50+21*((l+10)//21))&255 for l in range(256)) # the sprites' y
    open(os.path.join(TST,'sidespr'+SFX+'.bin'),'wb').write(spr)
    open(os.path.join(TST,'sidetab'+SFX+'.bin'),'wb').write(tab)

if __name__=='__main__':
    tv(sides('h'),'Sides, Horizontal Reading: status left, buttons right','bars-sides-horizontal.png')
    tv(sides('v'),'Sides, Vertical Reading: left reads up, right reads down','bars-sides-vertical.png')
    tv(rows(),'Show/Hide key: bars on the first and last rows','bars-first-last-row.png')
    tv(demo(),'CONFIG: Bar Demo (Sides, Horizontal picked)','bars-demo.png')
    sprites(0,'',0x80); sprites(7,'n',0xa8)
