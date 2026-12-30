# Help, About, Quit and the crash screen to GUI Standard v1.2: python3 tools/guimock12.py help.png about.png quit.png
import sys,os,segno,segno.consts
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock11.py')).read().split("\nif __name__=='__main__'")[0])
def pagebar(s,n,of,back):
    s.bar(23,[('c',f'Page {n}/{of}',LBLU)])
    for x,c,t,on in ((1,'-','Prev',n>1),(11,'+','Next',n<of),(31,back,'Back',1)): s.put(24,x,c,CYN if on else DG,True); s.put(24,x+3,t,WHT if on else DG)
    return s
def newpage(title):
    s=S(); s.top(title); s.put(0,1,' '*6,DG); s.put(0,32,' '*7,DG); return s
LIC='GPL v3'
HELP=[[('Board List',[('Cursor','Pick a Board'),('RETURN or F1','Dial It'),('Letters','Jump to a Name'),('*','Favorite On or Off'),('F2','Edit It'),('F3','Quick: Any Address'),('F4','Favorites, or All'),('DEL','Delete It')]),('Everywhere',[('F5','Config'),('F7','Help'),(BK+' or RUN/STOP','Back')])],
 [('On a Board',[('C= F1','Session Page'),('C= F3','Send or Get Files'),('C= F5','Scroll Back'),('C= F7','Hang Up'),('CTRL F1 to F7','Hotkeys 1 to 4'),('C= SHIFT F1','Bars On or Off'),('C= SHIFT F3','Status Bar Editor')]),('ANSI Boards',[('CTRL A to Z','Control Codes'),('F1 to F8','Go to the Board')])],
 [('Session Page',[('F1','Back to the Board'),('F2','Board List'),('F3','Files'),('F4','Hang Up, or Redial'),('1 to 4','Send a Hotkey')]),('Files',[('F1','Start, or Send'),('F2','Browse'),('RETURN','Check a File'),(BK+' or RUN/STOP','Cancel')])],
 [('Scrolling Back',[('Cursor','One Line'),('F1 and F7','One Page'),('HOME','The Oldest'),('C= F5','Back to the Board')]),('Config',[('Cursor Up/Down','Pick a Setting'),('RETURN','Change or Open It'),('+ and -','Next/Last Group'),('F1','Save Settings'),('F3','Undo This One')])]]
def help_(n):
    s=newpage('Help'); r=3
    for h,L_ in HELP[n-1]:
        s.put(r,1,h,WHT); r+=2
        for k,t in L_: assert len(k)<=16 and len(t)<=18,(k,t); s.put(r,3,k,YEL); s.put(r,20,t,LG); r+=1
        r+=1
    assert r<=23; return pagebar(s,n,len(HELP),'F7')
def qr(im,url,x0,y0,b=2,z=4,ver=None):
    q=segno.make(url,error='l',version=ver,micro=False,boost_error=False); m=list(q.matrix); n=len(m); p=im.load()
    for y in range((n+2*b)*z):
        for x in range((n+2*b)*z):
            r,c=y//z-b,x//z-b; p[x0+x,y0+y]=(0,0,0) if 0<=r<n and 0<=c<n and m[r][c] else P[WHT]
    return n
def about1():                          # laid out as SIDAmp's (Chris, Dec 30)
    s=newpage('About'); X=17
    for r,t,k in ((3,'StrikeTerm',WHT),(4,'Ultimate',YEL),(5,'A Terminal for the C64',LBLU),(6,'by Chris Kewl',LG),(7,'Build 104',DG),(8,'2027-01-09 21:40',DG),(10,'Free Software:',DG),(11,LIC,LG),(15,'Info and Updates:',LG),(16,'chriskewl.com',CYN)): s.put(r,X,t,k)
    s.put(4,X+9,'v0.5',LG); s.put(18,2,'Scan with Your',DG); s.put(19,3,'Phone Camera',DG)
    pagebar(s,1,4,'F6'); im=s.img(); qr(im,'https://chriskewl.com',S.X+12,S.Y+24); return im
F=bytearray(F)                         # STU's copy of ck.fnt: round corners in four of the media icons' places (STU has no use for those)
RC4=(0x6c,0x7b,0x7c,0x7e)
for v,g in zip(RC4,('000000070f1c1818','000000e0f0381818','18181c0f07000000','181838f0e0000000')): F[v*8:v*8+8]=bytes.fromhex(g)
def family():                          # 0.45's page, its words and its round boxes (Chris, Dec 30)
    s=newpage('About: The StrikeTerm Family')
    def rbox(r,k):
        for c in range(2,38): s.cell(r,c,0x40,k); s.cell(r+4,c,0x40,k)
        for y in (1,2,3): s.cell(r+y,1,0x5d,k); s.cell(r+y,38,0x5d,k)
        for (y,c),v in zip(((r,1),(r,38),(r+4,1),(r+4,38)),RC4): s.cell(y,c,v,k)
    for r,k,a,ak,y,b,bk,c,ck in ((3,MG,'Novaterm',WHT,'1989-2001','Nick Rossi (and Errol Smith)',LG,'The C64 terminal to beat',DG),(10,MG,'Striketerm 2013 & 2014',WHT,'2012-2014','Alwyz',LG,'A streamlined Novaterm 9.6c',DG),(17,LG,'StrikeTerm Ultimate',YEL,'2026','Chris Kewl',YEL,'New code for the C64 Ultimate',LG)):
        rbox(r,k); s.put(r+1,3,a,ak); s.put(r+1,37-len(y),y,MG); s.put(r+2,3,b,bk); s.put(r+3,3,c,ck)
    for r in (8,9,15,16): s.cell(r,20,0x5d,MG)
    return pagebar(s,2,4,'F6').img()
def people(title,L_,n,last=None):
    s=newpage('About: '+title); r=3
    for a,b in L_:
        s.put(r,3,a,WHT); r+=1
        for t in b: s.put(r,3,t,CYN if '.' in t and ' ' not in t else LG); r+=1
        r+=1
    if last: s.put(r,3,last,YEL)
    return pagebar(s,n,4,'F6').img()
def lst():
    s=S(); frame(s,'All Boards','Board 9/25')
    for i,b in enumerate(L[:16]): row(s,4+i,1,f"{b[0]:<22.22} {b[2]:>5} {b[3]:<4}  {b[4]}",38,i==8,b[5])
    return s
def q(w,g,bt):
    s=lst(); h=8+len(g); r=box(s,h,'Quit',WHT); s.put(r+2,5,w,WHT)
    for i,t in enumerate(g): assert len(t)<=30,t; s.put(r+4+i,5,t,LG)
    ww=13 if len(bt)==2 else 9; xs=(6,21) if len(bt)==2 else (5,15,25)
    for i,b in enumerate(bt): s.put(r+h-3,xs[i],b.center(ww),CYN if i==len(bt)-1 else LG,True)
    s.put(21,1,' '*38,MG); return s.img()
def crash():
    s=S()
    for c in range(1,39): s.cell(0,c,0x40,LRED); s.cell(24,c,0x40,LRED)
    for r in range(1,24): s.cell(r,0,0x5d,LRED); s.cell(r,39,0x5d,LRED)
    for r,c,v in ((0,0,0x70),(0,39,0x6e),(24,0,0x6d),(24,39,0x7d)): s.cell(r,c,v,LRED)
    s.put(0,3,' StrikeTerm Ultimate Crash Report ',LRED,True)
    for r,t,k in ((4,'Scan QR code to',YEL),(5,'report crash.',YEL),(7,"Can't scan?",LG),(8,'Type details at:',LG),(10,'s.chriskewl.com',CYN),(11,'/acb4',CYN)): s.put(r,20,t,k)
    for r,L_ in ((14,('Version','0.5')),(15,('Build','68')),(16,('PC','3A1C','SP','E9','P','B0')),(17,('A','00','X','3F','Y','00')),(18,('Dialing (DL)',))):   # names orange, values light red (the standard, Dec 30)
        c=20
        for n_,t in enumerate(L_): k=LRED if n_%2 or len(L_)==1 else ORG; s.put(r,c,t,k); c+=len(t)+1
    s.put(22,6,'Restart'.center(13),CYN,True); s.put(22,21,'Quit'.center(13),LG,True); im=s.img()
    qr(im,[('https://s.chriskewl.com/acb4?e=',segno.consts.MODE_BYTE),('0.5-68-DL-3A1C-003F00-E9-B0',segno.consts.MODE_ALPHANUMERIC)],S.X+16,S.Y+24); return im
if __name__=='__main__':
    sheet([(f'{n}. Help, page {n}',help_(n).img()) for n in (1,2,3,4)],sys.argv[1])
    sheet([('1. F6 About',about1()),('2. The family',family()),
      ('3. Thanks',people('Thanks',[('Nick Rossi',['Novaterm, where it all started,','and for making it free;','software assets used with','permission']),('Errol Smith',['Finishing Novaterm 10']),('Alwyz',['Striketerm 2013 and 2014']),('Gideon Zweijtzer',['The Ultimate 64, the C64U and','the command interface'])],3,'...and you, for calling!')),
      ('4. Testers (names and links to be settled)',people('Testers',[('Bosbessen',['petsciiproxy.nl']),('Joe',['WORD BBS','wordbbs.hopto.org']),('Leif',['VT102 and ANSI'])],4))],sys.argv[2])
    sheet([('1. F8 Quit',q('Leave StrikeTerm Ultimate?',['Your settings are saved.'],['Quit','Stay'])),('2. During a call',q('Hang up and quit?',['This ends your WORD BBS call.'],['Quit','Stay'])),
      ('3. With settings not saved',q('Save your settings first?',['Quit without saving loses','what you changed in Config.'],['Save','Quit','Stay'])),('4. If it ever crashes',crash())],sys.argv[3])
