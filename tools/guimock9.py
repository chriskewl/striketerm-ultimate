# Modem Setup to GUI Standard v1.2: python3 tools/guimock9.py setup.png saving.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock7.py')).read().split("if __name__=='__main__'")[0])
i=[i for i,q in enumerate(R) if q and q[2]=='Network Fallback'][0]
R.insert(i+1,(0,'l','Modem Setup','Configure',"The modem's own settings."))
V=16; W=18; DDW=12
def page(modem='WiModem 7.00',sel='WiFi Network',net='HomeNet',ch=(),edit=None,pw='(In the modem)',ip='192.168.1.50',msg=None,known=1):
    s=S(); s.top('Modem Setup'); s.put(0,1,' '*6,DG); s.put(0,32,' '*7,DG)
    s.put(3,3,'Modem',LG); s.put(3,V+1,modem,WHT); F=[]
    if known:
        s.put(4,3,'Address',LG); s.put(4,V+1,ip,WHT if ip[0].isdigit() else LRED)
        F=[(6,'l','WiFi Network',net,'RETURN looks for networks.'),(7,'t','Password',pw,'The WiFi password.'),(9,'d','Speed','9600','What the modem starts at.'),(10,'d','Flow Control','RTS/CTS','How it knows when to wait.'),(12,'a','Enter Commands','','Talk to the modem yourself.')]
    else:
        for i,t in enumerate(('This modem is unknown to STU.','Please refer to the manual to input','its commands.')): s.put(5+i,3,t,LG)   # (Chris's words, Dec 30)
        F=[(9,'a','Enter Commands','','Talk to the modem yourself.')]
    for r,k,n,v,h in F:
        on=n==sel
        if k=='a': s.put(r,V if known else 11,n.center(17),CYN if on else LG,True); continue
        s.put(r,3,n,WHT if on else LG)
        if n in ch: s.put(r,1,'*',YEL)
        if on and edit is not None:
            for c in range(W+1): s.cell(r,V+1+c,0x64,MG)
            s.put(r,V+1,edit,WHT); s.put(r,V+1+len(edit),' ',WHT,True)
        elif k=='t':
            if on: s.put(r,V,' '+v.ljust(W+2)+' ',CYN,True)
            else: s.put(r,V+1,v,LG)
        else:
            w=DDW if k=='d' else W; t='['+v.ljust(w)+' '+(DN if k=='d' else RT)+']'
            if on: s.put(r,V,t,CYN,True)
            else: s.put(r,V,t,MG); s.put(r,V+1,v,LG); s.put(r,V+w+2,t[-2],DG)
    h=[f[4] for f in F if f[2]==sel][0] if edit is None else 'Capitals count. Up to 63 characters.'; s.put(22,20-(len(h)+1)//2,h,MG)
    if edit is not None: s.bar(23,[('l','Editing: '+sel,YEL)])
    else: s.bar(23,[('l',msg[0] if msg else 'Connection',msg[1] if msg else LBLU)])
    ks=((1,'F1','Done',1),(11,'F3','Undo',1),(31,BK,'Cancel',1)) if edit is not None else ((1,'F1','Save',bool(ch)),(11,'F3','Undo',sel in ch),(21,'F5','Back',1),(31,'F7','Help',1))
    for x,c,t,on in ks: s.put(24,x,c,(YEL if edit is not None else CYN) if on else DG,True); s.put(24,x+len(c)+1,t,WHT if on else DG)
    return s
def work(s,title,what,step,n):
    r=box(s,10,title,YEL); s.put(r+2,5,what,WHT)
    for i in range(30): s.cell(r+3,5+i,0xa0 if i<n else 0x66,LGRN if i<n else MG)
    s.put(r+4,5,step,LGRN); s.put(r+7,13,'Cancel'.center(14),CYN,True); return s
def ask3(s,t,w,g,bt,sel,k=WHT):
    h=9+len(g); r=box(s,h,t,k); s.put(r+2,5,w,WHT)
    for i,x in enumerate(g): assert len(x)<=30,x; s.put(r+4+i,5,x,LG)
    ww=13 if len(bt)==2 else 9; xs=(6,21) if len(bt)==2 else (5,15,25)
    for i,b in enumerate(bt): s.put(r+h-3,xs[i],b.center(ww),CYN if i==sel else LG,True)
    return s
if __name__=='__main__':
    def nets(s,N,cur,hl):              # the strongest first, each name once
        O=[a.ljust(20)+b for a,b in N]+['Type a Name']; return choice(s,'WiFi Networks','Pick your network.',O,cur,hl)
    n=nets(page(),[('HomeNet','Strong'),('Upstairs','Good'),('Neighbors-2G','Fair'),('CoffeeHouse','Weak')],0,0)
    away=page(net='HomeNet',ip='Not connected',msg=('Not Found: HomeNet',LRED))
    n2=nets(page(ip='Not connected'),[('Hotel Guest','Strong'),("Chris's Phone",'Strong'),('Lobby','Fair')],9,1)
    C=('WiFi Network','Password')
    sheet([('1. In Config, under Connection',config(0,'Modem Setup').img()),
     ('2. It asks the modem what it is',work(config(0,'Modem Setup'),'Reading Modem','Asking for its settings','Step 2 of 3',20).img()),
     ('3. What it has now',page().img()),('4. RETURN on WiFi Network',n.img()),('5. Away from home: your network is not there',away.img()),('6. So pick another one',n2.img()),
     ],sys.argv[1])
    sheet([('7. The last letter typed shows for a second',page(sel='Password',ch=C,edit='*****3').img()),
     ('8. F1 Save',ask3(page(sel='Password',ch=C,pw='*'*6),'Save to Modem','Keep these in the modem?',['Save keeps them when the power','goes off. Use Once does not.'],['Save','Use Once','Cancel'],0).img()),
     ('9. Wrong password',ask3(page(sel='Password',ch=C,pw='*'*6,ip='Not connected'),'Not Connected',"HomeNet didn't let it in.",['Check the password. Capitals','and spaces count.'],['Try Again','Cancel'],0,LRED).img()),
     ('10. When it works',page(ip='192.168.1.50',msg=('Saved: WiModem 7.00',LGRN)).img()),
     ('11. A modem STU does not know',page('Unknown',sel='Enter Commands',known=0).img())],sys.argv[2])
