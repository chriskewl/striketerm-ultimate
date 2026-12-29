T.update({'A':0xec,'F':0xfc,'H':0xfb,'J':0xfe,'@':0xd7,'*':0xd1,'O':0x51,'0':0x57,'M':0xef,'a':0xe2,'u':0x62})
Q={0:0x20,8:0x7e,4:0x7c,2:0x7b,1:0x6c,12:0xe2,3:0x62,10:0x61,5:0xe1,9:0x7f,6:0xff,14:0xec,11:0xfc,13:0xfb,7:0xfe,15:0xe0}
for v,c in Q.items(): T[chr(0x100+v)]=c
def q(px):
    assert len(px)==10 and all(len(r)==16 for r in px),[len(r) for r in px]
    f=lambda x,y:px[y][x]!='.'
    return [''.join(chr(0x100+8*f(2*i,2*j)+4*f(2*i+1,2*j)+2*f(2*i,2*j+1)+f(2*i+1,2*j+1)) for i in range(8)) for j in range(5)]
E1=q(['.#####..........',
      '##........##..##',
      '##........##..##',
      '.####.######..##',
      '....########..##',
      '....##.##.##..##',
      '#####..##.######',
      '.......##..####.',
      '.......##.......',
      '.......##.......'])
DES=[
('E',['/##     ','>#\\  @ @','##%### #','   []>#%','   []   '],['SSS     ','SSS  GGG','SSSYYGGG','   YYGGG','   YY   ']),
('F',['/##     ','#  ##@ @','>#\\[]# #','  #[]# #','##%[]>#%'],['SSS     ','SSSYYGGG','SSSYYGGG','SSSYYGGG','SSSYYGGG']),
('G',['/##     ','#  /#@ @','>#\\#%# #','  #### #','##%% >#%'],['CCC     ','CCCYYPPP','CCCYYPPP','CCCYYPPP','CCCY PPP']),
('H',['/#@-    ','#  /#M M','>#\\#%# #','  #### #','##%% >#%'],['GGGR    ','G  YYWWW','GGGYYRRR','GGGYYRRR','GGGY RRR']),
]
