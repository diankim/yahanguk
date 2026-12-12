E = '#2a1a14'; PK = '#f3a0a0'; I = '#ffffff'
SKINS = []
def skin(**kw): SKINS.append(kw)

EYE = {'g': '#8db04a', 'h': '#a9c95e', 'd': '#5c7a30', 'u': '#f2d84a', 'c': '#efe9cf', 'w': '#fbfbf8', 'b': '#3a2e26', 'e': E, 'i': I, 'p': PK}
EYE_BABY = dict(pal=EYE, lid='g', idle='''
.....gggg...
....ghhggg..
...gggwwwgg.
...ggwiewgb.
dd.ggweewuu.
.ddgggwwpuu.
..ddgguccc..
...ddgccc...
....b...b...''', step_tail='''
...b...b....''', sleep='''
.....gggg...
....ghhggg..
...gggwwwgg.
dd.ggwkkwgb.
.ddgggwwpuu.
..ddgguccc..
...ddgccc...''')
EYE_ADULT = dict(pal=EYE, lid='g', idle='''
........gggg....
.......ghhggg...
......gggwwwwg..
......gggwiewgb.
......gggweewuu.
ddd...ggggwwpuu.
..dddddddgguuuu.
....ddddddgcccc.
.....ddgggccccg.
......gggccccg..
.......b...b....''', step_tail='''
......b...b.....''', sleep='''
........gggg....
.......ghhggg...
......gggwwwwg..
ddd...gggwkkwgb.
..dddddggggwwpuu
....dddddddguuuu
.....ddgggccccg.
......gggccccg..''')
skin(key='masil_white_eye', pet='snow_tit', name='동박새',
     desc='오목눈이와 같이 작고 동그랗지만 등이 연둣빛이고 멱이 노란 새입니다. 눈가에 하얀 테를 동그랗게 둘러 늘 깜짝 놀란 얼굴입니다. 동백꽃이 피는 마당을 귀신같이 알아내 꿀을 얻어먹고 다닙니다.',
     baby=EYE_BABY, adult=EYE_ADULT)

ANT = {'a': '#a89c8e', 'l': '#cfc5b8', 'd': '#2e2826', 'w': '#f0ebe2', 't': '#7c7064', 'n': '#3a302a', 'e': E, 'i': I, 'p': PK}
ANT_BABY = dict(pal=ANT, idle='''
tt.........aaa.....
tlt.....aaaaaaa....
tltt..aawdaaaiea...
.tttaaaaawdaaeeaa..
..ttaaaaaawdapaaaan
...aaaaaaaaaaaa....
...aa.aa...aa.aa...''', step_tail='''
....aa.aa.aa.aa....''', sleep='''
tt.........aaa.....
tlt.....aaaaaaa....
tltt..aawdaaakka...
.tttaaaaawdaapaaaan
..ttaaaaaawdaaaa...
...aaaaaaaaaaaa....''')
ANT_ADULT = dict(pal=ANT, idle='''
ttt.............aaaa.....
tlltt.........aaaaaaa....
tlltt.......aaaaaaaieaa..
.tlttt..aaawdaaaaaaeeaa..
..tttt.aaaaawdaaaapaaaaan
...ttaaaaaaaawdaaaaa.....
....aaaaaaaaaawdaaaa.....
.....aaaaaaaaaaaaaaa.....
.....aa..aa....aa..aa....
.....dd..dd....dd..dd....''', step_tail='''
......aa..aa..aa..aa.....
......dd..dd..dd..dd.....''', sleep='''
ttt.............aaaa.....
tlltt.........aaaaaaa....
tlltt.......aaaaaaakkaa..
.tlttt..aaawdaaaaapaaaaan
..tttt.aaaaawdaaaaaaaaa..
...ttaaaaaaaawdaaaaa.....
....aaaaaaaaaaaaaaaaa....''')
skin(key='masil_anteater', pet='baby_tapir', name='아기 개미핥기',
     desc='맥처럼 코가 길쭉하지만, 코끝이 대롱처럼 가늘고 어깨에 까만 띠를 비스듬히 두른 아기 개미핥기입니다. 빗자루 같은 꼬리를 이불처럼 덮고 자며, 남의 마당에 가면 개미굴부터 찾아 코를 박습니다.',
     baby=ANT_BABY, adult=ANT_ADULT)

FOX = {'a': '#ece4d6', 'l': '#faf7f1', 'd': '#cbc1b2', 'r': '#f0b4bc', 'n': '#3a3236', 'e': E, 'i': I, 'p': PK}
FOX_BABY = dict(pal=FOX, idle='''
......a..a....
......ar.ar...
.ll..aaaaaa...
llll.aaaaiea..
llll.aaaaeeaa.
llld.lapaaaaan
.lldaaaaaaa...
..aaaaaaaaa...
..dd.d..d.dd..''', step_tail='''
...dd.d.d.dd..''', sleep='''
......a..a....
......ar.ar...
.ll..aaaaaa...
llll.aaaakka..
llld.lapaaaaan
.lldaaaaaaaa..
..aaaaaaaaaa..''')
FOX_ADULT = dict(pal=FOX, idle='''
.........a..a......
.........ar.ar.....
........aaaaaaa....
.lll...aaaaaaaa....
lllll..aaaaaieaa...
llllll.aaaaaeeaaaa.
lllldl.laaaapaaaaan
.llldaaaaaaaaaa....
..lldaaaaaaaaaa....
...aaaaaaaaaaaa....
...aaaaaaaaaaaa....
...dd.dd..dd.dd....''', step_tail='''
....dd.dd.dd.dd....''', sleep='''
.........a..a......
.........ar.ar.....
........aaaaaaa....
.lll...aaaaaaaa....
lllll..aaaaakkaa...
llllll.laaaapaaaaan
lllldlaaaaaaaaaaa..
.llldaaaaaaaaaaaa..
..aaaaaaaaaaaaaaa..''')
skin(key='masil_arctic_fox', pet='pink_pomeranian', name='아기 북극여우',
     desc='포메라니안처럼 털이 복슬복슬하지만 귀가 뾰족하고 주둥이가 갸름한 아기 북극여우입니다. 제 몸만 한 꼬리를 목도리처럼 감고 다니며, 눈 쌓인 마당에 들어서면 펄쩍 뛰어 머리부터 파묻습니다.',
     baby=FOX_BABY, adult=FOX_ADULT)

SAK = {'a': '#c9a774', 's': '#5a4430', 'w': '#f7f0e2', 'r': '#e8a0a0', 'n': '#c8707a', 'e': E, 'i': I, 'p': PK}
SAK_BABY = dict(pal=SAK, idle='''
.....a...a..
....ara.ara.
....asasasa.
s...aieaiea.
a...aeeaeea.
.s..pwwnwwp.
.asaaawwwaa.
.aasaasaasa.
.aa.a..a.aa.''', step_tail='''
..aa.a.a.aa.''', sleep='''
......a...a.
.....ara.ara
.....asasasa
.saaaakkakka
asaaapwwnwwp
aasaasaasaa.''')
SAK_ADULT = dict(pal=SAK, idle='''
........a...a..
.......ara.ara.
.......asasasa.
.s.....aieaiea.
a......aeeaeea.
s......pwwnwwp.
.a......awwwa..
..aaasaasaasaa.
..asaaasaasaaa.
..aaasaaaasaaa.
..aa.aa...aa.a.
..ss.ss...ss.s.''', step_tail='''
...aa.aa.aa.a..
...ss.ss.ss.s..''', sleep='''
.........a...a.
........ara.ara
........asasasa
.saaaaaaakkakka
asaasaaapwwnwwp
aaasaasaasaasa.
.aaaaaaaaaaaaa.''')
skin(key='masil_leopard_cat', pet='ink_cat', name='아기 삵',
     desc='먹물 고양이처럼 몸집이 작고 날렵하지만, 털이 마른 풀빛이고 온몸에 점박이 무늬, 이마에 줄무늬 두 가닥, 꼬리에 고리 무늬를 두른 아기 삵입니다. 귀 끝이 동그랗습니다. 남의 마당 돌담 틈을 하나하나 들여다보며 마실을 보냅니다.',
     baby=SAK_BABY, adult=SAK_ADULT)

OWL = {'a': '#9c7a56', 'b': '#5e4430', 'f': '#efe0c0', 'n': '#d89a30', 'c': '#f4e8d0', 's': '#b08a62', 't': '#e0b040', 'e': E, 'i': I, 'p': PK}
OWL_BABY = dict(pal=OWL, lid='f', idle='''
.b........b.
.bbaaaaaabb.
abffffffffba
affieffieffa
affeeffeeffa
apfffnnfffpa
.aaaffffaaa.
baacsccscaab
baaccssccaab
.baaccccaab.
...tt..tt...''', step_tail='''
..tt....tt..''', sleep='''
.b........b.
.bbaaaaaabb.
abffffffffba
affkkffkkffa
apfffnnfffpa
.aaaffffaaa.
baacsccscaab
.baaccccaab.''')
OWL_ADULT = dict(pal=OWL, lid='f', idle='''
.bb........bb.
.bbbaaaaaabbb.
.aaaaaaaaaaaa.
abffffffffffba
affieffffieffa
affeeffffeeffa
apffffnnffffpa
.aaaffffffaaa.
baacsccccscaab
baacccsscccaab
baacsccccscaab
.baaccccccaab.
..baaaaaaaab..
....tt..tt....''', step_tail='''
...tt....tt...''', sleep='''
.bb........bb.
.bbbaaaaaabbb.
.aaaaaaaaaaaa.
abffffffffffba
affkkffffkkffa
apffffnnffffpa
.aaaffffffaaa.
baacsccccscaab
baacccsscccaab
.baaccccccaab.''')
skin(key='masil_owlet', pet='little_hawk', name='아기 부엉이',
     desc='매처럼 발톱이 야무지지만 얼굴이 접시처럼 넓적하고 머리 위에 귀깃이 쫑긋 선 아기 부엉이입니다. 낮에는 꾸벅꾸벅 졸다가 해가 지면 눈이 동그래집니다. 남의 별채 처마 밑을 제 집처럼 차지하고 앉습니다.',
     baby=OWL_BABY, adult=OWL_ADULT)

JIN = {'a': '#e2ae6a', 'd': '#c48a48', 'r': '#f2b0b0', 'n': '#2a1e1a', 'c': '#fbefd8', 'e': E, 'i': I, 'p': PK}
JIN_BABY = dict(pal=JIN, idle='''
.....a.....a.
....aaa...aaa
.dd.aaaaaaaaa
d..daieaaaiea
d.d.aeeaaaeea
.d..apccnccpa
..d..accccca.
..daaaacccaa.
..aaaaaacccaa
..aa.aa...aa.''', step_tail='''
...aa.aa.aa..''', sleep='''
.....a.....a.
....aaa...aaa
.dd.aaaaaaaaa
d..dakkaaakka
d.d.apccnccpa
.d..aaccccca.
..daaaacccaa.
..aaaaaacccaa''')
JIN_ADULT = dict(pal=JIN, idle='''
.........a.....a.
........aaa...aaa
........aaaaaaaaa
.dd.....aieaaaiea
d..d....aeeaaaeea
d.d.....apccnccpa
.d.......accccca.
..d.....aacccaa..
..daaaaaaacccaa..
..aaaaaaaaccccaa.
..daaaaaaaacccaa.
..aa.aa....aa.aa.
..dd.dd....dd.dd.''', step_tail='''
...aa.aa..aa.aa..
...dd.dd..dd.dd..''', sleep='''
.........a.....a.
........aaa...aaa
........aaaaaaaaa
.dd.....akkaaakka
d..d....apccnccpa
d.d......accccca.
.d......aacccaa..
..daaaaaaacccaa..
..aaaaaaaaccccaa.
..daaaaaaaacccaa.''')
skin(key='masil_jindo', pet='neun_puppy', name='아기 진돗개',
     desc='네눈박이 강아지와 같은 또래지만 털이 하얗고 귀가 세모로 꼿꼿이 서며 꼬리를 동그랗게 말아 올린 아기 진돗개입니다. 한 번 다녀온 집은 절대 잊지 않아, 다음 마실에서는 길을 앞장서 갑니다.',
     baby=JIN_BABY, adult=JIN_ADULT)

BUM = {'y': '#f2c840', 'b': '#2a2018', 'o': '#fbf8f0', 'w': '#cfe6f2', 'e': '#2a1a14', 'i': I, 'p': PK}
BUM_BABY = dict(pal=BUM, lid='y', idle='''
w......w..w......w
wwyyyyww..wwyyyyww
yieyyiey..yieyyiey
yeeyyeey..yeeyyeey
pyyyyyyp..pyyyyyyp
.bbbbbb....bbbbbb.
..ooow......wooo..
.....wwyyyyww.....
.....yieyyiey.....
.....yeeyyeey.....
.....pyyyyyyp.....
......bbbbbb......
.......oooo.......''', step='''
w......w..w......w
wwyyyyww..wwyyyyww
yieyyiey..yieyyiey
yeeyyeey..yeeyyeey
pyyyyyyp..pyyyyyyp
.bbbbbb....bbbbbb.
..oooow.....owoo..
......wwyyyyww....
......yieyyiey....
......yeeyyeey....
......pyyyyyyp....
.......bbbbbb.....
........oooo......''', sleep='''
w......w..w......w
wwyyyyww..wwyyyyww
ykkyykky..ykkyykky
pyyyyyyp..pyyyyyyp
.bbbbbb....bbbbbb.
..oooo......oooo..
.....w......w.....
.....wwyyyyww.....
.....ykkyykky.....
.....pyyyyyyp.....
......bbbbbb......
.......oooo.......''')
BUM_ADULT = dict(pal=BUM, lid='y', idle='''
ww.....ww..ww.....ww
wwwyyywww..wwwyyywww
.yyyyyyy....yyyyyyy.
yyieyieyy..yyieyieyy
yyeeyeeyy..yyeeyeeyy
ypyyyyypy..ypyyyyypy
.bbbbbbb....bbbbbbb.
..oooww.....wwoooo..
.....wwwyyywww......
......yyyyyyy.......
.....yyieyieyy......
.....yyeeyeeyy......
.....ypyyyyypy......
......bbbbbbb.......
.......ooooo........''', step='''
ww.....ww..ww.....ww
wwwyyywww..wwwyyywww
.yyyyyyy....yyyyyyy.
yyieyieyy..yyieyieyy
yyeeyeeyy..yyeeyeeyy
ypyyyyypy..ypyyyyypy
.bbbbbbb....bbbbbbb.
..ooooww.....wwooo..
......wwwyyywww.....
.......yyyyyyy......
......yyieyieyy.....
......yyeeyeeyy.....
......ypyyyyypy.....
.......bbbbbbb......
........ooooo.......''', sleep='''
ww.....ww..ww.....ww
wwwyyywww..wwwyyywww
.yyyyyyy....yyyyyyy.
yykkykkyy..yykkykkyy
ypyyyyypy..ypyyyyypy
.bbbbbbb....bbbbbbb.
..ooooo......ooooo..
.....ww.....ww......
.....wwwyyywww......
......yyyyyyy.......
.....yykkykkyy......
.....ypyyyyypy......
......bbbbbbb.......
.......ooooo........''')
skin(key='masil_bumblebee', pet='bee_trio', name='호박벌 삼형제',
     desc='꿀벌 삼형제처럼 셋이 붙어 다니지만 몸이 털뭉치처럼 동글동글하고 배에 까만 띠, 꽁무니에 하얀 털을 두른 호박벌 삼형제입니다. 날개가 몸에 비해 작아 붕붕 소리만 요란합니다. 남의 마당 꽃밭에 들어가면 셋이 한 송이에 매달려 꽃대를 휘게 합니다.',
     baby=BUM_BABY, adult=BUM_ADULT)

CRY = {'a': '#d8643a', 'b': '#a24024', 'c': '#ec8a5c', 'l': '#f6c09a', 'e': E, 'i': I, 'p': PK}
CRY_BABY = dict(pal=CRY, idle='''
.b............b.
..b..........b..
...b........b...
c.c.b......b.c.c
ccc..aaaaaa..ccc
.cca.aaaaaa.acc.
...aaieaaieaa...
...aaeeaaeeaa...
...apaallaapa...
...b.aallaa.b...
.....aaaaaa.....
...aaa.bb.aaa...''', step_tail='''
....aaa.bb.aaa..''', sleep='''
.b............b.
..b..........b..
cc.b........b.cc
ccc..aaaaaa..ccc
.cca.aaaaaa.acc.
...aakkaakkaa...
...apaallaapa...
...b.aallaa.b...
....ab.bb.ba....''')
CRY_ADULT = dict(pal=CRY, idle='''
.b................b.
..b..............b..
...b............b...
....b..........b....
c.c..b........b..c.c
ccc...aaaaaaaa...ccc
cccc.aaaaaaaaaa.cccc
.cca.aaaaaaaaaa.acc.
....aaaieaaieaaa....
....aaaeeaaeeaaa....
....aapaallaapaa....
...b.aaaallaaaa.b...
....b.aaallaaa.b....
.......aaaaaa.......
....aaab.bb.baaa....''', step_tail='''
.....aaab.bb.baaa...''', sleep='''
.b................b.
..b..............b..
...b............b...
cc..b..........b..cc
ccc...aaaaaaaa...ccc
cccc.aaaaaaaaaa.cccc
.cca.aaaaaaaaaa.acc.
....aaakkaakkaaa....
....aapaallaapaa....
...b.aaaallaaaa.b...
.....aab.bb.baa.....''')
skin(key='masil_crayfish', pet='baby_scorpion', name='아기 가재',
     desc='전갈처럼 집게를 번쩍 들고 다니지만 독침 대신 부채 같은 꼬리를 달고 더듬이가 기다란 아기 가재입니다. 놀라면 뒷걸음질부터 칩니다. 남의 마당 물확 속 돌을 하나씩 들추며 마실을 보냅니다.',
     baby=CRY_BABY, adult=CRY_ADULT)

FSQ = {'a': '#bfae94', 'w': '#f6f0e4', 'm': '#8a7860', 't': '#a8967c', 'n': '#4a3a30', 'e': E, 'i': I, 'p': PK}
FSQ_BABY = dict(pal=FSQ, idle='''
.....aa.....aa.....
....aaaaaaaaaaa....
m...anieaaniena...m
mm..aneeaaneena..mm
mam.apaawnwaapa.mam
maaaaaawwwwwaaaaaam
.maaaaawwwwwaaaaam.
..mmaaawwwwwaaamm..
....mmaawwwaamm....
........ttt........
.......ttttt.......''', step_tail='''
........ttt........
........ttt........''', sleep='''
.....aa.....aa.....
....aaaaaaaaaaa....
m...aakkaaakkaa...m
mam.apaawnwaapa.mam
maaaaaawwwwwaaaaaam
.maaaaawwwwwaaaaam.
..mmaaawwwwwaaamm..
....mmaawwwaamm....''')
FSQ_ADULT = dict(pal=FSQ, idle='''
......aa.........aa......
.....aaaa.......aaaa.....
.....aaaaaaaaaaaaaaa.....
m....aaaieaaaaaieaaa....m
mm...aaaeeaaaaaeeaaa...mm
mam..aapaaawnwaaapaa..mam
maam.aaaaawwwwwaaaaa.maam
maaaaaaaawwwwwwwaaaaaaaam
.maaaaaaawwwwwwwaaaaaaam.
..maaaaaawwwwwwwaaaaaam..
...mmmaaaawwwwwaaaammm...
......mmmaaaaaaammm......
..........ttttt..........
.........ttttttt.........
..........ttttt..........''', step_tail='''
..........ttttt..........
..........ttttt..........
..........ttttt..........''', sleep='''
......aa.........aa......
.....aaaa.......aaaa.....
.....aaaaaaaaaaaaaaa.....
m....aaakkaaaaakkaaa....m
mam..aapaaawnwaaapaa..mam
maam.aaaaawwwwwaaaaa.maam
maaaaaaaawwwwwwwaaaaaaaam
.maaaaaaawwwwwwwaaaaaaam.
..maaaaaawwwwwwwaaaaaam..
...mmmaaaawwwwwaaaammm...
......mmmaaaaaaammm......''')
skin(key='masil_flying_squirrel', pet='ug_whitenight_bat', name='아기 하늘다람쥐',
     desc='흰 밤 박쥐처럼 팔다리 사이에 막을 펼치지만, 막이 보드라운 털로 덮이고 귀가 동글동글하며 납작한 꼬리를 단 아기 하늘다람쥐입니다. 까만 눈이 얼굴의 반입니다. 남의 별채 지붕에서 마당으로 휘익 미끄러져 내려와 인사합니다.',
     baby=FSQ_BABY, adult=FSQ_ADULT)

ALP = {'a': '#f2e6d0', 'l': '#fffaf0', 'd': '#d6c2a0', 'r': '#e8b8a8', 'n': '#7a5a4a', 'f': '#6a5848', 'e': E, 'i': I, 'p': PK}
ALP_BABY = dict(pal=ALP, idle='''
.....ar...ra
.....aa.l.aa
....lllllllll
....aaaaaaaaa
....aieaaaiea
....aeeaaaeea
....apaanaapa
.....aaaaaaa.
.......aaa...
..llllllaaa..
.lllllllllaa.
.llllllllll..
..dd.d..d.dd.
..ff.f..f.ff.''', step_tail='''
...dd.d.d.dd.
...ff.f.f.ff.''', sleep='''
.....ar...ra
.....aa.l.aa
....lllllllll
....aaaaaaaaa
....akkaaakka
....apaanaapa
..llllaaaaaa.
.lllllllllaa.
.llllllllll..''')
ALP_ADULT = dict(pal=ALP, idle='''
.........ar...ra
.........aa.l.aa
........lllllllll
........aaaaaaaaa
........aieaaaiea
........aeeaaaeea
........apaanaapa
.........aaaaaaa.
..........aaaa...
..........aaaa...
..........aaaa...
..lllllllllaaaa..
.llllllllllllaa..
.lllllllllllllll.
..lllllllllllll..
...dd.dd...dd.dd.
...dd.dd...dd.dd.
...ff.ff...ff.ff.''', step_tail='''
....dd.dd.dd.dd..
....dd.dd.dd.dd..
....ff.ff.ff.ff..''', sleep='''
.........ar...ra
.........aa.l.aa
........lllllllll
........aaaaaaaaa
........akkaaakka
........apaanaapa
.........aaaaaaa.
..lllllllllaaaa..
.llllllllllllaa..
.lllllllllllllll.
..lllllllllllll..''')
skin(key='masil_alpaca', pet='baby_girin', name='아기 알파카',
     desc='아기 기린처럼 목이 길쭉하지만 온몸이 구름 같은 털로 부풀고 정수리에 앞머리가 몽실 얹힌 아기 알파카입니다. 바나나처럼 휜 귀를 쫑긋거립니다. 남의 마당에 가면 풀을 오물오물 씹으며 주인을 빤히 쳐다봅니다.',
     baby=ALP_BABY, adult=ALP_ADULT)

RPD = {'a': '#cc5c2c', 'w': '#f6f0e6', 'd': '#3a2420', 'r': '#7e3418', 'n': '#2a1a14', 'e': E, 'i': I, 'p': PK}
RPD_BABY = dict(pal=RPD, idle='''
.ww.......ww...
waw.aaaaa.waw..
.aaaaaaaaaaa...
aawwaaaaawwaa..
aaieaaaaaieaa..
aaeeaaaaaeeaa..
awpwwwnwwwpwa..
.awwwwwwwwwa...
.ddaaaaaaadd.aa
.ddaaaaaaadd.rr
..ddddddddd.aa.
.dd.dd.dd.dd.rr''', step_tail='''
..dd.dd.dd.dd.r''', sleep='''
.ww.......ww...
waw.aaaaa.waw..
.aaaaaaaaaaa...
aawwaaaaawwaa..
aakkaaaaakkaa..
awpwwwnwwwpwa..
.awwwwwwwwwa.aa
.ddaaaaaaaddrr.
.dddddddddddaa.''')
RPD_ADULT = dict(pal=RPD, idle='''
.www.........www...
wawww.aaaaa.wwaw...
.waaaaaaaaaaaaaw...
aaaaaaaaaaaaaaaaa..
aaawwwaaaaawwwaaa..
aaaaieaaaaaieaaaa..
aaaaeeaaaaaeeaaaa..
awwpwwwwnwwwwpwwa..
.awwwwwwwwwwwwwa...
..ddaaaaaaaaadd..aa
.dddaaaaaaaaaddd.rr
..ddaaaaaaaaadd.aa.
..dddddddddddd..rr.
.dddd.......dddd.aa''', step_tail='''
..dddd.....dddd..aa''', sleep='''
.www.........www...
wawww.aaaaa.wwaw...
.waaaaaaaaaaaaaw...
aaaaaaaaaaaaaaaaa..
aaawwwaaaaawwwaaa..
aaaakkaaaaakkaaaa..
awwpwwwwnwwwwpwwa..
.awwwwwwwwwwwwwa.aa
..ddaaaaaaaaadd.rr.
.dddaaaaaaaaadddaa.
..dddddddddddddrr..''')
skin(key='masil_red_panda', pet='ug_brush_panda', name='아기 레서판다',
     desc='붓꼬리 판다처럼 동글동글하지만 털이 단풍처럼 붉고 눈썹과 볼이 하얗고 꼬리에 줄무늬 고리를 두른 아기 레서판다입니다. 놀라면 두 팔을 번쩍 들어 몸을 크게 보이려 합니다. 남의 별채 마루에서는 늘 꼬리를 베고 낮잠을 잡니다.',
     baby=RPD_BABY, adult=RPD_ADULT)

SLP = {'a': '#ecebe6', 'h': '#cfcdc6', 's': '#5a5860', 'n': '#e8a0a8', 'e': '#3a4a3a', 'i': I, 'p': PK}
SLP_BABY = dict(pal=SLP, idle='''
.........a...a.
........aaaaaaa
.ss.....aieaiea
saas....aeeaeea
s..s....paanaap
sa.s.aaaaaaaaa.
.sas.asaasaasa.
..saaaaaaaaaaa.
...hh.hh.hh.hh.''', step_tail='''
....hh.hh.hh.hh''', sleep='''
.........a...a.
........aaaaaaa
.ss.....akkakka
saas....paanaap
s..saaaaaaaaaa.
.sasaasaasaasa.
..saaaaaaaaaaa.''')
SLP_ADULT = dict(pal=SLP, idle='''
............a....a.
...........aaaaaaaa
...........aieaaiea
..ss.......aeeaaeea
.saas......paanaaap
sa..s......aaaaaaa.
s...s..aaaaaaaaaaa.
sa..s.asaasaasaaa..
.saasaaaaaaaaaasa..
..ssaasaasaasaaaa..
....aaaaaaaaaaaaa..
....hh.hh...hh.hh..
....hh.hh...hh.hh..''', step_tail='''
.....hh.hh.hh.hh...
.....hh.hh.hh.hh...''', sleep='''
............a....a.
...........aaaaaaaa
..ss.......akkaakka
.saas......paanaaap
sa..s..aaaaaaaaaaa.
s...s.asaasaasaaa..
sa..saaaaaaaaaaasa.
.saasaasaasaasaaaa.
..ssaaaaaaaaaaaaaa.''')
skin(key='masil_snow_leopard', pet='baby_jangsanbeom', name='아기 눈표범',
     desc='아기 장산범처럼 털이 하얗지만 온몸에 잿빛 꽃무늬 점이 박히고 제 몸만큼 굵은 꼬리를 단 아기 눈표범입니다. 추우면 꼬리를 코끝까지 감아 목도리로 씁니다. 남의 마당 담 위를 사뿐사뿐 걷는 것을 좋아합니다.',
     baby=SLP_BABY, adult=SLP_ADULT)

PNG = {'y': '#c48e58', 'x': '#8a5a30', 'f': '#ecd0ae', 'o': '#3a2620', 'b': '#7a5236', 'e': E, 'i': I, 'p': PK}
PNG_BABY = dict(pal=PNG, lid='f', idle='''
.....yyyyy.......
...yyxyyyxyy.....
..yxyyxyyxyyy....
.yyxyyxyyxyyff...
yxyyxyyxyyxfffff.
xyyxyyxyyxffffieff
yyxyyxyyxyfffpeefo
xyy.bbbbbbbbbbff..
yx..bb.b...b.bb...''', step_tail='''
yx...bb.b.b.bb....''', sleep='''
.....yyyyy.......
...yyxyyyxyy.....
..yxyyxyyxyyy....
.yyxyyxyyxyyff...
yxyyxyyxyyxffffkkf
xyyxyyxyyxffffpffo
yyxyyxyyxybbbbbbb.''')
PNG_ADULT = dict(pal=PNG, lid='f', idle='''
.......yyyyyy........
.....yyxyyyyxyy......
....yxyyxyyxyyxy.....
...yyxyyxyyxyyxyy....
..yxyyxyyxyyxyyxyff..
.yyxyyxyyxyyxyyxffff.
yxyyxyyxyyxyyxyfffieff
xyyxyyxyyxyyxyfffpeefo
yyx.xyyxyyxyyxyfffff..
xy...bbbbbbbbbbbbbb...
y....bb.bb....bb.bb...''', step_tail='''
y.....bb.bb..bb.bb....''', sleep='''
.......yyyyyy........
.....yyxyyyyxyy......
....yxyyxyyxyyxy.....
...yyxyyxyyxyyxyy....
..yxyyxyyxyyxyyxyff..
.yyxyyxyyxyyxyyxfffkkf
yxyyxyyxyyxyyxyyffpffo
xyyxyyxyyxyyxybbbbbb..''')
skin(key='masil_pangolin', pet='ug_tally_hedgehog', name='아기 천산갑',
     desc='셈가지 고슴도치처럼 등을 동그랗게 말지만 가시 대신 솔방울 같은 비늘을 겹겹이 두르고 꼬리가 길쭉한 아기 천산갑입니다. 겁이 나면 공처럼 몸을 말아 굴러갑니다. 남의 마당에서는 개미굴 앞에 앉아 혀를 날름거리다 옵니다.',
     baby=PNG_BABY, adult=PNG_ADULT)
