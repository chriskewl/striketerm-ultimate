"""StrikeTerm Ultimate - Border Gap on all four sides: a test. by Chris Kewl

Makes the code of build/foursides-c64.prg and foursides-ansi.prg (every
register write of a frame, line by line; the rest: src/test/foursides.inc.asm)
and assembles it (acme).

F1 None, F3 Half, F5 Full (3, 7, 11 lines or pixels from the text); F7 the
side bars on or off. A C64 or an ANSI board's screen (with its background
sprites), the 25 rows where they always are. PAL or NTSC by itself. Turbo.

How the sprites are shared out, top to bottom:
  lines 29-49     the top bar, 8 sprites, its 9 rows at the gap
  lines 51-250    ANSI's backgrounds, 7 sprites (6 with the side bars: the
                  first 8 characters then share the color cells'),
                  in 5 bands of 42 lines, stretched both ways. The last band
                  is 219-260 as it stands: the stretch down is switched off
                  for the last text row (243-250), which has one color, so
                  its rows run out at 251 and not 260
  lines 58-246    the side bars, one sprite a side, 9 times
  line 251 + gap  the bottom bar, 8 sprites
"""
import os, subprocess, sys
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE)
sys.path.insert(0,HERE)
import sidebars as sb
from PIL import Image, ImageDraw
TST=os.path.join(ROOT,'src','test'); BLD=os.path.join(ROOT,'build')
WHITE,RED,CYAN,GREEN,BLUE,YEL,DG,LGREEN,LBLUE,LGREY=1,2,3,5,6,7,11,13,14,15
GAPS=(3,7,11)
blocks=[]                               # sprite blocks, each kept once
def block(b):
    b=bytes(b)+bytes(64-len(b))
    if b not in blocks: blocks.append(b)
    return blocks.index(b)+0x10         # from $4400 (bank 1)
def strip(items,w):                     # a bar's text -> 1-bit rows, 9 high
    im=Image.new('RGB',(w,9))
    for x,t,chip in items:
        if chip: sb.chip(im,x,0,t,(255,255,255))
        else: sb.text(im,x,1,t,(255,255,255))
    return im
def cut(im,x,top):                      # 24 wide from x, its rows from row top
    b=bytearray(63)
    for y in range(min(im.height,21-top)):
        v=0
        for i in range(24):
            if x+i<im.width and im.getpixel((x+i,y))!=(0,0,0): v|=1<<(23-i)
        b[(top+y)*3:(top+y)*3+3]=v.to_bytes(3,'big')
    return block(b)

# ---- the bars (STU's own words and colors)
def topbar(kind,gap):                   # (x, pointer, color) x 8
    off=51-gap-9-29
    name=strip([(0,'The Example 64 BBS' if kind=='c64' else 'The Example ANSI BBS',1)],96)
    mode=strip([(0,'PET' if kind=='c64' else 'ANSI',1)],24); rec=strip([(0,'REC',1)],24)
    t='00:12:40'; time=strip([(48-sb.width(t),t,0)],48)
    s=[(32+i*24,cut(name,i*24,off),GREEN) for i in range(4)]
    return s+[(200,cut(rec,0,off),RED),(250,cut(mode,0,off),LBLUE if kind=='c64' else CYAN)]+[(288+i*24,cut(time,i*24,off),LGREY) for i in range(2)]
def botbar():
    s=[]
    for (k,l),x in zip(sb.KEYS,(32,120,204,296)):
        im=strip([(0,k,1),(sb.width(k)+6,l,0)],48)
        s+=[(x,cut(im,0,0),CYAN),(x+24,cut(im,24,0),CYAN)]
    return s
sb.NAME='The Example 64 BBS'
def sidecols():                         # left, right: 9 pointers, colors by line
    out=[]
    for a in sb.cols('h'):
        px=[a.crop((0,7+21*i,24,28+21*i)) for i in range(9)]
        cs=[]
        for y in range(200):
            c=next((min(range(1,16),key=lambda i:sum((p-q)**2 for p,q in zip(sb.PAL[i],a.getpixel((x,y))))) for x in range(24) if a.getpixel((x,y))!=(0,0,0)),None)
            cs.append(c if c is not None else (cs[-1] if cs else LGREEN))
        out.append(([cut(p,0,0) for p in px],cs))
    return out
SIDE=sidecols(); BOT=botbar()

# ---- ANSI's page
font=open(os.path.join(ROOT,'src','stu','ansifont.bin'),'rb').read()
text=[[32]*80 for _ in range(25)]; pap=[[0]*80 for _ in range(25)]; ink=[[LGREY]*80 for _ in range(25)]
def put(r,c,s,i=LGREY,p=0):
    for n,ch in enumerate(s.encode('cp437')): text[r][c+n]=ch; ink[r][c+n]=i; pap[r][c+n]=p
put(0,0,' The Example ANSI BBS'.ljust(80),WHITE,BLUE)
put(2,4,'Main Menu',YEL)
for n,(k,w) in enumerate((('M','Message Bases'),('F','File Library'),('A','ANSI Art Gallery'),('E','E-Mail'),('W',"Who's Online"),('G','Goodbye'))):
    put(4+n*2,4,f' {k} ',WHITE,RED); put(4+n*2,8,w.ljust(20),LBLUE)
for r in range(3,15):
    for c in range(40,76):
        put(r,c,' ',WHITE,(BLUE,GREEN,RED)[((r-3)//2+(c-40)//6)%3])
put(17,4,'Every background color here is a sprite behind the text.')
put(19,0,' Last call: December 27, 2026'.ljust(80),WHITE,GREEN)
put(21,4,'Your choice, Chris: ',YEL)
put(23,0,'\u2580'*80,BLUE,RED)
put(24,0,' The last row, line 250: its color runs to the text\'s very edge'.ljust(80),WHITE,RED)
def ansi_page():
    bmp=bytearray(8192); mat=bytearray(1000)
    for r in range(25):
        for c in range(0,80,2):
            for y in range(8):
                bmp[r*320+c*4+y]=(font[text[r][c]*8+y]&0xf0)|(font[text[r][c+1]*8+y]>>4)
            mat[r*40+c//2]=ink[r][c]<<4|(pap[r][c] if c<8 else 0) # (black where the sprites
            # show it: the open side border repeats the last cell's paper)
    return bmp,mat
def bgbands(first,n):                   # [band][sprite] pointers
    codes={0:0,BLUE:1,GREEN:2,RED:3}; out=[]
    for band in range(5):
        row=[]
        for s in range(n):
            b=bytearray(63)
            for j in range(21):
                line=band*42+(j*2 if band<4 or j<12 else 24)     # (the last text row)
                if band==4 and j>19: continue
                v=0
                for i in range(12):
                    c=first+s*12+i
                    v=v<<2|(codes[pap[line//8][c]] if c<80 else 0)
                b[j*3:j*3+3]=v.to_bytes(3,'big')
            row.append(block(b))
        out.append(row)
    return out

# ---- one frame's writes: W[n] = (soon after line n's border moment; from
# cycle 12 or so of line n + 1), lines counted on past the frame's end
def frame(kind,ntsc,gap,sides):
    A={};B={}
    def a(n,r,v): A.setdefault(n,[]).append((r,v&255))
    def b(n,r,v): B.setdefault(n,[]).append((r,v&255))
    def places(f,n,s):
        for i,(x,p,c) in enumerate(s): f(n+i//5,0xd000+2*i,x)
        f(n,0xd010,sum(1<<i for i,(x,p,c) in enumerate(s) if x>255))
    top=topbar(kind,gap); ctl=0x3b if kind=='ansi' else 0x1b
    places(b,23,top)
    for i,(x,p,c) in enumerate(top): b(24,0xd001+2*i,28); b(25,0x43f8+i,p); b(25,0xd027+i,c)
    for r in (0xd017,0xd01b,0xd01c,0xd01d): b(23,r,0)
    b(26,0xd015,255)
    nbg=0 if kind!='ansi' else 6 if sides else 7
    first=8 if sides else 0; bg=bgbands(first,nbg) if nbg else []
    # the picture's sprites: placed while the top bar's last rows are blank
    on=(1<<nbg)-1; hi=0; mask=on
    for i in range(nbg):
        x=24+first*4+i*48; b(47,0xd000+2*i,x); hi|=(x>255)<<i
        b(48,0xd027+i,GREEN); b(36,0xd001+2*i,50); b(49,0x43f8+i,bg[0][i])
    if sides:
        on|=0xc0; hi|=0xc0
        b(47,0xd00e,(512 if ntsc else 504)-gap); b(47,0xd00c,344+gap)
        for i,(p,cs) in zip((7,6),SIDE):
            b(36,0xd001+2*i,57); b(48,0xd027+i,cs[6]); b(49,0x43f8+i,p[0])
            for n in range(1,9):
                b(56+21*n,0x43f8+i,p[n]); b(50+21*n,0xd001+2*i,57+21*n)
            for y in range(7,200):
                if cs[y]!=cs[y-1]: a(50+y,0xd027+i,cs[y])
    for i in range(8):
        if not on>>i&1: b(36,0xd001+2*i,0)
    b(47,0xd010,hi); b(48,0xd01d,mask); b(48,0xd01c,mask); b(48,0xd01b,mask); b(49,0xd017,mask); b(49,0xd015,on)
    b(46,0xd025,BLUE); b(46,0xd026,RED)
    for k in range(1,5):
        for i in range(nbg):
            b(50+42*k-1,0x43f8+i,bg[k][i]); b(50+42*k-22,0xd001+2*i,50+42*k)
    if nbg: a(UNEXP,0xd017,0)       # (not near cycle 15: the sprites' rows go wrong)
    # the bottom bar, the border open for it
    b(247,0xd011,ctl&0xf7); b(251,0xd011,ctl)
    y=251+gap-1
    for i,(x,p,c) in enumerate(BOT): b(246,0xd001+2*i,y); b(252,0x43f8+i,p); b(252,0xd027+i,c)
    places(b,251,BOT)
    for r in (0xd01b,0xd01c,0xd01d): b(251,r,0)
    b(252,0xd015,255)
    if ntsc: end=251+gap+10             # (its last rows are blank and run out by
    else:                               # line 19 of the next frame; waiting for them
        end=251+gap+21+1                # made it late for line 22, at Full)
        b(end,0xd015,0)                 # PAL: off, or lines 1 and 5 start them again
    return A,B,end
UNEXP=int(os.environ.get('UNEXP','242'))
def code(kind,ntsc,gap,sides):
    A,B,end=frame(kind,ntsc,gap,sides); o=[]
    for n in range(23,end+1):
        o.append(' jsr '+('wside' if sides and 50<=n<=250 else 'wline'))
        def wr(l):
            last=None
            for r,v in l:
                if v!=last: o.append(f' lda #{v}'); last=v
                o.append(f' sta {r}')
        wr(A.get(n,[]))
        if n in B: o.append(' jsr wmid'); wr(B[n])
    o.append(' rts'); return '\n'.join(o)

SCR=[(1,YEL,'      The Example 64 BBS'),(4,LBLUE,'     M  Message Bases'),(6,LBLUE,'     F  File Library'),(8,LBLUE,'     P  PETSCII Art Gallery'),
 (10,LBLUE,'     S  Sid Tune Jukebox'),(12,LBLUE,'     E  E-Mail'),(14,LBLUE,"     W  Who's Online"),(16,LBLUE,'     G  Goodbye'),(19,LGREY,'  Today: 37 calls, 12 new files.'),(21,YEL,'  Your choice, Chris: ')]
def c64_page():
    s=bytearray(b' '*1000); c=bytearray([LGREY]*1000)
    for r,col,t in SCR:
        for i,ch in enumerate(t):
            o=ord(ch); s[r*40+i]=o-96 if 97<=o<=122 else o; c[r*40+i]=col
    for r in (0,24):                    # the first and last rows, to measure from
        for i in range(40): s[r*40+i]=0xa0; c[r*40+i]=BLUE
    return s,c
def dump(b): return '\n'.join(' !byte '+','.join(map(str,b[i:i+32])) for i in range(0,len(b),32))
HEAD=open(os.path.join(TST,'foursides.inc.asm')).read()
def build(kind):
    blocks.clear(); global SIDE,BOT
    sb.NAME,sb.MODE=('The Example 64 BBS',('PET',sb.LBL)) if kind=='c64' else ('The Example ANSI BBS',('ANSI',sb.CY))
    SIDE=sidecols(); BOT=botbar()
    vs=[(n,g,s) for n in (0,1) for g in GAPS for s in (0,1)]
    body={v:code(kind,*v) for v in vs}
    o=['; made by tools/gen_foursides.py',f'ANSI = {int(kind=="ansi")}',HEAD]
    low=vs[:4]; hi1=vs[4:]
    for v in low: o+=[f'v{v[0]}_{v[1]}_{v[2]}',body[v]]
    o.append(' !if * > $4000 { !error "low code" }')
    o.append(' * = $4000')
    if kind=='ansi':
        bmp,mat=ansi_page(); o.append(dump(mat))
    else:
        s,c=c64_page(); o.append(dump(s))
    o.append(' * = $4400'); o.append(dump(b''.join(blocks)))
    lim=0x6000 if kind=='ansi' else 0x7000
    assert 0x4400+64*len(blocks)<=lim,len(blocks)
    if kind=='ansi': o+=[' * = $6000',dump(bmp)]
    else: o+=[' * = $7800',dump(c)]
    o.append(' * = $8000')
    for v in hi1: o+=[f'v{v[0]}_{v[1]}_{v[2]}',body[v]]
    o.append(' !if * > $d000 { !error "high code" }')
    os.makedirs(BLD,exist_ok=True)
    p=os.path.join(BLD,f'foursides-{kind}.asm'); open(p,'w').write('\n'.join(o)+'\n')
    subprocess.check_call(['acme','-f','cbm','-o',os.path.join(BLD,f'foursides-{kind}.prg'),p])
    print(kind,len(blocks),'blocks',os.path.getsize(os.path.join(BLD,f'foursides-{kind}.prg')))
if __name__=='__main__':
    for k in ('c64','ansi'): build(k)
