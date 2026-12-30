# The speed on the top bar in a call: python3 tools/guimock10.py out.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock3.py')).read().split("if __name__=='__main__'")[0])
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock7.py')).read().split("if __name__=='__main__'")[0])
w=lambda t: sum(BF[c][0]+1 for c in t)
def fit(name,sp,rec=0):               # sprites 0-3, 96 pixels, and 4 beside them (24) while it isn't REC. The name in its block, 4 pixels,
    m=96 if rec else 120              # the speed; " bps" goes first; while capturing the speed too, before the name's cut
    for t in ((sp+' bps',sp) if sp else ()):
        if w(name)+3+4+w(t)<=m: return name,t
    if sp and not rec:
        while w(name)+3+4+w(sp)>m: name=name[:-1]
        return name.rstrip(),sp
    while w(name)+3>m: name=name[:-1]
    return name.rstrip(),''
def term(name,sp,mode='PET',on=1,rec=0):
    s=S(); T=['  WORD BBS','','  Main Menu','','  F  Files','  M  Messages','  C  Chat','  G  Games','  L  Log off','','  Your choice: ']
    for i,t in enumerate(T): s.put(2+i,0,t,CYN if i==0 else WHT if i in(2,10) else LG)
    s.put(12,15,' ',LG,True); im=s.img(); p=im.load(); k=LGRN if on else LRED
    n,t=fit(name,sp,rec); bchip(p,40,19,n,k)
    if t: btext(p,40+w(n)+3+4,20,t,P[k])
    if rec: bchip(p,227,19,'REC',LRED)
    bchip(p,{'PET':259,'ANSI':258}[mode],19,mode,LBLU if mode=='PET' else CYN); btext(p,344-w('00:12:34'),20,'00:12:34',P[LG])
    x=40
    for c,l in (('C=F1','Menu'),('C=F3','Files'),('C=F5','Scroll'),('C=F7','End')):
        bchip(p,x,242,c,CYN); btext(p,x+w(c)+5,243,l,P[CYN]); x={40:128,128:211,211:304,304:0}[x]
    return im
if __name__=='__main__':
    for b in L: print(b[0],'|',*[fit(b[0],s) for s in('9600','38400')],fit(b[0],'9600',1))
    sheet([('1. A modem at 9600',term('WORD BBS','9600')),('2. A long name: just the number',term('RetroCampus PETSCII','9600')),('3. The same while capturing: REC takes the room',term('RetroCampus PETSCII','9600',rec=1)),('4. The network at full speed: no number',term('WORD BBS',None))],sys.argv[1])
