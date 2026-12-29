SKINS = []
EYE = {'e': '#2a1a14', 'i': '#ffffff'}

def F(pal, idle, sleep, step=None, tail=None, **kw):
    d = dict(pal=dict(pal), idle=idle, sleep=sleep, **kw)
    if step is not None: d['step'] = step
    else: d['step_tail'] = tail
    return d

def S(key, pet, name, desc, how, baby, adult):
    SKINS.append(dict(key=key, pet=pet, name=name, desc=desc, how=how, baby=baby, adult=adult))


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

P = {'c': '#fbf4ea', 'J': '#2a2430', 'Y': '#f0c840', 'R': '#e04050', 'B': '#4a7ad8', 'G': '#3a9a6a', 'r': '#d83a4a', 'O': '#f08a3a', 'f': '#f0a43c', **EYE}
S('ah_blue_mandarin', 'bj_mandarin_duck', '혼례 원앙',
  '물레터에서 두 세계 사람이 처음 혼례를 올리던 날, 꽃가마 앞을 걸었던 원앙입니다. 족두리를 쓰고 볼에 연지곤지를 찍었으며, 날개깃 대신 색동 소매를 펄럭이며 뒤뚱뒤뚱 걷습니다.',
  'quest:6.0 보조 퀘스트(물레터)',
  F(P, lid='c', idle='''
......Y..Y......
......JYJYJ.....
.....JJJJJJJ....
..YYJJcccieccc..
....JJccceeccOO.
.....JccRccccc..
.....JJGGGcc....
.RYB.GGGGGGG....
RRYBBGGGGGGGG...
.RYBGGGGGGGG....
...rrrrrrrrrr...
....YYYYYYYY....
.....f....f.....''', tail='''
......f.f.......''', sleep='''
......Y..Y......
......JYJYJ.....
.....JJJJJJJ....
..YYJJcccccccc..
....JJccckkccOO.
.....JccRccccc..
.RYB.JJGGGcc....
RRYBBGGGGGGGG...
.RYBGGGGGGGG....
...rrrrrrrrrr...
....YYYYYYYY....'''),
  F(P, lid='c', idle='''
........Y..Y..Y.....
........JYJYJYJ.....
.......JJJJJJJJJ....
......JJJJJJJJJJJ...
...YYYJJccccieccc...
......JJcccceecccOO.
.......JcccRccccc...
........JJGGGccc....
..RYBY..GGGGGGGG....
.RRYBYGGGGGGGGGG....
RRRYBYGGGGGGGGGG....
.RRYBYGGGGGGGGG.....
...rrrrrrrrrrrrr....
....rrrrrrrrrrr.....
.....YYYYYYYYYY.....
.......f...f........''', tail='''
......f.....f.......''', sleep='''
........Y..Y..Y.....
........JYJYJYJ.....
.......JJJJJJJJJ....
......JJJJJJJJJJJ...
...YYYJJccccccccc...
......JJcccckkcccOO.
.......JcccRccccc...
..RYBY..JJGGGccc....
.RRYBYGGGGGGGGGG....
RRRYBYGGGGGGGGGG....
.RRYBYGGGGGGGGG.....
...rrrrrrrrrrrrr....
....YYYYYYYYYYY.....'''))

P = {'n': '#2e3044', 'w': '#f6f6f0', 'y': '#f0b040', 'J': '#1e1a24', 'j': '#4a4458', 'c': '#e2eaf2', 'd': '#b8c6d6', 'R': '#4a6ad0', 'p': '#f3a0a0', **EYE}
S('ah_goldline_penguin', 'ug_go_penguin', '갓 쓴 선비 펭귄',
  '바둑을 두다 말고 선비 차림을 해 본 펭귄입니다. 챙 넓은 검은 갓을 쓰고 옅은 도포에 술띠를 맸는데, 소매가 길어 날개를 퍼덕일 때마다 소매만 펄럭입니다.',
  'ug:6.0 무용담 교환',
  F(P, lid='w', idle='''
.....JJJJ.....
.....JjjJ.....
JJJJJJJJJJJJJJ
...nnnnnnnn...
..nnwwnnwwnn..
..nwiewwiewn..
..nweewweewn..
..npwwyywwpn..
.nnccccccccnn.
ccnccccccccncc
ccncRRRRRRcncc
.nncccdccccnn.
..ncccdccccn..
...yy....yy...''', tail='''
..yy......yy..''', sleep='''
.....JJJJ.....
.....JjjJ.....
JJJJJJJJJJJJJJ
...nnnnnnnn...
..nnwwnnwwnn..
..nwkkwwkkwn..
..npwwyywwpn..
.nnccccccccnn.
ccncRRRRRRcncc
.nncccdccccnn.
..nnnnnnnnnn..'''),
  F(P, lid='w', idle='''
......JJJJ......
......JjjJ......
......JjjJ......
JJJJJJJJJJJJJJJJ
...nnnnnnnnnn...
..nnnwwnnwwnnn..
..nnwwwwwwwwnn..
..nwwiewwiewwn..
..nwweewweewwn..
..nwpwwyywwpwn..
.nnnccccccccnnn.
ccnccccccccccncc
ccncccccdccccncc
ccncRRRRRRRRcncc
.nnccccdcccccnn.
..ncccccdccccn..
...yy......yy...''', tail='''
..yy........yy..''', sleep='''
......JJJJ......
......JjjJ......
......JjjJ......
JJJJJJJJJJJJJJJJ
...nnnnnnnnnn...
..nnnwwnnwwnnn..
..nnwwwwwwwwnn..
..nwwkkwwkkwwn..
..nwpwwyywwpwn..
.nnnccccccccnnn.
ccnccccccccccncc
ccncRRRRRRRRcncc
.nnccccdcccccnn.
..nnnnnnnnnnnn..'''))

P = {'X': '#8a5a32', 'z': '#d8c8a8', 'J': '#2a2028', 'a': '#ecc49a', 'm': '#c0504a', 'R': '#e8505a', 'Y': '#f0c840', 'B': '#4a8ad8', 'G': '#4aa060', 'c': '#f6f0e0', 'r': '#c83a4a', 'l': '#94643a', 'e': '#3a2414', 'i': '#f6e6c8'}
S('ah_ebony_doll', 'wooden_doll', '줄 매단 꼭두각시',
  '물레터 장날 인형극 무대에서 뛰쳐나온 목각 인형 정령입니다. 까만 단발머리에 연지를 찍고 색동 소매를 차려입었는데, 손발에 매단 줄을 끊지 못해 나무 막대를 늘 머리 위에 달고 다닙니다.',
  'craft:11단계 목공 가구를 처음 만들기',
  F(P, noline='z', idle='''
XXXXXXXXXXX
z...z.z...z
z..JJJJJ..z
z.JJJJJJJ.z
z.JaieaieJz
z.JaeeaeeJz
z..RaamaR.z
z...ccc...z
aRYBGcGBYRa
...GGGGG...
...rrrrr...
...ll.ll...''', tail='''
..ll...ll..''', sleep='''
XXXXXXXXXXX
z...z.z...z
z..JJJJJ..z
z.JJJJJJJ.z
z.JakkakkJz
z..RaamaR.z
a...ccc...a
.RYBGGGBYR.
..rrrrrrr..
.ll.....ll.'''),
  F(P, noline='z', idle='''
XXXXXXXXXXXXX
z....z.z....z
z...JJJJJ...z
z..JJJJJJJ..z
z.JJJJJJJJJ.z
z.JaieaaieJ.z
z.JaeeaaeeJ.z
z..RaamaaR..z
z...ccccc...z
aRYBGGcGGBYRa
....GGGGG....
...rrrrrrr...
...rrrrrrr...
....ll.ll....
....ll.ll....''', tail='''
...ll...ll...
..ll.....ll..''', sleep='''
XXXXXXXXXXXXX
z....z.z....z
z...JJJJJ...z
z..JJJJJJJ..z
z.JJJJJJJJJ.z
z.JakkaakkJ.z
z..RaamaaR..z
a...ccccc...a
.RYBGGcGGBYR.
...rrrrrrr...
.lllrrrrrlll.'''))

P = {'a': '#aaa69e', 'd': '#7e7a72', 'D': '#8c887f', 'h': '#5e5a54', 'g': '#76726b', 'n': '#c4c0b6', 'm': '#5a4a44', 'p': '#e8909a', **EYE}
S('ah_twofold_jangseung', 'little_jangseung', '돌하르방 장승',
  '쌍둥이섬 바닷가 돌무지에서 깨어난 꼬마 장승입니다. 나무 대신 구멍 숭숭한 검은 돌로 몸이 바뀌었고, 둥근 벙거지에 커다란 주먹코를 하고 두 손을 배 위에 얌전히 포개고 섰습니다.',
  'twin:쌍둥이섬 첫 소환작 처치',
  F(P, idle='''
...hhh...
..hhhhh..
.hhhghhh.
hhhhhhhhh
.aieaiea.
.aeeaeea.
.paanaap.
.aannnaa.
.adaamaa.
.DDDDDaa.
.aadaaaa.
.aaDDDDD.
..a...a..''', tail='''
...a.a...''', sleep='''
...hhh...
..hhhhh..
.hhhghhh.
hhhhhhhhh
.akkakka.
.paanaap.
.aannnaa.
.DDDDDaa.
.aadaaaa.
aaaDDDDDa
aaaaaaaaa'''),
  F(P, idle='''
....hhh....
..hhhhhhh..
.hhhhghhhh.
.hhhhhhhhh.
hhhhhhhhhhh
.aaieaieaa.
.aaeeaeeaa.
.apaanaapa.
.aaannnaaa.
.adaamaada.
.DDDDDDaaa.
.aadaaadaa.
.aaaDDDDDD.
..aaaaaaa..
..aa...aa..''', tail='''
...aa.aa...''', sleep='''
....hhh....
..hhhhhhh..
.hhhhghhhh.
.hhhhhhhhh.
hhhhhhhhhhh
.aakkakkaa.
.apaanaapa.
.aaannnaaa.
.DDDDDDaaa.
.aadaaadaa.
aaaaDDDDDDa
aaaaaaaaaaa'''))

P = {'a': '#d8955a', 'c': '#fff2d8', 'T': '#c07840', 'w': '#f0c890', 'C': '#8a5a32', 'B': '#b07a4a', 's': '#6a4a2a', 'n': '#5a3424', 'p': '#ff9a8a', **EYE}
S('ah_moss_marten', 'bj_pink_marten', '도토리 담비',
  '뿌리물 굽이 보리수 아래에서 다람쥐들과 어울리다 다람쥐 흉내를 내기 시작한 담비입니다. 도토리 깍정이를 모자처럼 쓰고, 꼬리를 동그랗게 말아 올려 다람쥐인 척하지만 몸이 너무 길어 금방 들킵니다.',
  'tally:뿌리물 굽이 채집 300번',
  F(P, idle='''
.TTT........s..
TwwwT...aCCCCCa
TwTTwT..CBCBCBC
TwT.TT..aieaiea
TwwTTT..aeeaeea
.TwwTT..pacncap
..TTTTaaacccca.
...TTaaaaccca..
....aaaaaaaaa..
....aa.a..a.aa.''', tail='''
...aa.a....a.aa''', sleep='''
.TTT........s..
TwwwT...aCCCCCa
TwTTwT..CBCBCBC
TwT.TT..akkakka
TwwTTTaapacncap
.TwwTTaaaaccca.
..TTTTTTaaaaa..'''),
  F(P, idle='''
..TTT..........s..
.TwwwT.....aCCCCCa
TwTTTwT....CBCBCBC
TwT..TT....aieaiea
TwT.wTT....aeeaeea
TwwwTTT....pacncap
.TTTTT....aaacccca
..TTTT.aaaaaaccca.
...TTaaaaaaaaaaaa.
....aaaaaaaaaaaaa.
....aa.aa....aa.aa''', tail='''
...aa.aa......aa.a''', sleep='''
..TTT..........s..
.TwwwT.....aCCCCCa
TwTTTwT....CBCBCBC
TwT..TT....akkakka
TwT.wTT....pacncap
TwwwTTaaaaaaaccca.
.TTTTTaaaaaaaaaaa.
..TTTTaaaaaaaaaa..'''))

P = {'a': '#4c4a54', 'h': '#7c7a88', 'o': '#2e2c34', 'd': '#1a141c', 'B': '#3a3840', 'b': '#5c5a66', 'W': '#eef2f6', 'e': '#ffd46a', 'i': '#fff6d0'}
S('ah_bronze_helm', 'empty_helm', '가마솥 정령',
  '식은 쇳골 부엌 터에 남은 무쇠 가마솥에 깃든 정령입니다. 빈 투구 정령과 같은 넋이라 텅 빈 속이 편하다는데, 솥뚜껑을 살짝 들어 올리고 그 틈으로 노란 눈만 빛내며 밖을 내다봅니다. 머리에서는 늘 따뜻한 김이 피어오릅니다.',
  'tally:식은 쇳골 요리 100번',
  F(P, lid='d', noline='W', idle='''
..W.....W..
...W...W...
.....o.....
...ahaaa...
.aaaaaaaaa.
..dieddie..
bbbbbbbbbbb
.BBBBBBBBB.
.BhBBBBBBB.
..BBBBBBB..
..b.....b..''', tail='''
...b...b...''', sleep='''
.....o.....
...ahaaa...
.aaaaaaaaa.
..dkkddkk..
bbbbbbbbbbb
.BBBBBBBBB.
.BhBBBBBBB.
..BBBBBBB..'''),
  F(P, lid='d', noline='W', idle='''
...W......W...
....W....W....
...W......W...
......oo......
....ahaaaa....
..aahaaaaaaa..
.aaaaaaaaaaaa.
..ddieddiedd..
bbbbbbbbbbbbbb
.BBBBBBBBBBBB.
.BhBBBBBBBBBB.
.BhBBBBBBBBBB.
..BBBBBBBBBB..
..bb......bb..''', tail='''
...bb....bb...''', sleep='''
......oo......
....ahaaaa....
..aahaaaaaaa..
.aaaaaaaaaaaa.
..ddkkddkkdd..
bbbbbbbbbbbbbb
.BBBBBBBBBBBB.
.BhBBBBBBBBBB.
.BhBBBBBBBBBB.
..BBBBBBBBBB..'''))

P = {'a': '#5a7a8a', 'h': '#a8c4cc', 'r': '#3e5a68', 'c': '#4a6878', 't': '#2e4450', 'n': '#2e4450', 'C': '#f0708a', 'q': '#ffb0c0', 'G': '#5ab06a', 'w': '#f4ece0', 'p': '#f3a0a0', **EYE}
S('ah_obsidian_horseshoe', 'bj_horseshoe_crab', '산호 투구게',
  '너울끝섬 앞바다 산호밭에서 너무 오래 졸다가 등딱지 위에 산호가 자라 버린 투구게입니다. 분홍 산호 가지 사이로 해초가 하늘거리고 작은 조개껍데기도 붙어 있어서, 걸어 다니는 바닷속 정원 같습니다.',
  'tally:너울끝섬 낚시 200번',
  F(P, idle='''
........C....C....
.......CqC..CqC...
........CC.CC.G...
.........hhrrhhG..
.......hhaarraahh.
......hawaarraawah
...n..haiearraieah
...ccchaeearraeeah
tttccchpaaarraaaph
....cchhhhhhhhhhhh
.......n.n.n.n.n..''', tail='''
......n.n.n.n.n...''', sleep='''
........C....C....
.......CqC..CqC...
........CC.CC.G...
.........hhrrhhG..
.......hhaarraahh.
......hawaarraawah
...n..haaaarraaaah
...ccchakkarrakkah
tttccchpaaarraaaph
....cchhhhhhhhhhhh'''),
  F(P, idle='''
............C.....C...
...........CqC...CqC..
..........C.CC..CC.C..
...........GCC.CC.....
...........Ghhrrhh....
..........hhaarraahh..
.........haaaarraaaah.
........hawaaarraawaah
...nn...haieaarraaieah
...ccccchaeeaarraaeeah
ttttcccchapaaarraaapah
....cccchhhhhhhhhhhhhh
..........n.n.n.n.n...''', tail='''
.........n.n.n.n.n....''', sleep='''
............C.....C...
...........CqC...CqC..
..........C.CC..CC.C..
...........GCC.CC.....
...........Ghhrrhh....
..........hhaarraahh..
.........haaaarraaaah.
........hawaaarraawaah
...nn...haaaaarraaaaah
...ccccchakkaarraakkah
ttttcccchapaaarraaapah
....cccchhhhhhhhhhhhhh'''))

P = {'a': '#3a7ad8', 'b': '#2a58a8', 'c': '#f2e2a4', 'h': '#f0c850', 'f': '#7ad8e8', 'w': '#f2e2a4', 'G': '#4a4a5a', 'g': '#a8e8ff', 'R': '#f05a5a', 'W': '#ffffff', 'n': '#1e3a78', 'p': '#f3a0a0', **EYE}
S('ah_ninewater_dragon', 'little_cheongryong', '튜브 탄 꼬마 청룡',
  '물의 신령이라면서 헤엄은 서툴러서, 물레터 저수지에 갈 때마다 줄무늬 튜브를 허리에 끼고 가는 꼬마 청룡입니다. 이마에는 물안경을 척 걸쳤는데, 정작 물에 들어가면 눈을 꼭 감아 버립니다.',
  'tally:아홉물굽이 낚시터 낚시 150번',
  F(P, idle='''
.....h.h.h.h..
......haaah...
.....GgGGgGG..
.....aieaiea..
.f...aeeaeea..
af..wpacncap..
.RRWWRRWWRRWW.
RRWWRRWWRRWWRR
..aaaaacca....
....aa..aa....''', tail='''
...aa..aa.....''', sleep='''
.....h.h.h.h..
......haaah...
.....GgGGgGG..
.f...akkakka..
af..wpacncap..
.RRWWRRWWRRWW.
RRWWRRWWRRWWRR
..aaaaaaaaa...'''),
  F(P, idle='''
.........h.h.h.h..
..........haaah...
.........GgGGgGG..
........faieaiea..
.......ffaeeaeea..
.......ffpacncap..
......ffaaacccaw..
..f..ffaaaccccw...
.faf.faaaccccc....
fabaRRWWRRWWRRWW..
fabRRWWRRWWRRWWRR.
fab..ab.aacca.....
.fabba..aa..aa....
..bb...bbb..bbb...''', tail='''
.fabba.aa...aa....
..bb..bbb...bbb...''', sleep='''
.........h.h.h.h..
..........haaah...
.........GgGGgGG..
........fakkakka..
.......ffpacncap..
...f..ffaaacccaw..
..faf.faaaccccw...
.fabaRRWWRRWWRRWW.
fab.RRWWRRWWRRWWRR
.fabbaaaaaaaaaa...'''))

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
  '구름 위에서 낮잠을 자다가 털이 솜구름처럼 몽실몽실 부풀고 귀까지 축 늘어진 강아지입니다. 등에 붙은 작은 날개로 파닥파닥 날아오르지만, 오래 날지는 못하고 금방 품에 안기러 내려옵니다.',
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

P = {'a': '#8ac8e8', 'H': '#4a86c8', 'h': '#f0d060', 'o': '#c8e4fa', 'r': '#e05a6a', 'R': '#a8703a', 'B': '#c8904a', 'b': '#8a5a2a', 'p': '#f3a0a0', **EYE}
S('ah_sapphire_bead_snake', 'ug_bead_snake', '바구니 춤 뱀',
  '물레터 장터 피리 소리에 홀려 버들 바구니 속에 들어가 살게 된 주판알 꼬마 뱀입니다. 피리만 불면 바구니에서 쏙 올라와 구슬 목을 살랑살랑 흔들며 춤을 추는데, 동글동글한 얼굴 때문에 무섭기보다 귀엽습니다. 몸통 구슬은 저수지 바닥의 푸른 돌로 바뀌었습니다.',
  'tally:물레터 상점에서 물건 사기 50번',
  F(P, idle='''
.....aaha.....
....aaaaaa....
...aieaaiea...
...aeeaaeea...
...apaaaapa...
....aaraaa....
......HHH.....
......ooo.....
.....HHH......
....ooo.......
....HHH.......
.....ooo......
..RRRRHHHRRR..
..BbBbBbBbBb..
..bBbBbBbBbB..
..BbBbBbBbBb..
...bBbBbBbB...''', step='''
......aaha....
.....aaaaaa...
....aieaaiea..
....aeeaaeea..
....apaaaapa..
.....aaraaa...
.......HHH....
......ooo.....
.....HHH......
.....ooo......
....HHH.......
....ooo.......
..RRRRHHHRRR..
..BbBbBbBbBb..
..bBbBbBbBbB..
..BbBbBbBbBb..
...bBbBbBbB...''', sleep='''
.....aaha.....
....aaaaaa....
...akkaakka...
...apaaaapa...
..RRRaaaaRRR..
..BbBbBbBbBb..
..bBbBbBbBbB..
..BbBbBbBbBb..
...bBbBbBbB...'''),
  F(P, idle='''
......aahha.....
.....aaaaaaa....
....aaaaaaaaa...
....aieaaaiea...
....aeeaaaeea...
....apaaaaapa...
.....aaaraaa....
.......HHHH.....
.......oooo.....
......HHHH......
.....oooo.......
.....HHHH.......
.....oooo.......
......HHHH......
......oooo......
..RRRRRHHHHRRR..
..BbBbBbBbBbBb..
..bBbBbBbBbBbB..
..BbBbBbBbBbBb..
...bBbBbBbBbB...''', step='''
.......aahha....
......aaaaaaa...
.....aaaaaaaaa..
.....aieaaaiea..
.....aeeaaaeea..
.....apaaaaapa..
......aaaraaa...
........HHHH....
.......oooo.....
......HHHH......
......oooo......
.....HHHH.......
.....oooo.......
.....HHHH.......
......oooo......
..RRRRRHHHHRRR..
..BbBbBbBbBbBb..
..bBbBbBbBbBbB..
..BbBbBbBbBbBb..
...bBbBbBbBbB...''', sleep='''
......aahha.....
.....aaaaaaa....
....aaaaaaaaa...
....akkaaakka...
....apaaaaapa...
..RRRaaaaaaaRR..
..BbBbBbBbBbBb..
..bBbBbBbBbBbB..
..BbBbBbBbBbBb..
...bBbBbBbBbB...'''))

P = {'a': '#fde6f0', 'b': '#e8a0c2', 'c': '#c45a8c', 'Q': '#f6b8d6', 'g': '#f0d860', 'p': '#ff8ab4', 'k': '#3e1c38', **EYE}
MANTIS_ADULT = F(P, noline='g', idle='''
...........g.....
..........QgQ....
..........aaa....
.........aaiea...
..........aaa....
.........bb......
........babQb....
.......babQQb....
....aaaaab.......
..aaaaaaaa.......
QaaaaaaaaQb......
QQb.bQb.bQb......''', step='''
...........g.....
..........QgQ....
..........aaa....
.........aaiea...
..........aaa....
.........bb......
........babQb....
.......babQQb....
....aaaaab.......
..aaaaaaaa.......
QaaaaaaaaQb......
.QQb.b.Qb.b......''', sleep='''
...........g.....
..........QgQ....
..........aaa....
.........aakka...
..........aaa....
....aaaaabbbQ....
..aaaaaaaabQQ....
QaaaaaaaaabQ.....
QQbbbbbbbbb......''')
MANTIS_BABY = F(P, noline='g', idle='''
........g...
.......QgQ..
.......aa...
......aiea..
.......aa...
......bb....
.....babQ...
..aaaaab.Q..
QaaaaaaQb...
QQb.bQ.b....''', step='''
........g...
.......QgQ..
.......aa...
......aiea..
.......aa...
......bb....
.....babQ...
..aaaaab.Q..
QaaaaaaQb...
.QQb.b.Qb...''', sleep='''
........g...
.......QgQ..
.......aa...
......akka..
.......aa...
..aaaaabbQ..
QaaaaaaabQ..
QQbbbbbbb...''')
MANTIS_A_ADULT = F(P, noline='c', idle='''
...........c....c...
............c..c....
..........ieaaaaie..
..........eeaaaaee..
..........paaaaaap..
...........aaaaaa...
............aaaa....
............bab.....
...........bab.cc...
..........bab.c.Qc..
.QQ.....aabb..QQ.c..
QgQaaaaaaabb........
.QQaaaaaaab.........
...aaaaaaa..........
...b.Q.b..b.Q.......
...b...b..b.........''', step='''
...........c....c...
............c..c....
..........ieaaaaie..
..........eeaaaaee..
..........paaaaaap..
...........aaaaaa...
............aaaa....
............bab.....
...........bab.cc...
..........bab.c.Qc..
.QQ.....aabb..QQ.c..
QgQaaaaaaabb........
.QQaaaaaaab.........
...aaaaaaa..........
....bQ.b..b..Q......
....b..b...b........''', sleep='''
....................
...........c....c...
............c..c....
..........kkaaaakk..
..........paaaaaap..
...........aaaaaa...
.QQ.....aabaaaa.cc..
QgQaaaaaaabb..QQc...
.QQaaaaaaaaaaaQ.....
..bbbbbbbbbbbb......''')
MANTIS_A_BABY = F(P, noline='c', idle='''
........c...c..
.........c.c...
.......ieaaaie.
.......eeaaaee.
.......paaaaap.
........aaaaa..
.........aaa...
.........bab...
........bab.cc.
.QQ...aabb.QQc.
QgQaaaaaab.....
.QQaaaaaa......
...b.Q.b.b.....''', step='''
........c...c..
.........c.c...
.......ieaaaie.
.......eeaaaee.
.......paaaaap.
........aaaaa..
.........aaa...
.........bab...
........bab.cc.
.QQ...aabb.QQc.
QgQaaaaaab.....
.QQaaaaaa......
....bQ.b..b....''', sleep='''
...............
........c...c..
.........c.c...
.......kkaaakk.
.......paaaaap.
.QQ...aabaaa.cc
QgQaaaaaabb.Qc.
.QQaaaaaaaaaQ..
..bbbbbbbbbb...''')

MANTIS_PICK = 'B'
S('ah_orchid_mantis', 'mantis', '난초 사마귀',
  '해 멈춘 아랫마을 난초 화분에 숨어 살던 꼬마 사마귀입니다. 머리에 난초 꽃을 한 송이 꽂고, 다리 마디마다 꽃잎 같은 넓적한 잎이 붙어 꽃인 척하며 앞발을 가지런히 접고 절하듯 서 있습니다. 몸빛이 연분홍이고 다리 마디마다 꽃잎 같은 잎이 돋았으며 꽁지 끝이 살짝 들려 있어서, 가만히 있으면 진짜 난초꽃인 줄 압니다.',
  'tally:해 멈춘 아랫마을 채집 200번',
  *({'A': (MANTIS_A_BABY, MANTIS_A_ADULT), 'B': (MANTIS_BABY, MANTIS_ADULT)}[MANTIS_PICK]))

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

P = {'a': '#f0902a', 'd': '#2e1a10', 'c': '#fbf2e0', 'n': '#3a2418', 'M': '#22222e', 'W': '#ffffff', 'B': '#3a5ab8', 'y': '#5a5a66', 'p': '#f3a0a0', **EYE}
S('ah_white_sangun', 'baby_sangun', '까치 업은 산군',
  '옛 민화 속 까치호랑이가 그림 밖으로 걸어 나온 것 같은 아기 산군입니다. 등 위에 단짝 까치가 늘 올라앉아 있는데, 까치가 깍깍 잔소리를 하면 산군은 귀를 납작하게 접고 못 들은 척합니다.',
  'boss:6.0 깊은 판 처치 10번',
  F(P, idle='''
.....MMM.........
....MMMMM........
....MWMMMy.......
...MMMMMM.aa...aa
BB.MWWWWW.aadadaa
BBBBWBWWW.aieaiea
.BBBBBWWW.deeaeed
...BB.y.y.pccnccp
...daadaadaaccccc
...aadaadaacccca.
...aaaaaaaaaaaaa.
....cc.cc....cc.cc''', tail='''
....cc.cc...cc.cc.''', sleep='''
................
....MMM.........
...MMMMM........
...MkMMMy.......
BBBMWWWWW.......
BBBBBWWW..aa...aa
.BBBB.y...aadadaa
..........akkakka
.....aa...pccnccp
...daadaadaaccccc
...aaaaaaaaaaaaa.'''),
  F(P, idle='''
........MMM.........
.......MMMMM........
.......MWMMMyy......
......MMMMMMM.......
......MMWWWWW.aa...aa
BBB..MWWWWWWW.aadadaa
BBBBBBBWBWWWW.aieaiea
.BBBBBBBWBWWW.deeaeed
...BBBBBBWWW..pccnccp
......y..y....acccca.
...aadaadaadaadccccca
..aadaadaadaadaccccca
..aaadaadaadaadaaaaaa
..aaaaaaaaaaaaaaaaaa.
..aa.aa.......aa.aa..
..cc.cc.......cc.cc..''', tail='''
...aa.aa.....aa.aa...
..cc...cc...cc...cc..''', sleep='''
.....................
........MMM..........
.......MMMMM.........
.......MkMMMyy.......
......MMWWWWW........
BBB..MWWWWWWW........
BBBBBBBWBWWWW.aa...aa
.BBBBBBBWBWW..aadadaa
...BBB.y..y...akkakka
dad...........pccnccp
.adaadaadaadaadccccca
.aaadaadaadaadaaaaaaa
..aaaaaaaaaaaaaaaaaa.'''))

P = {'a': '#6a6aaa', 'b': '#4a4a80', 'c': '#d0c8f0', 'h': '#e0d0ff', 'f': '#a080e0', 'w': '#d0c8f0', 'L': '#f6e050', 'C': '#eef0fa', 'G': '#b8c0d8', 'n': '#2a2050', 'p': '#ff9ac0', **EYE}
S('ah_stormcloud_dragon', 'little_hongryong', '구름 탄 꼬마 먹구름 용',
  '쌍둥이섬 폭풍 속에서 태어나 걷는 법보다 구름 타는 법을 먼저 배운 꼬마 용입니다. 붉던 비늘이 먹구름 빛으로 바뀌었고, 꼬리 끝은 번개 모양으로 꺾여 있어서 신이 나면 꼬리에서 노란 불꽃이 탁탁 튑니다.',
  'twin:쌍둥이섬 소환작 교환',
  F(P, idle='''
......h...h...
......haaah...
....faaaaaaa..
....faieaiea..
.L..faeeaeea..
LL..wpacncap..
.L.CCaaccccCC.
..CCCCCCCCCCCC
.CGCCCCGCCCCC.
..CC.CCC.CCC..''', step='''
......h...h...
......haaah...
....faaaaaaa..
L...faieaiea..
LL..faeeaeea..
.L..wpacncap..
..LCCaaccccCC.
..CCCCCCCCCCCC
.CCCGCCCCCGCC.
.CC.CCC.CCC...''', sleep='''
......h...h...
......haaah...
....faaaaaaa..
.L..fakkakka..
LL..wpacncap..
.L.CCaaccccCC.
..CCCCCCCCCCCC
.CGCCCCGCCCCC.
..CC.CCC.CCC..'''),
  F(P, idle='''
..........h...h.
..........haaah.
.........aaaaaaa
........faieaiea
.......ffaeeaeea
.......ffpacncap
......ffaaacccaw
..L..ffaaaccccw.
.LL.faaacccccc..
LL..CCaacccccCC.
.L.CCCCCCCCCCCCC
..CCGCCCCCGCCCC.
.CCCCCCCCCCCCCC.
..CC.CCC..CCC.C.''', step='''
..........h...h.
..........haaah.
.........aaaaaaa
........faieaiea
.......ffaeeaeea
.......ffpacncap
.L....ffaaacccaw
LL...ffaaaccccw.
.L..faaacccccc..
..L.CCaacccccCC.
...CCCCCCCCCCCCC
..CCCCGCCCCCGCC.
.CCCCCCCCCCCCCC.
.CC.CCC..CCC.CC.''', sleep='''
..........h...h.
..........haaah.
.........aaaaaaa
........fakkakka
.......ffpacncap
...L..ffaaacccaw
..LL.faaaccccw..
.LL.CCaacccccCC.
..L.CCCCCCCCCCCC
..CCGCCCCCGCCCC.
.CCCCCCCCCCCCCC.
..CC.CCC..CCC.C.'''))

P = {'a': '#302a34', 'h': '#4c4454', 'c': '#5e5468', 'n': '#d8c49a', 'm': '#a8926a', 'f': '#1c1820', 'W': '#faf6f0', 'w': '#ddd4c8', 'e': '#f2c24a', 'i': '#fffbe8', 'p': '#f58aa0'}
S('ah_white_goat', 'bj_black_goat', '양털 옷 산양',
  '재받이 담 바람이 매서워지자 이웃 양에게 털옷을 통째로 빌려 입은 검은 산양입니다. 몸이 하얀 양털에 폭 파묻혀 동그랗게 부풀었고 머리에도 털 뭉치가 얹혔지만, 꼬부라진 뿔과 까만 얼굴은 그대로라 누가 봐도 산양입니다.',
  'tally:재받이 담 토벌 200번',
  F(P, lid='a', idle='''
.........WWWW....
........WwWWwW...
.....nnnaaaaaaann
....nmmnaieaieamn
....nm.naeeaeeann
....nmnnpacccapn.
..W..W..W.accaW..
.WWWWWWWWWWWWWWW.
WWwWWwWWwWWwWWwWW
WWWwWWWwWWWwWWWW.
.WWWWWWWWWWWWWWW.
..aa.aa...aa.aa..
..ff.ff...ff.ff..''', tail='''
..aa..aa.aa.aa...
.ff...ff.ff..ff..''', sleep='''
.........WWWW....
........WwWWwW...
.....nnnaaaaaaann
....nmmnaaaaaaamn
....nm.nakkakkann
....nmnnpacccapn.
.WWWWWWWWWWWWWWW.
WWwWWwWWwWWwWWwWW
WWWwWWWwWWWwWWWWW
.WfWWWWWWWWWWfWW.'''),
  F(P, lid='a', idle='''
............WWWW....
...........WwWWwW...
.......nnn.aaaaaaann
......nmmmnaieaieamn
......nm..naeeaeeamn
......nm.nnpacccapnn
......nmmn..accca.n.
..W..W..W..W.accaW..
.WWWWWWWWWWWWWWWWW..
WWwWWwWWwWWwWWwWWWW.
WWWWwWWWwWWWwWWWwWW.
WWwWWwWWwWWwWWwWWW..
.WWWWWWWWWWWWWWWWW..
...aa.aa....aa.aa...
...ff.ff....ff.ff...''', tail='''
...aa..aa..aa..aa...
..ff...ff..ff..ff...''', sleep='''
............WWWW....
...........WwWWwW...
.......nnn.aaaaaaann
......nmmmnaaaaaaamn
......nm..nakkakkamn
......nm.nnpacccapnn
......nmmn..accca.n.
.WWWWWWWWWWWWWWWWW..
WWwWWwWWwWWwWWwWWWW.
WWWWwWWWwWWWwWWWwWW.
.WfWfWWWWWWWWWfWfW..'''))

P = {'a': '#a6aabc', 'b': '#80849a', 'm': '#cdd0dc', 'h': '#f6ecd4', 'R': '#d8402e', 'Y': '#f0c840', 'O': '#f6a0c0', 'P': '#8a3a6a', 'p': '#f3a0a0', **EYE}
S('ah_rust_rhino', 'ug_chain_rhino', '가마 진 코뿔소',
  '사슬을 모두 끊어 낸 아기 코뿔소가 물레터 등불 행렬에서 꽃가마를 지는 일을 맡았습니다. 등에는 붉은 지붕과 분홍 휘장을 단 작은 가마를 얹고, 이마에는 금빛 띠를 둘렀습니다. 가마 안은 비어 있는데, 가끔 꼬마 동무들이 몰래 올라타 쉬어 갑니다.',
  'tally:물레터 등불 띄우기 20번',
  F(P, idle='''
...RRRRRRRR.........
.RRRRRRRRRRRR.......
R..YO.....OY.R......
...YO.....OY.....h..
..PPPPPPPPPPP.a.hh..
..YmYmYmYmYmYaaahh..
.aaaaaaaaaaaaYYYahh.
aaaaaaaaaaaaaieaaah.
aaaaaaaaaaaaaeeaaaam
aaaaaaaaaaaapaaaammm
.bbaaaaaaaaaaaaam...
..bbbbbbbbbbbbbb....
..bb.bb.....bb.bb...''', tail='''
...bb.bb...bb.bb....''', sleep='''
...RRRRRRRR.........
.RRRRRRRRRRRR.......
R..YO.....OY.R......
...YO.....OY.....h..
..PPPPPPPPPPP.a.hh..
..YmYmYmYmYmYaaahh..
.aaaaaaaaaaaaYYYahh.
aaaaaaaaaaaaakkaaah.
aaaaaaaaaaaapaaaaaam
.bbaaaaaaaaaaaaammm.
..bbbbbbbbbbbbbbb...'''),
  F(P, idle='''
.....RRRRRRRRRR.........
...RRRRRRRRRRRRRR.......
.RRRRRRRRRRRRRRRRR......
R...YO.......OY...R.....
....YO.......OY......h..
....YO.......OY.....hh..
...PPPPPPPPPPPPP.a.hhh..
...YmYmYmYmYmYmYaa.hhh..
..aaaaaaaaaaaaaaYYYahhh.
.aaaaaaaaaaaaaaaaieaahh.
aaaaaaaaaaaaaaaaaeeaaaa.
aaaaaaaaaaaaaaaapaaaaamm
aaaaaaaaaaaaaaaaaaaammm.
.bbaaaaaaaaaaaaaaaaam...
..bbbbbbbbbbbbbbbbbb....
...bb.bb.......bb.bb....
...bb.bb.......bb.bb....''', tail='''
....bb.bb.....bb.bb.....
...bb...bb...bb...bb....''', sleep='''
.....RRRRRRRRRR.........
...RRRRRRRRRRRRRR.......
.RRRRRRRRRRRRRRRRR......
R...YO.......OY...R.....
....YO.......OY......h..
....YO.......OY.....hh..
...PPPPPPPPPPPPP.a.hhh..
...YmYmYmYmYmYmYaa.hhh..
..aaaaaaaaaaaaaaYYYahhh.
.aaaaaaaaaaaaaaaaaaaahh.
aaaaaaaaaaaaaaaaakkaaaa.
aaaaaaaaaaaaaaaapaaaaamm
.bbaaaaaaaaaaaaaaaaammm.
..bbbbbbbbbbbbbbbbbb....'''))

P = {'a': '#7c8496', 'b': '#596070', 'c': '#aab2c0', 'n': '#dfe5ee', 'E': '#f08a3a', 'R': '#d8402e', 'L': '#a8703a', 'H': '#9aa2b0', 'h': '#8a5a32', 'p': '#f3a0a0', **EYE}
S('ah_ember_bulgasari', 'baby_bulgasari', '대장장이 불가사리',
  '식은 쇳골 대장간에서 쇠를 먹는 대신 쇠를 두드리는 법을 배운 아기 불가사리입니다. 머리에 붉은 띠를 질끈 묶고 가죽 앞치마를 둘렀으며, 제 몸만 한 쇠망치를 번쩍 들고 다닙니다. 등의 가시 끝에는 화덕에서 옮아 붙은 불씨가 반짝입니다.',
  'craft:11단계 단조 장비를 처음 만들기',
  F(P, idle='''
.E.E.E.....HHH
nEnEnb.....bHH
nbnbnRRRRRRRh.
.nbnbaieaieah.
..bbbaeeaeeah.
.aaaapaacaapa.
.aaLLLLLLaaa..
.aaLLLLLLaa...
.bb.bb..bb....''', tail='''
..bb.bb.bb....''', sleep='''
.E.E.E........
nEnEnb.....b..
nbnbnRRRRRRR..
.nbnbakkakka..
.abbbpaacaap..
.aaLLLLLLaaa..
.aaLLLLLLaahHH'''),
  F(P, idle='''
..E.E.E.E....HHH..
.nEnEnEnEb...bHHH.
nnbnbnbnbaaaaaah..
nbnbnbnbRRRRRRRRh.
.nbnbnbnaieaaieah.
..bbbbbnaeeaaeeah.
..aaaaaaapaccapaa.
..aaaLLLLLLLccaa..
.aaaaLLLLLLLacca..
.aacaLLLLLLLa.cc..
.aacaaLLLLLa...c..
.aaaaaaaaaa.......
.bbb.bb..bbb......
.bbb.bb..bbb......''', tail='''
..bbb.bb.bbb......
..bbb.bb.bbb......''', sleep='''
..E.E.E.E.........
.nEnEnEnEb....b...
nnbnbnbnbaaaaaa...
nbnbnbnbRRRRRRRR..
.nbnbnbnakkaakka..
.abbbbbnaaaaaaaa..
.aaaaaaaapaccapa..
aacaLLLLLLLaccaHHH
aacaLLLLLLLaacchHH
.aaaaaaaaaaaaacc..'''))

P = {'W': '#f4eefc', 'w': '#d8cce8', 'a': '#fff8f0', 'r': '#f6b8c8', 'Y': '#f0c850', 'y': '#c89a30', 'f': '#8a7a9a', 'n': '#d88a9a', 'p': '#f6a0b0', 'e': '#3a2a3a', 'i': '#ffffff'}
S('ah_obsidian_goat', 'onehorn_goat', '외뿔 솜뭉치',
  '구름 목장에서 털을 한 번도 깎지 않고 지냈더니 연보랏빛 털이 솜사탕처럼 부풀어 동그란 솜뭉치가 되어 버렸습니다. 짤막한 네 발로 종종걸음을 치고, 이마의 외뿔만 금빛으로 빙글 꼬여 있습니다.',
  'boss:6.0 깊은 판 처치 5번',
  F(P, idle='''
......Y......
......yY.....
...W.WyW.W...
..WWWWWWWWW..
.WWWaaaaaWWW.
rWWaieaieaWWr
.WWaeeaeeaWW.
WWWpaanaapWWW
WWWWaaaaaWWWW
WwWWWWWWWWWwW
.WWwWWwWWwWW.
.ff.ff.ff.ff.''', tail='''
..ff.ff.ff.ff''', sleep='''
......Y......
......yY.....
...W.WyW.W...
..WWWWWWWWW..
rWWWaaaaaWWWr
.WWakkakkaWW.
WWWpaanaapWWW
WwWWWWWWWWWwW
.WWwWWwWWwWW.'''),
  F(P, idle='''
........Y.......
.......yY.......
.......Yy.......
...WW.WyYW.WW...
..WWWWWWWWWWWW..
.WWWWaaaaaaWWWW.
rWWWaaaaaaaaWWWr
.WWaaieaaieaaWW.
.WWaaeeaaeeaaWW.
WWWapaannaapaWWW
WWWWaaaaaaaaWWWW
WwWWWWWWWWWWWWwW
WWWwWWwWWwWWwWWW
.WWWwWWWWWWwWWW.
.ff.ff....ff.ff.''', tail='''
..ff.ff..ff.ff..''', sleep='''
........Y.......
.......yY.......
.......Yy.......
...WW.WyYW.WW...
..WWWWWWWWWWWW..
.WWWWaaaaaaWWWW.
rWWWaaaaaaaaWWWr
.WWaakkaakkaaWW.
WWWapaannaapaWWW
WWWWaaaaaaaaWWWW
WwWWWWWWWWWWWWwW
WWWwWWwWWwWWwWWW
.WWWwWWWWWWwWWW.'''))

P = {'a': '#8cc07a', 'b': '#4a7a5a', 'h': '#8ab0a0', 's': '#6a9a88', 'd': '#4a7a6a', 'c': '#e4ecc0', 'R': '#3a4a5a', 'P': '#c83a2a', 'Y': '#d8a860', 'L': '#5aae5a', 'Q': '#f6a0c0', 'O': '#f06a3a', 'p': '#f3a0a0', **EYE}
S('ah_tank_mountain_turtle', 'bj_mountain_turtle', '정자 진 저수지 거북',
  '옛 저수지 한가운데 섬처럼 떠 있던 거북입니다. 등에 이고 있던 산은 물에 잠기고, 그 자리에 기와지붕을 얹은 작은 정자가 섰습니다. 정자 처마 밑에는 붉은 등 하나가 흔들리고, 둘레에는 연잎이 둥둥 떠 있습니다.',
  'project:물레터 공동 사업 5단계',
  F(P, idle='''
....RRRR.........
R.RRRRRRRR.R.....
.RRRRRRRRRR......
..P..O..P........
.LPYYYYYPQ.......
LLhhhhhhhhL.aaaaa
.hhshhhsshaaaaaaa
.sssssdsssaieaiea
bbbbbbbbbbaeeaeea
.cccccccccpaaaap.
.aa.aa....aa.aa..''', tail='''
..aa.aa..aa.aa...''', sleep='''
....RRRR.........
R.RRRRRRRR.R.....
.RRRRRRRRRR......
..P..O..P........
.LPYYYYYPQ.......
LLhhhhhhhhL.aaaaa
.hhshhhsshaaaaaaa
.sssssdsssakkakka
bbbbbbbbbbpaaaap.
.aaaaaaaaaaaaaa..'''),
  F(P, idle='''
......RRRR...........
....RRRRRRRR.........
R.RRRRRRRRRRRR.R.....
.RRRRRRRRRRRRRR......
...P...O....P........
...P........P........
.LYYYYYYYYYYYYQ......
LQLhhhhhhhhhhhLL.....
.hhhhhhhhshhh..aaaaa.
.hhshhhhssshhhaaaaaaa
.sssssdsssssdsaieaiea
.ssdsssssdssssaeeaeea
bbbbbbbbbbbbbbpaaaap.
.cccccccccccccaaaaa..
..aa.aa.....aa.aa....
..aa.aa.....aa.aa....''', tail='''
...aa.aa...aa.aa.....
..aa...aa.aa...aa....''', sleep='''
......RRRR...........
....RRRRRRRR.........
R.RRRRRRRRRRRR.R.....
.RRRRRRRRRRRRRR......
...P...O....P........
...P........P........
.LYYYYYYYYYYYYQ......
LQLhhhhhhhhhhhLL.....
.hhhhhhhhshhh..aaaaa.
.hhshhhhssshhhaaaaaaa
.sssssdsssssdsakkakka
.ssdsssssdssssapaaap.
bbbbbbbbbbbbbbaaaaa..
.aaaaaaaaaaaaaaaaa...'''))

P = {'a': '#c8a088', 'b': '#9a7058', 'T': '#e6c6aa', 'V': '#b48a70', 'f': '#7a5038', 'U': '#5ab8f0', 'u': '#bfe8ff', 't': '#fffaf0', 'p': '#f3a0a0', **EYE}
S('ah_snow_mammoth', 'ug_seal_mammoth', '물 뿜는 매머드',
  '물레터 저수지 물가에서 물장난에 맛을 들인 아기 매머드입니다. 짧은 코끝을 살짝 말아 올려 분수처럼 물을 뿜는데, 물이 다 자기 머리 위로 떨어져서 늘 털이 촉촉합니다.',
  'tally:물레터 낚시 100번',
  F(P, noline='uU', idle='''
........U...U......
......u.....UU.....
....U...U.....U....
.....fffff.....u...
...aaaaaaaaa.....U.
..aaaaaaaaaaa....U.
.baaaaaaaaaaab...u.
bbaaaaaaaaaaabb..U.
bbaieaaaaaieabb..u.
bbaeeaaaaaeeabb.U..
bbapaaTTaaapabb.u..
.bbaaaTVaaaabb.U...
..aaataTVtaaa.u....
..aaataTVVtaaU.....
..aaaaaVTVaaa......
..bb..bb...bb......''', step='''
.......U...U.......
.....u......UU.....
....U...U.....U....
.....fffff.....u...
...aaaaaaaaa.....U.
..aaaaaaaaaaa....U.
.baaaaaaaaaaab...u.
bbaaaaaaaaaaabb..U.
bbaieaaaaaieabb..u.
bbaeeaaaaaeeabb.U..
bbapaaTTaaapabb.u..
.bbaaaTVaaaabb.U...
..aaataTVtaaa.u....
..aaataTVVtaaU.....
..aaaaaVTVaaa......
...bb.bb..bb.......''', sleep='''
.....fffff.....
...aaaaaaaaa...
..aaaaaaaaaaa..
.baaaaaaaaaaab.
bbaaaaaaaaaaabb
bbakkaaaaakkabb
bbapaaTTaaapabb
.bbaaaTVaaaabb.
..aaatTVTtaaa..
.aaaaaaVVaaaaa.'''),
  F(P, noline='uU', idle='''
..........U.....U......
........u.......UU.....
.....U.....U......U....
...........u.......u...
......fffffff.......U..
....aaaaaaaaaaa.....U..
...aaaaaaaaaaaaa....u..
..aaaaaaaaaaaaaaa...U..
.baaaaaaaaaaaaaaab..u..
bbaaaaaaaaaaaaaaabb.U..
bbaaieaaaaaaaieaabbu...
bbaaeeaaaaaaaeeaabbU...
bbaapaaaTTTaaapaabu....
.bbaaaaaTTVaaaaabU.....
..aaaattaTVattaau......
..aaaaataTVVataaaU.....
..aaaaaaaVTTVaaaaaa....
..aaaaa.......aaaaa....
..bb.bb.bb...bb.bb.....''', step='''
.........U.....U.......
.......u........UU.....
.....U.....U......U....
...........u.......u...
......fffffff.......U..
....aaaaaaaaaaa.....U..
...aaaaaaaaaaaaa....u..
..aaaaaaaaaaaaaaa...U..
.baaaaaaaaaaaaaaab..u..
bbaaaaaaaaaaaaaaabb.U..
bbaaieaaaaaaaieaabbu...
bbaaeeaaaaaaaeeaabbU...
bbaapaaaTTTaaapaabu....
.bbaaaaaTTVaaaaabU.....
..aaaattaTVattaau......
..aaaaataTVVataaaU.....
..aaaaaaaVTTVaaaaaa....
..aaaaa.......aaaaa....
...bb.bb.b..bb.bb......''', sleep='''
....fffffffffff....
...aaaaaaaaaaaaa...
..aaaaaaaaaaaaaaa..
.baaaaaaaaaaaaaaab.
bbaaaaaaaaaaaaaaabb
bbaakkaaaaaaakkaabb
bbaapaaaTTTaaapaabb
.bbaaaaaTTVaaaaabb.
..aaaattTVVTttaaa..
.aaaaaaaaVVTaaaaaa.'''))
