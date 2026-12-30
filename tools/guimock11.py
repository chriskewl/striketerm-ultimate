# Status Bar Editor; Quick, calling and scrollback, to GUI Standard v1.2: python3 tools/guimock11.py editor.png calls.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock10.py')).read().split("\nif __name__=='__main__'")[0])
def mid(p,cx,y,t,k): btext(p,cx-(w(t)-1)//2,y,t,P[k])
def midchip(p,cx,y,t,k,W=21):
    for a in range(9):
        for b in range(W): p[cx-W//2+b,y+a]=P[k]
    mid(p,cx,y+1,t,BLK)
KEYSB=(('C=F1','Menu'),('C=F3','Files'),('C=F5','Scroll'),('C=F7','End'))
_box=box
def box(s,h,t,k):                      # (the status bar's on row 22 here, not a hint)
    b=s.c[22][:]; r=_box(s,h,t,k); s.c[22]=b; s.k[22]=[DG]*40; return r
def topbot(im,name='The Example BBS',sp='9600 bps'):
    p=im.load(); bchip(p,40,19,name,LGRN); btext(p,40+w(name)+7,20,sp,P[LGRN]); bchip(p,259,19,'PET',LBLU); btext(p,344-w('00:12:34'),20,'00:12:34',P[LG])
    for x,(c,l) in zip((40,128,211,304),KEYSB): bchip(p,x,242,c,CYN); btext(p,x+w(c)+5,243,l,P[CYN])
    return im
def sides(im):
    p=im.load(); x=14; midchip(p,x,66,'On',LGRN)
    for i,t in enumerate(('The','Exa-','mple','BBS')): mid(p,x,79+10*i,t,LGRN)
    mid(p,x,126,'9600',LGRN); mid(p,x,144,'Time',LG); mid(p,x,154,'0:12',LG); midchip(p,x,175,'PET',LBLU)
    for i,(c,l) in enumerate(KEYSB): midchip(p,369,54+48*i,c,CYN); mid(p,369,65+48*i,l,CYN)
    return im
def rows(s):
    for r in (0,24): s.put(r,0,' '*40,LG)
    s.put(0,1,' The Example BBS ',LGRN,True); s.put(0,19,'9600',LGRN); s.put(0,25,' PET ',LBLU,True); s.put(0,31,'00:12:34',LG)
    for x,t,l in ((1,'C=F1','Menu'),(11,'C=F3','Files'),(21,'C=F5','Scroll'),(32,'C=F7','End')): s.put(24,x,t,CYN,True); s.put(24,x+4,l,CYN)
    return s
PL=['Top and Bottom','Sides, Horizontal','Sides, Vertical','First and Last Row','Off']
def editor(cur=0,was=0,turbo=1):          # rows 0 and 24 stay free: the bars can be there. The ball goes with the cursor (Chris, Dec 30); was: before, for Undo
    s=S(); s.put(1,8,'StrikeTerm ',WHT); s.put(1,19,'Ultimate ',YEL); s.put(1,28,'v0.5',WHT); s.bar(2,[('c','Status Bar Editor',WHT)])
    s.put(4,3,'Where the Bars Go',WHT)
    if cur!=was: s.put(4,1,'*',YEL)
    for i,o in enumerate(PL):
        no=not turbo and i in(1,2); on=i==cur; s.put(6+i,5,'( )',CYN if on else DG if no else MG,on); s.put(6+i,9,o,WHT if on else DG if no else LG)
        if i==cur: s.cell(6+i,6,0xdd,CYN)
        if no: s.put(6+i,28,'Turbo Only',DG)
    g=cur not in(3,4); s.put(12,3,'Border Gap',LG if g else DG); s.put(12,20,'< Half >',MG if g else DG); s.put(12,22,'Half',LG if g else DG)
    s.put(15,3,'Can you read both bars?',WHT); s.put(16,3,'If your TV hides part of one, try',LG); s.put(17,3,'the next choice or another gap.',LG)
    h='RETURN or F5 goes back with this.'; s.put(20,20-(len(h)+1)//2,h,MG); s.bar(21,[('l','Terminal',LBLU)]+([('r','1 MHz',LBLU)] if not turbo else []))
    for x,c,t,on in ((1,'<>','Gap',cur not in(3,4)),(11,'F3','Undo',cur!=was),(21,'F5','Back',1),(31,'F7','Help',1)): s.put(22,x,c,CYN if on else DG,True); s.put(22,x+3,t,WHT if on else DG)
    return s
def quick(edit='bbs.example.com:6400'):
    s=S(); frame(s,'All Boards','Board 9/25')
    for i,b in enumerate(L[:16]): row(s,4+i,1,f"{b[0]:<22.22} {b[2]:>5} {b[3]:<4}  {b[4]}",38,i==8,b[5])
    r=box(s,13,'Quick',WHT); s.put(r+2,5,"Type the board's address.",WHT)
    for c in range(30): s.cell(r+4,5+c,0x64,MG)
    s.put(r+4,5,edit,WHT); s.put(r+4,5+len(edit),' ',WHT,True)
    s.put(r+6,5,'Type',LG); s.put(r+6,12,'[C64          ',MG); s.put(r+6,13,'C64',LG); s.put(r+6,26,DN,DG); s.put(r+6,27,']',MG)
    s.put(r+10,6,'Dial'.center(13),LG,True); s.put(r+10,21,'Cancel'.center(13),LG,True)
    h='No port? It dials 23.'; s.put(21,1,' '*38,MG); s.put(21,20-(len(h)+1)//2,h,MG); return s
def back():
    s=S(); s.bar(22,[('l','All Boards',LBLU)]); return s
def calling(name='WORD BBS Modem'):
    s=S(); frame(s,'All Boards','Board 21/25')
    for i,b in enumerate(L[5:21]): row(s,4+i,1,f"{b[0]:<22.22} {b[2]:>5} {b[3]:<4}  {b[4]}",38,i==15,b[5])
    s.put(21,1,' '*38,MG); return s
def workc(s):
    r=box(s,10,'Dialing',YEL); s.put(r+2,5,'WORD BBS Modem',WHT)
    for i in range(30): s.cell(r+3,5+i,0x66,LGRN)
    s.put(r+4,5,'Waiting for an answer 0:08',LGRN); s.put(r+7,13,'Cancel'.center(14),CYN,True); s.put(21,1,' '*38,MG); return s
def failed(s):
    r=box(s,11,'No Connection',LRED); s.put(r+2,5,'WORD BBS Modem',WHT); s.put(r+4,5,'The board is busy, or not',LG); s.put(r+5,5,'answering.',LG)
    s.put(r+8,6,'Redial'.center(13),CYN,True); s.put(r+8,21,'Cancel'.center(13),LG,True); s.put(21,1,' '*38,MG); return s
def scrollback():
    s=S(); T=[('  Message 14 of 32',CYN),('  From: Joe',LG),('  To:   All',LG),('',LG),('  The file section has a new disk',WHT),('  this week. Say hello in chat if',WHT),('  you grab it.',WHT),('',LG),('  Next, Reply, Quit: n',YEL),('',LG),('  Message 15 of 32',CYN),('  From: Chris',LG),('  To:   Joe',LG),('',LG),('  Got it, thanks! The tune on the',WHT),('  title screen is great.',WHT),('',LG),('  Next, Reply, Quit: q',YEL),('',LG),('  Main Menu',CYN),('',LG),('  F  Files',LG),('  M  Messages',LG),('  C  Chat',LG)]
    for i,(t,k) in enumerate(T): s.put(i,0,t,k)
    im=s.img(); p=im.load(); bchip(p,40,19,'WORD BBS',LGRN); t='SCROLL: BACK 148'; bchip(p,344-w(t)-3,19,t,YEL)
    for x,c,l in ((40,'F1','Page Up'),(120,'F7','Page Down'),(208,'HOME','Oldest'),(294,'C=F5','Back')): bchip(p,x,242,c,CYN); btext(p,x+w(c)+5,243,l,P[CYN])
    return im
if __name__=='__main__':
    sheet([('1. Top and Bottom',topbot(editor().img())),('2. Down once: the bars move at once',sides(editor(1).img())),('3. First and Last Row',rows(editor(3)).img()),('4. No turbo: the sides are off',topbot(editor(0,0,0).img()))],sys.argv[1])
    sheet([('5. F3 Quick',quick().img()),('6. Dialing',workc(calling()).img()),('7. When nobody answers',failed(calling()).img()),('8. C= F5 Scroll',scrollback())],sys.argv[2])
