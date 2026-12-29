P = {'a': '#f4a0b8', 'c': '#fff0d8', 'R': '#c86a3a', 'X': '#c86a3a', 'b': '#e07a98', 'H': '#a8703a', 'u': '#f6d060', 'e': '#4a2a3a', 'i': '#ffffff', 'p': '#e05080'}
S('ah_sunset_jelly', 'ug_vortex_jelly', '꽃우산 해파리',
  '해 멈춘 아랫마을에서 같은 오후가 되풀이되는 동안, 누가 두고 간 지우산 밑에서 비를 긋다 우산을 닮아 버린 해파리입니다. 갓에 대살이 비쳐 보이고, 촉수 하나는 손잡이처럼 동그랗게 말려 있습니다.',
  'tally:해 멈춘 아랫마을 탐색 200번',
  F(P, idle='''
......X......
.....cRc.....
...aRcRcRa...
..aRccRccRa..
.aaRccRccRaa.
aaRcccRcccRaa
aaRiecRcieRaa
aaReecRceeRaa
apRcccRcccRpa
.bbbbbbbbbbb.
..u...H...u..
..u...H...u..
....H.H......
.....H.......''', step='''
......X......
.....cRc.....
...aRcRcRa...
..aRccRccRa..
.aaRccRccRaa.
aaRcccRcccRaa
aaRiecRcieRaa
aaReecRceeRaa
apRcccRcccRpa
.bbbbbbbbbbb.
...u..H..u...
...u..H..u...
......H.H....
.......H.....''', sleep='''
......X......
.....cRc.....
...aRcRcRa...
..aRccRccRa..
.aaRccRccRaa.
aaRcccRcccRaa
aaRkkcRckkRaa
apRcccRcccRpa
.bbbbbbbbbbb.
.u...HH...u..'''),
  F(P, idle='''
........X........
.......cRc.......
.....aRcRcRa.....
....aRccRccRa....
...aaRccRccRaa...
..aaRcccRcccRaa..
.aaaRcccRcccRaaa.
aaaaRiecRcieRaaaa
aaaaReecRceeRaaaa
apaaRcccRcccRaapa
.bbbbbbbbbbbbbbb.
..u.....H.....u..
..u.....H.....u..
........H........
......H.H........
.......H.........''', step='''
........X........
.......cRc.......
.....aRcRcRa.....
....aRccRccRa....
...aaRccRccRaa...
..aaRcccRcccRaa..
.aaaRcccRcccRaaa.
aaaaRiecRcieRaaaa
aaaaReecRceeRaaaa
apaaRcccRcccRaapa
.bbbbbbbbbbbbbbb.
...u.....H...u...
...u.....H...u...
.........H.......
.........H.H.....
..........H......''', sleep='''
........X........
.......cRc.......
.....aRcRcRa.....
....aRccRccRa....
...aaRccRccRaa...
..aaRcccRcccRaa..
.aaaRcccRcccRaaa.
aaaaRkkcRckkRaaaa
apaaRcccRcccRaapa
.bbbbbbbbbbbbbbb.
..u.....HH....u..'''))

P = {'d': '#7a2a6a', 'b': '#e070b0', 't': '#f8b0d8', 'g': '#fff0a0', 's': '#ffe8a0', 'a': '#3a2040', 'c': '#f4e4f0', 'e': '#3a2040', 'i': '#ffffff', 'p': '#f3a0a0'}
S('ah_lotuslamp_butterfly', 'gwiheo_butterfly', '제비꼬리 연등 나비',
  '두 세계 사람이 함께 띄운 연등 불빛을 따라 날아온 나비입니다. 날개가 연꽃잎처럼 둥글게 바뀌었고 뒷날개 끝은 제비 꼬리처럼 길게 늘어졌습니다. 날개 한가운데에 작은 등불 빛이 들어 있어 밤에도 길을 잃지 않습니다.',
  'ug:6.0 무용담 교환',
  F(P, noline='s', lid='c', idle='''
..dd....a...a
.dbbd....a.a.
dbttbd..cccc.
dbtgtbdciecie
dbbttbdceecee
.dbbbbdapcccp
..dddddaa....
..dbtbd.a....
..dbgbd......
..dbbd.......
...dbd.......
...db.....s..
....d........''', step='''
..d.....a...a
.dbd.....a.a.
.dtbd...cccc.
dbtgbd.ciecie
dbttbd.ceecee
.dbbbdaapcccp
..ddddaa.....
...dbd.a.....
...dgd.......
...dbd.......
...db........
....d........
....d.....s..''', sleep='''
..dd.........
.dbbd........
.dbtbd.......
.dbgtbd..a..a
.dbttbd...aa.
..dbbbdcccc..
..ddddckkckk.
...dbdacccp..
...dbdaa.....
....dd.......'''),
  F(P, noline='s', lid='c', idle='''
..ddd.......a...a
.dbbbdd......a.a.
dbbttbbd....cccc.
dbttgtbbd..ciecie
dbtgggtbd..ceecee
dbbtgtbbd.aapcccp
.dbbtbbbdaa......
..ddddddda.......
..dbbtbbd........
..dbtgtbd........
..dbbtbd.........
...dbbd....s.....
...dbd...........
....dbd..........
.....dd..........''', step='''
..dd........a...a
.dbbd........a.a.
.dbtbd......cccc.
dbttgbd....ciecie
dbtggtbd...ceecee
dbbtgtbd..aapcccp
.dbbtbbdaaa......
..dddddda........
...dbtbd.........
...dbgbd.........
...dbbd..........
....dbd..........
....dbd....s.....
.....dd..........
.....d...........''', sleep='''
...dd............
..dbbd...........
..dbtbd..........
..dbgtbd...a...a.
..dbttbd....a.a..
..dbbbbd...cccc..
...dbbbbd.ckkckk.
...ddddddaacccp..
....dbbd.aa......
....dbd..........
.....dd..........'''))

P = {'Y': '#f6d04a', 'y': '#f0a830', 'o': '#f08a3a', 'W': '#fbe48a', 'a': '#f6f2ea', 'b': '#d8d0c4', 'c': '#ece6da', 'p': '#f3a0a0', **EYE}
S('ah_tea_egg_ghost', 'egg_ghost', '병아리 옷 달걀귀신',
  '자기가 언젠가 병아리가 될 거라고 믿는 달걀귀신입니다. 노란 병아리 옷을 뒤집어쓰고 짧은 날개를 파닥이며 삐약삐약 연습을 하는데, 옷 밑으로 하늘하늘한 귀신 자락이 삐져나와 다 들킵니다.',
  'tally:요리 300번',
  F(P, lid='a', idle='''
....yy......
...yYy......
...YYYYYY...
..YYYooYYY..
.YYaaaaaaYY.
.YaieaaieaY.
WYapaaaapaYW
WYaaaaaaaaYW
.YYYYYYYYYY.
..cbcbcbcb..
...b.b.b.b..''', tail='''
..b.b.b.b...''', sleep='''
....yy......
...yYy......
...YYYYYY...
..YYYooYYY..
.YYaaaaaaYY.
WYakkaakkaYW
WYapaaaapaYW
.YYYYYYYYYY.
..cbbbbbbc..'''),
  F(P, lid='a', idle='''
.....yy.......
....yYYy......
....YYYYYY....
...YYYYYYYY...
..YYYYooYYYY..
..YYaaaaaaYY..
.YYaaaaaaaaYY.
WYaaieaaaieaYW
WYaapaaaaapaYW
WWYaaaaaaaaYWW
.YYaaaaaaaaYY.
..YYYYYYYYYY..
...cbcbcbcb...
....b.b.b.b...''', tail='''
...b.b.b.b....''', sleep='''
.....yy.......
....yYYy......
....YYYYYY....
...YYYYYYYY...
..YYYYooYYYY..
..YYaaaaaaYY..
.YYaaaaaaaaYY.
WYaakkaaakkaYW
WYaapaaaaapaYW
.YYYYYYYYYYYY.
..cbbbbbbbbc..'''))

P = {'Y': '#f6c83a', 'O': '#d88a2a', 'a': '#fff8ec', 'b': '#f0dcc0', 'G': '#6ab04a', 'e': '#5a3a1a', 'i': '#ffffff', 'p': '#f6a080'}
S('ah_sunhalo_spirit', 'bj_moon_halo', '해바라기 혼령',
  '해돋이 볕을 너무 오래 쬐다가 머리 위 달무리가 얼굴 둘레로 내려앉아 해바라기 꽃잎이 되어 버린 혼령입니다. 해가 뜨는 쪽으로 늘 얼굴을 돌리고, 잎사귀 두 장을 팔처럼 흔들며 인사합니다.',
  'tally:해돋이에 탐색 300번',
  F(P, idle='''
.....Y..Y.....
..Y.YYYYYY.Y..
..YYOOOOOOYY..
.YYOaaaaaaOYY.
YYOaieaaieaOYY
.YOaeeaaeeaOY.
YYOapaaaapaOYY
.YYOaaaaaaOYY.
..YYOOOOOOYY..
..Y.YaaaaY.Y..
...GaaaaaaG...
..GGaaaaaabGG.
....ab.aab....''', tail='''
.....ab.aab...''', sleep='''
.....Y..Y.....
..Y.YYYYYY.Y..
..YYOOOOOOYY..
.YYOaaaaaaOYY.
YYOakkaakkaOYY
YYOapaaaapaOYY
.YYOaaaaaaOYY.
..YYOOOOOOYY..
.GGYaaaaaaYGG.
.aaaaaaaaaabb.'''),
  F(P, idle='''
......Y..Y......
...Y..YYYY..Y...
...YYYYYYYYYY...
..YYOOOOOOOOYY..
.YYOaaaaaaaaOYY.
YYOaaieaaieaaOYY
YYOaaeeaaeeaaOYY
.YOaapaaaapaaOY.
.YYOaaaaaaaaOYY.
..YYOOOOOOOOYY..
...YY.aaaa.YY...
...GaaaaaaaaG...
..GGaaaaaaaaGG..
....aaaaaaaab...
....ab.aab.ab...''', tail='''
.....ab.aab.ab..''', sleep='''
......Y..Y......
...Y..YYYY..Y...
...YYYYYYYYYY...
..YYOOOOOOOOYY..
.YYOaaaaaaaaOYY.
YYOaakkaakkaaOYY
.YOaapaaaapaaOY.
.YYOaaaaaaaaOYY.
..YYOOOOOOOOYY..
..GGaaaaaaaaGG..
.aaaaaaaaaaaaabb'''))

P = {'W': '#fffaf0', 'R': '#e8505a', 'Y': '#f6d04a', 'B': '#5a8ae0', 'a': '#e6eefb', 'b': '#bccbe2', 'e': '#2a2e48', 'i': '#ffffff', 'p': '#f6aec4'}
S('ah_lotuscrown_wisp', 'ug_crown_wisp', '고깔 쓴 넋',
  '금관을 잠시 내려놓고 농악 고깔을 빌려 쓴 꼬마 넋입니다. 뾰족한 흰 고깔 밑동에 큼직한 종이꽃이 빙 둘러 피어 있어서, 둥실 떠다닐 때마다 꽃이 흔들려 저 혼자 장단을 맞추는 것 같습니다.',
  'quest:6.0 보조 퀘스트(뿌리물 굽이)',
  F(P, idle='''
.....W......
....WWW.....
....WRW.....
...WWWYW....
...WBWWW....
..RRYYBBRR..
..aaaaaaaa..
.aaaaaaaaaa.
.aaieaaieaa.
.aaeeaaeeaa.
.apaaaaaapa.
.aaaaaaaaab.
..aaaaaaabb.
...ab.aab...
....b...b...''', tail='''
..ab.aab....
...b...b....''', sleep='''
.....W......
....WWW.....
....WRW.....
...WWWYW....
...WBWWW....
..RRYYBBRR..
..aaaaaaaa..
.aaaaaaaaaa.
.aakkaakkaa.
.apaaaaaapa.
aaaaaaaaaabb'''),
  F(P, idle='''
......W.......
......W.......
.....WWW......
.....WRW......
....WWWYW.....
....WBWWW.....
...WWWRWWW....
..RRYYBBRRYY..
...aaaaaaaaa..
..aaaaaaaaaaa.
.aaaieaaaieaa.
.aaaeeaaaeeaa.
.aapaaaaaaapa.
.aaaaaaaaaaab.
.aaaaaaaaaabb.
..aaaaaaaabb..
..ab.aab.ab...
...b...b..b...''', tail='''
.ab.aab.ab....
..b...b..b....''', sleep='''
......W.......
......W.......
.....WWW......
.....WRW......
....WWWYW.....
....WBWWW.....
...WWWRWWW....
..RRYYBBRRYY..
...aaaaaaaaa..
..aaaaaaaaaaa.
.aaakkaaakkaa.
.aapaaaaaaapa.
.aaaaaaaaaaab.
aaaaaaaaaaaabb'''))

P = {'a': '#6a9ae0', 'b': '#4a74c0', 'h': '#f6d04a', 'd': '#2a2a4a', 'w': '#ffffff', 'T': '#f0a030', 'm': '#8a5a32', 'n': '#e8e0c8', 'p': '#f3a0a0', **EYE}
S('ah_blue_dokkaebi', 'little_dokkaebi', '호피 도깨비',
  '물빠짐 여울 물안개 속에서 놀다 살갗이 파랗게 질린 꼬마 도깨비입니다. 뿔이 두 개로 늘었고 호피 무늬 잠방이를 입었으며, 제 키만 한 방망이를 어깨에 메고 다닙니다. 방망이를 휘두르면 「금 나와라」 대신 물방울이 나옵니다.',
  'quest:6.0 보조 퀘스트(물빠짐 여울)',
  F(P, idle='''
...h...h..mm.
...hdddh.mnmm
..ddddddd.mmn
..daaaaad..m.
...aieiea..m.
...apwwpa..m.
....aaaa..am.
...baaaaaba..
...TdTTdT....
...TTdTTd....
...a....a....''', tail='''
....a..a.....''', sleep='''
...h...h.....
...hdddh.....
..ddddddd....
..daaaaad....
...akkkka....
...apwwpa....
...baaaabmmm.
...TdTTdTmnmm
...TTTTTTmmm.'''),
  F(P, idle='''
....h....h..mmm.
....hh..hh.mnmmm
.....dddd..mmmnm
....dddddd.mnmmm
....daaaaad.mmm.
....aieaiea..m..
....aapwwpa..m..
.....aaaaa...m..
....baaaaab.am..
...b.aaaaa.b....
....TTdTTdT.....
....TdTTdTT.....
.....a...a......''', tail='''
......a.a.......''', sleep='''
....h....h......
....hh..hh......
.....dddd.......
....dddddd......
....daaaaad.....
....akkakka.....
....aapwwpa.....
....baaaaab.mmm.
...b.aaaaa.bmnmm
....TTdTTdT.mmm.
....TdTTdTT.....'''))

P = {'a': '#f0dcb8', 's': '#d8b07a', 'T': '#e05a4a', 'U': '#b03a3a', 'J': '#4ab0e0', 'B': '#7a5a9a', 'Y': '#f0c840', 'n': '#f0a0b8', 'e': '#2a2448', 'i': '#ffffff', 'p': '#f3a0a0'}
S('ah_sand_mirage', 'bj_mirage_cat', '터번 대상 고양이',
  '붉은바람벌 모래길을 오가는 대상 행렬에 섞여 다니다 터번을 얻어 쓴 신기루 고양이입니다. 등에는 작은 안장 주머니까지 멨는데, 안에 든 것은 늘 낮잠용 방석 하나뿐입니다.',
  'tally:재받이 담 채집 200번',
  F(P, lid='a', idle='''
........TTTT..
.......TUTTUTa
......TTTTJTTT
.s.....aieaiea
s......aeeaeea
.s.....paanaap
..s.....aaaaa.
..aaaaaaaaaaa.
..aBBBaaaaaaa.
..aBYBaaaaaaa.
..aa.a...a.aa.''', step='''
........TTTT..
.......TUTTUTa
......TTTTJTTT
s......aieaiea
.s.....aeeaeea
..s....paanaap
..s.....aaaaa.
..aaaaaaaaaaa.
..aBBBaaaaaaa.
..aBYBaaaaaaa.
...aa.a.a.aa..''', sleep='''
........TTTT..
.......TUTTUTa
......TTTTJTTT
.s.aaaaakkakka
saBBBaapaanaap
.aBYBaaaaaaaa.'''),
  F(P, lid='a', idle='''
...........TTTT..
..........TUTTUTa
.........TTTTJTTT
..s.......aieaiea
.s........aeeaeea
.s........paanaap
..s........aaaaa.
...aaaaaaaaaaaaa.
...aaBBBBaaaaaaa.
...aaBYYBaaaaaaa.
...aaBBBBaaaaaaa.
...aa.aa...aa.aa.
...aa.aa...aa.aa.''', step='''
...........TTTT..
..........TUTTUTa
.........TTTTJTTT
.s........aieaiea
..s.......aeeaeea
..s.......paanaap
.s.........aaaaa.
...aaaaaaaaaaaaa.
...aaBBBBaaaaaaa.
...aaBYYBaaaaaaa.
...aaBBBBaaaaaaa.
....aa.aa..aa.aa.
...aa...aa.aa..aa''', sleep='''
...........TTTT..
..........TUTTUTa
.........TTTTJTTT
.saaaaaaaaakkakka
saaaaBBBBapaanaap
saaaaBYYBaaaaaaa.
.aaaaaaaaaaaaaaa.'''))

P = {'a': '#d4ecd8', 'l': '#6a9a7a', 'g': '#f4b4c4', 'm': '#f4b4c4', 'F': '#fff4dc', 'R': '#a8703a', 'P': '#f4a0b0', 'w': '#ffffff', 'q': '#e0505a', 'b': '#a8c8b0', **EYE, 'p': '#f3a0a0'}
S('ah_water_hanji', 'ug_hanji_chameleon', '부채 꼬리 카멜레온',
  '물레터 잔칫날 부채춤 구경을 하다 꼬리가 합죽선처럼 쫙 펴지게 된 카멜레온입니다. 분홍 바탕 부챗살에 흰 매화가 그려져 있어서, 기분이 좋으면 촤르륵 펼치고 부끄러우면 착 접어 버립니다. 몸빛은 연한 청자색으로 바뀌었습니다.',
  'ug:6.0 무용담 교환',
  F(P, idle='''
..........ll....
.RRR....aaaaa...
RFqFR..aaaaaaaa.
RPPPPRaaaaaieaaa
RPwPPPRlaaaeeaaa
RPPwPRgaaapaaaa.
RFqFRalaaamaaa..
.RRRaaaaaaaal...
....b..b..b..b..''', tail='''
.....b..b..b..b.''', sleep='''
..........ll....
.RRR....aaaaa...
RFqFR..aaaaaaaa.
RPPPPRaaaaakkaaa
RPwPPPRlaaapaaaa
RPPwPRgaaamaaa..
RFqFRaaaaaal....
.RRR............'''),
  F(P, idle='''
..............lll...
.RRRR.......aaaaaa..
RFFqFR.....aaaaaaaa.
RFqFFFR...aaaaaaaaaa
RPPwPPPRaaaaaaaieaaa
RPPPPwPRaaagaaaeeaaa
RPwPPPPRaaalaapaaaa.
RFFFqFRaaaagaaaaaa..
.RFqFRaaaaalaaaa....
..RRaaagaaaaaaal....
....b..b....b..b....''', tail='''
.....b..b....b..b...''', sleep='''
..............lll...
.RRRR.......aaaaaa..
RFFqFR.....aaaaaaaa.
RFqFFFR...aaaaaaaaaa
RPPwPPPRaaaaaaakkaaa
RPPPPwPRaaagaaapaaaa
RPwPPPPRaaalaaaaaaa.
RFFFqFRaaaagaaaaaa..
.RFqFRaaaaalaaaa....'''))
