exec(open('/home/claude/striketerm-ultimate/tools/guimock.py').read().split("if __name__")[0])
def dd(s,r,v,t,w,sel=False,a=DN):
    f='['+t.ljust(w)+' '+a+']'
    if sel: s.put(r,v,f,CYN,True)
    else: s.put(r,v,f,MG); s.put(r,v+1,t,LG); s.put(r,v+w+2,a,DG)
def editor():
    s=S(); s.top('Edit Board')
    for i,(n,t) in enumerate((('Name','WORD BBS'),('Address',None),('Port','64128'))):
        s.put(3+i,1,n,WHT if t is None else LG)
        if t: s.put(3+i,13,t,LG)
    for c in range(13,38): s.cell(4,c,0x64,MG)
    s.put(4,13,'wordbbs.hopto.or',WHT); s.put(4,29,' ',WHT,True)
    s.put(6,1,'Connect',LG); dd(s,6,13,'Network',7); s.put(7,1,'Type',LG); dd(s,7,13,'C64',7); s.put(8,1,'Columns',LG); dd(s,8,13,'40',7)
    s.put(9,1,'Favorite',LG); s.put(9,13,'[ ]',MG); s.put(9,14,CK,GRN); s.put(10,1,'Save To',LG); s.put(10,13,'downloads/',LG)
    s.put(12,1,'Notes',LG); s.put(12,13,"Joe's board",LG)
    for i in range(4): s.put(13+i,1,f'Hotkey {i+1}',LG)
    s.put(18,13,' Delete Board ',LG,True)
    s.put(21,1,'Just type. Up to 31 characters.',LG); s.bar(22,[('l','Editing: Address',YEL)])
    for r,l in ((23,((1,'F1','Done'),(11,'RETURN','Done'),(26,'HOME','Start'))),(24,((1,BK,'Cancel'),(11,'CLR','Clear'),(26,'DEL','Erase')))):
        for x,c,t in l: s.put(r,x,c,YEL,True); s.put(r,x+len(c)+1,t,WHT)
    return s.img()
def session():
    s=S(); s.top('Session: WORD BBS')
    for i,(n,t) in enumerate((('Address','wordbbs.hopto.org:64128'),('Screen','C64, 40 Columns'),('Time Online','0:12:34'),('Received','44,277 bytes'),('Sent','47 bytes'))): s.put(3+i,1,n,LG); s.put(3+i,15,t,WHT)
    s.put(9,1,'Capture',WHT); s.put(9,15,'[ ]',CYN,True); s.put(10,1,'Whole Call',LG); s.put(10,15,' Save It ',LG,True)
    s.put(12,1,'Notes',WHT); s.put(13,3,"Joe's board. Full 25 rows.",LG)
    s.put(15,1,'Hotkeys',WHT); s.put(16,3,'1',YEL); s.put(16,5,'chris',LG); s.put(16,21,'2',YEL); s.put(16,23,'(not set)',DG); s.put(17,3,'3',YEL); s.put(17,5,'(not set)',DG); s.put(17,21,'4',YEL); s.put(17,23,'(not set)',DG)
    s.put(21,1,'Saves all the board sends to a file.',LG); s.bar(22,[('l','Online',LGRN),('r','0:12:34',LBLU)])
    s.keys([[(1,'F1','Board',1),(12,'F3','Transfer',1),(31,'F7','Help',1)],[(1,'F2','Hang Up',1),(12,'F4','List',1)]]); return s.img()
def box(s,r0,h,title,k):
    for r in range(r0,r0+h): s.put(r,3,' '*34,LG)
    for c in range(4,36): s.cell(r0,c,0x40,k); s.cell(r0+h-1,c,0x40,k)
    for r in range(r0+1,r0+h-1): s.cell(r,3,0x5d,k); s.cell(r,36,0x5d,k)
    for (r,c,v) in ((r0,3,0x70),(r0,36,0x6e),(r0+h-1,3,0x6d),(r0+h-1,36,0x7d)): s.cell(r,c,v,k)
    t=' '+title+' '; s.put(r0,20-(len(t)+1)//2,t,k,True)
def transfer():
    s=S(); s.top('Transfer')
    for i,(n,t) in enumerate((('Direction','Download'),('Protocol','Zmodem'))): s.put(3+i,1,n,LG); dd(s,3+i,13,t,12)
    s.put(5,1,'File',LG); s.put(5,13,'Named by the board',LG); s.bar(22,[('c','Online',LGRN)])
    s.keys([[(1,'F1','Start',1),(11,'F3','Back',1),(31,'F7','Help',1)],[(1,'F2','Files',1)]])
    for r in range(25):
        for c in range(40): s.k[r][c]=DG
    box(s,7,11,'Download: Zmodem',YEL)
    s.put(9,5,'odd16.seq',WHT); s.put(9,26,'File 4 of 5'.rjust(9)[:9] if 0 else '   File 4',LG)
    for i in range(30): s.cell(10,5+i,0xa0 if i<20 else 0x66,LGRN if i<20 else MG)
    s.put(11,5,'8,192 of 12,345 bytes',LGRN); s.put(12,5,'3,200 a second, no errors',LG)
    s.put(15,13,'Cancel'.center(14),CYN,True); return s.img()
def help_():
    s=S(); s.top('Help'); s.put(3,1,'In a Call',WHT)
    for i,(k,t) in enumerate((('C= F1','Menu: the Session page'),('C= F3','File Transfers'),('C= F5','Scroll Back'),('C= F7','Hang Up'),('CTRL F1','Bars On or Off'),('CTRL F3','Status Bar Editor'),('CTRL A-Z','Control Codes (ANSI)'))): s.put(4+i,3,k,YEL); s.put(4+i,14,t,LG)
    s.put(12,1,'Scrolling Back',WHT)
    for i,(k,t) in enumerate((('CRSR','A Line'),('F1 F7','A Page'),('HOME','The Oldest'),('RUN/STOP','Back to the Board'))): s.put(13+i,3,k,YEL); s.put(13+i,14,t,LG)
    s.bar(22,[('c','Page 2/3',LBLU)])
    s.keys([[(1,'-','Prev',1),(11,'+','Next',1),(31,'F7','Back',1)],[]]); return s.img()
def boot():
    s=S(); im0=Image.open('/mnt/user-data/uploads/cbm/stutest/shots/x1.png').convert('RGB')
    s.put(1,14,'STRIKETERM ',WHT); s.put(1,25,'ULTIMATE',YEL); s.put(1,34,'V0.5',LG); s.put(2,14,'BY CHRIS KEWL',LG); s.put(4,14,'BUILD 01 2026-12-28 05:30',DG)
    for i,t in enumerate(('C64 ULTIMATE, PAL','COMMAND INTERFACE','NETWORK: 192.168.0.250','REU: 16 MB','FOLDER .../CBM FOLDER/STU/','LOADED STU.REU (PROGRAM)','LOADED STU.OVL (PAGES)','LOADED STU.XFR (TRANSFERS)','19 BOARDS (BOARDLIST.INI)','CPU: 64 MHZ')):
        s.put(6+i,0,'[  OK  ]',WHT); s.put(6+i,3,'OK',LGRN); s.put(6+i,9,t,WHT)
    im=s.img(); lg=im0.crop((64,40,166,74)); im.paste(im0.crop((66,40,168,71)),(S.X,S.Y+4)); return im
def about():
    s=S(); s.top('About'); s.put(3,1,'This Program',WHT); s.put(10,1,'This Machine',WHT)
    for r,n,t in ((4,'Program','StrikeTerm Ultimate'),(5,'Version','v0.5, Build 01'),(6,'Built','2026-12-28 05:30'),(7,'By','Chris Kewl'),(8,'Info','chriskewl.com'),(11,'Computer','C64 Ultimate, PAL'),(12,'CPU','64 MHz'),(13,'REU','16 MB'),(14,'Network','192.168.0.250'),(15,'Folder','/ftp/CBM Folder/stu/')): s.put(r,3,n,LG); s.put(r,14,t,CYN if n=='Info' else WHT)
    s.put(17,1,'Shown in crash and bug reports.',DG)
    s.bar(22,[('c','Page 1/4',LBLU)])
    s.keys([[(1,'-','Prev',0),(11,'+','Next',1)],[(21,'F6','Back',1)]]); return s.img()
def favs(ask=False,sel=1):
    s=S(); s.top('Board List: Favorites'); s.put(2,3,'Name',DG); s.put(2,25,'Port',DG); s.put(2,30,'Type',DG); s.put(2,35,'Col',DG)
    f=[b for b in B if b[4]]
    for i,b in enumerate(f): s.put(3+i,1,f"  {b[0]:<20} {b[1]:>5} {b[2]:<4} {b[3]:>3} ",CYN if i==sel else LG,i==sel)
    s.put(21,1,'bbs.retrocampus.com:6510',WHT); s.bar(22,[('l','Favorites',LBLU),('r',f'Board {sel+1}/{len(f)}',LBLU)])
    s.keys([[(a,b,c,d) for a,b,c,d in KEYS[0]],[(a,b,'List' if b=='F4' else c,d) for a,b,c,d in KEYS[1]]])
    if ask:
        for r in range(25):
            for c in range(40): s.k[r][c]=DG
        box(s,6,9,'Remove Favorite',WHT); s.put(8,5,'RetroCampus PETSCII',WHT)
        s.put(10,5,'Are you sure you wish to',LG); s.put(11,5,'remove this from Favorites?',LG)
        s.put(13,6,'Remove'.center(13),LG,True); s.put(13,21,'Keep'.center(13),CYN,True)
    return s.img()
if __name__=='__main__':
    sheet([('Board editor, typing the address',editor()),('Session',session()),('A download running',transfer()),('Help',help_()),('About',about()),('Start-up',boot())],'/mnt/user-data/outputs/stu-gui-second-look.png')
