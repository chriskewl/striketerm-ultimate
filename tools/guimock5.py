# The Demo module's own settings page, to GUI Standard v1.2: python3 tools/guimock5.py out.png
import sys,os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'guimock4.py')).read().rsplit("if __name__==",1)[0])
def demo(sel,greet,times,ch=()):
    s=S(); s.top('Config: Demo'); s.put(0,1,' '*6,DG); s.put(0,32,' '*7,DG); s.put(3,1,'Demo',WHT)
    q=[(0,'c','Greeting',greet,'Says hello on this page, or not.'),(0,'n','Times',str(times),'Left and right: 1 to 9. Or type it.')]
    for i,x in enumerate(q): cfgrow(s,5+i,x,x[2]==sel,x[2] in ch)
    for i in range(times if greet else 0): s.put(8+i,3,'Hello from a module!',LGRN)
    hintc(s,[x[4] for x in q if x[2]==sel][0]); s.bar(23,[('c','Demo v1.0',LBLU)])
    for x,c,t,on in ((1,'F1','Save',1),(11,'F3','Undo',sel in ch),(21,'F5','Back',1),(31,'F7','Help',1)):
        s.put(24,x,c,CYN if on else DG,True); s.put(24,x+3,t,WHT if on else DG)
    return s.img()
if __name__=='__main__': sheet([('RETURN on Demo Settings',demo('Greeting',1,3)),('Times, changed to 5',demo('Times',1,5,('Times',)))],sys.argv[1])
