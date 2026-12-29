P = {'a': '#fbf8f2', 'h': '#a8c8f0', 'G': '#f2c440', 'T': '#f2c440', 'U': '#8ab0e8', 'O': '#f0a030', 'y': '#e8a030', 'r': '#cf3a2c', 'o': '#f08a3a', 'p': '#f3a0a0', **EYE}
S('ah_white_samjogo', 'samjogo_chick', '깃 관 흰 삼족오',
  '쌍둥이섬 하늘 끝에서 해를 마주하고 자란 하얀 삼족오입니다. 검던 깃이 눈처럼 희게 바뀌고 날개 끝만 하늘빛으로 물들었으며, 뒤로 휘어진 금빛 댕기깃과 금실처럼 길게 늘어진 꽁지깃이 생겼습니다. 세 발은 여전히 금빛입니다.',
  'twin:쌍둥이섬 소환작 교환',
  F(P, idle='''
...GG.........
.....GG.......
......Gaaa....
.....aaaaaa...
....aaaaiea...
....aaaaeeOO..
T...haaaaap...
TT.hhhaaaaa...
.TTUhhaaaa....
..TTU.aaa.....
....y.y.y.....''', tail='''
...y..y..y....''', sleep='''
...GG.........
.....GG.......
......Gaaa....
.....aaaaaa...
....aaaakkOO..
T...haaaaap...
TT.hhhaaaaa...
.TTUhhaaaaa...
..TTUaaaaa....'''),
  F(P, idle='''
..rrrr.GG.........
.rroorr..GG.......
rroooorr...Gaaa...
rroooorr..aaaaaa..
rroooorr.aaaaaiea.
.rroorr..aaaaaeeOO
..rrrr...aaaaaap..
T.......haaaaaa...
TT.....hhhaaaaa...
.TTT..Uhhhaaaaa...
..TTTUUhhaaaaa....
....TTTaaaaaaa....
......aaaaaaa.....
.......y.y.y......
......yy.yy.yy....''', tail='''
......y..y..y.....
.....yy..yy.yy....''', sleep='''
..rrrr.GG.........
.rroorr..GG.......
rroooorr...Gaaa...
rroooorr..aaaaaa..
rroooorr.aaaaaaaa.
.rroorr..aaaaakkOO
..rrrr...aaaaaap..
T.......haaaaaa...
TT.....hhhaaaaa...
.TTT..Uhhhaaaaa...
..TTTUUhhaaaaa....
....TTTaaaaaaa....'''))

P = {'a': '#fff8ee', 'b': '#efe0cc', 'c': '#e4eefa', 'r': '#e8a060', 'R': '#c87a40', 'w': '#eaf4ff', 'v': '#b8d4f0', 'n': '#5a3a2a', 'p': '#f6a0a0', 'e': '#3a2a1a', 'i': '#ffffff'}
S('ah_silver_wingwolf', 'golden_wingwolf', '솜구름 날개 강아지',
  '금빛 날개늑대가 구름 위에서 낮잠을 자다가 털이 솜구름처럼 몽실몽실 부풀고 귀까지 축 늘어져 강아지 모습이 되어 버렸습니다. 등에 붙은 작은 날개로 파닥파닥 날아오르지만, 오래 날지는 못하고 금방 품에 안기러 내려옵니다.',
  'boss:6.0 깊은 판 처치 10번',
  F(P, idle='''
..........aaaaa..
.........aaaaaaa.
.ww.....rraaaaarr
wvww....raieaiear
wvvww...raeeaeear
.wvvww..rpaanaapr
cc.wwwaRaaaaaaaR.
ccbaaaaaaaaaaaa..
.cbaaaaaaaaaaab..
...aa.aa..aa.aa..
...rr.rr..rr.rr..''', tail='''
....aa.aa.aa.aa..
....rr.rr.rr.rr..''', sleep='''
..........aaaaa..
.........aaaaaaa.
.ww.....rraaaaarr
wvww....rakkakkar
wvvwwaaarpaanaapr
ccvvwwaaaaaaaaaa.
ccbaaaaaaaaaaaaa.
.ccbbbbbbbbbbbb..'''),
  F(P, idle='''
.............aaaaa..
............aaaaaaa.
.ww........rraaaaarr
wvww.......raieaiear
wvvww......raeeaeear
wvvvww.....rpaanaapr
.wvvvww....RaaaaaaaR
..wwwwwaaaaaaaaaaaa.
cc...aaaaaaaaaaaaaa.
cccbaaaaaaaaaaaaaaa.
.ccbaaaaaaaaaaaaaab.
...bbaaaaaaaaaaaab..
....aa.aa....aa.aa..
....rr.rr....rr.rr..''', tail='''
.....aa.aa..aa.aa...
.....rr.rr..rr.rr...''', sleep='''
.............aaaaa..
............aaaaaaa.
.ww........rraaaaarr
wvww.......rakkakkar
wvvww......rpaanaapr
wvvvwwaaaaaaaaaaaaa.
ccvvwwaaaaaaaaaaaaa.
cccbaaaaaaaaaaaaaab.
.ccbbbbbbbbbbbbbbb..'''))

P = {'a': '#f6e8d0', 'h': '#fff6e8', 's': '#e2c08a', 'B': '#3aa8b8', 'R': '#e04a7a', 'O': '#f08a2a', 'Y': '#f6d040', 't': '#e2c08a', 'n': '#2a2830', 'p': '#f3a0a0', **EYE}
S('ah_coral_afghan', 'silver_afghan', '꽃목걸이 땋은 머리 하운드',
  '너울끝섬 항구 잔치에서 아이들이 귀털을 두 갈래로 땋아 주고 주황 꽃목걸이를 걸어 준 하운드입니다. 땋은 머리 끝에 단 붉은 리본과 푸른 구슬이 달릴 때마다 찰랑찰랑 흔들려서, 본인도 무척 마음에 들어 합니다.',
  'tally:너울끝섬·물레터 뱃길 항해 20번',
  F(P, idle='''
.....hhhhh...
....shhhhhhhs
....saieaieas
....saeeaeeas
....BspanapsB
....sssaaasss
.t.RRs.aaa.RR
t.taOYOYOYOa.
.aaaaaaaaaa..
.hhhhhhhhhh..
.hh.hh..hh.hh
.ss.ss..ss.ss''', tail='''
..hh.hh.hh.hh
..ss.ss.ss.ss''', sleep='''
.....hhhhh...
....shhhhhhhs
....sakkakkas
.t..BspanapsB
t.tRRsaaaasRR
.aaOYOYOYOYa.
hhhhhhhhhhhh.'''),
  F(P, idle='''
........hhhhh...
.......hhhhhhh..
......shaieaiehs
......shaeeaeehs
......Bshpanaphs
......sssaaaasss
.tt...sssaaaasss
t..t..BssaaaassB
.t.aaRRaaaaaaRR.
..aaOYOYOYOYOa..
..hhhhhhhhhhhh..
..hh.hh...hh.hh.
..hh.hh...hh.hh.
..hh.hh...hh.hh.
..ss.ss...ss.ss.''', tail='''
...hh.hh.hh..hh.
...hh.hh.hh..hh.
...ss.ss.ss..ss.''', sleep='''
........hhhhh...
.......hhhhhhh..
......shakkakkhs
......Bshpanaphs
.tt..asssaaaasss
t..taaRRaaaaaRR.
.taaOYOYOYOYOaa.
hhhhhhhhhhhhhhh.'''))

P = {'a': '#3ab0b0', 'c': '#e0f8f0', 'h': '#f6c44a', 'y': '#f6d23c', 'g': '#2a8a6a', 'T': '#5ad0b0', 'E': '#2a4ab0', 'n': '#d89a2a', 'p': '#ffa0a0', **EYE}
S('ah_teal_phoenix', 'bj_phoenix', '공작 꼬리 봉황',
  '쌍둥이섬 큰 적을 처음 물리친 날, 섬 위로 날아오른 물빛 봉황입니다. 다섯 빛깔 꽁지깃이 공작처럼 부채꼴로 활짝 펼쳐지고, 깃마다 푸른 눈무늬가 박혀 있어 뒤에서 보면 수십 개의 눈이 반짝이는 것 같습니다.',
  'twin:쌍둥이섬 소환 최종 보스 처치',
  F(P, idle='''
.........y.y..
..gTg....hyh..
.gTETg..aaaaa.
gTgTgTgaaaaaaa
TETgTETaaaieaa
gTgTgTgaaaeean
TgTETgTapaaaa.
gTgTgTaaccca..
.gTgTaaaccca..
..gTaaaaaccc..
...aaaaaaaaa..
......aaaaa...
.......n.n....''', tail='''
......n...n...''', sleep='''
.........y.y..
..gTg....hyh..
.gTETg..aaaaa.
gTgTgTgaaaaaaa
TETgTETaaakkan
gTgTgTgapaaaa.
TgTETgTaaccca.
gTgTgTaaaaccc.
.gTgTaaaaaaaa.
..gTTT.aaaaa..'''),
  F(P, idle='''
...........y..y...
...gTTg....hyyh...
..gTETTg..aaaaa...
.gTgTgTTgaaaaaaa..
gTETgTETgaaaaiea..
gTgTgTgTgaaaaeean.
TgTETgTETaapaaaa..
gTgTgTgTaaacccc...
TETgTETaaaacccc...
gTgTgTgaaaacccc...
.gTETgaaaaaacccc..
..gTgaaaaaaaaaa...
...gaaaaaaaaaa....
.........aaaaa....
..........n..n....
.........nn.nn....''', tail='''
.........aaaaa....
..........nn......
.........nn.n.....''', sleep='''
...........y..y...
...gTTg....hyyh...
..gTETTg..aaaaa...
.gTgTgTTgaaaaaaa..
gTETgTETgaaaakkan.
gTgTgTgTgaapaaaa..
TgTETgTETaacccc...
gTgTgTgTaaacccc...
TETgTETaaaacccc...
gTgTgTgaaaaacccc..
.gTETgaaaaaaaaa...
..gTgaaaaaaaaaa...'''))

P = {'a': '#3e3e50', 'c': '#6a6a84', 'v': '#b080f0', 'u': '#60b0f0', 'y': '#f0d060', 'p': '#f3a0a0', 'e': '#f2c94c', 'i': '#ffffff'}
S('ah_obsidian_lizard', 'bj_rainbow_lizard', '흑옥 등판 도마뱀',
  '식은 쇳골 깊은 굴에서 겨울잠을 자는 동안 몸이 흑옥처럼 검게 굳고, 등의 무지개 무늬가 보석 등판으로 솟아 버린 도마뱀입니다. 등판이 무거워 조금 뒤뚱거리지만, 햇빛을 받으면 보랏빛·물빛·금빛으로 번갈아 반짝입니다.',
  'ug:6.0 무용담 교환',
  F(P, lid='a', idle='''
..........aaaaa.
.........aaaaaaa
.........aieaiea
..v..u..yaeeaeea
.vvvuuuyyypaaaap
..aaaaaaaaaaaaa.
aaaaaaaaaaaaaa..
.a..ccccccccca..
.....a.a...a.a..''', tail='''
....a.a.....a.a.''', sleep='''
..........aaaaa.
.........aaaaaaa
.........akkakka
..v..u..yapaaaap
.vvvuuuyyyaaaaa.
aaaaaaaaaaaaaa..
.aaacccccccccaa.'''),
  F(P, lid='a', idle='''
.............aaaaa..
............aaaaaaa.
...v....u...aieaiea.
..vvv..uuu.yaeeaeea.
.vvvvvuuuuuyyypaaaap
....aaaaaaaaaaaaaaa.
....aaaaaaaaaaaaaa..
aa.aaaaaaaaaaaaaaa..
.aaaaccccccccccaa...
.....aa.aa...aa.aa..''', tail='''
....aa.aa.....aa.aa.''', sleep='''
.............aaaaa..
............aaaaaaa.
...v....u...akkakka.
..vvv..uuu.yaapaaaap
.vvvvvuuuuuyyyaaaaa.
....aaaaaaaaaaaaaaa.
aa.aaaaaaaaaaaaaaa..
.aaaaaccccccccccaa..'''))

P = {'a': '#8ac8e8', 'H': '#5a98d0', 'h': '#f0d060', 'q': '#3a6ab0', 'o': '#c0dcf8', 'R': '#a8703a', 'B': '#c8904a', 'b': '#8a5a2a', 'p': '#f3a0a0', **EYE}
S('ah_sapphire_bead_snake', 'ug_bead_snake', '바구니 춤 뱀',
  '물레터 장터 피리 소리에 홀려 버들 바구니 속에 들어가 살게 된 주판알 꼬마 뱀입니다. 피리만 불면 바구니에서 쏙 올라와 목덜미 갓을 펴고 몸을 살랑살랑 흔드는데, 그 목덜미 갓이 작아서 무섭기보다 귀엽습니다. 몸통 구슬은 저수지 바닥의 푸른 돌로 바뀌었습니다.',
  'tally:물레터 상점에서 물건 사기 50번',
  F(P, idle='''
....aaaaaa....
...aaaaaaaa...
.HHaieaaieaHH.
HhHaeeaaeeaHhH
HhHapaaaapaHhH
.HHHaaaaaaHHH.
.....qoqq.....
.....qqoq.....
..RRRoqqqRRR..
..BbBbBbBbBb..
..bBbBbBbBbB..
..BbBbBbBbBb..
...bBbBbBbB...''', step='''
.....aaaaaa...
....aaaaaaaa..
..HHaieaaieaHH
.HhHaeeaaeeaHh
.HhHapaaaapaHh
..HHHaaaaaaHHH
......qoqq....
.....qqoq.....
..RRRoqqqRRR..
..BbBbBbBbBb..
..bBbBbBbBbB..
..BbBbBbBbBb..
...bBbBbBbB...''', sleep='''
....aaaaaa....
...aaaaaaaa...
.HHakkaakkaHH.
HhHapaaaapaHhH
..RRRRRRRRRR..
..BbBbBbBbBb..
..bBbBbBbBbB..
..BbBbBbBbBb..
...bBbBbBbB...'''),
  F(P, idle='''
.....aaaaaa.....
....aaaaaaaa....
...aaaaaaaaaa...
.HHaaieaaieaaHH.
HhHHaeeaaeeaHHhH
HhHHapaaaapaHHhH
.HHHHaaaaaaHHHH.
......qoqq......
......qqoq......
......oqqq......
..RRRRqoqqRRRR..
..BbBbBbBbBbBb..
..bBbBbBbBbBbB..
..BbBbBbBbBbBb..
...bBbBbBbBbB...''', step='''
......aaaaaa....
.....aaaaaaaa...
....aaaaaaaaaa..
..HHaaieaaieaaHH
.HhHHaeeaaeeaHHh
.HhHHapaaaapaHHh
..HHHHaaaaaaHHHH
.......qoqq.....
.......qqoq.....
......oqqq......
..RRRRqoqqRRRR..
..BbBbBbBbBbBb..
..bBbBbBbBbBbB..
..BbBbBbBbBbBb..
...bBbBbBbBbB...''', sleep='''
....aaaaaaaa....
...aaaaaaaaaa...
.HHaakkaakkaaHH.
HhHHapaaaapaHHhH
..RRRRRRRRRRRR..
..BbBbBbBbBbBb..
..bBbBbBbBbBbB..
..BbBbBbBbBbBb..
...bBbBbBbBbB...'''))

P = {'a': '#fff2f8', 'b': '#f0b0d0', 'P': '#f8c8e0', 'Q': '#e888b8', 'e': '#5a2a4a', 'i': '#ffffff'}
S('ah_orchid_mantis', 'mantis', '난초 사마귀',
  '해 멈춘 아랫마을 난초 화분에 숨어 살던 사마귀입니다. 다리마다 꽃잎 같은 넓적한 잎이 돋고 배가 꽃송이처럼 동그랗게 말려 올라가서, 가만히 있으면 진짜 난초꽃인 줄 압니다.',
  'tally:해 멈춘 아랫마을 채집 200번',
  F(P, lid='a', idle='''
........aa..
.......aiea.
........aa..
.QQ....bb...
QPPQ..baQ...
QPPPaaaaQQ..
.QPPaaaa.b..
..Q.QQ.QQb..
...b..b..b..''', tail='''
....b..b.b..''', sleep='''
........aa..
.......akka.
........aa..
.QQ...bbQ...
QPPQaaaaQQ..
QPPPaaaab...
.QQQQQQQQ...'''),
  F(P, lid='a', idle='''
..........aaa..
.........aaiea.
..........aaa..
.QQ......bb....
QPPQ....baQ.Q..
QPPPQ..baaQQQ..
QPPPPaaaaa.....
.QPPaaaaa.b....
..QPaaaa..b....
..Q.QQ.QQ.QQ...
...b..b..b.b...''', tail='''
....b..b..b.b..''', sleep='''
..........aaa..
.........aakka.
..........aaa..
.QQ.....bbQQ...
QPPQ...baaQQ...
QPPPQaaaaab....
QPPPaaaaaa.....
.QQQQQQQQQQ....'''))

P = {'a': '#c06c40', 'B': '#4a7ad0', 'd': '#f0e8d0', 'K': '#3a62b0', 'H': '#d8b46a', 'W': '#ffffff', 'n': '#4a2a1c', 'p': '#f3a0a0', **EYE}
S('ah_iron_ant', 'ug_ledger_ant', '보부상 개미',
  '장부를 들고 다니던 일개미가 아예 보부상이 되어 길을 나섰습니다. 등에는 물방울무늬 보따리를 지고, 머리에는 목화송이를 매단 패랭이를 썼습니다. 식은 쇳골에서 물레터까지 오가며 물건값을 한 푼도 틀리지 않고 셈합니다.',
  'tally:교역품 팔기 50번',
  F(P, idle='''
...K.K.....n.n...
..BBKBB....HHH...
.BdBBBdB.HHHHHHH.
.BBBdBBBWaaaaaaaW
.BdBBBdB.aieaaie.
aaaaa.aa.aeeaaee.
aaaaaaaa.apaaapa.
.aaaa.aa..aaaaa..
..n.n..n.n..n....''', tail='''
...n.n..n.n..n...''', sleep='''
...K.K.....n.n...
..BBKBB....HHH...
.BdBBBdB.HHHHHHH.
.BBBdBBBWaaaaaaaW
.BdBBBdB.akkaakk.
aaaaa.aa.apaaapa.
.aaaaaaaaaaaaaa..'''),
  F(P, idle='''
...K..K........n.n...
..BBKKBB.......HHH...
.BBdBBdBB...HHHHHHHH.
.BdBBdBBd..WaaaaaaaaW
.BBdBBdBB...aieaaiea.
aaaaaaa.aa..aeeaaeea.
aaaaaaaaaaaaapaaaapa.
.aaaaaa.aa..aaaaaaa..
..aaaa......aaaaa....
..n.n..n.n...n.n.....''', tail='''
...n.n..n.n...n.n....''', sleep='''
...K..K........n.n...
..BBKKBB.......HHH...
.BBdBBdBB...HHHHHHHH.
.BdBBdBBd..WaaaaaaaaW
.BBdBBdBB...akkaakka.
aaaaaaa.aa..apaaaapa.
aaaaaaaaaaaaaaaaaaa..
.aaaaaaaaaaaaaaaaa...'''))
