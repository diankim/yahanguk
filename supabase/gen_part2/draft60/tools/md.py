import sys; sys.path.insert(0,'.'); import data60 as D
KN={'bird':'비금','shell':'갑각','ghost':'영귀','venom':'독충','wood':'목령','shadow':'은형','water':'수귀','swarm':'군충','ward':'금주','mirror':'경요','breaker':'파봉','sky':'천상','giant':'거괴'}
RK={'common':'흔함','main':'주','guardian':'우두머리'}
GN={'ore':'광석','relics':'유물','supplies':'보급','herbs':'약초','wood':'목재','water':'물가','spirit':'영기'}
TN={'bulssi':'불씨들녘','pulbaram':'붉은바람벌','gureum':'구름성','bamul':'밤울림골','haeoreum':'해오름성','ahop':'아홉물굽이(새)'}
TW={'crimson_mine':'주혈 광산 (725,635) → 거울 (252,635)','red_moon_fort':'적월교 월식성 (140,470) → (837,470)','water_clock':'물시계 터 (630,195) → (347,195)',
    'ledger_cellar':'흑련 장부고 (440,600) → (537,600)','ash_palace':'잿빛 왕궁 터 (262,692) → (715,692)','sealed_abyss':'구중 봉연 (520,620) → (457,620)'}
HAND={'ah_mill':'짝 없음 — 손 좌표 제안 (457,710)','ah_mid':'짝 없음 — 손 좌표 제안 (400,770)','ah_drain':'짝 없음 — 손 좌표 제안 (530,760)'}
FG={f[0]:f for f in D.FISHG}
SI=D.SITES; HN={'lake':'호수','canal':'수로','abyss':'심연','river':'강'}
MZ={m[1]:m for m in D.MEISHO}
PICK={'재꽃 피는 그늘 덤불','멈춘 오후 포도 고목','물에 잠긴 흰 돌탑 받침'}
ch={'bs_coldmine':'3장','rb_ashdyke':'4장 1(받기 — 3장 마침에 열림)','gr_lowtown':'5장','bu_scribe':'6장','ho_twinpalace':'7장 끝~8장 6','ah_root':'10장 2','ah_mill':'11장 4','ah_mid':'12장 2','ah_drain':'13장'}
out=[]
for i,r in enumerate(D.R,1):
    out.append(f"### {i}. {r['name']} (`{r['id']}` · {TN[r['terr']]}{' · 빈약한 안전지대' if r.get('safe') else ''})\n")
    out.append(f"- 풍경: {r['view']}")
    out.append(f"- 문화색: {r['culture']}")
    out.append(f"- 짝 지역·좌표: {TW.get(r['twin']) or HAND[r['id']]}")
    out.append(f"- 처음 가는 장(열림 계산은 생성기가 대본에서): {ch[r['id']]}")
    out.append(f"- 제안: 지역 Lv {r['lv']}(12/28 확정 계단) · 위험도 {8 if r.get('safe') else 10} · 지역 종류 `{r['type']}` · 풍경 테마 `{r['theme']}`")
    nd=D.NODES[r['id']]
    out.append(f"- 답사 지점({sum(len(x) for x in nd)}):")
    for d,row in zip([1,2,4,6,8],nd):
        out.append(f"  - 깊이 {d}{' (들머리)' if d==1 else ''}: {' · '.join(row)}")
    e=D.ENTRY[r['id']]
    out.append(f"- 채집터: 들머리 「{e[0]}」({GN[e[1]]}) + 갈래 {' · '.join(GN[g] for g in D.GATHER[r['id']])} (갈래마다 재료 다섯·꾸밈말은 생성 때)")
    if r['id'] in D.MON:
        ms=D.MON[r['id']]
        out.append("- 요괴 후보:")
        out.append("  | 이름 | 등급 | 갈래 | 수법 결 |")
        out.append("  |---|---|---|---|")
        for m in ms: out.append(f"  | {m[0]} | {RK[m[1]]} | {KN[m[2]]}({m[2]}) | `{m[3]}` |")
        g=[m for m in ms if m[1]=='guardian'][0]
        out.append(f"- 우두머리 후보: {g[0]}")
        gr=D.GROUNDS[r['id']]
        out.append(f"- 원정지: 외곽 「{gr[0]}」 · 심부 「{gr[1]}」 · 핵심 「{gr[2]}」")
    if r['id'] in SI: out.append(f"- 조사 지점: {' · '.join('「'+s+'」' for s in SI[r['id']])}")
    if r['id'] in FG: f=FG[r['id']]; out.append(f"- 낚시터: 「{f[2]}」 ({HN[f[1]]} `{f[1]}`)")
    else: out.append("- 낚시터: 없음")
    if r['id'] in MZ:
        m=MZ[r['id']]; out.append(f"- 명소 후보: 「{m[0]}」({ {'herb':'명초','wood':'명목','stone':'명석'}[m[2]] }){' — **셋 추천**' if m[0] in PICK else ' — 예비'}")
    out.append("")
open('regions_body.md','w').write('\n'.join(out))
