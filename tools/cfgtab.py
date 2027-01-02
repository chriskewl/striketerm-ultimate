#!/usr/bin/env python3
# Config's tables: the settings' names, rows, kinds and choices -> src/stu/cfgtab.asm
# (the data, stu.ovl's part 14, at CFTXT) and cfgsyms.asm (where each is, for
# cfgpage.asm, which is assembled on its own). Run it after a change here.
# by Chris Kewl
import os
G=[("Connection",[("Connect With","d","con",0),("Baud Rate","d","baud",0),("Flow Control","d","flow",0x10),("Show NO CARRIER","c",None,0x10),("Network Fallback","c",None,0x10),("Start In","d","stin",0x10),("Modem Setup","l",None,0x18),None,("Test Modem","a",None,0x18)]),
("Terminal",[("Cursor","d","cur",0),("Status Bar","l","bar",0),("Bars at Start","i",None,0),("80 Column Font","d","f80",0)]),
("Ultimate",[("View","d","view",0x20),("ANSI Colors","d","pal",0x40)]),
("Transfers",[("When Done","d","aft",0),("Auto-Start","i",None,0)]),
("Board List",[("Start List","d","list",0),("List Columns","d","cols",0)]),
("Favorites",[("Ask to Remove","i",None,0)]),
("Look",[("Hint Position","d","hpos",0),("Hint Style","d","hsty",0),("CPU and REU","c",None,0)]),
("Screensaver",[("Style","d","sav",0x80),("Delay","n","del",0),("In Terminal","c",None,0x80)]),
("Clock",[("Time Style","d","tim",0),("Date Style","d","dat",0)]),
("Saving",[("Save To","d","sto",0),("Ask If Newer","c",None,0),None,("Load Backup","a",None,0),("&Save Backup","a",None,0)]),
("Modules",[])]
O=dict(con=["Network","SwiftLink $DE00","SwiftLink $DF80","UP9600","Zimodem","Normal Modem"],baud=["Auto","38400","19200","9600","2400","1200","300"],flow=["RTS/CTS","None"],cur=["Off","Steady","Blinking"],view=["Ultimate","Standard"],pal=["PC Colors","C64 Colors"],aft=["Back to Board","Show Results"],list=["All Boards","Favorites"],cols=["1 Column","2 Columns"],hpos=["Centered","Left"],hsty=["Plain","Inverted"],sav=["Logo","Rainbow 64","Clock"],tim=["12 Hour","24 Hour"],dat=["12-16-1978","1978-12-16"],bar=["Top and Bottom","Sides, Across","Sides, Up/Down","First/Last Row","Off"])
O["stin"]=["Board List","Terminal"]
O["f80"]=["StrikeTerm","CCGMS"]
O["sto"]=["Flash Only","Flash+Disk"]
O["del"]=["Off","1 Min","2 Min","5 Min","10 Min","30 Min"]
KIND=dict(d=0,c=1,i=2,n=3,l=4,a=5)
# cfgpage.asm's other words: label, bytes (each list: texts and numbers)
W=[("k_ckeys",[0x81,"1Save",0,0xcb,"3Undo",0,0x95,"5Back",0,0x9f,"7Help",0,0]),("k_cundo",[0x8b,"3Undo",0,0]),("t_cfgt",["Config",0]),("t_cgrp",["Group "]),("t_cgrpn",["1/11",0]),("t_cgrpx",["Group 1"]),("t_cgrpy",["0/11",0]),("t_cconf",["Configure",0]),
("t_cautof",["Auto (Full Speed)",0]),("t_cnomod",["None in the modules folder.",0]),("t_cqcon",["Pick how STU connects.",0]),("t_cqaft",["Pick what comes after.",0]),
("t_csaved",["Saved: Settings",0]),("t_cnsave",["Settings Not Saved",0]),("t_csving",["Saving: Settings",0]),("t_cput",["Put Back",0]),("t_ctcan",["Test Canceled",0]),("t_cpass",["Passed: "]),("t_cpassn",[0]*16),("t_csvm",[0]*28),("cqb",["Pick the "]+[0]*20)]
W+=[('t_ch2',["The modem waits for STU.",0]),
('t_ch4',["If the modem can't call.",0]),
('t_ch5',["The modem's own settings.",0]),
('t_ch6',["RETURN checks your modem.",0]),
('t_ch7',["The cursor on a board's screen.",0]),
('t_ch22',["Also during a call.",0]),
('t_ch8',["Where the bars go.",0])]     # (hints)
BASE=0x7800
row=0;f=[];gr=[]
for gi,(g,rows) in enumerate(G):
    gr.append(row); r=row+2
    for q in rows:
        if q and q[0][0]=='&': r-=1; q=(q[0][1:],)+q[1:]   # (on the row of the one before)
        if q: f.append((q,r,gi))
        r+=1
    row=r+1
txt={}
def T(s): return txt.setdefault(s,"t_cw%d"%len(txt))
D=[]                                   # label, "b"/"w"/"t", items
D.append(("cgrow","b",gr))
D.append(("cgnlo","b",["<"+T(g) for g,_ in G])); D.append(("cgnhi","b",[">"+T(g) for g,_ in G]))
D.append(("cfrow","b",[r for _,r,_ in f])); D.append(("cfgrp","b",[g for *_,g in f]))
D.append(("ckind","b",["$%02x"%(KIND[q[1]]|q[3]) for q,*_ in f]))
D.append(("cfcount","b",[len(O[q[2]]) if q[2] else 2 for q,*_ in f]))
for l,c in (("lo","<"),("hi",">")): D.append(("cname"+l,"b",[c+T(q[0]) for q,*_ in f]))
for l,c in (("lo","<"),("hi",">")): D.append(("copt"+l,"b",[c+("co_"+q[2] if q[2] else "0") for q,*_ in f]))
for k,v in O.items():
    assert all(len(x)<=15 for x in v)
    D.append(("co_"+k,"w",[T(x) for x in v]))
D.append(("co_bnet","w",["t_cautof"]+[T(x) for x in O["baud"][1:]]))
D+=[(l,"m",x) for l,x in W]+[(l,"m",[s,0]) for s,l in txt.items()]
a=BASE; asm=[]; sy=[]
for l,k,x in D:
    sy.append("%-8s = $%04x"%(l,a))
    if k=="m":
        a+=sum(len(i) if isinstance(i,str) else 1 for i in x)
        x=['"%s"'%i if isinstance(i,str) else str(i) for i in x]; asm.append("%-8s !raw %s"%(l,", ".join(x)))
    else: a+=len(x)*(2 if k=="w" else 1); asm.append("%-8s !%s %s"%(l,"word" if k=="w" else "byte",", ".join(map(str,x))))
h="; made by tools/cfgtab.py: change it there\n"
n=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../src/stu/")
open(n+"cfgtab.asm","w").write(h+"\n".join(asm)+"\n        !if * != $%04x { !error \"cfgtab.asm isn't where cfgsyms.asm says\" }\n"%a)
open(n+"cfgsyms.asm","w").write(h+"CMROW   = %d                    ; (the modules' first row)\nCGN     = %d\n"%(gr[-1]+2,len(G))+"\n".join(sy)+"\ncwend    = $%04x\n"%a)
assert len(f)==31 and a<=BASE+0x700, hex(a); print("%d bytes"%(a-BASE))
