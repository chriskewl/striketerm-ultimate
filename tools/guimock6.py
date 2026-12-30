# The board editor to GUI Standard v1.2: python3 tools/guimock6.py out.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock4.py')).read().rsplit("if __name__==",1)[0])
V=13; VW=25; DDW=12
def form(b,sel=None,title='Edit Board: WORD BBS',ch=(),edit=None,new=0):
    s=S(); s.top(title); s.put(0,1,' '*6,DG); s.put(0,32,' '*7,DG)
    F=[('t','Name','What the list calls it.'),('t','Address','Its address, as bbs.example.com.'),('t','Port','Telnet is 23. C64 boards: often 6400.'),('d','Type','What the board sends.'),('d','Columns','80 is for C128 boards.'),('c','Favorite','A heart in the list. F4 shows them.'),('t','Save To','Where its downloads go.'),None,
       ('t','Notes','Shows on its Session page.'),('t','Hotkey 1','1 on the Session page sends it.'),('t','Hotkey 2',''),('t','Hotkey 3',''),('t','Hotkey 4',''),None,('a','Delete Board','RETURN deletes it. Asks first.')]
    for i,f in enumerate(F):
        if not f or (new and f[0]=='a'): continue
        r=3+i; k,n,h=f; v=b.get(n,''); on=n==sel
        if k=='a': s.put(r,V,n.center(17),CYN if on else LG,True); continue
        s.put(r,3,n,WHT if on else LG)
        if n in ch: s.put(r,1,'*',YEL)
        if on and edit is not None:
            for c in range(VW): s.cell(r,V+c,0x64,MG)
            s.put(r,V,edit,WHT); s.put(r,V+len(edit),' ',WHT,True)
        elif k=='t':
            if on: s.put(r,V-1,' '+v.ljust(VW)+' ',CYN,True)
            else: s.put(r,V,v,LG)
        else:
            f='['+(CK if v else ' ')+']' if k=='c' else '['+v.ljust(DDW)+' '+DN+']'
            if on: s.put(r,V,f,CYN,True)
            else:
                s.put(r,V,f,MG); s.put(r,V+1,f[1] if k=='c' else v,LGRN if k=='c' else LG)
                if k=='d': s.put(r,V+DDW+2,DN,DG)
    h=[f[2] for f in F if f and f[1]==sel][0]
    if edit is not None: h='Just type. Up to 63 characters.'
    assert len(h)<=36,h; hintc(s,h)
    if edit is not None: s.bar(23,[('l','Editing: '+sel,YEL)])
    else: s.bar(23,[('c','Board 17' if new else 'Board 13/16',LBLU)])
    ks=((1,'F1','Done',1),(11,'F3','Undo',1),(31,BK,'Cancel',1)) if edit is not None else ((1,'F1','Save',1),(11,'F3','Undo',sel in ch),(21,'F2','Back',1),(31,'F7','Help',1))
    for x,c,t,on in ks: s.put(24,x,c,(YEL if edit is not None else CYN) if on else DG,True); s.put(24,x+len(c)+1,t,WHT if on else DG)
    return s
def ask(s,t,w,g,a,b,k=WHT):
    h=8+len(g); r=box(s,h,t,k); s.put(r+2,5,w,WHT)
    for i,x in enumerate(g): assert len(x)<=30,x; s.put(r+3+i+(len(g)>1),5,x,LG)
    s.put(r+h-3,6,a.center(13),LG,True); s.put(r+h-3,21,b.center(13),CYN,True); return s
if __name__=='__main__':
    B={'Name':'WORD BBS','Address':'wordbbs.hopto.org','Port':'64128','Type':'C64','Columns':'40','Save To':'downloads/','Notes':"Joe's board",'Hotkey 1':'chris'}
    N={'Type':'C64','Columns':'40','Port':'23','Save To':'downloads/'}
    sheet([('1. F2 Edit',form(B,'Name').img()),('2. Typing the address',form(B,'Address',edit='wordbbs.hopto.or').img()),
     ('3. + Add a Board',form(N,'Name',title='New Board',new=1).img()),('4. Delete Board asks first',ask(form(B,'Delete Board'),'Delete Board','WORD BBS',['Are you sure you wish to','delete this board?'],'Delete','Keep').img()),
     ('5. Leaving without saving',ask(form(dict(B,Port='6400'),'Port',ch=('Port',)),'Unsaved Changes','Throw away your changes?',["They haven't been saved."],'Discard','Keep Editing').img())],sys.argv[1])
