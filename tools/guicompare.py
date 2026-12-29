"""0.45 (pictures from the Gold) beside the 0.5 mockups: python3 tools/guicompare.py shots/ out/"""
import sys,os
from PIL import Image,ImageDraw,ImageFont
src,out=sys.argv[1:3]; os.makedirs(out,exist_ok=True)
import contextlib
g={'__name__':'x'}
code=open('tools/guimock2.py').read()
code=code.replace('/home/claude/striketerm-ultimate/','')
cut=code.rfind('\nsheet('); code=code[:cut] if cut>0 else code
exec(code,g)
F='/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'
B=ImageFont.truetype(F%'-Bold',26); H=ImageFont.truetype(F%'-Bold',22); T=ImageFont.truetype(F%'',20)
def shot(n): return Image.open(f'{src}/c45-{n}.png').convert('RGB').resize((768,544),0)
def mock(im): 
    im=im.convert('RGB'); return im if im.width==768 else im.resize((768,544),0)
def page(no,name,left,right,notes):
    """left, right: lists of (label, picture)"""
    n=max(len(left),len(right)); w=768*2+60; h=70+n*(544+44)+20+len(notes)*30+20
    o=Image.new('RGB',(w,h),(70,70,70)); d=ImageDraw.Draw(o)
    d.text((20,18),f'{no}. {name}',font=B,fill='white')
    for x,l in ((20,left),(808,right)):
        for i,(t,im) in enumerate(l):
            y=70+i*588; d.text((x,y),t,font=H,fill=(255,230,120) if x>20 else (200,200,200)); o.paste(im,(x,y+34))
    y=70+n*588+14
    for t in notes: d.text((20,y),'-  '+t,font=T,fill='white'); y+=30
    f=f"{out}/{no}-{name.lower().replace(' ','-')}.png"; o.save(f); print(f,o.size)
def m(f,*a): return mock(g[f](*a))
page(1,'Board List',[('Today (0.45)',shot('list2'))],[('0.5, A: a table',m('listA')),('0.5, B: two columns',m('listB'))],
 ['17 boards at once in A instead of 13: the box under the list becomes one line, the address',
  'Config is F5 and Help is F7, as in all your programs (today the other way around)',
  'F3 is Quick Connect (today: Session, only lit during a call)',
  'The picked board is cyan instead of white; the scroll bar shows how much of the list you see',
  'The top line adds the speed and memory; the IP address and clock at the bottom are left out'])
page(2,'Config',[('Today (0.45)',shot('cfg1'))],[('0.5',m('config'))],
 ['Settings look like what they are: [x] on/off, [ ... ] a list to pick from, [Edit] opens a page',
  'A yellow * marks what you changed, and F3 undoes it',
  'F5 (the key that opened it), the <- key or RUN/STOP goes back (today: F8). F7 opens Help at the Config page',
  'The help line loses its gray bar; the bottom line says which group you are in'])
page(3,'Hang Up Question',[('Today (0.45)',shot('hang'))],[('0.5',m('dialog'))],
 ['The answers say what they do: Hang Up or Stay (today: Yes or No)',
  'Everything behind the box goes dim, and it says which call it ends',
  'Stay is picked first; cursor keys and RETURN only, no Y or N keys'])
page(4,'Edit Board',[('Today (0.45)',shot('edit'))],[('0.5, while typing',m('editor'))],
 ['Host is called Address; Favorite is new here (today: only * on the list)',
  'The bottom keys turn yellow while you type, and show the typing keys',
  'Delete is a button on the page (today: F7, pressed twice)'])
page(5,'Session',[('Today (0.45)',shot('sess'))],[('0.5',m('session'))],
 ['Capture is a check box and saving the whole call is a button (today: F7 and F5)',
  'Hang Up moves from F6 to F2, and Board List from F8 to F4. F1 and F3 stay the same; F7 is Help',
  'The board, port and address share a line; the call\'s bar above the title is left out'])
page(6,'Download',[('Today (0.45)',shot('q1dl'))],[('0.5',m('transfer'))],
 ['A box over the Transfer page instead of a page of its own',
  'Size, done and speed in two lines; the block count is gone',
  'Cancel is a button (today: RUN/STOP). I suggest it asks Stop or Keep Going first',
  'On the Transfer page behind it: F2 is Files and F3 goes back (today: F5 and F8)'])
page(7,'Help',[('Today (0.45), page 1',shot('help1')),('Today (0.45), page 2',shot('help2'))],[('0.5, page 2 of 3',m('help_'))],
 ['Keys are yellow words instead of cyan caps, so they do not look like buttons',
  'Three pages instead of two, each with room to breathe; the Status Bar keys are listed with the call keys',
  'Prev and Next are always there, gray when there is no such page; F7, <- or RUN/STOP goes back'])
page(8,'About',[('Today (0.45), page 1',shot('ab1')),('Page 2',shot('ab2')),('Page 3',shot('ab3'))],[('0.5, page 1 of 4',m('about'))],
 ['A new first page: the program, the build and your machine, for bug reports',
  "Today's three pages (QR code, the family, thanks) come after it"])
page(9,'Start-up',[('Today (0.45)',shot('boot'))],[('0.5',m('boot'))],
 ['The logo moves to the left, with the name, version and a build number beside it',
  'Capital letters only: this part runs before the program loads its own font',
  'It checks the machine first, then lists each part as it loads; the turbo comes on last'])
page(11,'Favorites',[('0.5: only the favorites (F4)',m('favs'))],[('0.5: pressing * on a favorite',m('favs',True))],
 ['New in the standard today: * asks before it removes a favorite, with Keep picked first. Adding never asks',
  'A new Config setting, Ask to Remove, turns the question off',
  'In this view there are no hearts (all of them are favorites), and F4 says List to go back to all the boards'])
page(10,'Not Redesigned Yet',[('Today: Transfer page',shot('xfer')),('Today: Quick Connect',shot('quick'))],[('Today: Status Bar Editor',shot('bars')),('Today: Scrollback',shot('scroll'))],
 ['These have no 0.5 mockup so far. Also without one: the file list, the result page after a transfer,',
  'and the question F8 will ask before quitting (today it quits right away when nothing is unsaved)'])
