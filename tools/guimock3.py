# The board list to GUI Standard v1.2: python3 tools/guimock3.py out.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock.py')).read().split("if __name__")[0])
RC='bbs.retrocampus.com'; CW='cottonwoodbbs.dyndns.org'; TP='tacopronto.bbs.io'; WB='wordbbs.hopto.org'
# name, address, port, type, columns, favorite, by modem
L=[('Cottonwood BBS',CW,6502,'C64',40,0,0),('Particles! BBS','particlesbbs.dyndns.org',6400,'C64',40,0,0),('The Oasis BBS','oasisbbs.hopto.org',6400,'C64',40,0,0),('The Cabin BBS','thecabinbbs.com',6400,'C64',40,0,0),('Citadel 64','citadel64.thejlab.com',6400,'C64',40,0,0),('C64U Club','c64u.club',6400,'C64',40,0,0),('Taco Pronto',TP,2064,'C64',40,0,0),('RetroBBS','',6402,'C64',40,0,0),('RetroCampus ANSI',RC,8088,'ANSI',80,1,0),('RetroCampus PETSCII',RC,6510,'C64',40,1,0),('RetroCampus Linux',RC,8086,'UTF8',80,1,0),('Clutch BBS','clutchbbs.com',23,'ANSI',80,0,0),('WORD BBS',WB,64128,'C64',40,0,0),('STU Board 1','',6464,'C64',40,1,0),('STU Board 2','',6465,'C64',40,1,0),('Taco Pronto 80',TP,2128,'C64',80,0,0),('Cottonwood Modem',CW,6502,'C64',40,0,1),('RetroCampus Modem',RC,6510,'C64',40,0,1),('STU Board Modem','',6464,'C64',40,0,1),('Modem Commands','at',23,'ANSI',80,0,1),('WORD BBS Modem',WB,64128,'C64',40,0,1),('RetroCampus ANSI Modem',RC,8088,'ANSI',80,0,1),('Modem PETSCII Test','at',23,'C64',40,0,1),('LU4FBU RetroBBS Modem','',6400,'C64',40,0,1),('Vaporatorius 64 Modem','',6400,'C64',40,0,1)]
def cut(t,m): return t if len(t)<=m else t[:m-1].rstrip()+'\x02'
def dots(s,r,c,t,sel):               # the one-character ellipsis
    for j,ch in enumerate(t):
        if ch=='\x02': s.cell(r,c+j,0xed if sel else 0xeb,CYN if sel else LG)
SHIP=[b for b in L if not b[6] and b[0] not in('RetroBBS','STU Board 1','STU Board 2')]
def hint(s,name,fact):            # name from column 2, fact ending in column 37 (GUI Standard, Hint line)
    assert len(name)+len(fact)+1<=36
    s.put(21,2,name,LG); s.put(21,38-len(fact),fact,MG)
def frame(s,left,right,call=0,cpu='64 MHz',reu='16MB'):
    s.top('Board List')
    s.put(0,1,cpu.ljust(6),DG); s.put(0,32,reu.rjust(7),DG)
    s.bar(22,[('l',left,LBLU),('r',right,LBLU)])
    k=[[(1,'F1','Dial',1),(11,'F3','Online' if call else 'Quick',1),(21,'F5','Config',1),(31,'F7','Help',1)],
       [(1,'F2','Edit',1),(11,'F4','Favs',1),(21,'F6','About',1),(31,'F8','Quit',1)]]
    s.keys(k)
def table(bs,sel,call=0,**kw):
    s=S(); frame(s,'Online: WORD BBS' if call else 'All Boards',f'Board {sel+1}/{len(bs)}',call,**kw)
    s.put(2,3,'Name',DG); s.put(2,25,'Port',DG); s.put(2,30,'Type',DG); s.put(2,35,'Col',DG)
    n=16; rows=[(b,f"{HT if b[5] else ' '} {cut(b[0],20):<20} {b[2]:>5} {b[3]:<4}  {b[4]} ") for b in bs]
    first=max(0,sel-n+1)
    for i,(b,t) in enumerate(rows[first:first+n]):
        assert len(t)==38,(t,len(t)); r=4+i
        if first+i==sel: s.put(r,1,t,CYN,True)
        else:
            s.put(r,1,t,LG)
            if b[5]: s.put(r,1,HT,RED)
        dots(s,r,1,t,first+i==sel)
    if len(rows)<n:s.put(4+len(rows),3,'+ Add a Board',LBLU)
    if len(rows)+1>n: scroll(s,4,n,first,len(rows)+1)
    b=bs[sel]; hint(s,b[1],'By Modem' if b[6] or kw.get('reu')=='No REU' else 'Network'); return s.img()
def two(bs,sel):
    s=S(); frame(s,'All Boards','Page 1/1')
    for i,b in enumerate(bs+[('+ Add a Board',)]):
        r=2+i//2; c,w=((1,18),(20,19))[i%2]; add=len(b)==1
        nm=cut(b[0],w-2)
        t=((HT if not add and b[5] else ' ')+' '+nm).ljust(w)
        s.put(r,c,t,CYN if i==sel else LBLU if add else LG,i==sel)
        dots(s,r,c,t,i==sel)
        if not add and b[5] and i!=sel: s.put(r,c,HT,RED)
    b=bs[sel]; hint(s,f'{b[1]}:{b[2]}',f'{b[3]}, {b[4]} Col'); return s.img()
if __name__=='__main__':
    sheet([('A. A table',table(L,12)),('B. Two columns',two(L,12)),('C. The table during a call',table(L,9,1)),('D. The table on a plain C64, no REU',table(SHIP,7,cpu='1 MHz',reu='No REU'))],sys.argv[1])
