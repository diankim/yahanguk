P = {'a': '#f8f6f0', 'c': '#d8d4e8', 'm': '#f4b0c8', 'g': '#e4f2ff', 'e': '#3a3a6e', 'i': '#8a8ac8', 'p': '#f3a0a0', 'n': '#8a8aa8',
     'L': '#5aae5a', 'D': '#3a8040', 'P': '#f6a0c0', 'Q': '#fde0ec', 'U': '#8ad0f0'}
S('ah_lotus_baektaek', 'baby_baektaek', '연잎 삿갓 백택',
  '물레터 저수지 둑에서 비를 만나 커다란 연잎을 삿갓처럼 쓰고 돌아온 백택입니다. 연잎 꼭대기에는 봉오리 하나가 솟아 있고, 잎 끝에서는 빗방울이 또르르 굴러떨어집니다.',
  'title:6.0 본편 14장을 마친 칭호',
  F(P, noline='gU', idle='''
........PQ....
.......PQQP...
....LLLLLLLLL.
...LLDLLLLLDLL
.g...aaaeaaa.U
ggg..aieaiea..
.....aeeaeea..
.....paanaap..
.mcaieaaammg..
mccaeeaaaam...
.ccaaaaaaaa...
.cc.cc..cc.c..''', tail='''
..cc.c.cc.c...''', sleep='''
........PQ....
.......PQQP...
....LLLLLLLLL.
...LLDLLLLLDLL
.....aaakaaa.U
.....akkakka..
.mcaapaanaap..
mccakkaaammm..
.ccaaaaaaaaa..'''),
  F(P, noline='gU', idle='''
...........PQ.....
..........PQQP....
........LLLLLLLLL.
.......LLDLLLLLDLL
g........aaaeaaa.U
..g......aieaiea..
.........aeeaeea..
.........paanaap..
m.......mmmmmm....
mm.aaaaaaaaammg...
m.aaieaaieaamm....
m.aaeeaaeeaaam....
.aaaaaaaaaaaaa....
.acaaaaaaaaaca....
.cc.cc...cc.cc....''', tail='''
.cc...cc.cc..cc...''', sleep='''
...........PQ.....
..........PQQP....
........LLLLLLLLL.
.......LLDLLLLLDLL
.........aaakaaa.U
.........akkakka..
m........paanaap..
mm.aaaaaaaammmm...
m.aakkaakkaamm....
m.aaaaaaaaaaam....
.aaaaaaaaaaaaaa...'''))

P = {'G': '#a8b0c4', 'H': '#d4dae8', 'T': '#8a92a8', 'W': '#ffffff', 'Y': '#f0c840', 'R': '#d8402e', 'm': '#ec9a3c', 'n': '#c2662a', 'p': '#ff9a8a', **EYE}
S('ah_perahera_lion', 'bj_bukcheong_lion', '행렬 코끼리 탈 사자',
  '물레터 등불 행렬에서 코끼리 탈을 덮어쓰고 앞장서는 북청사자입니다. 금박 머리띠와 붉은 덮개를 두르고 코를 흔들며 걷지만, 발치와 꼬리에 삐져나온 주황 갈기 때문에 누구나 사자인 줄 압니다.',
  'tally:물레터 나눔 잔칫상 함께하기 10번',
  F(P, lid='G', idle='''
......YYYY......
....YYRYYRYY....
..GGYYYYYYYYGG..
.GGGGGGGGGGGGGG.
GGGGieGGGGieGGGG
GHGGeeGGGGeeGGHG
GHGpGGGTTGGGpGHG
.GGGGGGTTGGGGGG.
..GG.WGTTGW.GG..
n.RYRRRTTRRRYR..
nnRYRRRRTTRRYR..
.nYYYYYYYYYYYY..
..mm.mm..mm.mm..''', tail='''
...mm.mm.mm.mm..''', sleep='''
......YYYY......
....YYRYYRYY....
..GGYYYYYYYYGG..
.GGGGGGGGGGGGGG.
GGGGkkGGGGkkGGGG
GHGpGGGTTGGGpGHG
.GGGGGGTTGGGGGG.
n.RYRWGTTGWRYR..
nnRYRRRRTTRRYR..
.nYYYYYYYYYYYY..'''),
  F(P, lid='G', idle='''
.......YYYYY.......
.....YYRYYYRYY.....
....YYYYYRYYYYY....
.GGGGGGGGGGGGGGGGG.
GGGGGGGGGGGGGGGGGGG
GHHGGieGGGGGieGGHHG
GHHGGeeGGGGGeeGGHHG
GHHGpGGGGTGGGGpGHHG
.GHGGGGGTTTGGGGGHG.
..GGGGWGTTTGWGGGG..
n.RRYRRRRTTRRRYRR..
nnRRYRRRRRTTRRYRR..
.nYYYYYYYYYYYYYYY..
..mm.mm.....mm.mm..''', tail='''
...mm.mm...mm.mm...''', sleep='''
.......YYYYY.......
.....YYRYYYRYY.....
....YYYYYRYYYYY....
.GGGGGGGGGGGGGGGGG.
GGGGGkkGGGGGkkGGGGG
GHHGpGGGGTGGGGpGHHG
GHHGGGGGTTTGGGGGHHG
.GGGGGWGTTTGWGGGGG.
n.RRYRRRRTTRRRYRR..
nnRRYRRRRRTTRRYRR..
.nYYYYYYYYYYYYYYYY.'''))

P = {'n': '#3a343e', 'm': '#cca27a', 'o': '#1a1416', 'w': '#f4f0e6', 'S': '#d8b46a', 'T': '#a8803a', 'B': '#8a5a32', 'U': '#c08a4a', 'F': '#7ab0d0', 'e': '#0c0a0c', 'i': '#ffffff', 'p': '#f3a0a0'}
S('ah_moonstone_bear', 'ug_lantern_bear', '도롱이 반달곰',
  '아홉물굽이 저수지에서 고기잡이하는 어른들을 따라다니다 도롱이와 삿갓을 얻어 걸친 반달곰입니다. 등롱 대신 물고기 바구니를 들었는데, 바구니에서 꼬리가 삐져나올 때마다 자랑스럽게 가슴을 폅니다.',
  'ug:6.0 무용담 교환',
  F(P, lid='n', idle='''
......SS........
.....STTS.......
...SSSSSSSS.....
SSSSSSSSSSSSSS..
nnnnnnnnnnnnn...
nniennnnnienn...
nneennnnneenn...
npnnmmommnnpn...
.nnnmmmmmnnn....
.SSnnnnnnnSS.FF.
SSSwnnnnnwSSS.F.
SSSSwnnnwSSSSBBB
STSSSwnwSSSTSBUB
STSTSSwSSTSTSBBB
..nnn...nnn.....''', tail='''
...nnn.nnn......''', sleep='''
......SS........
.....STTS.......
...SSSSSSSS.....
SSSSSSSSSSSSSS..
nnnnnnnnnnnnn...
nnkknnnnnkknn...
npnnmmommnnpn...
.nnnmmmmmnnn....
.SSnnnnnnnSS.FF.
SSSwnnnnnwSSS.F.
SSSSwnnnwSSSSBBB
STSSSwnwSSSTSBUB
STSTSSwSSTSTSBBB'''),
  F(P, lid='n', idle='''
.......SSS.........
......STTTS........
....SSSSSSSSS......
..SSSSSSSSSSSSS....
SSSSSSSSSSSSSSSSS..
nnnnnnnnnnnnnnnnn..
nnniennnnnnniennn..
nnneennnnnnneennn..
nnpnnnmmommnnnpnn..
.nnnnmmmmmmmnnnn...
..SSnnnnnnnnnSS..FF
.SSSnwnnnnnwnSSS..F
SSSSSnwnnnwnSSSSBBB
STSSSSnwnwnSSSSTBUB
SSTSTSSnwnSSTSTSBUB
STSTSTSSwSSTSTSTBBB
...nnnn...nnnn.....''', tail='''
..nnnn.....nnnn....''', sleep='''
.......SSS.........
......STTTS........
....SSSSSSSSS......
..SSSSSSSSSSSSS....
SSSSSSSSSSSSSSSSS..
nnnnnnnnnnnnnnnnn..
nnnkknnnnnnnkknnn..
nnpnnnmmommnnnpnn..
.nnnnmmmmmmmnnnn...
..SSnnnnnnnnnSS..FF
.SSSnwnnnnnwnSSS..F
SSSSSnwnnnwnSSSSBBB
STSSSSnwnwnSSSSTBUB
SSTSTSSnwnSSTSTSBUB
STSTSTSSwSSTSTSTBBB'''))

P = {'a': '#f8fafe', 'b': '#c9d6ea', 'c': '#3a3440', 'H': '#8ab8e8', 'h': '#f6b0c8', 'S': '#f08aa8', 'M': '#e05a5a', 'n': '#f08a2c', 't': '#8a5a36', 'e': '#2a2830', 'i': '#ffffff', 'p': '#f6a6c0'}
S('ah_sand_snowman', 'nm_snow_baby', '토끼 털모자 눈사람',
  '눈 오는 날 동네 아이들이 털실 토끼 모자를 씌워 준 꼬마 눈사람입니다. 기다란 토끼 귀가 달린 모자에 분홍 목도리를 칭칭 감고, 나뭇가지 팔 끝에는 빨간 벙어리장갑까지 꼈습니다. 귀가 하도 길어서 늘 실제보다 키가 커 보입니다.',
  'tally:설한 날씨에 탐색 100번',
  F(P, idle='''
..HH.....HH..
..HhH...HhH..
..HhH...HhH..
..HHHHHHHHH..
.HHHHHHHHHHH.
HHaaaaaaaaaHH
HaaieaaaieaaH
HaaeeanaeeaaH
.apaaaaaaapa.
..SSSSSSSSS..
MtaaSaaaaaatM
..aaSaaaaaa..
..aaaaaaaab..
...bbbbbbb...''', step='''
..HH.....HH..
..HhH...HhH..
..HhH...HhH..
..HHHHHHHHH..
.HHHHHHHHHHH.
HHaaaaaaaaaHH
HaaieaaaieaaH
HaaeeanaeeaaH
.apaaaaaaapa.
M.SSSSSSSSS.M
.taaSaaaaaat.
..aaSaaaaaa..
..aaaaaaaab..
...bbbbbbb...''', sleep='''
..HH.....HH..
..HhH...HhH..
..HhH...HhH..
..HHHHHHHHH..
.HHHHHHHHHHH.
HHaaaaaaaaaHH
HaakkaaakkaaH
.apaaannaapa.
..SSSSSSSSS..
MtaaSaaaaaatM
..aaaaaaaab..
...bbbbbbb...'''),
  F(P, idle='''
...HH.....HH....
...HhH...HhH....
...HhH...HhH....
...HHHHHHHHH....
..HHHHHHHHHHH...
.HHHHHHHHHHHHH..
.HHaaaaaaaaaHH..
.HaaieaaaieaaH..
.HaaeeanaeeaaH..
..apaaaaaaaapa..
...SSSSSSSSSS...
MtaaaSaaaaaaaatM
.aaaaSaaacaaaab.
.aaaaaaaaaaaaab.
.aaaaaaaacaaaab.
..aaaaaaaaaaab..
...bbbbbbbbbb...''', step='''
...HH.....HH....
...HhH...HhH....
...HhH...HhH....
...HHHHHHHHH....
..HHHHHHHHHHH...
.HHHHHHHHHHHHH..
.HHaaaaaaaaaHH..
.HaaieaaaieaaH..
.HaaeeanaeeaaH..
..apaaaaaaaapa..
M..SSSSSSSSSS..M
.taaaSaaaaaaaat.
.aaaaSaaacaaaab.
.aaaaaaaaaaaaab.
.aaaaaaaacaaaab.
..aaaaaaaaaaab..
...bbbbbbbbbb...''', sleep='''
...HH.....HH....
...HhH...HhH....
...HhH...HhH....
...HHHHHHHHH....
..HHHHHHHHHHH...
.HHHHHHHHHHHHH..
.HHaaaaaaaaaHH..
.HaakkaaakkaaH..
..apaaannnaapa..
...SSSSSSSSSS...
MtaaaSaaaaaaaatM
.aaaaaaaacaaaab.
..aaaaaaaaaaab..
...bbbbbbbbbb...'''))

P = {'H': '#3e3858', 'h': '#6a5e8a', 'a': '#f3c6cf', 'R': '#e0403c', 'b': '#c8b8d8', 'c': '#f4eefc', 'w': '#e8e4f0', 'p': '#f47a92', **EYE}
S('ah_sapphire_wolf', 'bj_rose_wolf', '복면 야행 늑대',
  '정청 야간 순찰을 흉내 내다 아예 검은 복면과 야행복을 차려입은 연홍빛 늑대입니다. 눈가만 빠끔히 내놓고 붉은 목도리 자락을 휘날리며 살금살금 걷지만, 복슬복슬한 꼬리는 숨길 줄을 모릅니다.',
  'tally:기척 숨기기 성공 100번',
  F(P, lid='a', idle='''
........H.....H.
........HH...HH.
........HhHHHhH.
.......HHHHHHHHH
.......HaieaieaH
RR.....HaeeaeeaH
.RRR....HpHHHpH.
...RRRRRRRRRRR..
.cb.....HHHHH...
cbbHHHHHHHHHH...
.bbHHHHHHHHHH...
..HHHHHHHHHHH...
..ww.w....w.ww..''', tail='''
...ww.w..w.ww...''', sleep='''
........H.....H.
........HH...HH.
........HhHHHhH.
.......HHHHHHHHH
RR.....HakkakkaH
.RRR....HpHHHpH.
...RRRRRRRRRRR..
.cb.....HHHHH...
cbbHHHHHHHHHHH..
.bbHHHHHHHHHHH..'''),
  F(P, lid='a', idle='''
...........H.....H.
...........HH...HH.
...........HhHHHhH.
..........HHHHHHHHH
..........HaieaieaH
RR........HaeeaeeaH
.RRR.......HpHHHpH.
...RRRRRRRRRRRRRR..
.cb.......HHHHHHH..
cbbb...HHHHHHHHHH..
.bbbHHHHHHHHHHHHH..
..bbHHHHHHHHHHHHH..
...HHHHHHHHHHHHHH..
...HH.HH....HH.HH..
...ww.ww....ww.ww..''', tail='''
....HH.HH..HH.HH...
...ww...ww.ww..ww..''', sleep='''
...........H.....H.
...........HH...HH.
...........HhHHHhH.
..........HHHHHHHHH
RR........HakkakkaH
.RRR.......HpHHHpH.
...RRRRRRRRRRRRRR..
.cb.......HHHHHHH..
cbbbHHHHHHHHHHHHH..
.bbbHHHHHHHHHHHHH..
..bbHHHHHHHHHHHHH..'''))

P = {'a': '#2e6a72', 'h': '#4a8e94', 'w': '#a8e0e0', 'u': '#9adcf0', 'b': '#5ab0d0', 't': '#2a7aa0', 'L': '#5aae5a', 'D': '#3a7a3a', 'l': '#6ab88a', 'e': '#e8f8f8', 'i': '#ffffff', 'p': '#f0a0b8'}
S('ah_ninewater_tadpole', 'ug_ink_tadpole', '뒷다리 난 갈래물 올챙이',
  '아홉 갈래 물길을 하나씩 다 헤엄쳐 보는 사이 뒷다리가 쏙 돋아난 올챙이입니다. 먹빛이던 몸은 맑은 물빛으로 바뀌었고, 해가 따가우면 연잎 한 장을 모자처럼 머리에 얹고 다닙니다.',
  'tally:아홉물굽이 낚시터 낚시 300번',
  F(P, lid='a', idle='''
...........D...
.........LLLLL.
.......LLLLLLLL
.......aahwaaa.
......ahwaaaaaa
......awaieaaie
......aaaeeaaee
..ubtahpaaaaapa
tuubtaaaaaaaaaa
..ubt.aaaaaaaa.
.......l....l..
......ll...ll..''', step='''
...........D...
.........LLLLL.
.......LLLLLLLL
.......aahwaaa.
......ahwaaaaaa
......awaieaaie
..ubt.aaaeeaaee
tuubtahpaaaaapa
..ubtaaaaaaaaaa
......aaaaaaaa.
......l....l...
.....ll...ll...''', sleep='''
...........D...
.........LLLLL.
.......LLLLLLLL
.......aahwaaa.
......ahwaaaaaa
......awaakkaak
..ubtahpaaaaapa
tuubtaaaaaaaaaa
..ubt.aaaaaaaa.
......ll...ll..'''),
  F(P, lid='a', idle='''
...............D...
............LLLLLL.
..........LLLLLLLLL
.........LLLLLLLLLL
..........aahwwaaa.
.........ahwaaaaaaa
.........awaaaaaaaa
.........aaaieaaaie
.........aaaeeaaaee
....ubt.ahpaaaaaapa
..ubbbttaaaaaaaaaaa
tubbbttaaaaaaaaaaa.
..ubbbt.aaaaaaaaaa.
....ubt...l.....l..
.........ll....ll..''', step='''
...............D...
............LLLLLL.
..........LLLLLLLLL
.........LLLLLLLLLL
..........aahwwaaa.
.........ahwaaaaaaa
.........awaaaaaaaa
.........aaaieaaaie
....ubt..aaaeeaaaee
..ubbbt.ahpaaaaaapa
tubbbttaaaaaaaaaaaa
..ubbbtaaaaaaaaaaa.
....ubt.aaaaaaaaaa.
.........l.....l...
........ll....ll...''', sleep='''
...............D...
............LLLLLL.
..........LLLLLLLLL
.........LLLLLLLLLL
..........aahwwaaa.
.........ahwaaaaaaa
.........awaaaaaaaa
.........aaakkaaakk
....ubt.ahpaaaaaapa
..ubbbttaaaaaaaaaaa
tubbbttaaaaaaaaaaa.
..ubbbt.aaaaaaaaaa.
.........ll....ll..'''))
