# The file transfer screens to GUI Standard v1.2: python3 tools/guimock8.py setup.png transfer.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock7.py')).read().split("if __name__=='__main__'")[0])
V=14; DDW=12
def head(title):
    s=S(); s.top(title); s.put(0,1,' '*6,DG); s.put(0,32,' '*7,DG); return s
def foot(s,h,keys,l=('Online: WORD BBS',LGRN),r='0:12:34'):
    if h: assert len(h)<=36,h; s.put(22,20-(len(h)+1)//2,h,MG)
    s.bar(23,[('l',l[0],l[1])]+([('r',r,LBLU)] if r else []))
    for x,c,t,*on in keys: on=not on or on[0]; s.put(24,x,c,CYN if on else DG,True); s.put(24,x+len(c)+1,t,WHT if on else DG)
    return s
def files(dirn='Download',proto='Zmodem',f=None,sel='Direction'):   # F3 on the Session page
    s=head('Files'); up=dirn=='Upload'
    F=[('d','Direction',dirn,'Get files from the board, or send.'),('d','Protocol',proto,'Pick the one the board uses.')]
    if not up: F+=[('l','Save To','downloads/','RETURN picks another folder.')]
    F+=[('l','File',f or ('None picked' if up else 'Named by the board'),'RETURN picks what to send.')]
    for i,(k,n,v,h) in enumerate(F):
        r=3+2*i; on=n==sel; gray=f is None and n=='File' and not up
        s.put(r,3,n,WHT if on else DG if gray else LG)
        if gray: s.put(r,V+1,v,DG); continue
        w=DDW if k=='d' else 21; t='['+v.ljust(w)+' '+(DN if k=='d' else RT)+']'
        if on: s.put(r,V,t,CYN,True)
        else: s.put(r,V,t,MG); s.put(r,V+1,v,LG); s.put(r,V+w+2,t[-2],DG)
    r=3+2*len(F); s.put(r,V,'Start'.center(17),CYN if sel=='Start' else LG,True)
    return foot(s,'RETURN starts it.' if sel=='Start' else [q[3] for q in F if q[1]==sel][0],((1,'F1','Start'),(11,'F3','Back'),(21,'F2','Browse'),(31,'F7','Help')))
def protos(s,hl):
    O=['Punter','Multi-Punter','Xmodem','Xmodem-CRC','Xmodem-1K','Ymodem','Zmodem','Kermit']
    choice(s,'Protocol','Pick the protocol.',O,hl,hl); s.put(22,1,' '*38,MG); h='Names and sizes, one file or many.'; s.put(22,20-(len(h)+1)//2,h,MG); return s
DIR=[('odd.seq',12345,1),('ride.sid',5888,1),('archer64.prg',14208,0),('starlight intro.prg',9472,0),('sidamp-readme.txt',4310,0),('picture one.koa',10003,1),('c64u-notes.seq',2210,0)]
def picker(cur=3,folder=0):                      # GUI Demo's picker, one column: the sizes, and [ ] before each file (pick several)
    s=head('Save To' if folder else 'Files to Send')
    s.put(3,1,'/Usb0/stu/downloads' if folder else '/Usb0/stu/uploads',LG)
    L=[(BK+' UP',None,'u'),('art',None,'d'),('music',None,'d')]+[(n,z,m) for n,z,m in DIR]
    for i,(n,z,m) in enumerate(L):
        r=5+i; on=i==cur; fold=m in('u','d')
        if fold or folder:
            k=YEL if m=='u' else LBLU if m=='d' else DG
            if on: s.put(r,1,(' '*4+n).ljust(37),CYN,True)
            else: s.put(r,5,n,k)
            if z: t=f'{z:,}'; s.put(r,37-len(t),t,DG)
        else:
            t=f'{z:,}'; s.put(r,1,'['+(CK if m else ' ')+']',CYN if on else MG,on)
            if m and not on: s.cell(r,2,sc(CK),LGRN)
            s.put(r,5,n,WHT if on else LG); s.put(r,37-len(t),t,WHT if on else MG)
    if folder: return foot(s,'RETURN opens a folder.',((1,'F1','Use This Folder'),(21,'F7','Help'),(31,BK,'Back')),('10 Items',LBLU),'Page 1/1')
    n=sum(1 for q in DIR if q[2]); b=sum(q[1] for q in DIR if q[2])
    return foot(s,'RETURN Checks or Unchecks.',((1,'F1','Send'),(21,'F7','Help'),(31,BK,'Back')),(f'Checked: {n} ({b:,})',LBLU),'Page 1/1')
def live(verb='Receiving',known=1):
    s=head(f'{verb}: '+('Zmodem' if known else 'Xmodem-CRC')); done,size=41984,65536
    s.put(3,3,'File',LG); s.put(3,V,'starlight.prg' if known else 'ride.sid',WHT)
    s.put(4,3,'Size',LG); s.put(4,V,f'{size:,} bytes' if known else 'Not known',WHT if known else LG)
    n=34*done//size if known else 0
    for i in range(34): s.cell(7,3+i,0xa0 if i<n else 0x66,LGRN if i<n or not known else MG)
    if known: s.put(8,3,f'{done:,} of {size:,} bytes',LGRN); s.put(8,34,f'{100*done//size}%',LGRN)
    else: s.put(8,3,f'{done:,} bytes',LGRN)
    for i,(a,b) in enumerate((('Speed','3,710 bytes a second'),('Time','0:11'+(', about 0:06 left' if known else '')),('Blocks','41' if known else '328'),('Errors','0'))):
        s.put(11+i,3,a,LG); s.put(11+i,V,b,WHT)
    if known: s.put(17,3,'Done',LG); s.put(17,V-3,CK,LGRN)
    if known:
        s.put(17,3,'    ',LG); s.put(17,V-3,' ',LG); s.put(17,3,CK,LGRN); s.put(17,5,'odd.seq',LG); s.put(17,31,'12,345',MG)
    return foot(s,None,((31,BK,'Cancel'),),r='File 2' if known else '0:12:34')
def done(bad=0):
    s=head('Transfer Failed' if bad else 'Transfer Done')
    L=[('odd.seq',12345,1),('starlight.prg',65536,1),('ride.sid',5888,not bad)]
    for i,(n,z,ok) in enumerate(L):
        s.put(3+i,3,CK if ok else 'x',LGRN if ok else LRED); s.put(3+i,5,n,LG if ok else LRED); t=f'{z:,}' if ok else 'Failed'; s.put(3+i,37-len(t),t,MG if ok else LRED)
    if bad: s.put(8,3,'The board gave up.',WHT); s.put(9,3,'What came of ride.sid was deleted.',LG); r=11
    else: r=8
    for i,(a,b) in enumerate((('Saved In','downloads/'),('Time','0:24' if not bad else '0:31'),('Speed',('2,512' if bad else '3,490')+' bytes a second'),('Errors','0' if not bad else '10'))): s.put(r+i,3,a,LG); s.put(r+i,V,b,WHT)
    m=('Failed: 1 of 3 Files',LRED) if bad else ('Done: 3 Files, 83,769 Bytes',LGRN)
    return foot(s,None,((1,'F1','Term'),(11,'F3','Files'),(31,'F7','Help')),m,None)
if __name__=='__main__':
    I=lambda s: info(s.img(),LGRN)
    sheet([('1. F3 Files, to download',I(files())),('2. RETURN on Protocol',I(protos(files(sel='Protocol'),6))),('3. RETURN on Save To',I(picker(1,1))),('4. To upload',I(files('Upload',f='3 Files, 28,236 Bytes',sel='Start'))),('5. RETURN on File: what to send',I(picker(3)))],sys.argv[1])
    sheet([('6. Receiving',I(live())),('7. When the size is not known (Xmodem, Punter)',I(live(known=0))),('8. Done',I(done())),('9. When a file fails',I(done(1)))],sys.argv[2])
