P = {'a': '#f8fafe', 'b': '#c9d6ea', 'H': '#8ab8e8', 'h': '#f6b0c8', 'S': '#f08aa8', 'M': '#e05a5a', 'n': '#f08a2c', 't': '#8a5a36', 'e': '#2a2830', 'i': '#ffffff', 'p': '#f6a6c0'}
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
