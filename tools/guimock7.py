# The Session page and its questions, to GUI Standard v1.2: python3 tools/guimock7.py out.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock4.py')).read().rsplit("if __name__==",1)[0])
V=14
import re
BF={}
for i,l in enumerate(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','src','stu','barfont.asm')).read().split('barfont\n')[1].split('\n')):
    m=re.search(r"!byte (\d+), (.*?) *;",l)
    if m: BF[chr(32+i)]=(int(m[1]),[int(x.strip()[1:],16) for x in m[2].split(',')])
def btext(p,x,y,t,k):
    for ch in t:
        w,g=BF[ch]
        for a in range(9):
            for b in range(w):
                if g[a]>>(7-b)&1: p[x+b,y+a]=k
        x+=w+1
def bchip(p,x,y,t,k):
    for a in range(9):
        for b in range(sum(BF[c][0]+1 for c in t)+3): p[x+b,y+a]=P[k]
    btext(p,x+2,y+1,t,P[0])
def info(im,k,name='WORD BBS',time='00:12:34'):      # the bar in the top border (Border Gap: Half)
    p=im.load(); bchip(p,40,19,name,k); bchip(p,259,19,'PET',LBLU); btext(p,344-sum(BF[c][0]+1 for c in time),20,time,P[LG]); return im
ON,OFF=LGRN,LRED
def session(sel='Capture',cap=0,con='Network',msg=None):     # msg: offline; nothing comes in or goes out
    if msg: sel='Save'
    s=S(); s.top('Session'); s.put(0,1,' '*6,DG); s.put(0,32,' '*7,DG)
    for i,(n,t) in enumerate((('Address','wordbbs.hopto.org:64128'),('Screen','C64, 40 Columns'),('Connection',con),('Received','44,277 bytes'),('Sent','47 bytes'))):
        s.put(3+i,3,n,LG); s.put(3+i,V,t,WHT)
    s.put(9,3,'Capture',WHT if sel=='Capture' else DG if msg else LG); f='['+(CK if cap else ' ')+']'
    if sel=='Capture': s.put(9,V,f,CYN,True)
    else: s.put(9,V,f,DG if msg else MG); s.put(9,V+1,f[1],LGRN)
    s.put(11,V,'Save Whole Call'.center(17),CYN if sel=='Save' else LG,True)
    s.put(13,3,'Notes',LG); s.put(13,V,"Joe's board. It uses all",WHT); s.put(14,V,'25 rows.',WHT)
    for i,t in enumerate(('chris','(not set)','(not set)','(not set)')):
        on=sel==f'Hotkey {i+1}'; no=t[0]=='(' or bool(msg); s.put(16+i,3,f'Hotkey {i+1}',WHT if on else DG if no else LG)
        if on: s.put(16+i,V-1,' '+t.ljust(16)+' ',CYN,True)
        else: s.put(16+i,V,t,DG if no else LG)
        s.put(16+i,32,f'CTRL F{2*i+1}',DG if no else CYN)
    h={'Capture':'Keeps what comes in from now on.','Save':'Saves this call, from the start.','Hotkey 1':'RETURN or 1 sends it.'}[sel]; s.put(21,20-(len(h)+1)//2,h,MG)
    s.bar(22,[('l',msg or 'Online: WORD BBS',OFF if msg else ON),('r','0:12:34',LBLU)])
    for r,x,c,t in ((23,1,'F1','Term'),(23,11,'F3','Files'),(23,31,'F7','Help'),(24,1,'F2','List'),(24,11,'F4','Redial' if msg else 'Hang Up')):
        s.put(r,x,c,CYN,True); s.put(r,x+3,t,WHT)
    return s
def ask(s,t,w,g,bt,sel,k=WHT):
    bar=s.c[22][:]; h=9; r=box(s,h,t,k); s.c[22]=bar; s.k[22]=[DG]*40; s.put(21,1,' '*38,MG)
    s.put(r+2,5,w,WHT); s.put(r+3,5,g,LG); w=13 if len(bt)==2 else 8; x0=(6,21) if len(bt)==2 else (6,16,26)
    for i,b in enumerate(bt): s.put(r+h-3,x0[i],b.center(w),CYN if i==sel else LG,True)
    return s
if __name__=='__main__':
    exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock3.py')).read().rsplit("if __name__==",1)[0].split('\n',1)[1])
    a=info(session().img(),LGRN); b=info(session(msg='Offline: WORD BBS').img(),LRED); c=info(table(L,3,1),LGRN)
    ON=GRN; d=info(session().img(),GRN)
    sheet([('1. During a call: light green, top and bottom',a),('2. After the board hangs up: light red',b),('3. The board list during a call',c),('4. The other way: the green the top has today',d)],sys.argv[1])
    ON=LGRN
    if len(sys.argv)>2: sheet([('1. C= F1 during a call',info(session().img(),LGRN)),('2. By modem, capture on, on a hotkey',info(session('Hotkey 1',1,'UP9600, 9600 Baud').img(),LGRN)),
      ('3. Hang Up asks first',info(ask(session(),'Hang Up','Hang up this call?','This ends your WORD BBS call.',['Hang Up','Stay'],1).img(),LGRN)),
      ('4. When the board hangs up',info(ask(session(msg='Offline: WORD BBS'),'Connection Lost','WORD BBS hung up.','You were on for 0:12:34.',['Redial','View','List'],2,LRED).img(),LRED))],sys.argv[2])
