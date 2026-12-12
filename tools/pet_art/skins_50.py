E = '#2a1a14'; PK = '#f3a0a0'
SKINS = []
def skin(**kw): SKINS.append(kw)

FROG = {'a': '#a8a04a', 'b': '#7a7430', 'c': '#f2e4a8', 'y': '#fbf4d4', 'e': E, 'i': '#ffffff', 'p': PK}
FROG_BABY = dict(pal=FROG, idle='''
.....aaaaa..
...aaaaaaaa.
..aaaaieaie.
.baaaaeeaee.
.aabaapcccp.
aaaaaacyyyc.
.abaaacyyyc.
..aa.a..aa..''', step_tail='''
...aa.a.aa..''', sleep='''
.....aaaaa..
...aaaaaaaa.
..aaaaakkakk
.baaaapcccp.
aaaaaacyyyc.
.abbaacyyycc''')
FROG_ADULT = dict(pal=FROG, idle='''
.......aaaaaa..
.....aaaaaaaaa.
....aaaaaieaaie
...baaaaaeeaaee
..aabaaaapccccp
.aaaaabaacyyyyc
aabaaaaaacyyyyc
.aaabaaaacyyyyc
..aaaaaaaacccc.
..aaa.aa..aa.aa''', step_tail='''
..aa.aa...aa.aa''', sleep='''
.......aaaaaa..
.....aaaaaaaaa.
....aaaaakkaakk
..aabaaaapccccp
.aaaaabaacyyyyc
aabaaaaaacyyyyc
.aaabaaaacyyyyc
.aaaaaaaaaccccc''')
skin(key='ug_breath_frog', pet='little_toad', name='숨 부푼 맹꽁이',
     desc='두꺼비 사촌인 동글동글한 맹꽁이입니다. 숨을 한껏 들이쉬면 턱밑과 배가 풍선처럼 빵빵하게 부풀어 데굴 굴러갈 것 같고, 후 내쉬면서 맹, 꽁 하고 웁니다. 붉은바람벌 모래 웅덩이 가에서 비 오기만 기다립니다.',
     baby=FROG_BABY, adult=FROG_ADULT)

LION = {'a': '#bcb4a4', 'b': '#8e877a', 'm': '#6e6a62', 'n': '#a49c8c', 'r': '#c0392b', 'y': '#e2dccc', 'q': '#3a2a20', 'e': E, 'i': '#ffffff', 'p': PK}
LION_BABY = dict(pal=LION, idle='''
....nm.mn...
...nmnmnmnm.
...maaaaaaam
..nmaieaiean
.n.maeeaeeam
nmn.paaqaapm
.n..mrrrrmn.
.nabaabaayy.
..aaaaaaayyy
..aa.a..a.aa''', step_tail='''
...aa.a.a.a.''', sleep='''
....nm.mn...
...nmnmnmnm.
...maaaaaaam
.n.makkakkam
nmn.paaqaapm
.nabmmrrmmyy
.aaaaaaaaayy''')
LION_ADULT = dict(pal=LION, idle='''
.......nm.mn....
......nmnmnmnm..
.....nmnmnmnmnm.
.....mmaaaaaaamm
....nmaaieaieaam
..n..maaeeaeeamn
.nmn.mnpaaqaapnm
.n.n..mmrrrrmmm.
.nm..mabaabaaayy
..nmaaaaaaaaayyy
...abaaaaaaaayy.
...aaaaaaaaaaaa.
...aa.aa...aa.aa
...bb.bb...bb.bb''', step_tail='''
....aa.aa.aa.aa.
....bb.bb.bb.bb.''', sleep='''
.......nm.mn....
......nmnmnmnm..
.....nmnmnmnmnm.
.....mmaaaaaaamm
..n..maakkakkaam
.nmn.mnpaaqaapnm
.n.n.mmmmrrmmmyy
.nmaabaabaabaayy
.aaaaaaaaaaaaaa.''')
skin(key='ug_wall_stonelion', pet='baby_haetae', name='성문 아기 돌사자',
     desc='해태와 닮았지만 뿔 대신 돌을 깎은 곱슬 갈기를 인 아기 돌사자입니다. 성문과 담장 앞에 앉아 앞발로 돌 공을 꼭 누르고 지키는 것이 일이라, 공을 빼앗으려 하면 갈기를 부풀리며 볼을 붉힙니다. 목에는 붉은 끈을 맸습니다.',
     baby=LION_BABY, adult=LION_ADULT)

FLY = {'o': '#e8783a', 'c': '#f6ead6', 'a': '#4a4058', 'w': '#dfe4f0', 'l': '#b0b8d0', 'n': '#4a4058', 'g': '#e8f870', 'h': '#fffcd0', 'e': E, 'i': '#ffffff', 'p': PK}
FLY_BABY = dict(pal=FLY, lid='c', idle='''
..n............n..
...n..........n...
....n........n....
......oooooo......
.ww..oooooooo..ww.
wwww.ciecciec.wwww
wllw.ceecceec.wllw
wwww.pccccccp.wwww
wwww.aaaaaaaa.wwww
.ww..aaggggaa..ww.
......gghhgg......
.......gggg.......''', step='''
..n............n..
...n..........n...
....n........n....
......oooooo......
wwww.oooooooo.wwww
wllw.ciecciec.wllw
wwww.ceecceec.wwww
.ww..pccccccp..ww.
.....aaaaaaaa.....
.....aaggggaa.....
......gghhgg......
.......gggg.......''', sleep='''
..n............n..
...n..........n...
....n........n....
......oooooo......
.ww..oooooooo..ww.
wwww.cccccccc.wwww
wllw.ckkcckkc.wllw
wwww.pccccccp.wwww
.ww..aaggggaa..ww.
......gghhgg......''')
FLY_ADULT = dict(pal=FLY, lid='c', idle='''
..nn..............nn..
....n............n....
.....n..........n.....
......n........n......
.......oooooooo.......
.www..oooooooooo..www.
wwwww.cciecciecc.wwwww
wllww.cceecceecc.wwllw
wwwww.cpccccccpc.wwwww
wwwww.aaaaaaaaaa.wwwww
.www..aaaaaaaaaa..www.
......aaggggggaa......
......gggghhgggg......
.......gghhhhgg.......
........gggggg........''', step='''
..nn..............nn..
....n............n....
.....n..........n.....
......n........n......
.......oooooooo.......
wwwww.oooooooooo.wwwww
wllww.cciecciecc.wwllw
wwwww.cceecceecc.wwwww
wwwww.cpccccccpc.wwwww
.www..aaaaaaaaaa..www.
......aaaaaaaaaa......
......aaggggggaa......
......gggghhgggg......
.......gghhhhgg.......
........gggggg........''', sleep='''
..nn..............nn..
....n............n....
.....n..........n.....
......n........n......
.......oooooooo.......
.www..oooooooooo..www.
wwwww.cccccccccc.wwwww
wllww.cckkcckkcc.wwllw
wwwww.cpccccccpc.wwwww
.www..aaggggggaa..www.
......gggghhgggg......
.......gggggggg.......''')
skin(key='ug_light_firefly', pet='bj_silkmoth', name='빛꽁지 아기 반딧불이',
     desc='누에나방과 몸집이 꼭 같은 아기 반딧불이입니다. 주황 모자를 쓴 것 같은 머리에 꽁무니가 동그랗게 빛나서, 어두운 방에서는 빛 한 줄을 그으며 종종 걸어 다닙니다. 쓰다듬으면 꽁무니 빛이 두어 번 깜빡여 대답합니다.',
     baby=FLY_BABY, adult=FLY_ADULT)

FOX = {'a': '#e8c48a', 'p': '#f4b0a0', 'c': '#fbf2dc', 'n': '#3a2418', 't': '#4a3424', 'e': E, 'i': '#ffffff'}
FOX_BABY = dict(pal=FOX, idle='''
...a......a.
...aa....aa.
...apa..apa.
...apaaaapa.
....aaaaaaa.
....aieaiea.
....aeeaeea.
.t..paanaap.
tta.acccaaa.
.taaaaaaaaa.
.aa...a..aa.''', step_tail='''
..aa..aa.a..''', sleep='''
...a......a.
...aa....aa.
...apa..apa.
....aaaaaaa.
....akkakka.
.t..paanaap.
ttaaacccaaaa
.taaaaaaaaa.''')
FOX_ADULT = dict(pal=FOX, idle='''
.....a......a.
.....aa....aa.
.....apa..apa.
.....appaappa.
......aaaaaaa.
......aieaiea.
......aeeaeea.
.tt...paanaap.
ttaa..acccaa..
.taaaaacccaaa.
..aaaaaaaaaaa.
.aaaa....aa.a.''', step_tail='''
.aa.aa..aa.a..''', sleep='''
.....a......a.
.....aa....aa.
.....apa..apa.
......aaaaaaa.
......akkakka.
.tt...paanaap.
ttaaaaacccaaaa
.taaaaaaaaaaa.
..aaaaaaaaaaa.''')
skin(key='ug_sand_fennec', pet='hare', name='모래바람 아기 사막여우',
     desc='산토끼처럼 귀가 크지만, 귀가 옆으로 활짝 펼쳐진 아기 사막여우입니다. 모래빛 털에 꼬리 끝만 까맣고, 큰 귀로 모래 밑에서 바스락거리는 소리까지 다 듣습니다. 바람이 불면 귀를 납작 접고 눈만 깜빡입니다.',
     baby=FOX_BABY, adult=FOX_ADULT)

CHEST = {'l': '#b07a46', 'm': '#7a4e2c', 'h': '#d8a84a', 'd': '#140c08', 'a': '#c08a54', 'b': '#9a6a3c', 'f': '#3a3a40', 'g': '#7a4e2c', 'r': '#f8f4ea', 'e': '#ffe08a', 'i': '#ffffff', 'p': PK}
CHEST_BABY = dict(pal=CHEST, lid='d', idle='''
....hh....
.llllllll.
mmmmmmmmmm
.rdieiedr.
fpaaaaaapf
.aabbbbaa.
.aaaaaaaa.
.abbbbbba.
faaaaaaaaf
.g......g.''', step_tail='''
..g....g..''', sleep='''
....hh....
.llllllll.
mmmmmmmmmm
.rddddddr.
fpaaaaaapf
.aabbbbaa.
.aaaaaaaa.
fgaaaaaagf''')
CHEST_ADULT = dict(pal=CHEST, lid='d', idle='''
......hh......
..llllllllll..
.llllllllllll.
mmmmmmmmmmmmmm
.rddieddieddr.
fpaaaaaaaaaapf
faabbbbbbbbaaf
.aaaaaaaaaaaa.
.aabbbbbbbbaa.
.aaaaaaaaaaaa.
faabbbbbbbbaaf
faaaaaaaaaaaaf
.gg........gg.''', step_tail='''
..gg......gg..''', sleep='''
......hh......
..llllllllll..
.llllllllllll.
mmmmmmmmmmmmmm
.rddddddddddr.
fpaaaaaaaaaapf
faabbbbbbbbaaf
.aaaaaaaaaaaa.
.aabbbbbbbbaa.
.aaaaaaaaaaaa.
faabbbbbbbbaaf
fgaaaaaaaaaagf''')
skin(key='cx_grain_chest', pet='cracked_jar', name='갈무리 뒤주 정령',
     desc='장독 대신 곡식을 갈무리하던 작은 뒤주에 깃든 정령입니다. 쇠 장식 박은 네모난 몸에 짧은 다리가 달려 아장아장 걷고, 뚜껑 틈으로 두 눈과 쌀알 몇 톨이 빼꼼 내다봅니다. 배가 부르면 뚜껑을 꼭 닫고 잠이 듭니다.',
     baby=CHEST_BABY, adult=CHEST_ADULT)
