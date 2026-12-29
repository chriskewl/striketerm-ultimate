T.update({'A':0xec,'F':0xfc,'H':0xfb,'J':0xfe})
G=['== /#% =','= /#% ==',' /###% =','== /% ==','= /% ===']
DES=[
('A',G,['RR YYY R','OO YYY OO'[:3]+'YYY'+'OO','YYYYYYYL','GG YY GG','B YY BBB']),
('B',G,['PP YYY P','B  YYYBB','YYYYYYYV','CC YY CC','W YY WWW']),
('C',['/######\\','# /#%  #','#/###% #','#  /%  #','>######%'],['V'*8,'V YYY  V','VYYYYY V','V  YY  V','V'*8]),
('D',['A^ /#%][',']  #% ][','^H/##%][',' [ /% ][','_J/%  FJ'],['WW YYYWW','W  YY WW','WWYYYYWW',' W YY WW','WWYY  WW']),
]
DES[0]=('A',G,['RR YYY R','O YYY OO',' YYYYY L','GG YY GG','B YY BBB'])
DES[1]=('B',G,['PP YYY P','B YYY BB',' YYYYY V','CC YY CC','W YY WWW'])
B=['===/#%==','==/#%===','=/###%==','===/%===','==/%====']
DES[0]=('A',B,['RRRYYYRR','OOYYYOOO','LYYYYYLL','GGGYYGGG','BBYYBBBB'])
DES[1]=('B',B,['PPPYYYPP','BBYYYBBB','VYYYYYVV','CCCYYCCC','WWYYWWWW'])
DES[3]=('D',['A^ /#%][','] /#% ][','^H/##%][',' [ /% ][','_J/%  FJ'],['WW YYYWW','W YYY WW','WWYYYYWW',' W YY WW','WWYY  WW'])
