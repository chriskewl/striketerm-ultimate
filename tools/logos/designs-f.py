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
T.update({'c':0xe5,'d':0xe7,'g':0x65,'h':0x67,'i':0x76,'j':0x75})
c0=['WWW  YYY','WWWSSYYY','WWWSSYYY','WWWSSYYY','WWWSSYYY']
u='# #'
def F(r1,st,s1='#  ',top='  '): return ['/##'+top+u, s1+r1+u, '>#\\'+st+u, '  #'+st+u, '##%'+st+'>#%']
c1=c0[:4]+['WWW  YYY']
def S(r1,st): return F(r1,st)[:4]+['##%  >#%']
c1=c0[:4]+['WWW  YYY']
b=['>#\\[]# #','  #[]# #','##%  >#%']
DES=[('5',['/#####_#'.replace('_',' '),'#  []# #','>#\\[]# #','  #[]# #','##%[]>#%'],['WWSSSS Y','W  SSYYY','WWWSSYYY','WWWSSYYY','WWWSSYYY']),
('3',['/##  # #','# #### #','>#\\[]# #','  #[]# #','##%  >#%'],['WWW  YYY','W SSSS Y','WWWSSYYY','WWWSSYYY','WWW  YYY'])]
