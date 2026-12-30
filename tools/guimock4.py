# CONFIG to GUI Standard v1.2, laid out as GUI Demo's (cfg.c, form.c): python3 tools/guimock4.py out.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock.py')).read().split("if __name__")[0])
VIS=18; VAL=20; DW=15
# kind (d list, c checkbox, n steps, l opens a page), name, value, hint, gray
CON='UP9600'                            # one place for the network and every modem (Chris, Dec 29)
G=[('Connection',[('d','Connect With',CON,'How STU reaches the boards.'),('d','Baud Rate','Auto','Garbled text? Pick a slower speed.'),('d','Flow Control','RTS/CTS','The modem waits for STU.'),('c','Show NO CARRIER',0,'The modem\'s own words after a call.'),('c','Network Fallback',1,'If the modem can\'t do the call.'),None,('a','Test Modem','','RETURN checks the modem you picked.')]),
('Terminal',[('d','Cursor','Off','The cursor on a board\'s screen.'),('l','Status Bar','Top and Bottom','Where the bars go, on your screen.'),('c','Bars at Start',1,'Off: CTRL F1 brings the bars in.')]),
('Ultimate',[('d','View','Ultimate','Standard runs at 1 MHz.'),('d','ANSI Colors','PC Colors','The PC\'s 16 colors, or the C64\'s.')]),
('Transfers',[('d','When Done','Back to Board','What shows after a transfer.'),('c','Auto-Start',1,'Starts when the board does.')]),
('Board List',[('d','Start List','All Boards','The list STU opens on.'),('d','List Columns','1 Column','1 shows details, 2 more boards.'),('c','Ask to Remove',1,'Ask before * removes a favorite.')]),
('Look',[('c','Speed and REU',0,'Shows them on the top line.'),('d','Hint Position','Centered','Where hints like this one go.'),('d','Hint Style','Plain','Inverted puts this line on a strip.')]),
('Screensaver',[('d','Style','Logo','What shows when nobody types.'),('n','Delay','2 Min','Left and right: Off, 1 to 30 Min.'),('c','In Terminal',0,'Also during a call.')]),
('Clock',[('d','Time Style','12 Hour','RETURN or fire opens the list.'),('d','Date Style','12-16-1978','RETURN or fire opens the list.')]),
('Modules',[('c','ANSI Music',1,'From the next start.'),('c','Demo',1,'From the next start.'),('l','Demo Settings','Configure','The module\'s own settings.')])]
R=[]                                   # the whole list, a row each
for gi,(g,rows) in enumerate(G):
    if R: R.append(None)
    R+=[(gi,'h',g),None]+[(gi,)+q if q else None for q in rows]
def sb(s,col,r0,h,total,shown,top):    # GUI Demo's scrollbar()
    th=max(1,(h*shown+total//2)//total); tp=h-th if top+shown>=total else ((h-th)*top+(total-shown)//2)//(total-shown)
    for y in range(h): on=tp<=y<tp+th; s.cell(r0+y,col,0xa0 if on else 0x66,LG if on else MG)
GRAY=('Flow Control','Show NO CARRIER','Network Fallback','Test Modem')      # with Network
def cfgrow(s,r,q,sel,changed):
    k,n,v=q[1:4]
    if k=='a': s.put(r,VAL,n.center(17),CYN if sel else DG if CON=='Network' and n in GRAY else LG,True); return
    s.put(r,3,n,WHT if sel else LG)
    if changed: s.put(r,1,'*',YEL)
    if k=='c': f='['+(CK if v else ' ')+']'
    elif k=='n': f='< '+v+' >'
    else: assert len(v)<=DW,v; f='['+v.ljust(DW)+' '+(DN if k=='d' else RT)+']'
    if CON=='Network' and n in GRAY: s.put(r,3,n,DG); s.put(r,VAL,f,DG); return
    if sel: s.put(r,VAL,f,CYN,True); return
    s.put(r,VAL,f,MG)
    if k=='c': s.put(r,VAL+1,f[1],LGRN)
    elif k=='n': s.put(r,VAL+2,v,LG)
    else: s.put(r,VAL+1,v,LG); s.put(r,VAL+DW+2,f[-2],DG)
def config(top,sel,changed=()):
    s=S(); s.top('Config'); s.put(0,1,' '*6,DG); s.put(0,32,' '*7,DG)
    for i,q in enumerate(R[top:top+VIS]):
        if not q: continue
        if q[1]=='h': s.put(3+i,1,q[2],WHT)
        else: cfgrow(s,3+i,q,q[2]==sel,q[2] in changed)
    q=[q for q in R if q and q[1]!='h' and q[2]==sel][0]; sb(s,39,3,VIS,len(R),VIS,top)
    h=q[4]; assert len(h)<=36,h; s.put(22,20-(len(h)+1)//2,h,MG)
    s.bar(23,[('l',G[q[0]][0],LBLU),('r',f'Group {q[0]+1}/{len(G)}',LBLU)])
    for x,c,t,on in ((1,'F1','Save',1),(11,'F3','Undo',sel in changed),(21,'F5','Back',1),(31,'F7','Help',1)):
        s.put(24,x,c,CYN if on else DG,True); s.put(24,x+3,t,WHT if on else DG)
    return s
def box(s,h,title,k):                  # dims the screen; the box's top row
    for r in range(25):
        for c in range(40): s.k[r][c]=DG
    r0=2+(19-h)//2
    for r in range(r0,r0+h): s.put(r,3,' '*34,LG)
    for c in range(4,36): s.cell(r0,c,0x40,k); s.cell(r0+h-1,c,0x40,k)
    for r in range(r0+1,r0+h-1): s.cell(r,3,0x5d,k); s.cell(r,36,0x5d,k)
    for r,c,v in ((r0,3,0x70),(r0,36,0x6e),(r0+h-1,3,0x6d),(r0+h-1,36,0x7d)): s.cell(r,c,v,k)
    t=' '+title+' '; s.put(r0,20-(len(t)+1)//2,t,k,True); s.put(22,1,' '*38,MG); return r0
def hintc(s,h): s.put(22,20-(len(h)+1)//2,h,MG)
def testing(s):
    r=box(s,10,'Testing: UP9600',YEL); s.put(r+2,5,'Looking at the wiring',WHT)
    for i in range(30): s.cell(r+3,5+i,0xa0 if i<15 else 0x66,LGRN if i<15 else MG)
    s.put(r+4,5,'Step 2 of 4',LGRN); s.put(r+7,13,'Cancel'.center(14),CYN,True); return s
def wrong(s):
    r=box(s,10,'Testing: UP9600',LRED); s.put(r+2,5,"This modem isn't a UP9600.",WHT); s.put(r+4,5,'It works as a Normal Modem.',LG)
    s.put(r+7,6,'Use Normal'.center(13),LG,True); s.put(r+7,21,'Keep UP9600'.center(13),CYN,True); return s
def passed(s):
    s.bar(23,[('l','Passed: UP9600',LGRN),('r','Group 1/9',LBLU)]); return s
def choice(s,title,q,opts,cur,hl):     # GUI Demo's listdlg(), pick one
    for r in range(25):
        for c in range(40): s.k[r][c]=DG
    h=len(opts)+8; r0=2+(19-h)//2
    for r in range(r0,r0+h): s.put(r,3,' '*34,LG)
    for c in range(4,36): s.cell(r0,c,0x40,WHT); s.cell(r0+h-1,c,0x40,WHT)
    for r in range(r0+1,r0+h-1): s.cell(r,3,0x5d,WHT); s.cell(r,36,0x5d,WHT)
    for r,c,v in ((r0,3,0x70),(r0,36,0x6e),(r0+h-1,3,0x6d),(r0+h-1,36,0x7d)): s.cell(r,c,v,WHT)
    t=' '+title+' '; s.put(r0,20-(len(t)+1)//2,t,WHT,True); s.put(r0+2,5,q,WHT)
    for i,o in enumerate(opts):
        r=r0+4+i; s.put(r,5,'( )',CYN if i==hl else MG,i==hl); s.put(r,9,o,WHT if i==hl else LG)
        if i==cur: s.cell(r,6,0xdd if i==hl else 0xc0,CYN if i==hl else LGRN)
    s.put(r0+h-3,6,'OK'.center(13),LG,True); s.put(r0+h-3,21,'Cancel'.center(13),LG,True)
    s.put(22,2,' '*36,MG); s.put(22,12,'RETURN Picks One.',MG); return s
def put(n,v): i=[i for i,q in enumerate(R) if q and q[2]==n][0]; R[i]=R[i][:3]+(v,)+R[i][4:]
NETHINT="Simulates a modem's line draw speed."
def setcon(v):
    global CON
    CON=v; put('Connect With',v)
    i=[i for i,q in enumerate(R) if q and q[2]=='Baud Rate'][0]
    R[i]=R[i][:4]+(NETHINT if v=='Network' else 'Garbled text? Pick a slower speed.',)
if __name__=='__main__':
    at=lambda g:[i for i,q in enumerate(R) if q and q[1:]==('h',g)][0]
    MO=['SwiftLink $DE00','SwiftLink $DF80','UP9600','Zimodem','Normal Modem']; T='Test Modem'
    sheet([('1. With a modem picked',config(0,'Network Fallback').img()),('2. RETURN on Test Modem',testing(config(0,T)).img()),('3. It is what you picked',passed(config(0,T)).img()),("4. It isn't",wrong(config(0,T)).img())],sys.argv[2])
    end=len(R)-VIS; tops=(0,at('Ultimate'),at('Look'),end); shown=set()
    for t in tops: shown|=set(range(t,t+VIS))
    print(len(R),'rows; not in any picture:',[R[i] for i in range(len(R)) if i not in shown and R[i]])
    setcon('Network'); put('Baud Rate','2400'); a=config(0,'Baud Rate',('Baud Rate',)).img()
    b=choice(config(0,'Baud Rate',('Baud Rate',)),'Baud Rate','Pick the baud rate.',['Auto (Full Speed)','38400','19200','9600','2400','1200','300'],4,4).img()
    ch=('Baud Rate',)
    sheet([('1. The top, on the network, slowed down',a),('2. RETURN on Baud Rate',b),('3. Further down',config(tops[1],'List Columns',ch).img()),('4. Further still',config(tops[2],'Delay',ch).img()),('5. The end',config(end,'ANSI Music',ch).img())],sys.argv[1])
