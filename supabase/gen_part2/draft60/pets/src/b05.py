P = {'a': '#f0902a', 'd': '#2e1a10', 'c': '#fbf2e0', 'n': '#3a2418', 'M': '#1e1e2a', 'W': '#ffffff', 'B': '#3a5ab0', 'R': '#e04a3a', 'p': '#f3a0a0', **EYE}
S('ah_white_sangun', 'baby_sangun', '까치 업은 산군',
  '옛 민화 속 까치호랑이가 그림 밖으로 걸어 나온 것 같은 아기 산군입니다. 머리 위에 단짝 까치가 늘 올라앉아 있는데, 까치가 깍깍 잔소리를 하면 산군은 귀를 납작하게 접고 못 들은 척합니다.',
  'boss:6.0 깊은 판 처치 10번',
  F(P, idle='''
.......MM...
......MWMM..
.....MMMWMBB
....aaMWMaa.
....aadadaa.
.d..aieaiea.
a...deeaeed.
d...pccnccp.
.adaadaacccc
.aadaadacca.
.aaaaaaaaaa.
.cc.c...c.cc''', tail='''
..cc.c.c.cc.''', sleep='''
.......MM...
......MMMM..
.....MMMWMBB
....aaMWMaa.
....aadadaa.
....akkakka.
dad.pccnccp.
.adaadaadaaa
.aaaaaaaaaa.'''),
  F(P, idle='''
...........MM...
..........MWMM..
.........MMMWMBB
.........aaMWMaa
.........aadadaa
.d.......aieaiea
a........deeaeed
d........pccnccp
.a.......acccca.
.d.aadaadaadccca
..aadaadaadaccca
..aaadaadaadaaaa
..aaaaaaaaaaaaa.
..aa.aa....aa.aa
..cc.cc....cc.cc''', tail='''
...aa.aa..aa.aa.
..cc...cc.cc..cc''', sleep='''
...........MM...
..........MMMM..
.........MMMWMBB
.........aaMWMaa
.........aadadaa
.........akkakka
.........daaaaad
dad......pccnccp
.adaadaadaadccca
.aaadaadaadaaaaa
..aaaaaaaaaaaaa.'''))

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
  '외뿔 팔족염소가 구름 목장에서 털을 한 번도 깎지 않고 지냈더니, 연보랏빛 털이 솜사탕처럼 부풀어 동그란 솜뭉치가 되어 버렸습니다. 여덟 발굽은 털 밑에 쏙 숨어 종종걸음 칠 때만 보이고, 이마의 외뿔만 금빛으로 빙글 꼬여 있습니다.',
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
..ffff.ffff..''', tail='''
...ffff.ffff.''', sleep='''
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
..ffff....ffff..''', tail='''
...ffff..ffff...''', sleep='''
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

P = {'a': '#c8a088', 'b': '#9a7058', 'T': '#dcb89e', 'V': '#b48a70', 'f': '#7a5038', 'U': '#5ab8f0', 'u': '#bfe8ff', 't': '#fffaf0', 'p': '#f3a0a0', **EYE}
S('ah_snow_mammoth', 'ug_seal_mammoth', '물 뿜는 매머드',
  '물레터 저수지 물가에서 물장난에 맛을 들인 아기 매머드입니다. 봉인 자국이 있던 이마 위로 코를 번쩍 치켜들고 분수처럼 물을 뿜어 올리는데, 물이 다 자기 머리 위로 떨어져서 늘 털이 촉촉합니다.',
  'tally:물레터 낚시 100번',
  F(P, noline='u', idle='''
...U...U...U...
....u..U..u....
.....uUUUu.....
......VTV......
...fffVTVfff...
..aaaaVTVaaaa..
.baaaaVTVaaaab.
bbaaaaVTVaaaabb
bbaieaVTVaieabb
bbaeeaVTVaeeabb
bbapaaVTVaapabb
.bbaaaVTVaaabb.
..aaataaataaa..
..aaa.....aaa..
..bb..bb...bb..''', step='''
..u...U...u....
...U..U..U.....
....U.UUU.U....
......VTV......
...fffVTVfff...
..aaaaVTVaaaa..
.baaaaVTVaaaab.
bbaaaaVTVaaaabb
bbaieaVTVaieabb
bbaeeaVTVaeeabb
bbapaaVTVaapabb
.bbaaaVTVaaabb.
..aaataaataaa..
..aaa.....aaa..
...bb.bb..bb...''', sleep='''
...fffffffff...
..aaaaaaaaaaa..
.baaaaaaaaaaab.
bbaaaaaaaaaaabb
bbakkaaaaakkabb
bbapaaVTVaapabb
.bbaaaVTVaaabb.
..aaatVTVtaaa..
.aaaaaaTaaaaaa.'''),
  F(P, noline='u', idle='''
...U.....U.....U...
....u....U....u....
.....u..UUU..u.....
........VTV........
....ffffVTVffff....
...aaaaaVTVaaaaa...
..aaaaaaVTVaaaaaa..
.baaaaaaVTVaaaaaab.
bbaaaaaaVTVaaaaaabb
bbaaieaaVTVaaieaabb
bbaaeeaaVTVaaeeaabb
bbaapaaaVTVaaapaabb
.bbaaaaaVTVaaaaabb.
..aaaataaaaataaaa..
..aaaaataaataaaaa..
..aaaaa.....aaaaa..
..bb.bb.bb...bb.bb.''', step='''
..u......U......u..
...U.....U.....U...
....U...UUU...U....
........VTV........
....ffffVTVffff....
...aaaaaVTVaaaaa...
..aaaaaaVTVaaaaaa..
.baaaaaaVTVaaaaaab.
bbaaaaaaVTVaaaaaabb
bbaaieaaVTVaaieaabb
bbaaeeaaVTVaaeeaabb
bbaapaaaVTVaaapaabb
.bbaaaaaVTVaaaaabb.
..aaaataaaaataaaa..
..aaaaataaataaaaa..
..aaaaa.....aaaaa..
...bb.bb.b..bb.bb..''', sleep='''
....fffffffffff....
...aaaaaaaaaaaaa...
..aaaaaaaaaaaaaaa..
.baaaaaaaaaaaaaaab.
bbaaaaaaaaaaaaaaabb
bbaakkaaaaaaakkaabb
bbaapaaaVTVaaapaabb
.bbaaaaaVTVaaaaabb.
..aaaataVTVataaaa..
.aaaaaaaaTaaaaaaaa.'''))
