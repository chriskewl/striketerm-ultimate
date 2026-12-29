from PIL import Image
R=open('/tmp/sax/handoff/vice-roms/C64/chargen-901225-01.bin','rb').read()
P=dict(K=(0,0,0),W=(247,247,247),R=(145,50,54),C=(108,206,204),P=(147,64,172),G=(76,182,64),B=(46,37,176),Y=(238,238,79),O=(157,79,22),N=(86,58,0),S=(200,110,108),D=(74,74,74),M=(123,123,123),L=(162,240,150),V=(109,99,238),A=(178,178,178))
T={' ':0x20,'/':0xe9,'#':0xe0,'%':0x69,'>':0x5f,'\\':0xdf,'=':0xef,'~':0x66,'-':0x43,'|':0x5d,'1':0x55,'2':0x49,'3':0x4a,'4':0x4b,'[':0xe1,']':0x61,'_':0x62,'^':0xe2,
 ':':0x5c,'t':0x77,'b':0x6f,'l':0x74,'r':0x6a,'o':0x51,'q':0x4f,'w':0x50,'z':0x4c,'x':0x7a,'e':0xe4}
def cell(im,x,y,sc,c,bg=(0,0,0)):
    for r in range(8):
        for b in range(8):
            if R[sc*8+r]>>(7-b)&1: im.putpixel((x*8+b,y*8+r),c)
def logo(im,x,y,rows,cols):
    for j,(a,c) in enumerate(zip(rows,cols)):
        assert len(a)==8 and len(c)==8,(a,c)
        for i in range(8): cell(im,x+i,y+j,T[a[i]],P[c[i]] if c[i]!=' ' else (0,0,0))
def text(im,x,y,s,c):
    for ch in s:
        o=ord(ch); cell(im,x,y,o-64 if 64<=o<96 else o,P[c]); x+=1
exec(open('/tmp/designs.py').read())
if __name__=='__main__':
    n=len(DES); W,H=2,(n+1)//2; out=Image.new('RGB',(W*328+8,H*88+8),(60,60,70))
    for k,(nm,rows,cols) in enumerate(DES):
        im=Image.new('RGB',(320,80)); logo(im,1,2,rows,cols)
        text(im,1,0,nm,'M'); text(im,10,2,'STRIKETERM','W'); text(im,21,2,'ULTIMATE','Y'); text(im,30,2,'V0.45','A'); text(im,10,3,'A TERMINAL FOR THE C64','V'); text(im,10,4,'BY CHRIS KEWL','A'); text(im,10,6,'DECEMBER 29, 2026','D')
        out.paste(im,((k%2)*328+8,(k//2)*88+8))
    out.resize((out.width*3,out.height*3),0).save('/tmp/logos.png')
