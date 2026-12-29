# the start-up screens, GUI Standard v1.2 (The logo, The pre-loader), drawn with the C64's ROM font
ns={}; exec(open('/tmp/lg.py').read().split("if __name__")[0],ns)
from PIL import Image
P=ns['P']; cell=ns['cell']; NM,ROWS,COLS=ns['DES'][0]; assert NM=='5'
TAG='A TERMINAL FOR THE C64'; BUILD='BUILD 1 2026-12-29 17:50'
def sc(ch):
    o=ord(ch); return o-64 if 64<=o<96 else o
class S:
    def __init__(s): s.im=Image.new('RGB',(320,200)); s.r=6; s.logo()
    def put(s,r,c,t,col):
        assert c+len(t)<=40,(t,c+len(t))
        for ch in t: cell(s.im,c,r,sc(ch),P[col]); c+=1
    def logo(s):
        ns['logo'](s.im,0,0,ROWS,COLS)
        s.put(0,9,'STRIKETERM','W'); s.put(0,20,'ULTIMATE','Y'); s.put(0,29,'V0.45','A')
        s.put(1,9,TAG,'V'); s.put(2,9,'BY CHRIS KEWL','A'); s.put(4,9,BUILD,'D')
    def line(s,k,t):
        s.put(s.r,0,'[','W'); s.put(s.r,7,']','W'); s.put(s.r,1,{'ok':'  OK  ','warn':' WARN ','fail':'FAILED'}[k],{'ok':'L','warn':'Y','fail':'R'}[k])
        s.put(s.r,9,t,'W'); s.r+=1
    def note(s,t): s.put(s.r,9,t,'A'); s.r+=1
    def out(s):
        o=Image.new('RGB',(384,272)); o.paste(s.im,(32,36)); return o
a=S()
for t in ('C64 ULTIMATE, NTSC','COMMAND INTERFACE','NETWORK: 192.168.0.250','REU: 16 MB','FOLDER /FTP/CBM FOLDER/STU/','LOADED STUMAIN.OBJ (MAIN)','LOADED STUHELP.OBJ (HELP)','LOADED STUXFER.OBJ (TRANSFERS)','BOARDLIST.INI: 25 BOARDS','CPU: 64 MHZ'): a.line('ok',t)
b=S()
for t in ('ULTIMATE II+, PAL','COMMAND INTERFACE','NETWORK: 192.168.0.182','REU: 16 MB','FOLDER /FTP/CBM FOLDER/STU/','LOADED STUMAIN.OBJ (MAIN)','LOADED STUHELP.OBJ (HELP)','LOADED STUXFER.OBJ (TRANSFERS)','BOARDLIST.INI: 25 BOARDS'): b.line('ok',t)
b.line('warn','CPU: 1 MHZ, STANDARD VIEW')
c=S(); c.line('ok','COMMODORE 64, NTSC'); c.line('warn','NO REU: PARTS LOAD WHEN NEEDED'); c.line('warn','NO ULTIMATE: BOARDS BY MODEM')
for t in ('DRIVE 8','LOADED STUMAIN.OBJ (MAIN)','BOARDLIST.INI: 25 BOARDS'): c.line('ok',t)
c.line('warn','CPU: 1 MHZ, STANDARD VIEW')
d=S()
for t in ('COMMODORE 64, NTSC',): d.line('ok',t)
d.line('warn','NO REU: PARTS LOAD WHEN NEEDED'); d.line('warn','NO ULTIMATE: BOARDS BY MODEM'); d.line('ok','DRIVE 8'); d.line('fail','STUMAIN.OBJ NOT FOUND'); d.note('KEEP ALL ITS FILES TOGETHER'); d.r+=1; d.put(d.r,0,'PRESS ANY KEY TO RESET','W')
W=Image.new('RGB',(384*2+24,272*2+24),(70,70,80))
for i,x in enumerate((a,b,c,d)): 
    im=x.out(); cell(im,1,1,0x31+i,P['M']); W.paste(im,(8+(i%2)*392,8+(i//2)*280))
W.resize((W.width*2,W.height*2),0).save('/mnt/user-data/outputs/stu-start-screens.png')
