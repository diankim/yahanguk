exec(open('preview.py').read().replace('\nmain()', ''))
KO={'ward':'금주','shadow':'은형','bird':'비금','wood':'목령','shell':'갑각','water':'수귀','ghost':'영귀','mirror':'경요','sky':'천상','venom':'독충','swarm':'군충','breaker':'파봉','giant':'거괴'}
GR={1:'범품',2:'양품',3:'진품',4:'명품',5:'신품'}
GET={1:'물레터 상점 바구니',2:'얼룩무늬 알(양품) 목록 + 6.0 보조 퀘스트',3:'6.0 본편·외전·직업 퀘스트 보상 / 빛나는 알 목록',4:'6.0 보스 깊은 판 첫 처치·무용담 교환',5:'쌍둥이섬 소환 최종 보스 첫 처치'}
HOW={'pet':'그 동무를 가진 누구나','tally':'활동 셈','title':'칭호','quest':'퀘스트','ug':'무용담 교환','craft':'제작','boss':'보스 처치 셈','twin':'쌍둥이섬','project':'공동 사업'}
d=load_old(); old={p['id']:p for p in d.PETS}; new=load_new(); sk=load_skins()
L=['# 6.0 꼬마 동무 시안 — 새 동무 26 · 무늬 63 (사용자 확인 전)','','그림 원본 art60.py · skins60.py, 미리보기 preview/ (`python3 preview.py`). 무늬는 바탕 동무 그림을 그대로 쓰고 색·무늬·머리 장식만 바꿈(skins60.py가 data.py에서 읽어 만듦).','','## 새 동무 26','','| 키 | 이름 | 갈래 | 등급 | 좋아하는 별미 | 얻는 길 제안 | 소개 |','|---|---|---|---|---|---|---|']
for p in new: L.append(f"| {p['id']} | {p['name']} | {KO[p['kind']]} | {GR[p['grade']]} | {p['likes']} | {GET[p['grade']]} | {p['desc']} |")
L+=['','## 무늬 63','','how 갈래: pet(그 동무를 가진 누구나) · tally(활동 셈) · title(칭호) · quest(퀘스트) · ug(6.0 무용담 교환) · craft(제작 단계) · boss(6.0 깊은 판 처치 셈) · twin(쌍둥이섬) · project(공동 사업) — 운으로 얻는 길 없음.','','| 키 | 이름 | 바탕 동무 | 갈래 | 얻는 길(how) | 소개 |','|---|---|---|---|---|---|']
import collections
c=collections.Counter()
for s in sk:
    b=old[s['pet']]; c[b['kind']]+=1
    L.append(f"| {s['key']} | {s['name']} | {b['name']} ({s['pet']}) | {KO[b['kind']]} | {s['how']} | {s['desc']} |")
L+=['','## 갈래별 수','','| 갈래 | 새 동무 | 무늬 |','|---|---|---|']
cn=collections.Counter(p['kind'] for p in new)
for k in KO: L.append(f"| {KO[k]} | {cn[k]} | {c[k]} |")
hc=collections.Counter(s['how'].split(':')[0] for s in sk)
L+=['',' · '.join(f"{HOW[k]} {v}" for k,v in hc.items())]
open('list.md','w').write('\n'.join(L)+'\n')
print(dict(c), dict(hc), dict(collections.Counter(p['grade'] for p in new)))
