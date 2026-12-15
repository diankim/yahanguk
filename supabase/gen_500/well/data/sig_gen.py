import json
def q(s): return "'" + s.replace("'", "''") + "'"
def arr(v):
    return 'jsonb_build_array('+', '.join(q(x) if isinstance(x,str) else obj(x) if isinstance(x,dict) else arr(x) if isinstance(x,list) else str(x) for x in v)+')'
def obj(d):
    parts=[]
    for k,v in d.items():
        if isinstance(v,dict): vv=obj(v)
        elif isinstance(v,list): vv=arr(v)
        elif isinstance(v,bool): vv='true' if v else 'false'
        elif isinstance(v,(int,float)): vv=str(v)
        else: vv=q(v)
        parts.append(q(k)+', '+vv)
    return 'jsonb_build_object('+', '.join(parts)+')'
def S(name, sev, frm, tell, due, need, hit, ok, fail, tgt=False, boss=False):
    d={'name':name,'sev':sev,'from':frm,'tell':tell,'due':due,'need':need,'hit':hit,'ok':ok,'fail':fail}
    if tgt: d['tgt']=True
    if boss: d['boss']=True
    return d
A=lambda t,*acts: {'t':t,'acts':list(acts)} if acts else {'t':t}
H=lambda who,dmg=0,**kw: dict({'who':who,'dmg':dmg},**kw)
SIG={
 'heavy': S('강타',1,1,'{who} 몸을 낮추고 한 사람을 노려본다.','{who} 몸을 날린다!',A('tgt','guard'),H('tgt',45),'노려진 사람이 받아 냈다.','노려진 사람이 고스란히 얻어맞았다.',tgt=True),
 'sweep': S('휩쓸기',1,1,'{who} 꼬리를 크게 뒤로 젖힌다.','{who} 꼬리로 바닥을 쓸어 온다!',A('all','guard'),H('bad',35),'모두 버텨 냈다.','버티지 못한 이들이 나뒹굴었다.'),
 'ring': S('물기둥',1,1,'{who} 발밑의 물이 소용돌이치며 솟구칠 채비를 한다.','{who} 주위로 물기둥이 터져 오른다!',A('all','back'),H('bad',35),'모두 물러나 있었다.','곁에 남아 있던 이들이 물기둥에 튕겨 났다.'),
 'puddle': S('발밑 웅덩이',1,1,'한 사람의 발밑에 검은 물이 고이기 시작한다.','발밑 물이 끓어오른다!',A('tgt','back'),H('tgt',45),'발밑을 노린 물이 빈자리를 때렸다.','그 자리에 서 있던 사람 발밑에서 물이 터졌다.',tgt=True),
 'leech': S('흡혈',1,1,'{who} 입을 벌려 물기를 빨아들이기 시작한다.','{who} 목을 꿀렁이며 물을 들이켠다.',A('any','counter'),H('none',0,heal=20),'빨아들이던 물줄기가 끊겼다.','물기를 다 빨아들여 상처가 아물었다.'),
 'poison': S('독물',2,11,'{who} 한 사람에게 검푸른 물을 뱉었다.','검푸른 물이 살갗을 파고든다.',A('tgt','hold','item'),H('tgt',50),'독물이 살갗에 스미지 못했다.','독물이 번져 맞은 사람이 크게 상했다.',tgt=True),
 'jeer': S('비웃음',1,21,'{who} 한 사람을 향해 낄낄거리며 비웃는다.','비웃음이 귀에 들러붙는다.',A('call'),H('tgt',10,curse='frail'),'이름을 불러 주자 비웃음이 흩어졌다.','비웃음에 맞은 사람의 기가 꺾였다.',tgt=True),
 'lull': S('자장가',2,61,'{who} 낮게 웅얼거리는 노래를 시작한다.','노랫소리에 눈꺼풀이 무거워진다.',A('call'),H('all',15,curse='bound'),'이름이 불려 모두 정신을 차렸다.','모두 잠결에 손이 풀렸다.'),
 'para': S('저림',2,41,'{who} 꼬리 끝에서 찌릿한 물빛이 튄다.','찌릿한 물이 한 사람에게 날아든다!',A('tgt','guard','item'),H('tgt',30,curse='bound'),'몸을 웅크려 저림을 흘려보냈다.','맞은 사람의 손발이 저려 굳었다.',tgt=True),
 'gaze': S('물빛 눈',3,81,'{who} 두 눈을 물빛으로 번쩍이기 시작한다.','{who} 번쩍이는 눈으로 방 안을 훑는다!',A('all','hold'),H('bad',70,curse='blind'),'아무도 눈을 마주치지 않았다.','눈을 마주친 이들이 얼어붙었다.'),
 'stun': S('물보라 떨림',3,91,'{who} 몸을 부르르 떨며 물방울을 머금는다.','{who} 물방울을 사방으로 터뜨린다!',A('all','guard','item'),H('bad',30,curse='frail'),'모두 몸을 웅크려 물보라를 흘려보냈다.','물보라를 맞은 이들이 휘청이며 약해졌다.'),
 'burst': S('부풀어 터짐',2,41,'{who} 몸이 물을 머금고 둥글게 부풀어 오른다.','{who} 금방이라도 터질 듯 부르르 떤다!',A('half','counter'),H('all',60),'부푼 몸을 찔러 바람을 뺐다.','부풀던 몸이 터져 모두를 덮쳤다.'),
 'pull': S('소용돌이',3,101,'{who} 주위의 물을 소용돌이치게 끌어당긴다.','소용돌이 한가운데로 몸이 끌려간다!',A('all','back'),H('bad',70,curse='heavy'),'모두 물살 밖으로 빠져나왔다.','미처 빠져나오지 못한 이들이 소용돌이에 짓눌렸다.'),
 'split': dict(S('갈라 치기',3,161,'{who} 한 사람을 꼬리로 감아 들어 올린다.','물살이 둘로 갈라져 쏟아진다!',A('split'),H('all',50),'갈라진 물살을 저마다 받아 냈다.','갈라진 물살에 모두 휩쓸렸다.',tgt=True), need={'t':'split','tgt':['back'],'rest':['guard']}),
 'seq': dict(S('두 겹 물결',3,171,'{who} 숨을 두 번에 나눠 깊게 들이쉰다.','두 겹 물결이 잇달아 밀려온다!',A('seq'),H('all',50,curse='heavy'),'두 겹 물결을 차례로 넘겼다.','두 겹 물결에 몸이 짓눌렸다.'), need={'t':'seq','first':['hold'],'then':['back']}, span=2),
 'chorus': S('엇갈린 노래',3,181,'{who} 여러 목소리로 한꺼번에 노래하기 시작한다.','노랫소리가 한데 겹쳐 울린다!',A('distinct'),H('all',45,curse='frail'),'겹친 노래가 서로 엇갈려 흩어졌다.','겹친 노래에 모두 기가 꺾였다.'),
 'drag': dict(S('물밑 끌기',3,191,'{who} 한 사람의 발목을 물밑에서 움켜쥔다.','물밑으로 힘껏 끌어당긴다!',A('pair'),H('tgt',120),'끌려가던 사람을 붙잡아 끌어 올렸다.','붙잡힌 사람이 물밑 깊이 끌려갔다.',tgt=True), need={'t':'pair','tgt':['hold'],'rest':['call']}),
 'death': dict(S('망자의 호명',3,151,'{who} 한 사람의 이름을 물밑으로 부르기 시작한다 — 셋을 세면 끌려 들어간다.','물밑에서 마지막으로 이름을 부른다!',A('doom'),H('tgt',999),'불린 이름을 물 위로 되찾았다.','불린 사람이 물밑으로 끌려 들어갔다.',tgt=True), span=3),
}
PAS={
 'regen':{'name':'물 먹는 살갗','from':1,'pct':5,'line':'{who} 상처가 물을 머금고 아문다.'},
 'charge':{'name':'돌진','from':1,'dmg':30,'line':'{who} 싸움이 열리자마자 한 사람에게 들이받았다.'},
 'thorns':{'name':'가시 비늘','from':31,'dmg':8,'line':'가시 비늘에 찔렸다.'},
 'frog':{'name':'두꺼비 사냥','from':121,'line':'{who} 두꺼비가 된 {tgt}을(를) 한입에 삼켰다!'},
 'skin':{'name':'굳은 비늘','from':51,'every':3,'cut':80,'line':'{who} 온몸에 굳은 비늘을 세웠다 — 칼이 잘 들지 않는다.'},
 'rage':{'name':'끓어오름','from':61,'round':5,'atk':50,'line':'{who} 길게 울부짖는다 — 기세가 끓어오른다.'},
 'preb':{'name':'먹이 삼키기','from':71,'atk':40,'cue':'{who} 무언가를 우물우물 삼키는 중이다.','line':'{who} 배를 채운 기운이 넘친다.'},
 'evade':{'name':'몸 사리기','from':91,'every':4,'line':'{who} 몸을 잔뜩 웅크린다 — 칼끝이 미끄러질 것이다.'},
 'last':{'name':'절명의 일격','from':101,'below':20,'dmg':70,'guard':50,'tell':'{who} 쓰러지기 직전, 남은 힘을 끌어모은다 — 「{move}」이(가) {tgt}을(를) 노린다!','hit':'「{move}」이(가) {tgt}에게 꽂혔다!','moves':{'bird':'절명의 날갯짓','shell':'절명의 집게질','ghost':'절명의 곡소리','venom':'절명의 독침','wood':'절명의 가시뿌리','shadow':'절명의 그림자 칼','water':'절명의 물너울','swarm':'절명의 떼 몰이','ward':'절명의 주문','mirror':'절명의 거울빛','breaker':'절명의 들이받기','sky':'절명의 벼락','giant':'절명의 내려찍기'}},
 'doom':{'name':'마지막 해일','boss':True,'below':15,'every':3,'pct':80,'line':'{who} 남은 물을 모두 끌어올려 쏟아붓는다!'},
}
BS={
 'adds': S('새끼 부르기',2,1,'{who} 물속에서 새끼들을 불러낸다.','새끼들이 물 위로 몰려 올라온다!',A('adds'),H('none',0),'새끼들이 우두머리 곁을 둘러쌌다.','새끼들이 우두머리 곁을 둘러쌌다.',boss=True),
 'adds_wipe': S('새끼 떼',3,101,'{who} 물속에서 새끼 떼를 불러낸다.','새끼 떼가 물 위로 몰려 올라온다!',A('adds'),H('none',0),'새끼 떼가 우두머리 곁을 둘러쌌다.','새끼 떼가 우두머리 곁을 둘러쌌다.',boss=True),
 'field': S('끓는 웅덩이',2,1,'{who} 한 사람의 발밑에 넓은 웅덩이를 편다.','웅덩이가 끓는다!',A('tgt','back','item'),H('tgt',55),'웅덩이를 벗어났다.','웅덩이 위에서 물이 끓어 살을 파고들었다.',tgt=True,boss=True),
 'push': S('밀쳐 내기',2,1,'{who} 커다란 물덩이를 모은다.','물덩이가 터지며 모두를 밀쳐 낸다!',A('all','guard'),H('bad',40,curse='heavy'),'모두 발을 디디고 버텼다.','밀려난 이들이 벽에 부딪혔다.',boss=True),
 'fear': S('검은 물안개',2,1,'{who} 배 밑으로 검은 안개가 피어오른다.','안개가 방을 덮는다!',A('all','hold'),H('bad',35,curse='bound'),'안개를 들이마신 사람이 없었다.','안개를 들이마신 이들이 손을 놓았다.',boss=True),
 'blast': S('큰 폭발',3,1,'{who} 온몸의 물을 한 점으로 모으기 시작한다.','한 점으로 모인 물이 터지려 한다!',A('call'),H('all',60),'이름을 불러 기운을 끊었다.','큰 폭발이 모두를 휩쓸었다.',boss=True),
 'roar': S('물너울 외침',2,1,'{who} 방 끝으로 물러나 숨을 크게 들이쉰다.','{who} 방을 가로지르는 물너울 외침을 내지른다!',A('all','back'),H('bad',40),'모두 외침이 닿지 않는 데로 물러나 있었다.','가까이 있던 이들이 외침에 휩쓸렸다.',boss=True),
}
KITS=[
 ['heavy','sweep','ring','puddle','poison'],
 ['heavy','ring','puddle','adds','sweep'],
 ['heavy','field','fear','heavy','field','fear'],
 ['puddle','adds','sweep','ring','fear'],
 ['leech','ring','jeer','fear'],
 ['heavy','field','push','heavy','field','push'],
 ['ring','para','pull','heavy'],
 ['sweep','pull','roar','sweep'],
 ['adds','ring','heavy','blast'],
 ['adds','heavy','ring','field','death'],
]
y=obj({'sig':{**SIG,**BS},'pas':PAS,'kits':{'list':KITS,'deep_swap':{'adds':'adds_wipe'},'deep_add':['gaze','lull','stun','pull','gaze','stun','lull','gaze','stun',''],'shallow_swap':{'poison':'field','pull':'push','death':'blast','para':'fear','jeer':'fear'}},
       'adds':{'n_extra':1,'hp_pct':0,'dmg':12,'limit':4,'boom':20,'lure_min':2,'lure_max':3,'lure_atk':50,'boss_name':'새끼','bite':'{n}이(가) 달려들어 {tgt}을(를) 물어뜯었다.','boom_line':'남은 {name} {n}마리가 한꺼번에 터졌다!','wipe_line':'남은 {name} 떼가 한데 모여 모두를 집어삼켰다!','down':'{name} 하나를 쓰러뜨렸다(남은 {n}).','block':'공격이 {name}에게 가로막혔다.','clear':'곁을 지키던 무리를 모두 쓰러뜨렸다.'},
       'sp':{'call':{'name':'이름 부르기','line':'동료들의 이름을 또렷이 불렀다.','tip':'내 차례에 공격·방어 대신 동료들의 이름을 부릅니다.'},'back':{'name':'물러서기','line':'뒤로 물러서 거리를 벌렸다.','tip':'내 차례에 공격·방어 대신 뒤로 물러섭니다.'},'hold':{'name':'숨 참기','line':'숨을 참고 눈을 질끈 감았다.','tip':'내 차례에 공격·방어 대신 숨을 참고 눈을 감습니다.'},'counter':{'name':'맞받아치기','line':'틈을 노려 맞받아쳤다.','cut':50,'tip':'내 차례에 틈을 노려 칩니다. 평소 공격보다 약합니다.'}},
       'roster':{'n':10,'span':6,'deep':101,'deep_mul':1.5,'sigs':[[1,1],[51,2],[151,3]],'pas_pct':45,'recent':60,'preb_now':50}})
y2=obj({'mech_from':{'mimic':1,'lock':1,'trap':1,'bridge':1,'slide':1,'plates':11,'fork':21,'dark':21,'sluice':31,'tablet':41,'mirror':61,
                    'fast':21,'poison':21,'tide':31,'fog':41,'stagnant':51,'suffocate':51,'drought':61,'echo':71,'shadow':81,'blur':91,'revive':101,'reverse':121,'collapse':141},
       'gm_wipe_lo':40,
       'worst':{'from':181,'to':190},
       'tools_add':{'incense':{'off':['poison'],'use':'floor','cure':['toad','frail','grudge'],'name':'정화 향','desc':'그 층의 독기를 지우고, 내 「두꺼비」·「약해짐」·「앙심」을 푼다(두꺼비여도 쓸 수 있음).'},'haze':{'name':'요기 흐리기','use':'once','pct':60,'desc':'싸우는 요괴의 요기를 흐려 체력·공격을 크게 깎고 품은 수법을 흩는다(우두머리 빼고).'},
                    'ebb':{'name':'요기 줄이기','use':'once','desc':'다음 층으로 올라오는 요기를 잦아들게 해 파수꾼 하나와 수법 하나를 줄인다.'}},
       'pool_add':{'silver':['ebb'],'gold':['haze']},
       'tool_from':{'haze':21,'ebb':21,'cake':1,'spring':1,'bell':1,'water':1,'thread':1,'stake':1,'rope':1,'mirror':1,'incense':1,'might':1,'steel':1,'clearw':1,
                    'lamp':21,'fan':21,'channel':21,'echo':31,'breath':51,'feather':51,'morph':51,'double':51},
       'fx_from':{'weakn':1,'thin':1,'dry':1,'swift':1,'brim':1,'murk':21,'mire':21,'seal':51,'mute':51,'gloom':101,'nopush':101}})
print('('+y+' || '+y2+')')
