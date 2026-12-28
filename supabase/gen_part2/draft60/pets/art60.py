JINDO = {'a': '#f4ead6', 'b': '#d6c09a', 'c': '#fffaf0', 'n': '#3a2418', 'r': '#c8463a', 'e': E, 'i': I, 'p': PK}
pet(id='baby_jindo', name='아기 진돗개', grade=1, kind='ward', likes='treat_meat',
    desc='귀가 쫑긋 서고 꼬리가 등 위로 동그랗게 말린 하얀 강아지입니다. 한 번 따른 사람은 끝까지 알아봐서, 먼 데서 발소리만 들려도 꼬리 고리를 빙빙 돌립니다.',
    baby=dict(pal=JINDO, idle='''
.....b...b..
.....bb.bb..
....baaaaab.
....aieaiea.
.aa.aeeaeea.
a..apacncap.
.aaa.aaccc..
..aaaaaaaaa.
..aaaaaaaaa.
..aa.a..a.aa''', step_tail='''
...aa.a.aa.a''', sleep='''
.....b...b..
.....bb.bb..
....baaaaab.
.aa.akkakka.
a..apacncap.
.aaaaaaaaaa.
.aaaaaaaaaaa'''),
    adult=dict(pal=JINDO, idle='''
........b...b..
........bb.bb..
.......baaaaab.
.......aieaiea.
.......aeeaeea.
.aa...apacncap.
a..a...aaccca..
.a.a...rrrrrr..
..aaaaaaaccca..
..aaaaaaaaaaa..
..aaaaaaaaaaa..
..aa.aa...aa.aa
..aa.aa...aa.aa''', step_tail='''
...aa.aa..aa.a.
..aa...aa.a..aa''', sleep='''
........b...b..
........bb.bb..
.......baaaaab.
.aa....akkakka.
a..a..apacncap.
.aaaaaaarrrrrr.
.aaaaaaaaaaaaaa
..aaaaaaaaaaaa.'''))

SLOTH = {'a': '#4a4248', 'h': '#625a62', 'w': '#f2ead8', 'c': '#e2cfb2', 'n': '#2a1a14', 'e': '#120c0e', 'i': I, 'p': PK}
pet(id='baby_sloth_bear', name='아기 늘보곰', grade=3, kind='ward', likes='treat_honey',
    desc='아홉물굽이 물레터 둑에서 어미 등에 업혀 다니던 털북숭이 곰입니다. 가슴에 하얀 V자 무늬가 있고, 낯선 이가 다가오면 두 팔을 번쩍 들어 제가 얼마나 큰지 보여 줍니다. 실은 하나도 안 큽니다.',
    baby=dict(pal=SLOTH, lid='a', line='h', idle='''
..hh.....hh..
.haahaaahaah.
.haaaaaaaaah.
haaieaaaieaah
haaeeaaaeeaah
haapaccccapah
.haaacnncaah.
.haaaaccaaah.
haawaaaaawaah
haaawaaawaaah
.haaawwwaaah.
.aaa.....aaa.''', step_tail='''
..aaa...aaa..''', sleep='''
..hh.....hh..
.haahaaahaah.
.haaaaaaaaah.
haakkaaakkaah
haapacccaapah
.haaacnncaah.
haawaaaaawaah
haaawwwwwaaah
.aaaaaaaaaaa.'''),
    adult=dict(pal=SLOTH, lid='a', line='h', idle='''
..hhh.......hhh..
.haaahaaaaahaaah.
.haaaaaaaaaaaaah.
haaaaaaaaaaaaaaah
haaaieaaaaaieaaah
haaaeeaaaaaeeaaah
haapaaaccccaapaah
.haaaaacnncaaaah.
.haaaaaaccaaaaah.
haaawaaaaaaawaaah
haaaawaaaaawaaaah
haaaaawaaawaaaaah
.haaaaawwwaaaaah.
..haaaaaaaaaaah..
..aaaa.....aaaa..''', step_tail='''
.aaaa.......aaaa.''', sleep='''
..hhh.......hhh..
.haaahaaaaahaaah.
.haaaaaaaaaaaaah.
haaakkaaaaakkaaah
haapaaaccccaapaah
.haaaaacnncaaaah.
haaawaaaaaaawaaah
haaaawaaaaawaaaah
haaaaawwwwwaaaaah
.aaaaaaaaaaaaaaa.'''))

MONG = {'a': '#b89468', 'b': '#8a6a46', 'c': '#ecd8b4', 'd': '#5a4230', 'n': '#3a2418', 'e': E, 'i': I, 'p': PK}
pet(id='little_mongoose', name='꼬마 몽구스', grade=2, kind='shadow', likes='treat_meat',
    desc='둑 갈대밭에서 뒷발로 꼿꼿이 서서 망을 보는 몽구스입니다. 수풀 속에서 뱀 그림자만 스쳐도 털을 부풀리지만, 막상 마주치면 제 꼬리부터 쫓다가 잊어버립니다.',
    baby=dict(pal=MONG, idle='''
......bb...
.....baab.
....aieaia
....aeeaea
....pacnc.
.....aacc.
.....aacc.
....aaacc.
d..aaaacc.
.dbbaaaaa.
..dbaa.aa.''', step_tail='''
..dbaa.a.a''', sleep='''
.......bb..
......baab.
.....akkaka
dd...pacnc.
.dbaaaaaccc
..bbaaaaaaa'''),
    adult=dict(pal=MONG, idle='''
.........bb...
........baab.
.......aieaia
.......aeeaea
.......pacnc.
........aacc.
........aacc.
.......aaacc.
.......aaacc.
d.....aaaacc.
.d...aaaaacc.
.dbbbaaaaaaa.
..ddbaaa.aaa.''', step_tail='''
..ddbaa.a.aa.''', sleep='''
..........bb..
.........baab.
........akkaka
dd......pacnc.
.dbbaaaaaaccc.
..dbbaaaaaaaaa
...ddbbaaaaaa.'''))

LEOP = {'a': '#e8b45a', 'b': '#c08a3a', 'c': '#fbf0d8', 'd': '#4a3424', 'n': '#d0707a', 'e': '#3a5a2a', 'i': I, 'p': PK}
pet(id='baby_leopard', name='아기 표범', grade=3, kind='shadow', likes='treat_meat',
    desc='물빠짐 여울 바위틈에서 낮잠을 자다 깬 아기 표범입니다. 매화꽃 같은 얼룩이 온몸에 찍혀 있어 바위 그늘에 엎드리면 아무도 못 찾지만, 꼬리 끝만은 늘 삐죽 나와 있습니다.',
    baby=dict(pal=LEOP, idle='''
.....b...b..
....baaaaab.
....adaadaa.
d...aieaiea.
d...aeeaeea.
.d..paanaap.
.d..aaccaaa.
.aadaadaaaa.
.adaaaadada.
.aa.a..a.aa.''', step_tail='''
..aa.a.a.aa.''', sleep='''
......b...b.
.....baaaaab
.....adaadaa
.aadaakkakka
adaaapaanaap
.ddaadaadaa.'''),
    adult=dict(pal=LEOP, idle='''
........b...b..
.......baaaaab.
.......adaadaa.
.d.....aieaiea.
d......aeeaeea.
d......paanaap.
.d......accca..
..aaadaaaaaaaa.
..adaaadaadaaa.
..aaadaaadaaaa.
..aa.aa...aa.a.
..aa.aa...aa.a.''', step_tail='''
...aa.aa..aa.a.
..aa...aa.a..a.''', sleep='''
.........b...b.
........baaaaab
........adaadaa
.aadaaaaakkakka
adaaadaapaanaap
aadaaadaaaaaada
.ddddddddddddd.'''))

DUCK = {'a': '#f8d850', 'b': '#e0b030', 'o': '#f08a30', 'w': '#fff4b0', 'e': E, 'i': I, 'p': PK}
pet(id='baby_duckling', name='노란 아기 오리', grade=1, kind='bird', likes='treat_rice',
    desc='물레터 물바퀴 아래 고인 물에서 첫 헤엄을 배운 노란 오리입니다. 처음 본 사람을 어미로 여겨 졸졸 따라다니고, 물웅덩이만 보이면 첨벙 뛰어들었다가 깜짝 놀라 다시 나옵니다.',
    baby=dict(pal=DUCK, lid='a', idle='''
.....aaa...
....aaaaa..
....aaiea..
....aaeeoo.
....apaaoo.
b...aaaa...
.baaaaaaa..
.bbaaaaaa..
..baaaaa...
....o..o...''', step_tail='''
..baaaaa...
.....oo....''', sleep='''
.....aaa...
....aaaaa..
....aakkoo.
b...apaaoo.
.baaaaaaa..
..bbbbbb...'''),
    adult=dict(pal=DUCK, lid='a', idle='''
.......aaaa...
......aaaaaa..
......aaaiea..
......aaaeeooo
......aapaaoo.
.......aaaa...
b......aaaa...
.baaaaaaaaaa..
.bbaawwwaaaa..
..bbaawwwaa...
...bbaaaaa....
.....o...o....
....oo..oo....''', step_tail='''
......oo......
.....oo.o.....''', sleep='''
.......aaaa...
......aaaaaa..
......aaakkooo
......aapaaoo.
b......aaaa...
.baaaaaaaaaa..
.bbaawwwaaaa..
..bbbbbbbbb...'''))

HORN = {'a': '#4a4a52', 'b': '#2e2e34', 'w': '#ece6da', 'y': '#f0c040', 'o': '#e07a30', 'h': '#f6dc7a', 'n': '#3a3a3a', 'e': E, 'i': I, 'p': PK}
pet(id='baby_hornbill', name='아기 코뿔새', grade=3, kind='bird', likes='treat_honey',
    desc='부리 위에 노란 투구가 하나 더 얹힌 아기 코뿔새입니다. 투구가 무거워 자꾸 앞으로 고꾸라지는데, 그럴 때마다 아무 일 없었다는 듯 꽁지깃을 활짝 펴 보입니다.',
    baby=dict(pal=HORN, lid='a', line='b', idle='''
.......hhy...
......aaayy..
.....aaaayyy.
....aawiea.yy
....aaaeeoooo
bb..aaapaoo..
.bbbbaaawww..
..bbbbawwww..
....bbwwww...
.....n.n.....''', step_tail='''
....bbwwww...
......nn.....''', sleep='''
.......hhy...
......aaayy..
.....aaaayyy.
....aaakkoooo
bb..aaapaoo..
.bbbbaaawww..
..bbbbwwwww..'''),
    adult=dict(pal=HORN, lid='a', line='b', idle='''
..........hhy....
.........aaayyy..
........aaaayyyy.
.......aaawiea.yy
.......aaaaeeooooo
.......aaaapaooo..
......baaaaaww....
bb...bbbaaawwww...
.bbbbbbbbaawwww...
..bbbbbbbbwwww....
.....bbbbbwww.....
.........n..n.....
........nn.nn.....''', step_tail='''
..........nn......
.........nn.n.....''', sleep='''
..........hhy....
.........aaayyy..
........aaaayyyy.
.......aaaakkooooo
.......aaaapaooo..
bb...bbbaaawwww...
.bbbbbbbbaawwww...
..bbbbbbbbwwww....'''))

HAM = {'a': '#e8a85a', 'c': '#fbf1dc', 'b': '#c88440', 'n': '#e07a86', 'r': '#f4c8c8', 'y': '#8a5a2a', 'e': E, 'i': I, 'p': PK}
pet(id='baby_hamster', name='볼주머니 햄스터', grade=1, kind='wood', likes='treat_rice',
    desc='볼주머니가 터질 듯 부푼 동그란 햄스터입니다. 볼에 든 것은 언제나 해바라기씨인데, 하나 꺼내 주면 정말 고맙다는 듯 앞발을 모으고 꾸벅 절합니다.',
    baby=dict(pal=HAM, lid='a', idle='''
..rr....rr..
.raaaaaaaar.
.aaaaaaaaaa.
aaieaaaaieaa
aaeeaanaeeaa
cpcccaacccpc
ccccccccccc.
.ccccccccc..
..cc....cc..''', step_tail='''
.cc......cc.''', sleep='''
..rr....rr..
.raaaaaaaar.
.aaaaaaaaaa.
aakkaanaakka
cpcccaacccpc
.cccccccccc.'''),
    adult=dict(pal=HAM, lid='a', idle='''
...rr......rr...
..raaaaaaaaaar..
.aaaaaaaaaaaaaa.
aaaaaaaaaaaaaaaa
aaaieaaaaaaieaaa
aaaeeaaanaaeeaaa
ccpcccaaaaacccpc
ccccccccccccccc.
cccccyycccccccc.
.ccccyycccccccc.
..ccccccccccc...
..ccc......ccc..''', step_tail='''
.ccc........ccc.''', sleep='''
...rr......rr...
..raaaaaaaaaar..
.aaaaaaaaaaaaaa.
aaaaaaaaaaaaaaaa
aaakkaaanaakkaaa
ccpcccaaaaacccpc
ccccccccccccccc.
.ccccccccccccc..'''))

ROOT = {'a': '#f4ecd8', 'b': '#d8c8a4', 'g': '#6ab84a', 'm': '#3a8a34', 'r': '#c8a070', 'w': '#9ad0e8', 'e': E, 'i': I, 'p': PK}
pet(id='ah_root_sprite', name='꼬마 뿌리 정령', grade=4, kind='wood', likes='treat_herb',
    desc='뿌리물 굽이 천장에서 늘어진 뿌리 끝 한 마디가 물방울을 받아 먹고 깨어난 정령입니다. 머리에 돋은 잎 두 장으로 흐름을 읽어서, 물이 멎으려 하면 잎을 바르르 떨며 알려 줍니다. 발끝에서 늘 실뿌리가 꼼지락거립니다.',
    baby=dict(pal=ROOT, lid='a', line='b', idle='''
..gm...mg..
...gm.mg...
....mmm....
...aaaaa...
..aaaaaaa..
.aaieaieaa.
.aaeeaeeaa.
.apaaaaapa.
.aaaaaaaaa.
..aaaaaaa..
...aaaaa...
..r.r.r.r..''', step_tail='''
...aaaaa...
...r.r.r...''', sleep='''
..gm...mg..
...gm.mg...
....mmm....
...aaaaa...
..aaaaaaa..
.aakkakkaa.
.apaaaaapa.
.aaaaaaaaa.
..aaaaaaa..
.r.r.r.r.r.'''),
    adult=dict(pal=ROOT, lid='a', line='b', idle='''
.ggm.....mgg.
..ggm...mgg..
...gmm.mmg...
.....mmm.....
....aaaaa....
...aaaaaaa...
..aaaaaaaaa..
.aaaieaaieaa.
.aaaeeaaeeaa.
.aapaaaaaapa.
.aaaabaaaaaa.
.aaaaabaaaaa.
..aaaaaaaaa..
...aaaaaaa...
....aaaaa....
..r.r.r.r.r..
.r..r...r..r.''', step_tail='''
...r.r.r.r...
..r...r...r..''', sleep='''
.ggm.....mgg.
..ggm...mgg..
...gmm.mmg...
.....mmm.....
....aaaaa....
...aaaaaaa...
..aaaaaaaaa..
.aaakkaakkaa.
.aapaaaaaapa.
.aaaabaaaaaa.
..aaaaaaaaa..
...aaaaaaa...
.r.r.r.r.r.r.'''))

SNAIL = {'a': '#c8e0a0', 'b': '#9ac070', 's': '#d89a5a', 't': '#a8683a', 'h': '#f4c88a', 'e': E, 'i': I, 'p': PK}
pet(id='baby_snail', name='아기 달팽이', grade=1, kind='shell', likes='treat_herb',
    desc='비 갠 뒤 물레터 돌담을 느릿느릿 오르는 아기 달팽이입니다. 등껍데기에 감긴 소용돌이를 세어 보면 나이를 안다고들 하는데, 아직 한 바퀴 반밖에 안 됩니다.',
    baby=dict(pal=SNAIL, lid='a', line='b', idle='''
.........a.a
.........a.a
..ttttt.aaaa
.tsssst.ieie
tsshhsstaeea
tsthttstapap
tssttsstaaaa
.tssssstaaa.
aaaaaaaaaaa.''', step_tail='''
.aaaaaaaaaaa''', sleep='''
..ttttt.....
.tsssst.....
tsshhsst.aa.
tsthttstakka
tssttsstapap
aaaaaaaaaaa.'''),
    adult=dict(pal=SNAIL, lid='a', line='b', idle='''
............a.a.
............a.a.
...tttttt..aaaa.
..tsssssst.aaaaa
.tsshhhhsstieiea
tsshtttthstaeeaa
tsshthhthstapapa
tsshtshthstaaaaa
tsssttthsstaaaa.
.tsssssssst.aaa.
..tttttttt.aaa..
aaaaaaaaaaaaaa..''', step_tail='''
.aaaaaaaaaaaaaa.''', sleep='''
...tttttt.......
..tsssssst......
.tsshhhhsst.....
tsshtttthst.aa..
tsshthhthstaaaa.
tsshtshthstakkaa
tsssttthsstapapa
.tsssssssstaaaa.
aaaaaaaaaaaaaa..'''))

ARMA = {'a': '#c8b4a0', 'b': '#9a8470', 's': '#e2d2bc', 'c': '#f2e6d4', 'n': '#7a5a4a', 'e': E, 'i': I, 'p': PK}
pet(id='baby_armadillo', name='아기 아르마딜로', grade=2, kind='shell', likes='treat_meat',
    desc='등에 띠 모양 껍데기를 두른 아기 아르마딜로입니다. 놀라면 동그랗게 몸을 말아 굴러가는데, 굴러간 김에 그대로 잠들어 버릴 때가 많습니다.',
    baby=dict(pal=ARMA, idle='''
.........a.a.
..sbsbsb.aaa.
.sbsbsbsbaaaa
sbsbsbsbsieaa
sbsbsbsbseeaa
bsbsbsbsbapan
.bbbbbbbbaaa.
.cc.c..c.cc..''', step_tail='''
..cc.c.c.cc..''', sleep='''
....sbsbs....
..sbsbsbsbs..
.sbsbsbsbsbs.
sbsbsbsbsbaaa
bsbsbsbsakkaa
.bbbbbbbbbbb.'''),
    adult=dict(pal=ARMA, idle='''
............a.a.
...sbsbsbsb.aaa.
..sbsbsbsbsbaaaa
.sbsbsbsbsbsaaaa
sbsbsbsbsbsbieaa
sbsbsbsbsbsbeeaa
bsbsbsbsbsbsapan
.bsbsbsbsbsbaaa.
..bbbbbbbbbbaa..
..cc.cc...cc.cc.
..cc.cc...cc.cc.''', step_tail='''
...cc.cc..cc.cc.
..cc...cc.c..cc.''', sleep='''
.....sbsbsb.....
...sbsbsbsbsb...
..sbsbsbsbsbsb..
.sbsbsbsbsbsbsb.
sbsbsbsbsbsbaaa.
bsbsbsbsbsbakkaa
.bsbsbsbsbsbapan
..bbbbbbbbbbbbb.'''))

AXO = {'a': '#f8c0d0', 'b': '#e898b0', 'r': '#e0507a', 'c': '#fde4ec', 'e': E, 'i': I, 'p': '#f07090'}
pet(id='baby_axolotl', name='아기 우파루파', grade=2, kind='water', likes='treat_fish',
    desc='머리 양옆에 깃털 같은 아가미가 세 가닥씩 돋은 분홍 우파루파입니다. 늘 웃는 입을 하고 있어 꾸중을 들어도 웃는 것처럼 보이고, 갈래물 소 바닥에서 천천히 떠올랐다 가라앉기를 되풀이합니다.',
    baby=dict(pal=AXO, idle='''
r.r.......r.r.
.r.raaaaaar.r.
rr.aaaaaaaa.rr
..aaieaaieaa..
rraaeeaaeeaarr
..apaaccaapa..
...aaaaaaaa...
b..aaaaaaaa...
.bbaaaaaaaa...
...aa....aa...''', step_tail='''
..aa......aa..''', sleep='''
r.r.......r.r.
.r.raaaaaar.r.
rr.aaaaaaaa.rr
..aakkaakkaa..
rrapaaccaapa..
b..aaaaaaaa...
.bbbaaaaaaa...'''),
    adult=dict(pal=AXO, idle='''
.r.r.........r.r.
r.r.raaaaaaar.r.r
.rr.aaaaaaaaa.rr.
rr.aaaaaaaaaaa.rr
...aaieaaaieaa...
rr.aaeeaaaeeaa.rr
...apaaacaaapa...
....aaaaaaaaa....
b...aaaaaaaaa....
.b..aaacccaaa....
.bbbaaacccaaa....
..bbbaaaaaaaa....
....aa.....aa....''', step_tail='''
...aa.......aa...''', sleep='''
.r.r.........r.r.
r.r.raaaaaaar.r.r
.rr.aaaaaaaaa.rr.
rr.aaakkaaakkaarr
...apaaacaaapa...
b...aaaaaaaaa....
.bbbaaacccaaa....
..bbbbbbbbbbb....'''))

DUG = {'a': '#a8b4c0', 'b': '#7c8a98', 'c': '#dce4ea', 'n': '#6a5a5a', 'e': E, 'i': I, 'p': PK, 'g': '#6ab84a'}
pet(id='ah_dugong', name='아기 듀공', grade=3, kind='water', likes='treat_herb',
    desc='물레터 앞 얕은 물풀밭에서 풀을 뜯던 아기 듀공입니다. 통통한 주둥이로 물풀을 우물우물 씹으며, 배가 부르면 물 위에 둥실 누워 잠이 듭니다. 배를 쓰다듬으면 꼬리를 한 번 철썩 칩니다.',
    baby=dict(pal=DUG, idle='''
.......aaaa..
......aaaaaa.
.....aieaiea.
.....aeeaeea.
b....apaccpcc
bb..aaaaccncc
.bbaaaaaaccg.
..baaacccaa..
...aaaaaaa...
.....bb......''', step_tail='''
...aaaaaaa...
......bb.....''', sleep='''
.......aaaa..
......aaaaaa.
b....akkakka.
bb...apaccpcc
.bbaaaaaaccnc
..bbaaccccaa.
....bbbbbb...'''),
    adult=dict(pal=DUG, idle='''
..........aaaa...
.........aaaaaa..
........aieaaiea.
........aeeaaeea.
........apaacccpc
b......aaaaaccncc
bb...aaaaaaaacccg
.bbaaaaaaaaaaaa..
..bbaaaaccccaa...
...baaaacccaaa...
....aaaaaaaaa....
......bb..bb.....''', step_tail='''
....aaaaaaaaa....
.......bb.bb.....''', sleep='''
..........aaaa...
.........aaaaaa..
b.......akkaakka.
bb......apaacccpc
.bb..aaaaaaaccncc
..bbaaaaaaaaaccc.
...bbaaacccccaa..
.....bbbbbbbbb...'''))

BLANK = {'w': '#f8f6f0', 'g': '#d8d4cc', 'r': '#e88a9a', 'u': '#8ab0e0', 'e': E, 'i': I, 'p': PK}
pet(id='blanket_ghost', name='이불 쓴 꼬마 귀신', grade=1, kind='ghost', likes='treat_rice',
    desc='빨랫줄에서 날아간 홑이불을 뒤집어쓰고 다니는 꼬마 귀신입니다. 이불 속이 어떻게 생겼는지는 아무도 모르고, 이불 끝을 들춰 보려 하면 꺄 소리를 내며 한 바퀴 돌아 도망갑니다.',
    baby=dict(pal=BLANK, lid='w', line='g', idle='''
....wwww....
..wwwwwwww..
.wwwwwwwwww.
.wwiewwwiew.
.wweewwweew.
.wpwwwwwwpw.
wwwwwwwwwwww
wwwwwwwwwwww
wwwwwwwwwwww
.wgwwgwwgww.
..g..g..g...''', step_tail='''
.wwgwwgwwgw.
...g..g..g..''', sleep='''
....wwww....
..wwwwwwww..
.wwwwwwwwww.
.wwkkwwwkkw.
.wpwwwwwwpw.
wwwwwwwwwwww
wwwwwwwwwwww
.wgwwgwwgww.'''),
    adult=dict(pal=BLANK, lid='w', line='g', idle='''
.....wwwwww.....
...wwwwwwwwww...
..wwwwwwwwwwww..
.wwwwwwwwwwwwww.
.wwwiewwwwiewww.
.wwweewwwweewww.
.wwpwwwwwwwwpww.
wwwwwwwggwwwwwww
wwwwwwwwwwwwwwww
wwwwwwwwwwwwwwww
wwwwwwwwwwwwwwww
.wwgwwwgwwwgwww.
..gw..gw..gww...
...g...g...g....''', step_tail='''
.wwwgwwwgwwwgww.
...gw..gw..gw...
....g...g...g...''', sleep='''
.....wwwwww.....
...wwwwwwwwww...
..wwwwwwwwwwww..
.wwwwwwwwwwwwww.
.wwwkkwwwwkkwww.
.wwpwwwwwwwwpww.
wwwwwwwwwwwwwwww
wwwwwwwwwwwwwwww
.wwgwwwgwwwgwww.'''))

DAGO = {'w': '#f6f4ee', 'g': '#d2cec4', 'y': '#e8c060', 'o': '#c89a3a', 'u': '#9ad0e8', 'e': E, 'i': I, 'p': PK}
pet(id='ah_dagoba_spirit', name='흰 종탑 혼령', grade=4, kind='ghost', likes='treat_rice',
    desc='물레터 둑 위 종 모양 흰 탑에 깃들어 살던 혼령입니다. 꼭대기 금빛 뾰족 끝으로 지나가는 물길 소리를 받아 두었다가, 밤이면 둥근 몸을 조금씩 흔들며 그 소리를 들려줍니다. 머리를 쓰다듬으면 뎅 하고 작게 웁니다.',
    baby=dict(pal=DAGO, lid='w', line='g', idle='''
.....y.....
.....y.....
....yoy....
....ggg....
...wwwww...
..wwwwwww..
.wwiewwiew.
.wweewweew.
.wpwwwwwpw.
wwwwwwwwwww
ggggggggggg
.w.w...w.w.''', step_tail='''
ggggggggggg
..w.w.w.w..''', sleep='''
.....y.....
.....y.....
....yoy....
....ggg....
...wwwww...
..wwwwwww..
.wwkkwwkkw.
.wpwwwwwpw.
wwwwwwwwwww
ggggggggggg'''),
    adult=dict(pal=DAGO, lid='w', line='g', idle='''
.......y.......
.......y.......
......yoy......
......yoy......
.....ggggg.....
......www......
....wwwwwww....
...wwwwwwwww...
..wwwwwwwwwww..
.wwwiewwwiewww.
.wwweewwweewww.
.wwpwwwwwwwpww.
wwwwwwwyywwwwww
wwwwwwyuuywwwww
ggggggggggggggg
.gwwwwwwwwwwwg.
..w.w.....w.w..''', step_tail='''
.gwwwwwwwwwwwg.
...w.w...w.w...''', sleep='''
.......y.......
.......y.......
......yoy......
......yoy......
.....ggggg.....
......www......
....wwwwwww....
...wwwwwwwww...
..wwwwwwwwwww..
.wwwkkwwwkkwww.
.wwpwwwwwwwpww.
wwwwwwyuuywwwww
ggggggggggggggg
.gwwwwwwwwwwwg.'''))

FEN = {'a': '#f0d8a8', 'b': '#d4b07a', 'c': '#fff6e4', 'r': '#f4b8b8', 'n': '#3a2418', 'e': E, 'i': I, 'p': PK}
pet(id='baby_fennec', name='아기 사막여우', grade=2, kind='mirror', likes='treat_meat',
    desc='재받이 담 모래 둔덕에 굴을 파고 살던 아기 사막여우입니다. 제 머리보다 큰 귀로 모래 밑 발소리까지 듣고, 반가운 소리면 귀가 먼저 이쪽을 돌아봅니다. 홀리는 재주가 있다는데 아직은 귀를 접었다 폈다 하는 것뿐입니다.',
    baby=dict(pal=FEN, idle='''
...bb....bb..
...brb..brb..
...brrb.brb..
....brbbrb...
....aaaaaa...
...aieaaiea..
...aeeaaeea..
...pccnccp...
b...accca....
bb.aaaaaaa...
.baaaaaaaa...
..aa.a..a.aa.''', step_tail='''
...aa.a.aa.a.''', sleep='''
...bb....bb..
...brb..brb..
...brrb.brb..
....brbbrb...
....aaaaaa...
...akkaakka..
b..pccnccp...
bbaaaaaaaaa..
.bbaaaaaaaaa.'''),
    adult=dict(pal=FEN, idle='''
......bb.....bb..
......brb...brb..
......brrb.brrb..
......brrbbbrrb..
.......brbbbrb...
.......aaaaaaa...
......aieaaaiea..
......aeeaaaeea..
......pacccccap..
b......acncca....
bb......aaaa.....
.bb..aaaaaaaaa...
..bbaaaaaaaaaa...
...baaaaaaaaaa...
...aa.aa...aa.aa.''', step_tail='''
....aa.aa..aa.a..''', sleep='''
......bb.....bb..
......brb...brb..
......brrb.brrb..
......brrbbbrrb..
.......brbbbrb...
.......aaaaaaa...
......akkaaakka..
bb....pacccccap..
.bbaaaaaacncca...
..bbaaaaaaaaaaa..
...bbaaaaaaaaaa..'''))

LORIS = {'a': '#c8a07a', 'b': '#9a7050', 'c': '#f2e2c4', 'd': '#8a5e3c', 'n': '#5a3a24', 'e': '#1a0e06', 'i': I, 'p': PK}
pet(id='baby_slow_loris', name='아기 늘보원숭이', grade=3, kind='mirror', likes='treat_honey',
    desc='얼굴의 반이 눈인 아기 늘보원숭이입니다. 커다란 눈을 끔뻑이며 바라보면 누구든 멍하니 홀려 손에 든 꿀을 내주고 맙니다. 무엇이든 아주 천천히 하는데, 꿀단지를 열 때만은 번개같이 빠릅니다.',
    baby=dict(pal=LORIS, lid='d', line='n', idle='''
.b........b.
.bb......bb.
.baaaaaaaab.
.adddccddda.
addiedcdieda
addeedcdeeda
.adddcncdda.
..pacccccp..
.aaaaccaaaa.
ab.aaaaaa.ba
.b.aaaaaa.b.
...aa..aa...''', step_tail='''
..aa....aa..''', sleep='''
.b........b.
.bb......bb.
.baaaaaaaab.
.adddccddda.
addkkdcdkkda
.adddcncdda.
..pacccccp..
.aaaaaaaaaa.
aaaaaaaaaaaa'''),
    adult=dict(pal=LORIS, lid='d', line='n', idle='''
..b..........b..
..bb........bb..
..baaaaaaaaaab..
.aaaddddcddddaa.
.addddddcdddddda
addiedddcddiedda
addeedddcddeedda
.adddddcncddddda
..apacccccccapa.
...aaaaacaaaaa..
..aaaaaaaaaaaaa.
.ab.aaaaaaaaa.ba
.b..aaaaaaaaa..b
....aaa...aaa...''', step_tail='''
...aaa.....aaa..''', sleep='''
..b..........b..
..bb........bb..
..baaaaaaaaaab..
.aaaddddcddddaa.
.addddddcdddddda
addkkdddcddkkdda
.adddddcncddddda
..apacccccccapa.
.aaaaaaaaaaaaaaa
aaaaaaaaaaaaaaaa'''))

LAMB = {'w': '#f8f8fa', 'g': '#d6dae6', 'f': '#f4dcc8', 'n': '#c87a7a', 'u': '#a8c8ec', 'e': E, 'i': I, 'p': PK}
pet(id='cloud_lamb', name='몽실 구름 아기 양', grade=2, kind='sky', likes='treat_herb',
    desc='해 멈춘 아랫마을 지붕 위로 낮게 흘러가던 구름 한 덩이가 양이 되어 내려앉았습니다. 털을 만지면 손가락이 쑥 들어가고, 비가 오기 전에는 털이 촉촉하게 젖어 무거워집니다.',
    baby=dict(pal=LAMB, lid='f', line='g', idle='''
...ww.ww....
..wwwwwwww..
.wwwwwwwwww.
.wwffffffww.
wwfieffieffw
.wfeeffeefw.
.wpffnnffpw.
wwwffffffwww
wwwwwwwwwwww
.wwwwwwwwww.
..f..f.f..f.''', step_tail='''
.wwwwwwwwww.
...f.f..f.f.''', sleep='''
...ww.ww....
..wwwwwwww..
.wwwwwwwwww.
.wwffffffww.
wwfkkffkkffw
.wpffnnffpw.
wwwwwwwwwwww
wwwwwwwwwwww
.wwwwwwwwww.'''),
    adult=dict(pal=LAMB, lid='f', line='g', idle='''
....ww..ww......
...wwwwwwwww....
..wwwwwwwwwww...
.wwwwwwwwwwwww..
.wwwfffffffwww..
wwwfieffffiefww.
wwwfeeffffeefw..
.wwpfffnnffpfw..
.wwwffffffffww..
wwwwwwwwwwwwwwww
wwwwwwwwwwwwwwww
wwwwwwwwwwwwwwww
.wwwwwwwwwwwwww.
..ff.ff....ff.ff
..ff.ff....ff.ff''', step_tail='''
...ff.ff..ff.ff.
..ff...ff.f...ff''', sleep='''
....ww..ww......
...wwwwwwwww....
..wwwwwwwwwww...
.wwwwwwwwwwwww..
.wwwfffffffwww..
wwwfkkffffkkfww.
.wwpfffnnffpfw..
wwwwwwwwwwwwwwww
wwwwwwwwwwwwwwww
wwwwwwwwwwwwwwww
.wwwwwwwwwwwwww.'''))

FOAL = {'a': '#f8f6f4', 'b': '#d8d4e4', 'm': '#9ec0f0', 'h': '#6a90d8', 'g': '#e2eafc', 'y': '#f0d070', 'n': '#e0a0b0', 'e': '#2a2a5a', 'i': I, 'p': PK}
pet(id='ah_winged_foal', name='아기 천마', grade=5, kind='sky', likes='treat_honey',
    desc='쌍둥이섬 하늘 끝에서 내려온 날개 달린 아기 망아지입니다. 아직 날개가 몸에 비해 작아 땅에서 세 걸음 뛰어야 겨우 한 뼘 떠오르는데, 떠오르는 순간마다 갈기가 구름처럼 부풀어 오릅니다.',
    baby=dict(pal=FOAL, lid='a', line='b', idle='''
........aa....
.......mmaa...
......mmaaaa..
......mmaieaa.
.g.g..maaeeaaa
.ggg.m.apaaaan
m.gggm..aaaa..
mm.ggaaaaaa...
.m.aaaaaaaa...
...baaaaaab...
...a.a..a.a...
...y.y..y.y...''', step_tail='''
....a.aa.a....
....y.yy.y....''', sleep='''
........aa....
.......mmaa...
......mmaaaa..
.g.g..mmakkaa.
.ggg.mmaapaaan
m.gggaaaaaaa..
mmaaaaaaaaaa..
.yaayaayaa....'''),
    adult=dict(pal=FOAL, lid='a', line='b', idle='''
...........aa....
..........mmaa...
.........mmaaaa..
.........mmaaaaa.
........mmaaieaa.
........mmaaeeaaa
.g..g..mm.aapaaan
.gg.gg.mm..aaaaa.
..ggggmm...aaaa..
m..gggg...aaaa...
mm..ggaaaaaaaa...
.mm.aaaaaaaaaa...
..m.baaaaaaaab...
....aa.a...a.aa..
....aa.a...a.aa..
....yy.y...y.yy..''', step_tail='''
....a.aa..aa.a...
...aa...a.a...aa.
...yy...y.y...yy.''', sleep='''
...........aa....
..........mmaa...
.........mmaaaa..
.........mmaaaaa.
.g..g...mmaakkaa.
.gg.gg.mmaaapaaan
..ggggmmaaaaaaa..
m..ggggaaaaaaa...
mmaaaaaaaaaaaa...
.maaaaaaaaaaaab..
..yyaayyaayyaa...'''))

PUFF = {'a': '#f0d878', 'b': '#c8a848', 'c': '#fff4c8', 'd': '#8a6a3a', 'o': '#e8a040', 'e': E, 'i': I, 'p': PK}
pet(id='baby_puffer', name='아기 가시복', grade=2, kind='venom', likes='treat_fish',
    desc='놀라면 공처럼 부풀어 가시를 세우는 아기 가시복입니다. 가시에 독이 있다고 겁을 주지만, 부푼 채로는 헤엄을 못 쳐서 데굴데굴 굴러다니다 누가 건져 줘야 원래대로 돌아옵니다.',
    baby=dict(pal=PUFF, idle='''
..d..d..d...
.d.aaaaaa.d.
..aaaaaaaa..
daadaaadaaad
.aaaaieaiea.
daaaaeeaeea.
.cccpaaaapo.
dcccccccco.d
.cccccccco..
o.d..d..d.o.''', step_tail='''
.cccccccco..
..d..d..d...''', sleep='''
..d..d..d...
.d.aaaaaa.d.
..aaaaaaaa..
daadaaadaaad
.aaaakkakka.
.cccpaaaapo.
dcccccccco.d
..cccccccc..'''),
    adult=dict(pal=PUFF, idle='''
....d..d..d.....
..d.aaaaaaaa.d..
...aaaaaaaaaa...
.daaadaaadaaad..
..aaaaaaaaaaaa.d
.daaaaaieaiea...
o.aaaaaeeaeea...
oocccccpaaaapoo.
oocccccccccccaao
o.dcccccccccco..
...cccccccccc.d.
.d..cccccccc....
.....d..d..d....''', step_tail='''
.d..cccccccc....
......d..d..d...''', sleep='''
....d..d..d.....
..d.aaaaaaaa.d..
...aaaaaaaaaa...
.daaadaaadaaad..
..aaaaaaaaaaaa.d
.daaaaakkakka...
o.aaaaaaaaaaaa..
oocccccpaaaaaoo.
oocccccccccccaao
..ccccccccccc...'''))

NUDI = {'a': '#8a5ad8', 'b': '#5a3aa8', 'o': '#f0a030', 'y': '#fff060', 'w': '#f6f0ff', 'e': E, 'i': I, 'p': '#f8a0c8'}
pet(id='sea_nudibranch', name='꽃갈기 갯민숭달팽이', grade=3, kind='venom', likes='treat_fish',
    desc='등에 주황빛 꽃갈기를 활짝 펼친 보랏빛 갯민숭달팽이입니다. 고운 빛깔은 "나 먹으면 탈 나요"라는 경고라는데, 정작 본인은 제 빛깔이 예쁜 줄 알고 틈만 나면 물거울에 비춰 봅니다.',
    baby=dict(pal=NUDI, idle='''
...o.o.o...a...a
..oyoyoyo..a...a
..ooooooo.aaaaaa
.aaaaaaaaaaaaaaa
.awawawaaaieaiea
aaaaaaaaaaeeaeea
aaaaaaaaapaaaapa
.aaaaaaaaaaaaaa.
..bbbbbbbbbbbbb.''', step_tail='''
.bbbbbbbbbbbbbb.''', sleep='''
...o.o.o...a...a
..oyoyoyo..a...a
..ooooooo.aaaaaa
.aaaaaaaaaaaaaaa
.awawawaaakkakka
aaaaaaaaapaaaapa
.bbbbbbbbbbbbbb.'''),
    adult=dict(pal=NUDI, idle='''
....o.o.o.o...a...a
...oyoyoyoyo..a...a
...ooooooooo.aaaaaa
..ooaoooaooo.aaaaaa
.aaaaaaaaaaaaaaaaaa
.aawawawawaaaieaiea
aaaaaaaaaaaaaeeaeea
awawawawaaaapaaaapa
aaaaaaaaaaaaaaaaaa.
.aaaaaaaaaaaaaaaa..
..bbbbbbbbbbbbbbb..''', step_tail='''
.bbbbbbbbbbbbbbbb..''', sleep='''
....o.o.o.o...a...a
...oyoyoyoyo..a...a
...ooooooooo.aaaaaa
..ooaoooaooo.aaaaaa
.aaaaaaaaaaaaaaaaaa
.aawawawawaaakkakka
awawawawaaaapaaaapa
aaaaaaaaaaaaaaaaaa.
.bbbbbbbbbbbbbbbb..'''))

CATER = {'a': '#8ad050', 'b': '#5aa030', 'y': '#f0d040', 'h': '#3a7a24', 'r': '#e07a3a', 'e': E, 'i': I, 'p': PK}
pet(id='baby_caterpillar', name='통통 애벌레', grade=1, kind='swarm', likes='treat_herb',
    desc='마디마다 노란 점이 박힌 통통한 연둣빛 애벌레입니다. 하루 종일 잎을 갉아 먹느라 바빠서 부르면 입에 잎을 문 채 고개만 돌립니다. 언젠가 나비가 될 거라고 하는데, 본인은 별로 서두를 생각이 없습니다.',
    baby=dict(pal=CATER, lid='a', line='h', idle='''
.........r.r.
.........r.r.
........aaaaa
.aa.aa.aaieie
ayaayaayaaeea
aaaaaaaaaapap
.bbbbbbbbbaa.
.h.h.h.h.h...''', step_tail='''
..h.h.h.h.h..''', sleep='''
.........r.r.
........aaaaa
.aa.aa.aakkka
ayaayaayaapap
aaaaaaaaaaaa.
.bbbbbbbbbb..'''),
    adult=dict(pal=CATER, lid='a', line='h', idle='''
............r.r..
............r.r..
...........aaaaa.
..........aaaaaaa
.aa.aa.aa.aaieiea
ayaayaayaayaaeeaa
aaaaaaaaaaaaapapa
aaaaaaaaaaaaaaaa.
.bbbbbbbbbbbbbb..
.h.h.h.h.h.h.h...''', step_tail='''
..h.h.h.h.h.h.h..''', sleep='''
............r.r..
...........aaaaa.
..........aaaaaaa
.aa.aa.aa.aakkkka
ayaayaayaayaapapa
aaaaaaaaaaaaaaaa.
.bbbbbbbbbbbbbb..'''))

RAT = {'a': '#9a9aa8', 'b': '#6a6a7a', 'c': '#e6e4ec', 'r': '#f4b0b8', 'n': '#e07a86', 'w': '#7ac0d8', 'e': E, 'i': I, 'p': PK}
pet(id='ah_gnaw_mouse', name='굽이 쏠쥐', grade=3, kind='swarm', likes='treat_rice',
    desc='뿌리물 굽이 뿌리 틈마다 무리 지어 사는 쏠쥐의 막내입니다. 한 마리가 찍 하면 열 마리가 따라 찍 하는데, 이 녀석은 늘 한 박자 늦게 찍 해서 혼자 남은 소리에 제가 놀랍니다. 앞니로 물풀 줄기를 쏠아 피리처럼 붑니다.',
    baby=dict(pal=RAT, idle='''
...rr.rr....
..rbbrbbr...
...aaaaaa...
..aieaieaa..
..aeeaeeaa..
r.apaanaap..
.r.aaccaa...
.raaaccaaa..
..aaacccaa..
...aa..aa...''', step_tail='''
..aa....aa..''', sleep='''
...rr.rr....
..rbbrbbr...
...aaaaaa...
..akkakkaa..
r.apaanaap..
.raaaccaaaa.
..aaaaaaaaa.'''),
    adult=dict(pal=RAT, idle='''
...rrr..rrr....
..rbbbrrbbbr...
..rbbbrrbbbr...
...raaaaaar....
...aaaaaaaa....
..aaieaaieaa...
..aaeeaaeeaa...
..apaaanaaapa..
r..aaaccaaa....
.r..aacccaa....
.r.aaacccaaa...
..raaaccccaa...
...aaaaaaaa....
...aa....aa....''', step_tail='''
..aa......aa...''', sleep='''
...rrr..rrr....
..rbbbrrbbbr...
...raaaaaar....
...aaaaaaaa....
..aakkaakkaa...
r.apaaanaaapa..
.r.aaaccaaaaa..
.raaaaccccaaaa.
..aaaaaaaaaaa..'''))

BUFF = {'a': '#6a6a72', 'b': '#4a4a52', 'h': '#d8ccb4', 'c': '#9a9aa2', 'm': '#3a3a40', 'n': '#2a2a2e', 'e': E, 'i': I, 'p': PK, 'g': '#6ab84a'}
pet(id='baby_water_buffalo', name='아기 물소', grade=2, kind='breaker', likes='treat_herb',
    desc='저수지 물가 진흙에 뒹굴기를 무엇보다 좋아하는 아기 물소입니다. 아직 뿔이 손톱만 한데도 박치기는 제법 셉니다. 진흙 목욕을 마치면 꼭 깨끗한 사람에게 와서 몸을 비빕니다.',
    baby=dict(pal=BUFF, idle='''
.hh......hh.
h.hh....hh.h
...aaaaaa...
..aaaaaaaa..
.aaieaaieaa.
.aaeeaaeeaa.
..apccccpa..
...cnccnc...
b..aaccaa...
.baaaaaaaa..
.aaaaaaaaaa.
.mm.m..m.mm.''', step_tail='''
..mm.m.m.mm.''', sleep='''
.hh......hh.
h.hh....hh.h
...aaaaaa...
..aaaaaaaa..
.aakkaakkaa.
..apccccpa..
b..cnccnc...
.baaaaaaaaa.
.mmmmmmmmmm.'''),
    adult=dict(pal=BUFF, idle='''
.hh..........hh.
h.hh........hh.h
h..hh......hh..h
.....aaaaaa.....
....aaaaaaaa....
...aaieaaieaa...
...aaeeaaeeaa...
....apccccpa....
.....cnccnc.....
b....aaccaa.....
.b.aaaaaaaaaaa..
.baaaaaaaaaaaaa.
..aaaaaaaaaaaa..
..aaaaaaaaaaaa..
..mm.mm...mm.mm.
..mm.mm...mm.mm.''', step_tail='''
...mm.mm..mm.mm.
..mm...mm.m...mm''', sleep='''
.hh..........hh.
h.hh........hh.h
h..hh......hh..h
.....aaaaaa.....
....aaaaaaaa....
...aakkaaakkaa..
....apccccpa....
b....cnccnc.....
.b.aaaaaaaaaaaa.
.baaaaaaaaaaaaa.
..mmmmmmmmmmmmm.'''))

KETTLE = {'a': '#4a4a50', 'b': '#2e2e34', 'h': '#7a7a82', 'o': '#f08a30', 'y': '#ffd060', 'r': '#c83a2a', 'e': '#ffe8a0', 'i': '#fff8e0', 'p': '#f07050'}
pet(id='ah_kettle_spirit', name='꼬마 무쇠솥 정령', grade=3, kind='breaker', likes='treat_rice',
    desc='식은 쇳골 버려진 부엌에서 혼자 남은 작은 무쇠솥이 깨어난 정령입니다. 몸 틈새로 아직 잉걸불이 비쳐서, 화가 나면 솥뚜껑이 들썩이며 김을 뿜고 기쁘면 뚜껑 꼭지가 빨갛게 달아오릅니다.',
    baby=dict(pal=KETTLE, lid='a', line='b', idle='''
.....r.....
....hhh....
..hhhhhhh..
.bbbbbbbbb.
.aaaaaaaaa.
haieaaaieah
haeeaaaeeah
.apaaoaapa.
.aaaoyoaaa.
..aaaoaaa..
..b.....b..''', step_tail='''
..aaaoaaa..
...b...b...''', sleep='''
.....r.....
....hhh....
..hhhhhhh..
.bbbbbbbbb.
haakkaakkah
.apaaoaapa.
.aaaoyoaaa.
..bbbbbbb..'''),
    adult=dict(pal=KETTLE, lid='a', line='b', idle='''
.......rr......
......hhhh.....
...hhhhhhhhhh..
..hhhhhhhhhhhh.
.bbbbbbbbbbbbbb
..aaaaaaaaaaaa.
haaaieaaaaieaah
haaaeeaaaaeeaah
h.apaaaoaaaapa.
..aaaaoyoaaaaa.
..aaaoyyyoaaaa.
...aaaoyoaaaa..
....aaaoaaaa...
...b........b..
..bb........bb.''', step_tail='''
....b......b...
...bb......bb..''', sleep='''
.......rr......
......hhhh.....
...hhhhhhhhhh..
..hhhhhhhhhhhh.
.bbbbbbbbbbbbbb
..aaaaaaaaaaaa.
haaakkaaaakkaah
h.apaaaoaaaapa.
..aaaaoyoaaaaa.
..aaaoyyyoaaaa.
..bbbbbbbbbbb..'''))

HIPPO = {'a': '#b8a0b4', 'b': '#8a7488', 'c': '#e8c8d8', 'n': '#6a4a64', 'w': '#fffaf0', 'e': E, 'i': I, 'p': '#f090a8'}
pet(id='baby_hippo', name='아기 하마', grade=2, kind='giant', likes='treat_herb',
    desc='물 밖으로 눈과 콧구멍만 내놓고 있기를 좋아하는 아기 하마입니다. 하품을 하면 입이 제 몸만큼 벌어져서 다들 놀라지만, 안에는 조그만 앞니 두 개뿐입니다.',
    baby=dict(pal=HIPPO, idle='''
...b...b....
..bab.bab...
..aaaaaaa...
.aaieaieaa..
.aaeeaeeaa..
.apaaaaapa..
cccccccccc..
cncccccncc..
.ccwcccwcc..
b.aaaaaaaa..
.aaaaaaaaaa.
.aa.aa.aa.a.''', step_tail='''
..aa.aa.aa.a''', sleep='''
...b...b....
..bab.bab...
..aaaaaaa...
.aakkakkaa..
.apaaaaapa..
cccccccccc..
cncccccnccaa
.aaaaaaaaaaa'''),
    adult=dict(pal=HIPPO, idle='''
....b.....b.....
...bab...bab....
...aaaaaaaaa....
..aaaaaaaaaaa...
..aaieaaaieaa...
..aaeeaaaeeaa...
..apaaaaaaapa...
.ccccccccccccc..
.ccnccccccncccc.
.cccccccccccccc.
..ccwcccccwccc..
b..aaaaaaaaaaaa.
.baaaaaaaaaaaaaa
..aaaaaaaaaaaaaa
..aaa.aaa..aaa.a
..aaa.aaa..aaa.a''', step_tail='''
...aaa.aaa.aaa.a
..aaa...aaaa...a''', sleep='''
....b.....b.....
...bab...bab....
...aaaaaaaaa....
..aaaaaaaaaaa...
..aakkaaakkaa...
..apaaaaaaapa...
.ccccccccccccc..
.ccnccccccnccccb
..aaaaaaaaaaaaaa
.aaaaaaaaaaaaaaa'''))

GOLEM = {'s': '#9a948a', 'h': '#c8c2b6', 'd': '#6a6460', 'g': '#6ab84a', 'm': '#3a8a34', 'u': '#6ab4e0', 'w': '#c8ecff', 'e': '#2a4a6a', 'i': I, 'p': PK}
pet(id='ah_tank_golem', name='꼬마 둑돌 거인', grade=4, kind='giant', likes='treat_herb',
    desc='옛 저수지 둑에서 떨어져 나온 돌 몇 개가 이끼에 엉겨 붙어 일어선 꼬마 거인입니다. 가슴의 작은 물문으로 물이 졸졸 흘러나오는데, 기분이 좋으면 물줄기가 굵어지고 시무룩하면 한 방울씩 똑똑 떨어집니다.',
    baby=dict(pal=GOLEM, lid='s', line='d', idle='''
...gmgg.....
..sssssss...
.shhhhhhhs..
.sieshsies..
.seeshseess.
.spsssssps..
dsssdddssssd
dsssduudssd.
.ssdwuuwdss.
.sssduudsss.
..ss.uu.ss..
..dd....dd..''', step_tail='''
.ss..uu..ss.
.dd......dd.''', sleep='''
...gmgg.....
..sssssss...
.shhhhhhhs..
.skkshskks..
.spsssssps..
dsssdddssssd
dsssduudssd.
.ssdwuuwdss.
..ddddddddd.'''),
    adult=dict(pal=GOLEM, lid='s', line='d', idle='''
....ggmgg.......
...gsssssmg.....
..sshhhhhhss....
.sshhhhhhhhss...
.ssieshhhiess...
.sseeshhheess...
.sspssssssps....
dssssssssssssd..
dssssdddddsssd..
dsssdduuuddssd..
.sssdwuuuwdsss..
.sssduuuuudsss..
.sssddwuwddsss..
..sss.uuu.sss...
..sss..u..sss...
..ddd.....ddd...''', step_tail='''
.sss...u...sss..
.ddd.......ddd..''', sleep='''
....ggmgg.......
...gsssssmg.....
..sshhhhhhss....
.sshhhhhhhhss...
.sskkshhhkkss...
.sspssssssps....
dssssssssssssd..
dsssdduuuddssd..
.sssdwuuuwdsss..
.sssddwuwddsss..
..ddddddddddd...'''))
