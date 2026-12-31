# the Logo screensaver, mocked up: the start-up screen's logo block, a new place every 10 seconds
import re
from PIL import Image
CH=open('/tmp/sax/handoff/vice-roms/C64/chargen-901225-01.bin','rb').read() if __import__('os').path.exists('/tmp/sax/handoff/vice-roms/C64/chargen-901225-01.bin') else open('/tmp/orom/chargen_openroms.rom','rb').read()
PAL=['000000','FFFFFF','9F4E44','6ABFC6','A057A3','5CAB5E','50459B','C9D487','A1683C','6D5412','CB7E75','626262','898989','9AE29B','887ECB','ADADAD']
P=[tuple(int(h[i:i+2],16) for i in(0,2,4)) for h in PAL]
src=open('src/stu/logo.asm').read()
nums=[int(x,16) if x[0]=='$' and 0 else (int(x[1:],16) if x[0]=='$' else int(x)) for l in src.splitlines() if '!byte' in l for x in re.findall(r'\$?\w+',l.split('!byte')[1])]
cod,col=nums[:40],nums[40:80]
def scr(ch): o=ord(ch); return o-64 if 64<=o<96 else o
def make(r,c,call=None):
    im=Image.new('RGB',(384,272)); px=im.load()
    def put(y,x,code,k):
        for j in range(8):
            for i in range(8):
                if CH[code*8+j]>>(7-i)&1: px[32+x*8+i,36+y*8+j]=P[k]
    def text(y,x,t,k): [put(y,x+i,scr(ch),k) for i,ch in enumerate(t)]
    for i in range(40): put(r+i//8,c+i%8,cod[i],col[i])
    text(r,c+9,'STRIKETERM',1); text(r,c+20,'ULTIMATE',7); text(r,c+29,'V0.5',15)
    text(r+1,c+9,'A TERMINAL FOR THE C64',14); text(r+2,c+9,'BY CHRIS KEWL',15); text(r+4,c+9,'2027-01-09 21:40',11)
    if call=='in': text(r+3,c+9,'ACTIVE SESSION',10)
    if call=='under': text(r+6,c+9,'ACTIVE SESSION',10)
    return im
S=[('1. No call open',make(3,2)),('2. Ten seconds later: a new place',make(17,5)),('3. During a call: in the blank row',make(9,1,'in')),('4. During a call: under the logo',make(12,4,'under'))]
from PIL import ImageDraw,ImageFont
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22)
W=Image.new('RGB',(1596,1236),(70,70,70)); d=ImageDraw.Draw(W)
for i,(t,im) in enumerate(S):
    x,y=20+i%2*788,60+i//2*608; W.paste(im.resize((768,544),0),(x,y)); d.text((x,y-38),t,font=F,fill='white')
W.save('docs/mockups/gui-screensaver.png')
