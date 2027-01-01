import { icon, esc, $, $$, effectText, nameOf, josa, fmt, GRADES } from '../core.js';
import { startTutorial, reopenChecklist } from '../tutorial.js';
import { toast, RAID_ON, JOBS, FACTIONS, JOB_ORDER } from '../core.js';
import { AFFIL_VS_FACTION, jobLoreHtml, affilLoreHtml, primerHtml } from '../lore.js';
import { MAJOR_FACTIONS } from './common.js';
import { bindSearch } from './itempick.js';
import { GAMEDATA as GD } from '../gamedata.js';
import { kinTokenSvg } from '../kintoken.js';
import { HFEAST, BUFF_KINDS, NEOL, GEAR_POCKET, MASIL, YARD, VILLAGE, WELL, DICE, HOUSE_MOVE, HOUSE_SPLIT, BEAST, ROOM_LIGHT_TEXT } from '../rules.js';
import { FOCUS, QUEST_CAP, WEAK_NAMES, SPAR_WATCH, REBOND, SURVIVAL, TOURNEY_WEEK, PARTY_EXP, AGILE, QUEST_XP, CARE, FACTION_CAP, FACTION_PERK, FACTION_DONATE, CONTRIB, SHADOW, COOP_RULE, RESCUE, GATHER_GAP, GWIRYEONG, DOMAIN_FX, GW_DAILY, BIJANG, MENTOR, QUEST_REPLAY, PROJECT, REGULAR, KIN, WEAPON_RANK, TRAVEL_FAMILIAR, PET_SKIN, TRADE, REALM_BOND, CABIN, EXP_MINUTES, IDLE_MINUTES, durList, IDLE_PCT, TOURNEY_TEAM, TOURNEY_STREAK, BOT, MERIT } from '../rules.js';
const gwPct = b => `${+(b * GD.gwiryeong.rate_mul).toFixed(4)}%`;
const mukFx = () => effectText(GD.domains?.mukjeok?.fx?.effects).join(' · ');
const mukStages = () => GD.domains?.mukjeok?.fx?.blur?.stages || [];
const HR = GD.houseRooms || {};
const hrN = i => HR.names?.[i] || '';
const FISH_HAB = [['river', '강'], ['marsh', '늪'], ['sea', '바다'], ['lake', '호수'], ['deep', '깊은 물'], ['canal', '수로'], ['abyss', '심연']];
const NAMED_GROUPS = [['', '바깥 땅'], ['mukjeok', '묵적 봉쇄령'], ['deungdo', '등도 옛터']];
const RAR_ORDER = ['common', 'uncommon', 'rare', 'epic', 'legendary'];
const baitRange = () => { const r = (GD.fish.bait_rar || []).map(x => RAR_ORDER.indexOf(x)).filter(i => i >= 0).sort((a, b) => a - b); return r.length ? `${nameOf(RAR_ORDER[r[0]])}~${nameOf(RAR_ORDER[r[r.length - 1]])}` : ''; };
const baitCount = () => { const n = (GD.fish.named_list || []).map(x => x.baits); const lo = Math.min(...n), hi = Math.max(...n); return lo === hi ? `${lo}` : `${lo}~${hi}`; };
const hrCost = s => [`${s.level ? `Lv${s.level} · ` : ''}${s.gil.toLocaleString()}전`, ...Object.entries(s.items || {}).map(([id, n]) => `${HR.item_names?.[id] || nameOf(id)} ${n}`)].join(' · ');
const houseRoomsHtml = () => `<table class="guide-table"><tr><th>방</th><th>크기</th><th>놓는 가구</th><th>여는·넓히는 값</th></tr>${(HR.rooms || []).map((r, i) => { const ns = r.sizes || [6, 7, 8, 9]; return ns.map((n, j) => `<tr><td>${j === 0 ? hrN(i) : ''}</td><td>${n}×${n}</td><td>${r.cap?.[n] ?? HR.cap?.[n] ?? ''}</td><td>${r.steps?.[n] ? `${j === 0 ? '열기 · ' : ''}${hrCost(r.steps[n])}` : '처음 크기'}</td></tr>`).join(''); }).join('')}</table>`;

const STAT_KO = { strength: '근력', agility: '민첩', vitality: '체질', perception: '감각', willpower: '의지', spirit_affinity: '영성' };
const pctTxt = v => `${v > 0 ? '+' : v < 0 ? '−' : ''}${Math.abs(v)}%`;
const regionName = id => GD.regionNames[id] || id;
const factionNames = ids => ids.map(x => MAJOR_FACTIONS[x]?.name || x).join('·') || '없음';
function jobTableHtml() {
  const row = k => { const j = JOBS[k];
    const stats = Object.entries(j.base).filter(([, v]) => v >= 5).sort((a, b) => b[1] - a[1]).map(([s, v]) => `${STAT_KO[s]} ${v}`).join('<br>');
    return `<tr><td><b>${esc(j.name)}</b><br>${esc(j.trait)}${j.sub ? `<br>${esc(j.sub)}` : ''}</td><td>${stats}</td><td>${(j.fx || []).map(esc).join('<br>')}</td></tr>`; };
  return `<table class="guide-table"><tr><th>직업 · 역할</th><th>기본 능력치</th><th>직업 효과</th></tr>
    ${JOB_ORDER.map(row).join('')}</table>`;
}
const itemName = id => GD.itemNames?.[id] || nameOf(id);
const STYLE_JOBS = { melee: ['artificer', 'bloodknight', 'analyst', 'spearman'], ranged: ['scout', 'tamer'], magic: ['exorcist', 'medic', 'sealmaster', 'formation'] };
const styleWpn = st => esc(STYLE_JOBS[st].flatMap(k => (GD.weaponRules?.forms?.[k] || []).map(f => f[0])).join('·'));
const skillCostText = () => { const c = GD.jobSkillCost || {}, by = {}; for (const k of JOB_ORDER) (by[c[k] ?? 12] ||= []).push(JOBS[k].name); return Object.entries(by).sort((a, b) => a[0] - b[0]).map(([n, l]) => `${l.join('·')} ${n}`).join(' · '); };
function weaponFormsHtml() {
  const W = GD.weaponRules || {}, K = W.kinds || {};
  return `<table class="guide-table"><tr><th>직업</th><th>무기 갈래 둘</th></tr>
    ${JOB_ORDER.map(k => `<tr><td>${esc(JOBS[k].name)}</td><td>${(W.forms?.[k] || []).map(([n, t]) => `<b>${esc(n)}</b> <small class="muted">${esc(K[t] || '')}</small>`).join('<br>')}</td></tr>`).join('')}</table>
    <p class="muted small">같은 단계 무기는 위력이 같고, 보조 수치(묵직·예리·소리 없음)만 다릅니다. 원거리 무기는 화살·편전 대신 탄약을 씁니다. 떨어지는 무기는 내 직업 것이 ${W.drop_job_mul || 4}배 잘 나옵니다.</p>`;
}
const ARMOR_FX = { presence: '이목', evasion_pct: '회피', damage_reduction_pct: '받는 피해 감소', healing_pct: '회복량', encounter_pct: '조우', crit_pct: '치명타' };
const armorFx = o => Object.entries(o || {}).map(([k, v]) => `${ARMOR_FX[k] || k} ${v > 0 ? '+' : ''}${v}${k === 'presence' ? '' : '%'}`).join('·');
const ARMOR_ORDER = ['guard', 'blade', 'ward', 'mend', 'bow'];
const armorLinesHtml = () => ARMOR_ORDER.map(k => GD.armor?.lines?.[k]).filter(Boolean).map(l => `<b>${esc(l.jobs.map(nameOf).join('·'))}</b> 방어 ${l.def} — ${esc(armorFx(l.a))} / ${esc(armorFx(l.b))}<br>`).join('');
const mainStatsHtml = () => `<table class="guide-table"><tr><th>직업</th><th>주 능력치</th></tr>${Object.entries(GD.jobChange?.alloc || {}).map(([j, ks]) => `<tr><td>${esc(nameOf(j))}</td><td>${esc(ks.map(nameOf).join('·'))}</td></tr>`).join('')}</table>`;
const hanulCaps = () => { const v = Object.values(GD.domains || {}).filter(d => d.realm === 'hanul').flatMap(d => [d.mon_cap, ...Object.values(d.mon_caps || {})]).filter(Boolean).map(Number), lo = Math.min(...v), hi = Math.max(...v); return !v.length ? `Lv${GD.level.cap}` : lo === hi ? `Lv${lo}` : `Lv${lo}(「수결전」 지역 Lv${hi})`; };
const toolRankTable = () => { const st = (GD.toolRank?.steps || []).slice(0, 10); return st.length ? `<table class="guide-table"><tr><th>생활 도구 단계</th>${st.map((_, i) => `<td>${i + 1}</td>`).join('')}</tr><tr><th>필요 기술·숙련 단계</th>${st.map(r => `<td>${r}</td>`).join('')}</tr></table>` : ''; };
const weaponRankTable = () => `<table class="guide-table"><tr><th>무기·방어구 장착 레벨</th>${WEAPON_RANK.steps.map(([l], i, a) => `<td>${l}${a[i + 1] ? `~${a[i + 1][0] - 1}` : '~'}</td>`).join('')}</tr><tr><th>직업 기술 단계</th>${WEAPON_RANK.steps.map(([, r]) => `<td>${r}</td>`).join('')}</tr></table>`;
const scrollText = () => { const r = GD.jobChange || {}; return `직업은 캐릭터 › 성장 › 신원의 「직업 바꾸기」에서 값 없이 바꿉니다. 직업만 새로 고르고, 처음 해 보는 직업이면 레벨로 받은 능력치가 새 직업의 주 능력치에 맞게 저절로 놓이고, 해 본 직업이면 그 직업에서 마지막으로 찍어 둔 능력치가 되살아납니다(그 뒤 레벨이 올라 생긴 포인트는 남겨 두니 직접 나누세요). 소속·레벨·기술 단계·대세력은 그대로입니다. 바꾼 뒤 ${r.cd_min ?? 1}분은 다시 바꿀 수 없고, 남은 시간은 그 단추에 보입니다. 싸우는 동안(현장 토벌·합동 토벌·우두머리·파티 토벌·비장고)에는 바꿀 수 없고, 합동 토벌은 「나가기」로 나온 뒤 바꿔 다시 참가하면 새 직업으로 싸웁니다(기여도 직업 보정은 직업마다 한 행동 수로 나눠 셈).`; };
function coopTableHtml() {
  const band = k => `<tr class="g-band"><th colspan="4">${esc(JOBS[k].name)} · ${esc(JOBS[k].trait)}</th></tr>` +
    GD.coop.filter(c => c.job === k).sort((a, b) => a.rank - b.rank)
      .map(c => `<tr><td>${c.rank}</td><td><b>${esc(c.name)}</b></td><td>${esc(c.desc)}</td><td>${c.cost} · ${c.cd}초</td></tr>`).join('');
  return `<table class="guide-table"><tr><th>숙련</th><th>협동 기술</th><th>효과</th><th>영력 · 다시 쓰기</th></tr>
    ${JOB_ORDER.map(band).join('')}</table>`;
}
const kindStyle = k => { const [a, b, c] = (GD.kindMul?.[k] || [1, 1, 1]).map(Number), top = Math.max(a, b, c);
  return top <= 1 ? '고르게' : [['근접', a], ['원거리', b], ['술법', c]].filter(([, v]) => v === top).map(([n, v]) => `${n} ×${v}`).join('·'); };
function kindJobsHtml() {
  return `<table class="guide-table"><tr><th>갈래</th><th>잘 듣는 무기</th><th>유리한 직업(+20%)</th></tr>
    ${Object.entries(GD.kinds).map(([k, n]) => `<tr><td>${esc(n)}</td><td>${esc(kindStyle(k))}</td><td>${esc((GD.kindJobs?.[k] || []).map(j => JOBS[j]?.name || j).join('·') || '없음')}</td></tr>`).join('')}</table>`;
}
function petPartnerHtml() {
  const P = GD.petPartner || {}, G = P.groups || {};
  const kinds = ks => ks.map(k => GD.kinds[k] || k).join('·');
  const style = { melee: '근접', ranged: '원거리', magic: '술법' };
  return `<table class="guide-table"><tr><th>무리</th><th>갈래</th><th>공격</th><th>하는 일</th></tr>
    ${Object.values(G).map(g => `<tr><td><b>${esc(g.name)}</b></td><td>${esc(kinds(g.kinds))}</td><td>${style[g.style] || ''} · 화살의 ${Math.round(g.mul * 100)}%</td><td>${esc(g.line)}${g.p ? ` · ${esc(g.fx_line)}(힘에 따라 최대 ${g.p}%)` : ` · 다음 공격 피해 −${g.ward_base}~${g.ward_base + g.ward_k}%`}</td></tr>`).join('')}</table>`;
}
const coopRanks = () => [...new Set(GD.coop.map(c => c.rank))].sort((a, b) => a - b).join('·');
function soloAidHtml() {
  const guardTxt = g => g ? ` · 받는 피해 ${g > 0 ? '−' : '+'}${Math.abs(g)}%` : '';
  const cell = (a, key) => pctTxt(a[key] || 0) + guardTxt(Number(key === 'final_dmg' ? a.final_guard : a.solo_guard) || 0);
  return `<table class="guide-table"><tr><th>직업</th><th>구중 봉주 결전(주는 피해)</th></tr>
    ${JOB_ORDER.map(k => { const a = GD.soloAid[k] || {};
      return `<tr><td>${esc(JOBS[k].name)}</td><td>${cell(a, 'final_dmg')}</td></tr>`; }).join('')}</table>`;
}
function relStartHtml() {
  const fn = k => MAJOR_FACTIONS[k]?.name || k;
  const groups = [['동맹', v => v >= 40], ['우호', v => v >= 15 && v < 40], ['적대', v => v <= -40]]
    .map(([n, f]) => [n, GD.factionRel.filter(r => f(r[2])).map(r => `${fn(r[0])}–${fn(r[1])}`)]).filter(g => g[1].length);
  return groups.length ? `<li>처음 값: ${groups.map(([n, l]) => `<b>${n}</b> ${esc(l.join(' · '))}`).join(' / ')}. 나머지는 중립입니다.</li>` : '';
}
function factionHomeTableHtml() {
  return `<table class="guide-table"><tr><th>세력</th><th>안전지대</th></tr>
    ${Object.entries(GD.factionHome).map(([k, ids]) => `<tr><td>${esc(MAJOR_FACTIONS[k]?.name || k)}</td><td>${esc(ids.map(regionName).join(' · '))}${FACTION_LORE[k]?.homeNote ? `. ${esc(FACTION_LORE[k].homeNote)}` : ''}</td></tr>`).join('')}</table>`;
}
const GRADE_KO = ['', '범품', '양품', '진품', '명품', '신품'];
const petCount = g => `${GRADE_KO[g]} ${GD.pets.grades[g] || 0}종`;

const FACTION_LORE = {
  night_office: { doctrine: '변칙을 기록하고 봉인하되, 인간 사회의 균형을 우선한다.', land: '야행국 직할령', perk: `${FACTION_PERK.night_office} · ${FACTION_PERK.night_office2}`, rank: '단서 +2%씩', name2: '공훈' },
  red_moon_cult: { doctrine: '강한 자만이 금기를 다룰 자격이 있으며, 요기의 흡수는 진화다.', homeNote: '월식성은 안전지대가 아닙니다', land: '적월 교령', perk: '강행 태세 원정의 전리품 +15%', rank: '주는 피해 +1%씩', name2: '교도 위계' },
  black_lotus: { doctrine: '진실은 기록되지 않은 곳에 있고, 이름과 기억은 거래될 수 있다.', land: '흑련 지하회랑', perk: '정보망: 희귀품 발견 +5% · 암시장 줄: 상점 하루 판매 한도 +500전', rank: '희귀품 +1%씩 · 그림자 장부: 상점 판매 한도 +300전씩', name2: '인연채무' },
  north_league: { doctrine: '무력은 약자를 지키고 산문과 맹약을 수호하기 위해 존재한다.', land: '북령 맹약지', perk: FACTION_PERK.north_league, rank: FACTION_PERK.north_rank, name2: '맹공' },
  river_alliance: { doctrine: '강과 길은 누구의 소유도 아니며, 거래와 항행이 생존을 만든다.', land: '수향 연맹령', perk: '가방 +6칸 · 뱃길: 배를 타면 빠르고 운임이 없음', rank: '세금 −20%씩 · 이동 시간 −2%씩', name2: '신용' },
  southern_remnant: { doctrine: '멸망한 나라의 기억을 지키고 빼앗긴 땅을 되찾는다.', land: '남명 망국령', perk: '원정 채집량 +15%', rank: '채집량 +2%씩', name2: '잔불' },
  mandate_court: { doctrine: '천명은 관측하고 관리해야 할 법칙이며, 예언은 권력이다.', homeNote: '본부 객사는 Lv25 전의 분소', land: '천명 상계', perk: '원정 답사도 상승 +20%', rank: '요괴 조우 −2%씩 · 날씨·시간대 불이익 10%씩 덜 받기', name2: '천문 허가' },
};
function factionLoreHtml() {
  return `<p>대세력은 Lv5부터 하나만 들 수 있는 세계의 큰 세력입니다.</p><ul><li>처음에 고르는 <b>소속</b>과는 다릅니다. 소속은 본부 직속 등 6가지이고 한 번 고르면 바뀌지 않지만, 대세력은 들고 나기를 고를 수 있습니다.</li><li>가입은 아래 「가입 받는 곳」에서 캐릭터 › 세력으로 합니다.</li></ul>` +
    Object.entries(FACTION_LORE).map(([k, l]) => { const f = MAJOR_FACTIONS[k] || {}; return `<div class="lore-card"><p><b>${esc(f.name || k)}</b> <small class="muted">${esc(f.type || '')}</small></p>
      <p class="muted small">「${esc(l.doctrine)}」</p><p>${esc(f.desc || '')}</p>
      <ul><li><b>근거지</b> ${esc(l.land)}</li><li><b>안전지대</b> ${esc((GD.factionHome[k] || []).map(regionName).join('·'))}${l.homeNote ? `. ${esc(l.homeNote)}` : ''}</li><li><b>가입 받는 곳</b> ${esc((GD.factionJoin[k] || []).map(regionName).join('·'))}</li><li><b>가입 조건</b> ${esc(f.entry || '')}</li>
        <li><b>이점</b> ${esc(l.perk)}</li><li><b>등급 효과</b> 2~5등급마다 ${esc(l.rank)}</li><li><b>적대</b> ${esc(factionNames(GD.factionHostile[k] || []))}</li><li><b>평판의 이름</b> ${esc(l.name2)}</li></ul></div>`; }).join('');
}

const FOOD = GD.food || {};
const kinGiftOf = k => { const r = REGULAR.npcs?.[k]; if (!r) return ''; if (r.kind !== 'combat') return r.line_name || ''; const g = REGULAR.combat?.item?.[r.line]?.[0]; return `${r.line_name} · ${KIN.gift_kinds?.[g] || ''}`; };
const pjBase = kind => { const p = Object.values(PROJECT.projects || {}).find(x => x.kind === kind); return (p?.base || []).map(n => fmt.num(n)).join(' · '); };
const pjList = (kind, f) => Object.values(PROJECT.projects || {}).filter(p => p.kind === kind).map(p => `<li>${f(p)}</li>`).join('');
const S = [
  ['start', '처음 30분', `
    <ol class="how">
      <li><b>입국</b> 캐릭터를 만들면 안전지대인 <em>야행국 본부 정청</em>에서 시작합니다. 체력·정신·영력·침식과 지금 하는 일은 상태판에서 늘 볼 수 있습니다. 상태판은 PC에서는 왼쪽, 휴대폰에서는 위쪽 띠에 있습니다.</li>
      <li><b>준비</b> 현장 탭의 <em>상점</em>에서 노정 건량과 청심환을 몇 개 삽니다. 원정은 1시간마다 노정 건량을 하나씩 먹습니다.</li>
      <li><b>출발</b> 지도 탭에서 선으로 이어진 <em>잿빛 들녘</em>을 누르고 「이곳으로 이동」을 누릅니다. 화면 위에 남은 이동 시간이 계속 떠 있고, 도착하면 알려 줍니다.</li>
      <li><b>직접 탐색</b> 현장 탭에서 직접 움직입니다.
        <ul><li><em>탐색하기</em>: 길·채집터·단서를 찾거나 요괴와 싸웁니다.</li>
          <li><em>채집</em>: 채집터에서 재료를 모읍니다.</li></ul></li>
      <li><b>첫 원정</b> 같은 화면의 <em>원정</em>에서 「갈대 둑길」을 골라 30분·신중 태세로 보내 보세요. 돌아오면 전투·채집·발견 결과와 함께 지역 답사도가 오릅니다.</li>
      <li><b>성장</b> 모은 재료로 가방 › 제작에서 도구나 장비를 만듭니다. 레벨이 오르면 캐릭터 › 성장에서 능력치를 나눕니다. 자세한 것은 「제작」 항목에 있습니다.</li>
      <li><b>정리</b> 가방은 처음 ${GD.bag.base}칸이고, 같은 물품은 묶음으로 쌓입니다. 가득 차면 안전지대로 돌아가 팔거나, 거래소에 올리거나, 창고에 맡기고 다시 떠나세요. 자세한 것은 「가방」 항목에 있습니다.</li>
    </ol>
    <p>야행국의 기본 흐름은 이 순환입니다. <b>안전지대에서 준비 → 위험 지역에서 전투·채집·원정 → 돌아와 제작·판매·성장</b>.</p>`],
  ['screen', '화면 구성', `
    <ul>
      <li><b>아래 탭</b> 현장 · 지도 · 캐릭터 · 가방 · 일지. PC에서는 위에 있습니다.</li>
      <li><b>위 단추</b> 알림 · 귓속말 · 동료 · 도움말 · 게임 설정.
        <ul><li>동료 화면에는 친구·파티·모임·서신이 있습니다.</li>
          <li>게임 설정 페이지에서 프로필·테마·글자 크기·소리·알림·계정을 한곳에서 고칩니다. 로그아웃도 여기에 있습니다.</li></ul></li>
      <li><b>테마와 글자 크기</b>
        <ul><li>테마는 바탕·색·무늬·모서리가 다른 여러 가지 가운데 고릅니다. 바탕·강조·포인트 색을 직접 정할 수도 있습니다.</li>
          <li>글자 크기는 다섯 단계입니다. 테마·색과 함께 계정에 저장되어 다른 기기에서도 이어지고, 「이 기기에 저장」을 고르면 이 기기에서만 따로 씁니다.</li></ul></li>
      <li><b>소리</b>
        <ul><li><b>배경음악</b>은 영역마다 다른 곡을 게임이 직접 연주하며 끝없이 이어집니다. 같은 주제를 되풀이할 때마다 조금씩 바뀝니다.</li>
          <li><b>음량</b>: 「전체 음량」으로 배경음악·환경음·효과음을 한꺼번에 조절하고, 그 아래에서 하나씩 따로 정합니다.</li>
          <li><b>알림음</b>은 종류마다 켜고 끕니다. 귓속말 · 채팅에서 내 이름이 불림 · 탐색력 가득 · 쉬기 다시 가능 · 원정 귀환 · 자율 활동 끝이 있습니다.</li>
          <li>게임 창을 여럿 열면 소리는 한 창에서만 납니다. 휴대폰은 화면을 끄거나 다른 앱으로 가면 소리를 멈춥니다.</li>
          <li>악기 소리: FluidR3 GM 사운드폰트 · Frank Wen · CC BY 3.0 <button type="button" class="btn sm" data-credits>출처·라이선스</button></li></ul></li>
      <li><b>패치노트·공지</b> 도움말·설정 위의 「패치노트」에서 바뀐 내용을 봅니다. 맨 위에는 늘 펼쳐진 공지가 있고, 채팅의 「#패치노트」를 누르면 바로 열립니다.</li>
      <li><b>한 계정 한 곳 접속</b> 한 계정은 한 브라우저에서만 접속합니다. 다른 곳에서 로그인하면 먼저 접속한 곳은 스스로 로그아웃하고, 로그인 화면에 까닭이 뜹니다. 로그아웃은 설정 페이지 위 단추·설정 › 계정·프로필 창에 있습니다.</li>
      <li><b>제보·소감</b> 도움말·설정의 「제보·소감」으로 오류·밸런스·제안·소감을 운영진에게 보냅니다.
        <ul><li>1시간에 5건까지 보낼 수 있습니다.</li>
          <li>처음 보낸 제보에는 노정 건량 2·청심환 2를 한 번 드립니다.</li>
          <li>답이 달리면 알림이 옵니다. 내 제보는 「지우기」로 목록에서 감출 수 있습니다.</li></ul></li>
      <li><b>상태판</b> PC는 왼쪽에 고정되어 있고, 휴대폰은 위쪽 띠를 누르면 펼쳐집니다.
        <ul><li>이동·자율 활동·전투·원정·전투불능·봉인 해독을 보여 주고, 아래에 퀵슬롯이 작게 있습니다.</li>
          <li><b>원형 게이지</b>는 침식입니다. 이름 옆, 휴대폰은 체력 막대 옆에 있습니다. 숫자 없이 채움과 색으로 보입니다: 보라 → 금빛 주의 30 → 주황 위험 55 → 빨강 붕괴 직전 80.</li>
          <li>휴대폰 띠 오른쪽의 작은 점 10개는 상태 칸입니다. 흉한 상태는 깜빡이는 빨강, 길한 상태는 초록입니다.</li>
          <li>상태는 아이콘 칸으로 보입니다. 흉한 상태는 빨간 테로 앞에, 길한 상태는 초록 테로 뒤에 놓이고, 아래에 남은 시간이 붙습니다. 길한 상태는 갈래마다 모양이 같습니다(칼 전투·공격 · 방패 전투·막기 · 심장 회복·버팀 · 잎 채집 · 물고기 낚시 · 발자국 이동 · 망치 제작 · 돋보기 탐색 · 책 수련 · 부적 영역 효과 막기). 마우스를 올리면(휴대폰은 길게 누르면) 효과와 남은 시간이 뜨고, 누르면 자세한 창이 열립니다.</li>
          <li>요화는 상태 칸과 따로 늘 표시됩니다.</li>
          <li>상태 칸이 10칸 모두 차 있어도 흉한 상태는 붙습니다. 길한 상태와 음식·비약 기운은 칸이 차 있으면 새로 붙지 않고, 이미 받은 기운은 시간만 늘어납니다.</li>
          <li>길한 상태는 아이콘을 눌러 「이 효과 끄기」로 직접 끌 수 있습니다(되돌릴 수 없음). 새 기운을 받을 칸을 비울 때 쓰세요.</li></ul></li>
      <li><b>퀵슬롯</b> 캐릭터 › 상태 맨 위의 8칸에 자주 쓰는 물품을 올려 두면 상태판에서도 바로 씁니다.</li>
      <li><b>채팅</b> PC 넓은 화면은 오른쪽 열에 있고, 그 밖에는 오른쪽 아래 단추로 엽니다. PC에서는 채팅·귓속말을 새 창으로 띄울 수도 있습니다.
        <ul><li>채팅·여기 있는 이들·동료에서 이름을 누르면 그 조사원의 카드가 열립니다. 레벨·직업·소속·칭호·숙련·지금 상황이 보입니다.</li>
          <li>카드에서 친구 신청·귓속말·파티 초대·거래 제안·비무·차단을 할 수 있습니다.</li>
          <li><b>채팅 명령어</b> 입력칸에 「/」만 쳐도 쓸 수 있는 명령어가 위에 뜹니다.
            <ul><li><b>/준비확인</b> 파티원 모두에게 준비 확인을 올립니다. 파티 채팅에 칸이 생기고, 다른 화면에 있는 파티원에게는 위에 팝업이 뜹니다. 60초 안에 「/확인」(또는 「/ㅇㅇ」)이나 「/대기」(또는 「/ㄴㄴ」)로 답하거나 칸·팝업의 단추를 누르면 되고, 답하지 않으면 대기로 칩니다. 어느 채팅 칸에서 써도 파티 채팅에 올라가며, 진행 중인 준비 확인이 있으면 새로 올릴 수 없고, 끝난 뒤 5초가 지나야 다시 올릴 수 있습니다.</li>
              <li><b>/주사위</b> 입력칸에 「/주사위」를 쓰면 서버가 주사위를 굴려 그 채널의 모두에게 같은 결과를 보입니다. 「/주사위 20」처럼 면 수를 ${DICE.min}~${DICE.max}에서 정하고, 비우면 ${DICE.def}면입니다. 전체·지역·세력·파티·모임 채팅에서 쓰고, ${DICE.gap_s}초에 한 번 굴릴 수 있습니다.</li>
              <li><b>/"물품 이름"</b> 문장 안 어디에나 「/"산호 소금"」처럼 쓰면 그 부분이 물품 링크가 되고, 누르면 물품 정보가 뜹니다. 「/"」 뒤에 글자를 치면 이름이 맞는 물품이 떠서 골라 넣을 수 있고, 물품 정보 창의 「채팅에 붙이기」로도 넣습니다. 이름이 맞지 않으면 그냥 글자로 둡니다. 귓속말에도 됩니다.</li>
              <li><b>/아이템 "이름"</b> 「/아이템 "산호 소금"」(또는 「/아이템 검색 "산호 소금"」)을 쓰면 그 물품이 가방·창고·거래소 등록·짐 보따리·받지 않은 서신·별채 곳간·별채에 놓은 것·옷장에 몇 개 있는지 창으로 보여 줍니다. 우수품은 따로 세고, 채팅에는 올라가지 않습니다. 따옴표 안에서도 글자를 치면 물품을 골라 넣을 수 있습니다.</li></ul></li></ul></li>
      <li><b>프로필 꾸미기</b> 테두리·바탕 무늬·낙관을 여러 활동으로 얻습니다.
        <ul><li>얻는 길: 칭호·이야기·탐사·전투·제작·채집·낚시·친구·구조·직접 거래·원정·세력 보급 등</li>
          <li>게임 설정 › 프로필 › 꾸미기에서 고르면 조사원 카드와 목록에 보입니다. 채팅에는 테두리만 얼굴 바깥 테 한 줄로 보입니다.</li>
          <li>잠긴 칸에 얻는 방법이 적혀 있습니다. 숨겨진 꾸미기는 얻기 전까지 알 수 없습니다.</li></ul></li>
    </ul>`],
  ['world', '세계와 이동', `
    <p>세계는 <b>영역 → 지역 → 원정지</b>로 나뉩니다.</p>
    <ul>
      <li><b>영역</b> 8곳: 야행국 직할령 · 수향 연맹령 · 적월 교령 · 북령 맹약지 · 남명 망국령 · 천명 상계 · 흑련 지하회랑 · 구중 금역. 본편 「홍인사」를 마치면 귀허도가, 「요인록」을 마치면 묵적 봉쇄령이, 「명등기」 5장 둘째 장면까지 보고하면 등도 옛터가, 「도해록」을 받으면 바다 건너 건넛누리가 더해집니다. 새 땅의 지역은 이야기가 그곳에 처음 가는 장면 바로 앞에서 하나씩 열립니다.</li>
      <li><b>원정지</b>: 지역마다 외곽·심부·핵심이 있습니다.</li>
    </ul>
    <h4>이동</h4>
    <ul>
      <li>지도에서 <b>선으로 이어진 지역</b>만 바로 갈 수 있습니다. 먼 곳은 경유해야 합니다.</li>
      <li>지역마다 들어갈 수 있는 레벨이 있습니다. 지역 안의 답사 지점·채집터·원정지는 깊을수록 출입 레벨이 2씩 높고, 최고 ${GD.level?.cap ?? 45}입니다(귀허도 깊은 곳은 40).</li>
      <li>이동 시간은 거리·고도 차·지형·영역 경계·탈것 속도로 정해집니다. 지도에 나오는 시간은 예상치이고, 실제 도착 시각은 서버가 정합니다.</li>
      <li><b>익숙한 길</b>: ${TRAVEL_FAMILIAR.line}</li>
      <li><b>취소</b>: 출발 후 60초 안에 취소할 수 있습니다. 위약금은 없지만 낸 운임은 돌려받지 못하고, 취소하면 <b>3분 동안 다시 출발할 수 없습니다</b>.</li>
      <li><b>이동 보상</b>: 경험치·탐사 기술·이동 칭호 진행은 <b>도착했을 때</b> 받습니다.</li>
      <li><b>도착할 때의 상태 변화</b>: 바깥 지역에 도착하면 3분의 1 확률로 상태 변화를 굴립니다. 안전지대에 도착하면 굴리지 않습니다.</li>
      <li>전투·원정·자율 활동 중에는 출발할 수 없습니다.</li>
      <li><b>이동 중에 못 하는 것</b>
        <ul><li>제작·분해·강화·수리·상점·거래소</li>
          <li>물품 사용. 쓰러졌을 때 회생 부적은 됩니다.</li>
          <li>퀘스트 받기와 보고</li>
          <li>창고·마구간·세력 일·구조처럼 그 자리에서 하는 일</li></ul></li>
      <li><b>이동 중에도 되는 것</b>: 채팅 · 장비 바꾸기 · 글만 적은 서신. 탈것은 바꿀 수 없으니 출발 전에 골라 두세요.</li>
    </ul>
    <h4>지도 보기</h4>
    <ul>
      <li>단추·휠·끌기·두 손가락으로 확대·축소·이동합니다.</li>
      <li>초록 마름모가 안전지대입니다. 땅 색은 그 땅의 주인 세력이고, 회색은 중립입니다.</li>
      <li><b>지도 표시</b>
        <ul><li><b>빗금</b>: 지금 레벨로 들어갈 수 없는 곳</li>
          <li><b>지역 칸의 빗금</b>: 돌봄도가 ${CARE.mapMin}% 넘게 찬 곳. 빗금 색은 그곳을 돌본 세력(여럿이면 줄마다 번갈아, 흰색은 대세력이 없는 조사원)이고, 돌봄도가 높을수록 진해집니다</li>
          <li><b>보라 마름모 테와 네 갈래 별</b>: 사슬 벗은 그림자가 나타날 곳</li>
          <li><b>청록 마름모와 물결 두 줄</b>: 엉긴 너울이 나타날 곳(건넛누리 지도)</li>
          <li>지역을 누르면 그곳에서 지금까지 알아낸 것(채집 재료·낚은 물고기·전리품·특산물·명소)이 함께 보입니다.</li>
          <li><b>점 바깥의 금빛 테</b>: 내가 완전히 답사한 곳</li>
          <li><b>밝은 물빛 해안</b>: 바다낚시가 되는 곳</li>
          <li><b>파란 강·호수·늪</b>: 낚시할 수 있는 물가로 이어집니다. 가까이 확대하면 갈대·연꽃까지 보입니다.</li>
          <li><b>붉은 점선</b>: 고른 곳까지 가는 길</li>
          <li><b>금빛 ✕</b>: 내가 펼친 비장도가 가리키는 곳</li></ul></li>
    </ul>`],
  ['mount', '탈것과 노정패', `
    <ul>
      <li>탈것은 <b>안전지대의 마구간</b>에서 들이거나, 특별한 사건·세력 비고로만 얻습니다.</li>
      <li>상위 탈것은 레벨·대세력·평판·공물 조건이 있습니다.</li>
    </ul>
    <table class="guide-table"><tr><th>마구간</th><th>들일 수 있는 탈것</th></tr>
      <tr><td>야행국 본부 정청</td><td>짐노새 · 야행마 · 청사 쌍두마차</td></tr>
      <tr><td>구름나루</td><td>수향 나룻배 · 물소 달구지</td></tr>
      <tr><td>잔불촌</td><td>재빛 늑대 · 잔불 들소 수레</td></tr>
      <tr><td>무극 관성대</td><td>월광록</td></tr>
      <tr><td>백골 장터</td><td>적월 쌍봉낙타</td></tr>
      <tr><td>십삼문 암시장</td><td>먹빛 쌍마 수레</td></tr>
      <tr><td>철벽 고찰</td><td>설원 개썰매</td></tr></table>
    <ul><li>월광록과 거점 마구간의 넷이 타는 탈것 여섯은 모두 ×2.3이고, 레벨 20·응축 영핵 하나·12,000전으로 어느 세력이든 들일 수 있습니다.</li></ul>
    <h4>땅마다 탈것</h4>
    <ul>
      <li>탈것은 <b>제 땅에서만</b> 탑니다. 지금 있는 탈것은 모두 <b>본토</b> 탈것이고, 건넛누리 마구간과 권역 인연 비고의 탈것은 <b>건넛누리</b> 탈것입니다.</li>
      <li>땅을 건너면 저절로 내립니다. 그 땅에서 마지막으로 탄 탈것을 가지고 있으면 그것으로 <b>저절로 다시 태웁니다</b>(없으면 걸어갑니다). 땅이 바뀌면 알림이 옵니다.</li>
      <li>길이 땅을 건너면 구간마다 그 구간 땅의 탈것으로 셈하고, <b>땅 사이 길</b>(수경루 우물 틈 ↔ 파도너울성)과 다른 땅 구간은 걸어서 갑니다. 운임도 탄 구간만 냅니다.</li>
      <li>동승은 태우는 사람의 탈것이 지금 땅의 탈것이어야 합니다. 수향연맹 뱃길 덤은 본토 물길에서만 받습니다. 교역선은 탈것과 따로라 어느 땅에서나 탑니다.</li>
    </ul>
    <table class="guide-table"><tr><th>건넛누리 마구간</th><th>들일 수 있는 탈것</th></tr>
      <tr><td>파도너울성</td><td>물갈퀴 망아지</td></tr>
      <tr><td>화덕골</td><td>잿빛 노새 수레</td></tr>
      <tr><td>억새 나루</td><td>억새 물소</td></tr>
      <tr><td>눈마루 돌마을</td><td>깃발 털염소</td></tr>
      <tr><td>달맞이성</td><td>금테 마차</td></tr>
      <tr><td>해오름성</td><td>연밥 큰 거위</td></tr></table>
    <h4>특별한 탈것</h4>
    <table class="guide-table"><tr><th>탈것</th><th>얻는 법</th></tr>
      <tr><td>홍인 해태</td><td>붉은 인장 사건 해결</td></tr>
      <tr><td>안개 사슴</td><td>다섯 지역 완전 답사</td></tr>
      <tr><td>연화 거북</td><td>7장</td></tr>
      <tr><td>달 없는 배</td><td>귀허의 주인 첫 처치</td></tr>
      <tr><td>비무 장원 백마</td><td>비무회 세 번 우승</td></tr>
      <tr><td>먹 그림 학</td><td>먹그림자 깊은 명부 첫 처치</td></tr>
      <tr><td>낱장 황소</td><td>값귀 깊은 판 첫 처치</td></tr>
      <tr><td>첫 밤 흑마</td><td>백야 깊은 판 첫 처치</td></tr>
      <tr><td>등롱 나귀</td><td>선배와 새내기 챙김으로 얻음</td></tr>
      <tr><td>세력 탈것</td><td>세력 5등급 비고</td></tr></table>
    <h4>운임</h4>
    <ul>
      <li>탈것은 지나는 구간마다 노정패를 씁니다.
        <ul><li><b>1개</b>: 낡은 손수레 · 짐노새 · 위 특별한 탈것(세력 탈것 빼고)</li>
          <li><b>2개</b>: 야행마 · 수향 나룻배 · 재빛 늑대 · 월광록과 거점 마구간의 넷이 타는 탈것 · 세력 탈것</li></ul></li>
      <li>노정패가 모자라면 탈것에서 내려 걸어갑니다. 걸으면 속도 ×1이고 운임이 없습니다.</li>
      <li>동승하면 요청한 사람만 한 번 냅니다(지나는 구간 수만큼). 동승자는 운임을 내지 않습니다.</li>
      <li><b>탈것에서 내리기</b>: 지도 › 탈것에서 내리면 탈것 없이 걸어 다닙니다. 속도는 ×1이고 운임이 없습니다. 이동 중에는 탈것을 바꿀 수 없습니다.</li>
    </ul>
    <h4>노정패</h4>
    <ul>
      <li><b>얻기</b>: 토벌 승리 1개 · 탐색·채집 여섯 번에 한 번꼴 1개 · 이야기 3개 · 의뢰·임무 2개. 원정 귀환으로는 얻지 않습니다. 가질 수 있는 노정패는 1,000개까지이고, 상태판·이동 화면·마구간에 「지금 수 / 1,000」으로 보입니다.</li>
      <li><b>쓰기</b>
        <ul><li>이동 운임</li>
          <li>원정 운임: 외곽 1 · 심부 2 · 핵심 3개</li>
          <li>마구간의 <b>탈것 단련</b>: 단계마다 노정패 20×다음 단계가 듭니다. 그 탈것의 이동 속도가 단계마다 +4%씩 오르고, 5단계까지 있습니다.</li></ul></li>
    </ul>`],
  ['safe', '안전지대와 시설', `
    <p>요괴가 들어오지 못하는 곳입니다. <b>요괴 수색·전투·원정은 할 수 없고</b>, 대신 상점·대장간·거래소·창고·휴식이 있습니다. 마구간은 있는 곳에만 있습니다. 상점과 거래소는 안전지대에만 있습니다.</p>
    <p class="muted">야행국 본부 정청 · 본부 객사 · 백등 야시장 · 구름나루 · 백골 장터 · 잔불촌 · 철벽 고찰 · 십삼문 암시장 · 무극 관성대 · ${esc(WEAK_NAMES)}</p>
    <p class="muted small">빈약한 안전지대(${esc(WEAK_NAMES)})에는 거래소·창고·마구간이 없고 창고 재료를 쓰지 않습니다. 그 땅의 공동 사업 단계가 오르면, 그 땅 이야기를 마친 조사원에게 하나씩 열립니다(「공동 사업」 항목).</p>
    <h4>상점</h4>
    <ul>
      <li>상점마다 파는 물건이 다릅니다. 북령의 철벽 고찰은 광석·한서 물자, 남부의 잔불촌은 짐승 재료, 무극 관성대는 천문 재료가 많습니다.</li>
      <li>품목과 값은 하루 세 번, 07·15·23시에 바뀝니다.</li>
      <li>재고가 없어서, 나온 품목은 한 번에 99개까지 삽니다.</li>
      <li>현장 채집도·월철 곡괭이는 본부 정청·객사를 포함한 상점 여덟 곳에서 늘 팝니다.</li>
    </ul>
    <h4>창고</h4>
    <ul>
      <li>어느 안전지대에서 열어도 <b>같은 개인 창고</b>입니다. 기본 ${GD.storage.base}칸이고, 칸은 가방처럼 묶음으로 셉니다.</li>
      <li><b>${GEAR_POCKET.name}</b>: ${esc(GEAR_POCKET.tip(GD.gearPocket))}</li>
      <li>꺼낼 때는 가방에 들어가는 만큼만 꺼냅니다.</li>
      <li><b>맡길 수 없는 것</b>: 장착 중인 마지막 하나 · 임무 물품 (강화한 장비는 맡겨도 강화 단계가 남습니다)</li>
      <li>가방의 물품 정보에서 바로 맡길 수도 있습니다. 가방 목록에는 물품마다 창고에 든 수가 함께 적힙니다.</li>
      <li><b>안전지대 밖에서</b>: 가방 › 제작의 「창고 보기」로 <b>들어 있는 것을 보고 버릴 수 있습니다</b>. 맡기기·꺼내기는 안전지대에서만, 그리고 전투불능·이동·원정·자율 활동이 아닐 때만 됩니다.</li>
      <li><b>넓히기</b>: 최대 ${GD.storage.max}칸까지 넓힙니다.
        <ul><li><b>전</b>: ${GD.storage.prices.length}번, +${GD.storage.step}칸씩 · ${GD.storage.prices.map(v => v.toLocaleString('ko-KR')).join(' → ')}전</li>
          <li><b>이야기 6~10장</b>: 해결마다 +2</li>
          <li><b>본편 「요인록」·「묵적록」</b>: 장(다섯 장씩)을 마칠 때마다 +2</li>
          <li><b>본편 「명등기」·「도해록」·「수결전」</b>: 3·6·9·12·15장을 마칠 때마다 +3</li>
          <li><b>대세력 평판</b>: 300·600·1,000에 처음 닿을 때마다 +2씩. 한 번 늘어난 칸은 세력을 떠나거나 옮겨도 그대로입니다.</li>
          <li><b>지역 완전 답사</b>: ${GD.storage.survey.per}곳마다 +${GD.storage.survey.cells}씩(${GD.storage.survey.per * GD.storage.survey.max}곳까지)</li>
          <li><b>직업 숙련</b>: 직업 전투 기술 계열이 ${GD.storage.jobs.rank}단계에 닿을 때마다, 두 번째 계열부터 +${GD.storage.jobs.cells}씩(${GD.storage.jobs.max}계열까지) — 직업을 바꿔 키울수록 늘어납니다.</li>
          <li><b>연담</b>: 인물 이야기 다섯 편을 모두 마칠 때마다 +${GD.storage.regular.cells}</li></ul></li>
      <li>용량이 줄어 넘쳐도 물품은 남고, 새로 맡기기만 막힙니다.</li>
    </ul>
    <h4>대장간</h4>
    <ul>
      <li><b>파는 것</b>: 장비 제작·강화 재료와 수리 도구. 품목은 회차마다 바뀌고, 월철 주괴·정련 숯은 늘 있습니다.</li>
      <li><b>수리</b>: 가진 장비를 <b>하나씩 또는 한 번에 모두 고칩니다</b>. 장착하지 않은 가방 속 장비도 고칩니다.</li>
      <li><b>무기 강화</b>: 장착한 무기나 가방에 든 무기를 골라 강화합니다.
        <ul><li>+10까지, 단계마다 위력 +5%</li>
          <li>성공 확률: +3까지는 반드시 성공하고, 그 뒤 90·80·70·60·50·40·30%입니다.</li>
          <li>비용: 전 30×무기 단계×다음 단계 · 월철 주괴 · 정련 숯. +5 도전부터 강철 주괴, +8 도전부터 응축 영핵도 듭니다.</li>
          <li>재료는 가방 것을 먼저 쓰고, 모자란 몫은 개인 창고에서 꺼내 씁니다. 빈약한 안전지대(${esc(WEAK_NAMES)})에서는 창고 재료를 쓰지 않습니다.</li>
          <li>실패해도 단계는 내려가지 않고 재료와 전만 듭니다.</li>
          <li>강화는 그 무기에 붙습니다. 그 무기를 모두 팔거나 내주면 사라집니다.</li>
          <li><b>강화 옮기기</b>: 한 사람 한 번, 안전지대에서 가방의 두 무기 사이로 강화를 옮깁니다. 받는 무기는 단계가 같거나 그 밑 단계이고 강화가 더 낮아야 하며, 옮긴 무기는 +0이 됩니다. 전·재료는 들지 않습니다(대장간 › 무기 강화 「강화 옮기기」).</li></ul></li>
      <li><b>분해</b>: 언제나 할 수 있고, 그 장비를 맡는 제작 계열 경험 12를 얻습니다.
        <ul><li>그 계열 단계가 장비 단계 조건에 닿았으면 제작법 재료의 절반도 돌려받습니다. 모자라면 재료 없이 경험만 얻습니다.</li>
          <li>조건: 1단계 장비 1 · 2단계 3 · 3단계 6 · 4단계 9 · 5단계 12 · 6단계 이상 15</li>
          <li>가방의 물품 정보에서도 할 수 있습니다.</li></ul></li>
    </ul>`],
  ['combat', '탐색과 전투', `
    <h4>탐색</h4>
    <ul>
      <li>바깥 지역의 현장에서 <b>탐색하기</b>를 누르면 탐색력 1을 씁니다. 길·채집터·단서·꾸러미를 찾거나 요괴와 마주칩니다.</li>
      <li><b>탐색력</b>은 15분에 1씩 찹니다. 노정 건량을 먹으면 +2입니다.</li>
      <li>탐색은 <b>1초에 한 번</b>까지 할 수 있습니다. 단추는 누른 뒤 1초 동안 잠깁니다.</li>
      <li>아무것도 찾지 못한 탐색은 탐색력 1을 돌려받습니다. 「바람 소리만 들린다」 같은 결과가 그렇습니다.</li>
      <li><b>꾸러미</b>에는 재료 2~3개와 전 3~(8+위험도×3)이 들어 있습니다. 지역 특산물은 50% + 깊이마다 8% 확률로 섞입니다. 대세력 조사원은 가끔 길에서 만난 이와 꾸러미를 나눠, 소속 세력의 영향력을 그 지역에 더 쌓습니다.</li>
      <li><b>조용히 살피기</b>: 탐색 단추 아래에서 켭니다. ${AGILE.quiet}. ${AGILE.rule}입니다.</li>
      <li><b>기척 숨기기</b>: 요괴와 마주치면 첫 행동 전에 한 번 고를 수 있습니다.
        <ul><li>성공하면 싸우지 않고 지나갑니다. 보상은 없습니다.</li>
          <li>실패하면 요괴가 먼저 덤벼듭니다.</li>
          <li>${AGILE.sneak}.</li>
          <li>요괴 레벨이 내 레벨보다 높은 만큼 3%씩, 우두머리면 15%가 빠집니다. 확률은 ${AGILE.sneakRange} 사이입니다.</li>
          <li>탐색력은 돌려받지 않습니다.</li></ul></li>
    </ul>
    <h4>무기와 공격</h4>
    <p><b>무기가 공격 방식을 정합니다.</b></p>
    <table class="guide-table"><tr><th>방식</th><th>무기</th><th>공격마다 쓰는 것</th></tr>
      <tr><td>근접</td><td>${styleWpn('melee')}</td><td><b>기력</b> 2</td></tr>
      <tr><td>원거리</td><td>${styleWpn('ranged')}</td><td><b>탄약</b> 2</td></tr>
      <tr><td>술법</td><td>${styleWpn('magic')}</td><td>영력 3(합동 토벌·결전은 2)</td></tr></table>
    <ul>
      <li>근접 무기를 들면 영력 게이지가 노란 <b>기력</b>으로, 원거리 무기를 들면 <b>탄약</b>으로 바뀝니다. 같은 수치라서 영력 회복약·쉬기로 함께 찹니다.</li>
      <li>기력·영력·탄약이 떨어지면 피해가 절반이 되고, 화면 아래에 알림이 뜹니다.</li>
      <li>전투·원정 중에는 장비를 끼우거나 벗을 수 없습니다.</li>
    </ul>
    <h4>요괴의 예고</h4>
    <ul>
      <li>요괴는 다음 행동을 <b>예고</b>합니다. 강타·기습이나 갈래마다의 수법이 예고되고, 수법은 이름과 낌새만 보입니다.</li>
      <li>무엇이 예고되든 <b>방어</b>는 피해를 줄입니다.</li>
      <li><b>거울막</b>: 거울막을 친 요괴는 내 바로 다음 행동 한 번 동안만 술법 피해의 30%를 되돌립니다. 되돌리는 피해는 최대 15이고, 그 피해로는 쓰러지지 않습니다.</li>
      <li><b>가시</b>: 가시를 세운 요괴를 근접 무기로 치면 준 피해의 30%를 돌려받습니다. 최대 15이고, 그 피해로는 쓰러지지 않습니다.</li>
      <li>행동 사이에는 1초를 기다립니다.</li>
      <li>요괴는 열세 갈래로 나뉘고, 갈래마다 잘 통하는 방식과 유리한 직업이 다릅니다. 「요괴 갈래와 도감」 항목을 보세요.</li>
    </ul>
    <h4>기술과 물품</h4>
    <ul>
      <li><b>직업 기술</b>은 3턴마다 쓸 수 있고 영력(근접은 기력)을 씁니다: ${skillCostText()}. 혈기사 「피 갑주」는 체력 15도 깎고, 의무관 응급 처방은 한 전투에 한 번입니다.</li>
      <li><b>싸우는 중의 물품</b>: 회복약·정화 부적·영력 회복약은 전투 중에도 씁니다. 다만 그 전투의 「물품」 행동으로 한 턴을 씁니다. 가방·퀵슬롯·상태 창에서 눌러도 떠 있는 전투 화면의 물품 행동으로 넘어갑니다.</li>
      <li><b>돌보기</b>: 파티원이 같은 곳에 있으면 현장 파티 칸의 「돌보기」로 그 동료에게 약·부적·영력 회복약을 쓸 수 있습니다. 의무관이 쓰면 효과 ×1.4입니다(영력 회복약은 배수 없음).</li>
      <li><b>동료 부르기</b>: 싸우는 중에 전투 화면의 「동료 부르기」로 함께 싸울 수 있습니다. 「파티 현장 토벌」 항목을 보세요.</li>
      <li><b>전투 수치</b>: 공격력·방어력·회피율·치명타율·달아날 확률은 <b>캐릭터 › 상태</b>에서 숫자로 봅니다. 능력치를 올리기 전에 바뀔 값은 <b>캐릭터 › 성장</b>에서 미리 봅니다.</li>
      <li><b>전투 수치 상한</b>: ${AGILE.caps}.</li>
    </ul>
    <h4>전리품과 경험치</h4>
    <ul>
      <li>이기면 요괴와 지역에 맞는 전리품을 얻습니다. 정예·우두머리는 더 많이 줍니다.</li>
      <li><b>장비</b>는 한 번에 하나까지 드물게 나옵니다. 좋은 장비는 제작으로 만드는 것이 기본입니다.
        <ul><li>1~2단계: 일반 1% · 정예 5%까지</li>
          <li>3단계 이상: 우두머리만, 15%까지</li>
          <li>희귀품 발견 보정으로 늘어납니다.</li></ul></li>
      <li><b>토벌 경험치</b>는 낮게 잡혀 있습니다. 경험치의 중심은 퀘스트입니다. 요괴와 내 레벨 차에 따라 아래처럼 달라집니다.</li>
    </ul>
    <table class="guide-table"><tr><th>요괴 레벨 − 내 레벨</th><th>경험치</th></tr>
      <tr><td>−6 아래</td><td>×0.2</td></tr>
      <tr><td>−3 ~ −5</td><td>×0.5</td></tr>
      <tr><td>−1 ~ −2</td><td>×0.85</td></tr>
      <tr><td>+1 ~ +2</td><td>×1.15</td></tr>
      <tr><td>+3 ~ +4</td><td>×1.3</td></tr>
      <tr><td>+5 이상</td><td>×1.5</td></tr></table>
    <ul>
          </ul>
    <h4>레벨 차와 체력</h4>
    <ul>
      <li><b>레벨 차</b>: 요괴보다 레벨이 높으면 받는 피해가 1레벨마다 3%씩 줄고, 낮으면 그만큼 늘어납니다. 최대 30%이고, 원정도 같습니다.</li>
      <li>체력은 레벨과 상관없이 100입니다. 몇 번 싸운 뒤에는 쉬거나 회복약을 쓰세요. 체력이 35 아래면 탐색 전에 한 번 묻습니다.</li>
      <li><b>닳은 장비</b>: 현장·전투 화면에 닳은 장비 알림이 뜨면 대장간이나 수리 도구로 고치세요. 「장비 내구도와 수리」 항목을 보세요.</li>
    </ul>
    <h4>전투불능</h4>
    <ul>
      <li>체력이 0이 되면 쓰러집니다. 회생 부적·동료의 구조·본부 구조대로 일어날 수 있습니다. 등도 옛터의 흰 밤 속에서는 본부 구조대가 오지 못합니다(「등도 옛터」 항목의 「제 이름 외기」).</li>
      <li>${GD.rescue.death_h}시간 안에 일어나지 못하면 목숨을 잃고 시신이 남습니다.</li>
      <li><b>본부 구조대</b>가 받는 것
        <ul><li>${RESCUE.fee}</li>
          <li>${RESCUE.xp}</li>
          <li>한국 시각으로 하루 첫 구조는 반값입니다.</li>
          <li>옮겨 가는 가장 가까운 안전지대가 내 대세력의 지배 아래면 비용이 다시 반값이 됩니다. 경험치도 잃지 않고, 체력 50으로 깨어납니다.</li></ul></li>
      <li><b>요화로 쓰러졌다면</b> 시간이 지나도 목숨을 잃지 않습니다. 대신 구조·구조대·회생 부적으로 일으킬 수 없어 「안전지대 봉인」을 골라야 합니다. 「생존과 침식」 항목을 보세요.</li>
    </ul>`],
  ['weather', '날씨와 시간대', `
    <ul>
      <li><b>시간대</b>는 한국 시각으로 6시간마다 바뀝니다: 해돋이 6~12시 · 한낮 12~18시 · 땅거미 18~24시 · 삼경 0~6시.</li>
      <li><b>날씨</b>는 0시·12시마다 영역별로 바뀝니다. 청명·담운·장우·세우·농무·삭풍·설한이 있고, 드물게 혈무가 옵니다.
        <ul><li>북령은 눈과 바람이 잦고, 수향은 비와 안개가 잦습니다.</li>
          <li>땅 밑·심연에는 세우가 내리지 않습니다.</li></ul></li>
      <li><b>영향</b>: 날씨·시간대는 채집량·희귀품·제작 품질·이동 시간·회복량·요괴 조우·공격 방식별 피해·침식에 모두 영향을 줍니다. 상태판의 날씨 표시를 누르면 지금 효과를 볼 수 있습니다.</li>
      <li><b>다른 지역 날씨</b>: 날씨 창의 「다른 지역 날씨 · 관측관에게 묻기」를 누르면, 지금 서 있는 땅(본토는 천명원 관측관, 건넛누리는 구름성 구름지기)에서 열린 영역마다 지금 날씨와 다음 날씨를 일러 줍니다.</li>
      <li><b>예</b>
        <ul><li><b>삼경</b>: 요괴가 사나워 받는 피해가 늘지만, 희귀품이 잘 나옵니다.</li>
          <li><b>농무</b>: 활이 빗나가고 근접이 유리합니다.</li>
          <li><b>해돋이·한낮</b>: 밝아서 활이 잘 보입니다(원거리 +5%). 삼경에는 술법이 조금 세집니다.</li>
          <li><b>장우</b>: 약초가 잘 자랍니다.</li>
          <li><b>세우</b>는 가랑비입니다. 채집 +6% · 회복 +5% · 침식 −5% · 단서 +4% · 낚시 입질 +5%p, 대신 원거리 피해 −5%입니다.</li></ul></li>
    </ul>`],
  ['gear', '장비 칸과 이목', `
    <ul>
      <li>장착 칸은 전투 장비 일곱과 생활 장비 셋입니다.
        <ul><li><b>전투</b>: 무기 · 방어구 · 관모 · 신 · 노리개 · 호신부 · 탈</li>
          <li><b>생활</b>: 채집 · 탐사 · 낚시. 「생활 장비와 공구」 항목을 보세요.</li></ul></li>
      <li>가방 › 장비에서 끼우고 벗습니다. 전투·원정 중에는 안 됩니다. 장착한 장비는 가방 칸을 차지하지 않습니다.</li>
    </ul>
    <h4>장착 조건</h4>
    <p>무기와 방어구는 직업에 맞는 것만 들고 입습니다. 장착 조건은 능력치가 아니라 지금 직업의 전투 기술 단계입니다(창객은 창술, 퇴마관은 퇴마술처럼). 직업을 바꾸면 새 직업 기술을 키워야 높은 무기·방어구를 쓸 수 있습니다.</p>
    ${weaponRankTable()}
    <p>이미 끼고 있는 무기·방어구는 기준에 못 미쳐도 그대로 쓸 수 있고, 장비 칸에 안내가 한 줄 뜹니다. 내려놓으면 기준 단계가 되기 전에는 다시 낄 수 없습니다.</p>
    <ul>
      <li><b>장신구</b>인 관모·신·노리개·호신부·탈은 직업·능력치와 상관없이 장착 레벨만 보면 됩니다.</li>
      <li>조건은 가방 › 장비와 물품 정보에 보입니다. 채우면 초록, 못 채우면 빨강입니다.</li>
    </ul>
    <h4>단계와 갈래</h4>
    <p>장비는 1~10단계이고, 6단계는 귀허도(Lv32), 7단계는 묵적 봉쇄령(Lv42), 8단계는 등도 옛터(Lv47), 9단계는 건넛누리(Lv53), 10단계는 「수결전」 지역(Lv55) 장비입니다. 같은 단계라도 갈래가 다릅니다.</p>
    <table class="guide-table"><tr><th>부위</th><th>갈래와 효과</th></tr>
      <tr><td>무기</td><td>${Object.values(GD.weaponRules?.kinds || {}).map(esc).join('<br>')}<br><small class="muted">직업마다 두 갈래만 듭니다(「직업」 항목). 같은 단계는 위력이 같습니다.</small></td></tr>
      <tr><td>방어구</td><td>${armorLinesHtml()}<small class="muted">다섯 계열마다 두 갈래가 있고, 같은 계열 두 직업은 수치가 같습니다. 두 갈래는 방어가 같고 덧붙는 효과만 다릅니다. 숫자는 8단계 기준이고 낮은 단계는 비례해 줄어들며, 9·10단계는 조금씩 더 높습니다.</small></td></tr>
      <tr><td>관모</td><td>방어<br>침착: 침식·정신 손실 감소<br>지혜: 단서 발견</td></tr>
      <tr><td>신</td><td>이동 시간<br>몸놀림: 회피·달아나기<br>버티기: 방어·이목</td></tr>
      <tr><td>노리개</td><td>희귀품 · 치명타 · 채집량 · 제작 품질</td></tr>
      <tr><td>호신부</td><td>영력·기력·탄약 아낌(공격할 때 그 확률로 쓰지 않음)<br>받는 피해 감소<br>정화: 침식·회복량</td></tr>
      <tr><td>탈</td><td>이목을 크게 낮춤: 조우 감소<br>이목을 크게 높임: 받는 피해 감소<br><small class="muted">장신구는 모든 직업이 함께 쓰는 효과만 붙고, 장착 레벨만 봅니다.</small></td></tr></table>
    <h4>이목</h4>
    <ul>
      <li><b>이목</b>은 요괴가 먼저 노리는 정도입니다.</li>
      <li>계산: 30 + 체질×0.8 − 민첩×0.4 + 방어구 방어력×0.6 + 장비 이목 + 직업 보정(호위 +80·혈기사 +70·봉인 +60·퇴마 −15 등).</li>
      <li>이목 상한은 직업마다 다릅니다: ${(() => { const P = GD.presence || {}; return [...Object.entries(P.cap || {}).map(([k, v]) => `${JOBS[k]?.name || k} ${v}`), `그 밖의 직업 ${P.cap_other || 160}`].join(' · '); })()}. 방패가 아닌 직업은 장비를 아무리 무겁게 둘러도 방패보다 요괴 눈에 더 띄지 않습니다.</li>
      <li>함께 싸울 때 요괴는 이목이 높은 사람을 더 자주 노립니다. 이목의 ${GD.presence?.aggro_pow ?? 1.5}제곱에 비례합니다. 파티 원정의 합동 전투 · 파티 현장 토벌 · 합동 토벌이 여기에 해당합니다.</li>
      <li>사슬 벗은 그림자는 호위 무사·혈기사의 이목을 ${GD.shadow?.tank_pres?.mul ?? 2}배로 보고 노립니다(방패 직업이 없는 파티는 그대로).</li>
      <li>앞을 막는 이는 이목을 높이고, 뒤에서 치는 이는 낮추세요. 혼자 싸울 때는 쓰이지 않습니다.</li>
      <li><b>방패 둘이 함께 갈 때</b>: 호위 무사와 혈기사는 이목 상한이 같습니다. 둘의 이목이 같으면 요괴가 둘 중 누구를 칠지 반반으로 갈리고, 차이가 날수록 높은 쪽이 더 자주 맞습니다. 한 사람이 받아 내고 다른 사람이 쉬어 가게 하려면 한쪽 이목을 낮추세요(탈·장비 세트로 바꿔 끼우기). 둘이 나눠 맞으려면 이목을 비슷하게 맞추세요.</li>
    </ul>
    <h4>장비를 얻는 곳</h4>
    <ul>
      <li><b>전리품</b>: 요괴 전리품과 원정. 「탐색과 전투」 항목을 보세요.</li>
      <li><b>제작</b>: 방어구는 모든 계열·모든 단계에 제작법이 있습니다. 그 밖의 장비는 2~4단계 제작법이 있고, 5단계 일부는 무극 관성대·구중 봉연, 6단계는 반요촌, 7단계는 묵창 나루, 8단계는 남문 수로 선착, 9단계는 달맞이성, 10단계는 밤울림골에서 만듭니다.</li>
      <li><b>상점</b>: 1·2단계 일부는 안전지대 상점에서 팝니다.</li>
      <li>거래 불가로 표시된 것 말고는 거래할 수 있습니다. 상점에 되팔거나 대장간에서 분해할 수도 있습니다.</li>
    </ul>`],
  ['gearset', '장비 세트', `
    <p>지금 낀 장비를 세트로 저장해 두었다가 한 번에 바꿔 낍니다. 가방 › 장비 맨 위 「장비 세트」 칸에서 씁니다.</p>
    <ul><li>처음 ${GD.gearSet?.base || 4}칸이고, 열 직업의 전투 기술 계열 가운데 ${GD.gearSet?.rank || 15}단계에 닿은 계열 하나마다 한 칸씩 늘어 ${GD.gearSet?.max || 10}칸까지입니다. 지금 직업과 상관없이 세므로 직업을 바꿔도 칸이 줄지 않고, 직업을 여럿 키울수록 늡니다.</li>
      <li>「지금 장비 저장」은 낀 장비 전체를 그 칸에 담습니다. 이름을 누르면 이름 바꾸기·덮어쓰기·지우기를 합니다(이름은 ${GD.gearSet?.name_max || 12}자까지).</li>
      <li>「끼기」를 누르면 담긴 장비를 차례로 낍니다. 가방에 없거나 장착 조건(레벨·직업·능력치·무기는 직업 기술)이 맞지 않는 칸은 건너뛰고 까닭을 알려 줍니다. 보통이 없으면 우수품, 우수품이 없으면 보통으로 대신 낍니다.</li>
      <li>세트는 장비를 따로 보관하지 않습니다. 담은 물품을 팔거나 버리면 그 칸은 비게 됩니다. 전투·원정 중에는 바꿔 낄 수 없습니다.</li></ul>`],
  ['durability', '장비 내구도와 수리', `
    <ul>
      <li><b>닳는 때</b>: 아래 때마다 1씩 닳습니다.
        <ul><li>무기: 공격할 때</li>
          <li>방어구·관모: 맞을 때</li>
          <li>채집 도구: 채집할 때</li>
          <li>신: 이동할 때, 구간마다</li></ul></li>
      <li>노리개·호신부·탈은 닳지 않습니다. 최대 내구도는 장비 단계가 높을수록 큽니다.</li>
      <li>내구도가 4분의 1 아래면 성능이 20% 줄어듭니다.</li>
      <li>0이면 부서져 효과가 없습니다. 무기는 맨손과 같은 위력이 되고, 받는 피해도 크게 늡니다.</li>
      <li><b>여러 개를 가졌을 때</b>: 닳는 것은 낀 한 벌입니다.
        <ul><li>상점에 팔거나 버리거나 분해하면 <b>닳은 쪽이 먼저 나가고</b>, 남은 것은 새것이 됩니다.</li>
          <li>창고에 맡기거나 거래로 넘기면 멀쩡한 쪽이 나갑니다.</li>
          <li>모두 내놓은 뒤 다시 만든 장비는 새 내구도로 시작합니다.</li></ul></li>
      <li><b>수리 도구</b>: 어디서나 최대치의 절반을 되살립니다. 우수품은 60%입니다. 대장간·상점에서 사거나 제작합니다. 가방 › 장비와 대장간 › 수리의 「수리 도구로 모두 고치기」는 장착 중인 것·많이 닳은 것부터 도구가 떨어질 때까지 차례로 고칩니다.</li>
      <li><b>한꺼번에 분해</b>: 같은 장비가 여럿이면 수량을 정해 한 번에 분해합니다. 장착 중인 것과 잠가 지키는 몫은 빠집니다.</li>
      <li><b>대장간 수리</b>: 안전지대 대장간에서 전을 내고 완전히 고칩니다. 비용은 닳은 만큼 × 장비 단계에 따라 늘어납니다. 빈약한 안전지대(${esc(WEAK_NAMES)})는 세 배입니다.</li>
    </ul>`],
  ['gather', '채집', `
    <ul>
      <li>현장의 찾은 채집터에서 <b>채집</b>합니다.
        <ul><li>${GATHER_GAP / 1000}초에 한 번 할 수 있습니다. 채집터가 달라도 같은 간격입니다.</li>
          <li>같은 채집터는 5분을 더 기다려야 다시 거둡니다. 「길목 기억」이 있으면 4분, 「채광 숙달」이 있으면 절반입니다.</li>
          <li>한국 시각으로 하루 처음 10번까지는 탐색력을 쓰지 않고, 그 뒤로는 1씩 씁니다. 채집터마다 따로 정한 하루 제한은 없습니다.</li>
          <li>도구가 없어도 채집은 되고, 장착한 도구는 채집량을 늘립니다.</li>
          <li>지역마다 나는 자원이 다릅니다.</li></ul></li>
      <li>바깥 지역마다 들머리의 「어귀의 …」 채집터 하나는 처음부터 찾아져 있습니다. 나머지 길·채집터는 탐색으로 찾습니다.</li>
      <li><b>채집 도구</b>: 채집 칸에 낍니다.
        <ul><li>장착한 도구의 채집량 %가 붙습니다.</li>
          <li><b>곡괭이</b>는 광맥·유물 채집터, <b>채집도</b>는 약초·목재·보급품·물가 채집터에서 채집량이 10% 더 붙습니다.</li>
          <li><b>낫</b>은 약초·영기 채집터에서, <b>등</b>은 유물 채집터나 어두운 지역에서 몇 % 확률로 그 지역 희귀품을 함께 거둡니다.</li>
          <li>높은 단계 도구는 능력치 대신 채집 숙련 단계가 있어야 낍니다.</li></ul></li>
      <li>맡은 퀘스트에서 모으라는 물품은 그 물품이 나오는 채집터에서 더 잘 나옵니다.</li>
      <li><b>${FOCUS.name}</b>: 현장 「${FOCUS.panel}」 칸에서 고릅니다. ${esc(FOCUS.help(GD.focus || {}))}
        <ul><li>찍을 수 있는 등급과 값: ${esc(FOCUS.grades(GD.focus || {}))}(그 재료 계열 기술 단계가 있어야 함). 남은 횟수는 채집터·낚시터 머리에 보입니다.</li>
          <li>퀘스트 물품이 더 잘 나오는 것과 겹치면 둘 중 큰 쪽 하나만 붙습니다.</li></ul></li>
    </ul>`],
  ['meisho', '명소 채집과 명장 제작', (() => { const m = GD.meisho || {}, r = m.rank || {}, q = m.qty || {}, j = m.j_pct || {}, n = m.n_pct || {}, sl = m.soil || {};
    const KIND = Object.fromEntries(Object.entries(m.kinds || {}).map(([k, v]) => [k, v.name]));
    const GRADE = ['', ...(GD.bijang?.maps || []).map(x => x.name.replace(/ 비장도$/, ''))];
    return `
    <p>Lv30부터 바깥 지역 몇 곳에 <b>명소(名所)</b>가 숨어 있습니다. 명초·명목(채집)·명석(채광)을 캐는 이름난 자리입니다.</p>
    <h4>열리는 때</h4>
    <ul>
      <li>명소마다 <b>시간대 하나와 날씨 둘</b>이 정해져 있고, 그 시간대에 두 날씨 중 하나가 맞는 동안 그 안의 <b>${(m.open_min || 60) / 60}시간</b>만 열립니다. 몇 시에 열지는 날짜와 명소마다 서버가 정합니다.</li>
      <li>처음에는 열려 있을 때 그 답사 지점에서 <b>탐색</b>해야 찾습니다. 근처에 열린 명소가 있으면 채집터 칸에 기척이 보입니다.</li>
      <li>찾은 명소는 닫혀 있어도 채집터 칸에 흐리게 남고, 열리는 조건과 다음 열리는 때를 보여 줍니다.</li>
    </ul>
    <h4>캐기</h4>
    <ul>
      <li>그 갈래 기술(명초·명목은 채집, 명석은 채광) <b>${r.base}단계</b>부터 캘 수 있습니다. 한 번 열릴 때 명소마다 <b>한 사람 한 번</b>, 탐색력을 ${m.stamina} 쓰고 채집 간격(${GATHER_GAP / 1000}초)을 함께 셉니다.</li>
      <li>캐면 명초·명목·명석을 반드시 ${q.base}개 얻고, ${r.j}단계에 하나 더·${r.n}단계에 또 하나 더 얻습니다.</li>
      <li>${r.j}단계부터 「…의 정」이 ${j.base}%(단계마다 +${j.per_rank}%, 최대 ${j.cap}%) 확률로, ${r.n}단계부터 「이름 서린 …」이 ${n.base}%(최대 ${n.cap}%) 확률로 함께 나옵니다.</li>
      ${m.lamp ? `<li>등도 옛터의 명소는 그 구역의 밤을 되찾은 뒤에만 찾을 수 있고, ${m.lamp.rank}단계부터 「등불 서린 …」(8단계 재료)이 ${m.lamp.pct?.base}%(최대 ${m.lamp.pct?.cap}%) 확률로 함께 나옵니다.</li>` : ''}
      ${m.flow ? `<li>건넛누리 명소에서는 ${m.flow.rank}단계부터 「흐름 서린 …」(9단계 재료)이 ${m.flow.pct?.base}%(최대 ${m.flow.pct?.cap}%) 확률로 함께 나옵니다. 해오름성·너울끝섬·달맞이성·붉은바람벌·구름성·밤울림골 명소에서는 그 대신 그곳에서만 나는 「연잎·물보라·달그늘·모래바람·구름·울림 서린 …」(10단계 재료)이 같은 확률로 나오므로, 10단계 명장품은 여러 고장의 명소를 돌아야 만들 수 있습니다.</li>` : ''}
      <li>가방에 자리가 없으면 캐지 않고 알려 줍니다. 명소가 닫히기 전이면 칸을 비우고 다시 캘 수 있습니다.</li>
      <li>명소 재료는 모두 거래할 수 있습니다.</li>
    </ul>
    <p>채집·채광 숙련이 명소를 캘 수 있는 단계(${r.base || 30}단계)에 오르면, 갈 수 있는 명소가 열릴 때 알림이 옵니다(설정 › 알림 › 「명소」로 끔).</p>
    <h4>흙 살피기</h4>
    <ul>
      <li>기술 단계와 상관없이, 찾은 명소에서 <b>명소마다 하루 한 번</b>(한국 시각) 흙을 살필 수 있습니다. <b>명소가 열려 있는 동안에만</b> 됩니다(캐기와 같은 때).</li>
      <li>흙을 살피면 <b>비장도</b>가 늘 나옵니다: ${(sl.grade_lv || []).slice().reverse().map(([lv, g]) => `Lv${lv}~ 명소는 ${GRADE[g]} 비장도`).join(' · ')}${sl.realm?.hanul ? `, 건넛누리 명소는 ${GRADE[sl.realm.hanul]} 비장도` : ''}. 같은 등급 비장도를 이미 지니고 있으면 덮어 둡니다. 펼쳐야 비장고가 열리는지 알 수 있습니다(「비장도와 비장고」 항목).</li>
    </ul>
    <h4>명소가 있는 곳</h4>
    <ul>${Object.entries(KIND).map(([k, nm]) => `<li>${nm}: ${(m.list || []).filter(x => x.kind === k).map(x => `${esc(x.region)}(Lv${x.level})`).join(' · ')}</li>`).join('')}</ul>
    <h4>명장 제작</h4>
    <ul>
      <li>제작 분야 여덟마다 그 제작 기술 30·40·50단계에 열리는 명장 제작법이 있습니다. 명소 재료가 듭니다.</li>
      ${(m.recipes || []).length ? `<li><table class="guide-table"><tr><th>분야</th><th>30단계</th><th>40단계</th><th>50단계</th></tr>${[...new Set(m.recipes.map(x => x[0]))].map(f => `<tr><td>${esc(nameOf(f))}</td>${[30, 40, 50].map(rk => `<td>${esc(m.recipes.filter(x => x[0] === f && x[1] === rk).map(x => x[2]).join(', '))}</td>`).join('')}</tr>`).join('')}</table></li>` : ''}
      <li>명소 효과는 직업과 상관없이 낄 수 있는 명장 장신구(7단계, 「등불 서린」은 8단계, 「흐름 서린」은 9단계, 고장 이름이 붙은 「…서린」은 10단계)와 명장 생활 도구·명어 낚싯대에만 붙습니다. 장신구는 칸마다 하나씩 맡습니다 — 탈: 비장도에서 비장고가 열릴 확률 · 노리개: 「…의 정」 확률 · 호신부: 「이름 서린」 확률 · 신: 명소 재료가 하나 더 나올 확률 · 관모: 명소 효과 없음.</li>
      <li><b>명소 향</b>을 피우면 하루 동안 다음에 열릴 명소 셋이 언제·어디서 열리는지 채집터 칸에 보입니다. <b>명장 나침반</b>을 끼면 지금 지역에 열린 명소가 어느 답사 지점에 있는지 보입니다.</li>
    </ul>`; })()],
  ['lifeskill', '생활 기술과 전문화', `
    <p>채집과 제작도 전투처럼 <b>기술 계열</b>로 자랍니다. 그 계열의 일을 할 때만 경험이 쌓이고, 단계가 오르면 효율이 좋아지고 새 기술이 열립니다.</p>
    <h4>채집 계열 셋</h4>
    <table class="guide-table"><tr><th>계열</th><th>오르는 곳</th></tr>
      <tr><td>채집</td><td>약초·목재·보급품·물가·영기 채집터</td></tr>
      <tr><td>채광</td><td>광맥·유물 채집터</td></tr>
      <tr><td>낚시</td><td>낚싯대를 던질 때마다. 낚든 놓치든 경험 8이 쌓입니다.</td></tr></table>
    <ul>
      <li>기본 기술의 채집량·희귀품 효과는 그 계열 채집터에서만 붙습니다.</li>
    </ul>
    <h4>제작 계열 여덟</h4>
    <ul>
      <li>제작 분야마다 계열이 하나씩 있습니다: <b>단조 · 목공 · 법구 공예 · 봉인 공예 · 직조 · 가죽 공예 · 연금 · 요리</b>.</li>
      <li>그 분야 제작법을 만들 때 그 계열이 오릅니다. 계열 기술의 품질·덤 효과도 그 분야 제작에만 붙습니다.</li>
      <li>제작 품질은 그 제작법 계열의 <b>단계</b>를 따라 오릅니다.</li>
      <li>제작 공구의 장착 조건은 그 공구 분야 계열의 단계입니다.</li>
      <li>장비를 <b>분해</b>하면 그 장비를 맡는 제작 계열 경험 12를 얻습니다. 「안전지대와 시설」의 대장간 항목을 보세요.</li>
    </ul>
    <h4>단계와 기술</h4>
    <ul>
      <li>계열마다 최고 55단계입니다(55단계에서는 그 계열 수치가 조금 더 오르는 기술을 익힙니다). 필요 경험은 「성장과 캐릭터 빌드」 항목과 같습니다.</li>
      <li>3·8·13·18·24·30·36·43·50·55단계에서 기술을 익힙니다.
        <ul><li><b>기본 기술</b>: 단계에 따라 상시 효과가 오릅니다.</li>
          <li><b>13·30단계</b>: 추가 기술. 제작 계열 30단계 추가 기술이 있으면 그 분야는 품질 80부터 우수품이 됩니다.</li>
          <li><b>24·43단계</b>: 두 가지 가운데 하나를 고르는 택일 기술. 처음은 무료이고, 바꾸기는 24단계 2,000전 · 43단계 5,000전입니다.</li>
          <li><b>50단계</b>: 숙달 기술</li></ul></li>
      <li>무기 강화를 돕는 택일 기술은 무기 갈래마다 다른 계열에 있습니다: 근접은 단조, 원거리는 목공, 술법은 법구 공예.</li>
      <li><b>조합 기술</b>은 두 계열을 잇습니다(채집·채광·낚시와 제작, 전투와 제작 등). 두 계열이 모두 18단계에 닿으면 열립니다. 목록은 「성장과 캐릭터 빌드」 항목에 있습니다.</li>
      <li>탐사 계열 36단계 「영초 감별」은 위험도 7 이상 지역에서 탐색할 때 ${gwPct(0.2)} 확률로 귀령초를 찾게 해 줍니다.</li>
    </ul>
    <h4>생활 전문화</h4>
    <ul>
      <li>캐릭터 › 성장 › 생활 전문화에서 두 가지를 하나씩 고릅니다.
        <ul><li><b>채집 분야</b>: 채집 · 채광 · 낚시</li>
          <li><b>제작 분야</b>: 여덟 분야 가운데 하나. 정하지 않았으면 단조입니다. 고른 분야는 제작 품질 +12입니다.</li></ul></li>
      <li>바꾸면 3일 동안 다시 바꿀 수 없습니다.</li>
      <li>효과가 바뀐 몇몇 택일 기술 칸은 한 번 무료로 다시 고를 수 있습니다.</li>
    </ul>
    <h4>기술 칭호</h4>
    <ul>
      <li>기술 칭호는 ${GD.titles.skill}개입니다.
        <ul><li>제작 계열마다 15·35·50단계</li>
          <li>채집 계열마다 25·50단계</li>
          <li>모든 제작 계열 50단계 · 모든 채집 계열 50단계</li></ul></li>
    </ul>`],
  ['lifeslot', '생활 장비와 공구', `
    <ul>
      <li>생활 장비 칸은 셋입니다. 칸이 따로라 바꿔 낄 필요가 없습니다.
        <ul><li><b>채집</b>: 채집도 · 곡괭이 · 낫 · 등</li>
          <li><b>탐사</b>: 지팡이 · 나침반. 탐색할 때 숨은 길·채집터를 찾을 확률이 오르고, 높은 단계는 단서를 찾을 확률도 오릅니다.</li>
          <li><b>낚시</b>: 낚싯대. 비워 두면 가방의 가장 좋은 낚싯대를 씁니다.</li></ul></li>
      <li><b>장착 조건</b>: 채집 도구는 채집 숙련, 탐사 장비는 조사 숙련, 낚싯대는 낚시 기술, 제작 공구는 그 분야 제작 기술 단계를 봅니다. 능력치 조건은 없습니다.${toolRankTable()}</li>
      <li>채집도·곡괭이·낚싯대는 1~10단계, 낫·등·나침반·제작 공구는 2~10단계까지 단계마다 있습니다(7단계는 묵창 나루, 8단계는 남문 수로 선착, 9단계는 달맞이성, 10단계는 밤울림골에서 만듭니다).</li>
      <li><b>생활 도구 효과</b>
        <ul><li>영맥 낫은 약초·영기 채집터에서 3% 확률로, 영등은 유물 채집터나 어두운 지역에서 5% 확률로 그 지역 희귀품을 함께 거둡니다. 생활 도구는 직업과 상관없이 누구나 씁니다.</li>
          <li>영맥 나침반은 탐색에서 길·채집터를 찾는 확률을 1.2배로 높입니다.</li>
          <li>낚싯대는 높은 단계일수록 입질·희귀 어종·큰 물고기가 좋아집니다.</li></ul></li>
      <li><b>제작 공구</b>: 망치 · 바늘집 · 증류기 · 각인도 · 식칼.
        <ul><li>장착하지 않고 가방에 있으면 됩니다.</li>
          <li>조건인 그 분야 계열 단계를 채우면, 그 공구가 맡는 분야의 제작 품질이 오릅니다.</li>
          <li>가장 좋은 공구 하나만 적용됩니다.</li></ul></li>
      <li><b>상위 도구</b>: 같은 계열의 더 높은 단계 도구를 장착하면, 낮은 단계 도구가 필요한 제작법도 만들 수 있습니다.
        <ul><li>채집도·곡괭이 모두 같은 갈래의 더 높은 단계 도구면 됩니다(예: 현장 채집도 자리에 강화·청강·천공 채집도, 월철 곡괭이 자리에 강철·영맥 곡괭이).</li></ul></li>
    </ul>`],
  ['fishing', '낚시와 어종 도감', `
    <ul>
      <li>낚싯대를 낚시 칸에 끼우거나 가방에 넣고, 물가 지역의 현장에서 「낚시하기」를 누릅니다.
        <ul><li>탐색력 1을 쓰고, 20초마다 던질 수 있습니다(낚시 24단계 「재빠른 챔질」을 고르면 15초).</li>
          <li>원정·전투·이동 중에는 낚을 수 없습니다.</li></ul></li>
    </ul>
    <h4>낚시터 ${GD.fish.grounds}곳</h4>
    <table class="guide-table"><tr><th>물</th><th>낚시터</th></tr>
      ${FISH_HAB.filter(([h]) => GD.fish.hab?.[h]).map(([h, n]) => `<tr><td>${n}</td><td>${esc(GD.fish.hab[h].join(' · '))}</td></tr>`).join('')}</table>
    <ul><li>일지 › 도감에서 낚시터마다 바로 갈 수 있습니다.</li></ul>
    <h4>어종</h4>
    <ul>
      <li>어종은 ${GD.fish.species}종입니다. 물가마다 사는 어종이 다릅니다.</li>
      <li>본토 낚시터에서는 본토 물고기만, 건넛누리 낚시터에서는 건넛누리 물고기만 낚입니다.</li>
      <li>낚시터마다 <b>그 낚시터 레벨에 맞는 물고기</b>가 삽니다. 낮은 낚시터에서는 낮은 물고기를, 높은 낚시터에서는 높은 물고기를 노릴 수 있고, 어느 낚시터에서나 범품부터 신품까지 모든 등급이 나옵니다. 내 레벨보다 2 넘게 높은 물고기는 아직 낚이지 않습니다. 도감에서 물고기마다 사는 낚시터를 볼 수 있습니다.</li>
      <li>등급마다 낚이는 몫이 정해져 있어, 물에 사는 물고기가 많아도 범품·양품이 묻히지 않습니다. 같은 등급 안에서는 시간대·날씨가 맞는 물고기가 더 잘 뭅니다. 지금 시간대·날씨에 맞는 물고기가 하나도 없는 등급은 그만큼 덜 낚입니다.</li>
      <li>어떤 어종은 특정 <b>시간대·날씨</b>에만 잘 뭅니다. 예를 들어 먹물 메기는 삼경, 용왕 참돔은 장우에 잘 뭅니다.</li>
      <li>어종 가운데 몇은 <b>그 낚시터에서만</b> 나옵니다.
        <ul>${(GD.fish.only || []).map(x => `<li>${esc(x.name)}: ${esc(x.at.join(' · '))}</li>`).join('')}</ul></li>
      <li>낚지 못한 어종은 도감에서 이름이 가려져 있고 힌트만 보입니다.</li>
      <li>모든 어종은 손질·요리 같은 제작법 하나 이상에 쓰입니다.</li>
      <li><b>입질</b>은 낚싯대·낚시 생활 전문화·세우 같은 날씨·낚시 칭호로 좋아집니다. 높은 단계 낚싯대는 희귀 어종과 큰 물고기도 잘 걸립니다.</li>
      <li>던질 때마다 낚시 기술 경험이 쌓입니다. 낚든 놓치든 같습니다.</li>
      <li>낚아 본 물고기에 <b>${FOCUS.name}</b>을 찍으면 그 물고기가 더 잘 낚입니다(채집 항목 참고).</li>
    </ul>
    <h4>도감과 칭호</h4>
    <ul>
      <li>일지 › 도감에서 잡은 어종·마릿수·가장 큰 크기를 확인합니다.</li>
      <li><b>낚시 칭호</b> ${GD.titles.cat['낚시']}개에는 입질·희귀 어종·크기 효과가 있습니다. 도감을 채우거나, 큰 물고기를 낚거나, 바다 낚시터를 돌면 얻습니다.</li>
    </ul>`],
  ['cooking', '요리', `
    <ul>
      <li>물고기는 가방 › 제작 › 「요리」에서 <b>손질한 생선</b>으로 바꾼 뒤 요리합니다. 손질은 대부분 현장 채집도가 있어야 합니다.</li>
      <li>제작법에 적힌 장소(백등 야시장·구름나루·잔불촌·철벽 고찰 등)에서 만들면 품질이 오릅니다.</li>
      <li>대부분의 요리는 한 번에 2개씩 만듭니다.</li>
    </ul>
    <h4>생선 요리</h4>
    <table class="guide-table"><tr><th>요리</th><th>효과</th></tr>
      <tr><td>생선구이</td><td>체력 25</td></tr>
      <tr><td>매운탕</td><td>체력 30 · 정신 10</td></tr>
      <tr><td>어죽</td><td>정신 15 · 탐색력 2</td></tr>
      <tr><td>장어 보양탕</td><td>체력 45</td></tr>
      <tr><td>잉어 고음</td><td>체력 60 · 정신 20</td></tr>
      <tr><td>용왕 참돔 회</td><td>체력 40 · 정신 10</td></tr></table>
    <ul><li>요리마다 주는 기운은 아래 「음식 기운」 표에 있습니다.</li></ul>
    <h4>바다 요리</h4>
    <ul>
      <li>우럭 매운탕 Lv5 · 광어회 Lv9 · 대구탕 Lv11 · 삼치구이 Lv15 · 삭힌 홍어 Lv15 · 방어회 Lv18 · 다금바리 찜 Lv20 · 해룡 어보찜 Lv24 · 청새치 별빛구이 Lv25</li>
      <li>대구탕은 한기를 치료합니다. 삭힌 홍어는 정신 30 · 침식 −10입니다.</li>
    </ul>
    <h4>생선으로 만드는 다른 것</h4>
    <ul>
      <li>먹빛 노래미 → 봉인 먹</li>
      <li>붉은 쏨뱅이 → 독낭</li>
      <li>쥐치 → 동무 별미 말린 생선포</li>
      <li>다금바리 · 성하 청새치 · 해룡 돗돔 → 4~6단계 낚싯대</li>
      <li>광어 → 물고기 수조</li>
    </ul>
    <h4>생선 없이 만드는 음식</h4>
    <table class="guide-table"><tr><th>음식</th><th>효과</th><th>재료</th></tr>
      <tr><td>야령초 나물밥 Lv1</td><td>체력 20</td><td>야령초 2 · 노정 건량 1</td></tr>
      <tr><td>월광 이끼죽 Lv12</td><td>체력 35 · 정신 10</td><td>월광 이끼 · 농축 약초액 · 노정 건량</td></tr>
      <tr><td>영맥 약선탕 Lv24</td><td>체력 50 · 정신 10</td><td>영맥 수피 · 약제 바탕 · 빙정염</td></tr></table>
    <ul><li>모두 한 번에 3개씩, 어디서나 만듭니다.</li></ul>
    <h4>식재료와 고기</h4>
    <ul>
      <li>식재료 ${FOOD.ing?.length || 0}가지(${esc((FOOD.ing || []).join('·'))})는 이미 있는 채집터에서 다른 재료와 함께 나옵니다. 지역 풍경과 세력 땅마다 나는 것이 다르고, 거점 상점이 교체 품목으로 팔기도 합니다.</li>
      <li>고기(${esc((FOOD.meats || []).join('·'))})는 비금·거괴·파봉·갑각·수귀·천상 갈래 요괴를 물리치면 ${FOOD.meat_n?.[0]}~${FOOD.meat_n?.[1]}개씩 얻을 때가 있습니다. 정예·우두머리일수록 자주 나옵니다.</li>
      <li>고기는 그대로 먹지 못합니다. 멧돼지고기는 숯불 훈연(정련 숯), 독게살은 독 빼기(농축 약초액), 요괴 생선살은 소금 절이기(빙정염)가 필요해 그 재료가 함께 듭니다.</li>
      <li>매운탕·찜·조림·탕·죽 같은 기존 요리에도 식재료가 들어갑니다.</li>
    </ul>
    <h4>세력·권역 특선 음식</h4>
    <table class="guide-table"><tr><th>세력·권역</th><th>거점</th><th>특선 음식</th><th>기운</th></tr>${(FOOD.specials || []).slice().sort((x, y) => (MAJOR_FACTIONS[x.faction] ? 0 : 1) - (MAJOR_FACTIONS[y.faction] ? 0 : 1)).map(f => `<tr><td>${esc(MAJOR_FACTIONS[f.faction]?.name || REALM_BOND.realmName(f.faction) || GD.domains?.[f.faction]?.name || f.hub)}</td><td>${esc(f.hub)}</td><td>${(f.items || []).map(i => `${esc(i.name)} Lv${i.lv}`).join(' · ')}</td><td>${esc(f.items?.[0]?.buff || '')}</td></tr>`).join('')}</table>
    <ul><li>거점 상점이 늘 팝니다(사람마다 품목별 하루 ${FOOD.cap}개). 제작법으로도 만들 수 있고, 그 거점에서 만들면 품질이 오릅니다. 건넛누리는 그 권역 안전지대 상점이 팝니다.</li></ul>
    <h4>음식 기운</h4>
    <ul>
      <li>음식 하나는 기운 하나를 줍니다. 기운은 한 갈래(${esc(BUFF_KINDS.map(k => k[1]).join(' · '))})에 속하고, 그 갈래 효과를 둘까지 줍니다.</li>
      <li>음식 기운은 모두 1시간입니다. 같은 기운이 남아 있을 때 다시 먹으면 남은 시간에 더해지고, 두 번 몫까지 쌓입니다. 등잔빛·비약 같은 물품 기운도 쌓이는 방식은 같습니다.</li>
      <li>같은 갈래의 음식 기운은 하나만 걸립니다. 같거나 더 높은 단계 음식을 먹으면 새 기운으로 바뀌고, 더 센 기운이 걸려 있을 때 낮은 단계 음식을 먹으면 그 기운은 받지 않고 체력·정신·영력·탐색력 같은 회복만 받습니다(채울 것이 없으면 먹지 않습니다). 갈래가 다르면 함께 걸립니다(전투·공격과 전투·막기도 따로입니다).</li>
      <li>탐색·전투 같은 행동 중에 저절로 걸린 기운은 음식·약의 기운과 따로 셉니다. 같은 갈래여도 함께 걸리고, 음식을 먹어도 지워지지 않습니다.</li>
      <li>연금·봉인 공예·법구로 만든 약·부적의 기운(물때 맞춤·등잔빛·비약 등)도 같은 갈래 칸을 씁니다. 같은 갈래면 음식과 둘 중 하나만 걸리고, 지속 시간은 물품마다 그대로입니다.</li>
      <li>우수품 요리는 기운이 20% 더 오래갑니다. 요리 기술과 칭호로 늘어난 지속도 두 번 몫까지 쌓입니다.</li>
    </ul>
    <table class="guide-table"><tr><th>갈래</th><th>기운</th><th>효과</th><th>음식·약·부적</th></tr>${BUFF_KINDS.flatMap(([k, n]) => (FOOD.status || []).filter(t => t.line === k).map(t => `<tr><td>${esc(n)}</td><td>${esc(t.name)}</td><td>${esc(effectText(t.effects).join(' · '))}${t.party ? ' <small class="muted">(같은 지역에 파티원이 있을 때)</small>' : ''}</td><td>${esc((t.foods || []).join(' · '))}</td></tr>`)).join('')}</table>`],
  ['craft', '제작', `
    <ul>
      <li>재료가 있으면 <b>어디서나</b> 만들 수 있습니다.
        <ul><li>제작법에 적힌 장소에서 만들면 품질 +12입니다.</li>
          <li>안전지대에서 만들면 가방에 모자란 재료를 창고에서 꺼내 씁니다. 빈약한 안전지대(${esc(WEAK_NAMES)})는 예외입니다.</li>
          <li>결과물이 가방에 들어가지 않으면 만들기 전에 거절됩니다.</li></ul></li>
      <li><b>분야</b>: 단조 · 목공 · 법구 공예 · 봉인 공예 · 직조 · 가죽 공예 · 연금 · 요리, 여덟 가지입니다. 만들면 그 분야 기술 계열이 오릅니다. 「생활 기술과 전문화」 항목을 보세요.</li>
      <li><b>만드는 개수</b>: 많이 쓰는 소모품·재료는 한 번에 여러 개를 만듭니다. 예를 들어 정화 부적 3 · 노정 건량 3 · 대부분의 요리 2 · 청심환 2 · 응축 영핵 3입니다. 가구는 언제나 하나만 만듭니다.</li>
    </ul>
    <h4>품질과 우수품</h4>
    <ul>
      <li><b>품질</b>은 아래를 모두 더한 값입니다.
        <ul><li>기본 10</li>
          <li>그 계열 단계 + 그 계열 기본 기술</li>
          <li>생활 전문화 일치 12</li>
          <li>장비·제작 공구·상태·칭호 보정</li>
          <li>제작법에 적힌 장소 12</li>
          <li>난이도마다 −8</li>
          <li>운 0~19</li></ul></li>
      <li>품질은 만드는 개수를 바꾸지 않습니다.</li>
      <li><b>우수품</b>: 품질이 <b>85 이상</b>이면 우수품이 됩니다. 그 계열 30단계 추가 기술이 있으면 80 이상입니다.
        <ul><li>장비: 수치 +5% · 최대 내구도 +10%</li>
          <li>회복약·부적·요리: 회복 +15%(탐색력은 보통과 같음)</li>
          <li>요리 기운: 지속 +20%</li>
          <li>수리 도구: 내구도 60% 회복</li></ul></li>
      <li>재료·가구·노정 건량에는 우수품이 없습니다.</li>
      <li>우수품도 보통 물품처럼 쓰입니다. 제작 재료와 퀘스트·의뢰 납품에는 보통 물품이 먼저 쓰이고, 원정 보급으로는 우수품을 먼저 씁니다.</li>
      <li>가방 자리가 모자라면 물품 정보 창의 「품질 하향」으로 우수품을 보통 물품으로 바꿔 한 칸에 모을 수 있습니다. 값은 들지 않고 되돌릴 수 없습니다. 가방에 있는 것만 바뀌고, 잠가 지키는 몫·장착 중인 마지막 하나·강화한 장비·닳은 마지막 장비는 바꿀 수 없습니다.</li>
      <li>우수품은 그 분야를 전문으로 하는 사람이 높은 계열 단계에서 만들도록 맞춰져 있습니다. 계열 40단계 무렵부터 흔해집니다.</li>
    </ul>
    <h4>도구와 조건</h4>
    <ul>
      <li>필요한 도구를 장착해야 하는 제작법이 있습니다. 같은 계열의 높은 단계 도구로 대신할 수 있습니다. 「생활 장비와 공구」 항목을 보세요.</li>
      <li>직업 전용 제작법은 없습니다. 채집·제작은 직업과 상관없이 누구나 같은 조건입니다.</li>
      <li>노정 건량은 누구나 만들 수 있습니다. 만든 장비는 원정과 전투 결과에 바로 반영됩니다.</li>
    </ul>
    <h4>제작 화면</h4>
    <ul>
      <li><b>검색</b>: 위의 검색 칸은 제작법 이름·완성품 이름으로 찾습니다.</li>
      <li><b>거르기·정렬</b>: 칸을 펼쳐 분야 · 「만드는 것」 · 즐겨찾기로 거릅니다. 「만드는 것」은 장착 부위·제작 공구·소모품·재료·가구입니다. 정렬은 가능한 것 먼저 · 제작 레벨 낮은순 · 높은순입니다.</li>
      <li><b>즐겨찾기</b>: 제작법 이름 앞의 별을 누릅니다. 30개까지 되고, 어느 정렬에서도 먼저 보입니다.</li>
      <li><b>카드</b>: 레벨·기술 단계 같은 제작 조건이 보입니다. 채우면 초록, 못 채우면 빨강입니다. 장비에는 부위·단계와 효과가 적히고, 이름을 누르면 물품 정보가 뜹니다.</li>
      <li><b>여러 개 만들기</b>: 카드의 − n + 와 「전부」로 횟수를 정하고 「제작 ×n」을 누릅니다.
        <ul><li>「전부」는 가방·창고 재료로 만들 수 있는 만큼, 50번까지입니다.</li>
          <li>중간에 재료가 모자라면 거기서 멈추고 만든 만큼만 받습니다.</li></ul></li>
    </ul>
    <h4>영력 회복약</h4>
    <ul>
      <li>영초 차 +10 Lv1 → 청령단 +20 → 영기환 +35 Lv4 → 월광 정수 +55 Lv8 → 천령 감로 +80 Lv12</li>
      <li>의무관·회복 보정이 붙고, 전투 중에도 씁니다.</li>
      <li>영초 차·청령단은 상점에서 팔고(영기환·월광 정수·천령 감로는 빈약한 안전지대 상점에서도), 다섯 모두 제작법이 있습니다.</li>
    </ul>`],
  ['expedition', '원정', `
    <p>원정은 정해 둔 시간 동안 그 지역 깊숙이 들어가 싸우고, 캐고, 살펴보는 일입니다.</p>
    <ul>
      <li>수색 회차 시각이 지날 때마다 서버가 그 회차의 전투·채집·발견·위험을 정산해 원정 일지에 적습니다.</li>
      <li>체력·정신·침식은 그때그때 몸에 반영됩니다.</li>
      <li>전리품의 이름과 수량은 돌아올 때 밝혀집니다.</li>
    </ul>
    <h4>원정지와 답사도</h4>
    <ul>
      <li>지역마다 <b>외곽 → 심부 → 핵심</b> 원정지가 있습니다. 깊은 원정지는 그 답사 지점(길)을 탐색으로 찾고 출입 레벨이 되면 열립니다. 깊을수록 요괴가 강하고 희귀품이 자주 나옵니다.</li>
      <li>답사도 <b>100%</b>가 되면 가방이 1칸 넓어집니다. 탐색으로 길·채집터를 모두 찾아도 같습니다.</li>
      <li>다섯 지역을 완전히 답사하면 안개 사슴이 따라옵니다.</li>
    </ul>
    <h4>보내기</h4>
    <ul>
      <li><b>기간</b>: ${durList(EXP_MINUTES)}. 보낸 시간만큼 성과가 쌓이고, 직접 탐색했을 때와 비슷하게 받습니다.</li>
      <li>탐색력이 바닥났을 때 원정을 보내 두면 시간을 버리지 않습니다.</li>
      <li><b>운임</b>: 출발할 때 노정패를 냅니다. 외곽 1개 · 심부 2개 · 핵심 3개. 모자라면 떠날 수 없습니다.</li>
      <li>원정 창은 지금 서 있는 곳을 먼저 골라 둡니다. 「같은 설정으로 다시 보내기」로 지난 원정지·기간·태세를 그대로 다시 보냅니다.</li>
      <li>레벨 10까지는 원정 경험치를 더 받습니다.</li>
      <li>원정지마다 처음 끝까지 다녀오면 길잡이 등불 하나를 받습니다.</li>
    </ul>
    <h4>태세</h4>
    <table class="guide-table"><tr><th>태세</th><th>조우</th><th>받는 피해</th><th>치료하는 때</th><th>성과</th></tr>
      <tr><td>신중</td><td>적음</td><td>적음</td><td>조금만 다쳐도 바로</td><td>전리품 조금 적음</td></tr>
      <tr><td>균형</td><td>기본</td><td>기본</td><td>절반쯤 다쳤을 때</td><td>기본</td></tr>
      <tr><td>강행</td><td>많음</td><td>많음</td><td>많이 다친 뒤에야</td><td>전리품·답사도 많음</td></tr></table>
    <h4>보급품</h4>
    <ul>
      <li>보급품마다 0~20개를 고릅니다. 0은 쓰지 않는다는 뜻입니다.</li>
      <li>고르지 않으면 가진 만큼, 20개까지 챙깁니다.</li>
      <li>쓰지 않은 보급품은 돌아오면 가방으로 돌아옵니다.</li>
    </ul>
    <table class="guide-table"><tr><th>보급품</th><th>효과</th></tr>
      <tr><td>청심환</td><td>체력 35 회복</td></tr>
      <tr><td>농축 약초액</td><td>체력 22 회복</td></tr>
      <tr><td>야령초</td><td>체력 12 회복</td></tr>
      <tr><td>정화 부적</td><td>침식 50 이상이면 침식 −15 · 정신 +5</td></tr>
      <tr><td>황지</td><td>영체·결계·봉인 파괴 요괴와 싸울 때 이기기 쉬워짐(퇴마관·봉인술사는 더)</td></tr>
      <tr><td>회생 부적</td><td>쓰러지기 직전 체력 30으로 일으켜 세움</td></tr>
      <tr><td>노정 건량</td><td>1시간마다 1개. 모자라면 정신이 깎이고 수확이 줄어듦</td></tr></table>
    <ul><li>체력 회복품은 의무관이나 회복량 보정이 있으면 더 많이 채우고, 우수품을 먼저 씁니다.</li></ul>
    <h4>원정에서 얻는 것</h4>
    <ul>
      <li>수색 회차마다 원정길에서만 나오는 물품을 줍기도 합니다. 모두 거래할 수 있습니다.
        <ul><li><b>길잡이 등불</b>: 탐색력 +10</li>
          <li><b>비경 지도</b></li>
          <li><b>철벽·맹호·청명 비약</b>: 심부부터 나옵니다. 30분 동안 철벽은 받는 피해 −15%, 맹호는 주는 피해 +12%, 청명은 침식 −30% · 정신 손실 −15%입니다.</li>
          <li><b>봉인된 보따리</b>: 핵심에서 나옵니다. 열면 장비·단약·전이 들어 있습니다.</li>
          <li>월철 주괴 · 정련 숯 · 강철 주괴 · 응축 영핵 같은 강화 재료</li></ul></li>
      <li><b>원정 경험치</b>는 끝까지 다녀왔을 때만 한 번에 받습니다.
        <ul><li>원정에 보낸 시간 동안 직접 탐색했을 때와 비슷한 만큼 받습니다. 아주 긴 원정은 그보다 조금 덜 받습니다.</li>
          <li>깊은 원정지일수록, 원정지 레벨이 내 레벨보다 높을수록 더 받습니다.</li>
          <li>일찍 귀환하거나 쓰러지면 경험치는 없고, 숙련 경험은 다녀온 만큼 받습니다.</li>
          <li>원정의 전투·채집·조사 경험 절반은 직업 계열·채집·탐사 기술에도 더해집니다.</li></ul></li>
      <li><b>끝까지 다녀오면</b>
        <ul><li>원정 장신구(행군 노리개·비경 호신부·야행 탈): 2시간 30%·4시간 50%·8시간 반드시 하나. 비경 지도를 챙기면 15분~1시간 15%·2시간 50%·4시간 반드시·8시간 30% 확률로 둘이 됩니다.</li>
          <li>2시간 이상: 원정지 수준 장비 하나. 2시간은 반쯤, 4시간 이상은 반드시 얻습니다.</li>
          <li>2시간 이상: 경험치·전·숙련 경험 덤이 붙고, 길게 다녀올수록 커집니다.</li>
          <li>원정에서 장비가 나오는 일은 현장 전리품보다 드뭅니다.</li></ul></li>
      <li><b>비경</b>: 그 지역의 숨은 길입니다.
        <ul><li>2시간 이상 끝까지 다녀오면 찾을 때가 있습니다. 깊은 원정지일수록 잘 찾습니다.</li>
          <li>비경 지도를 쓰면 지금 있는 지역에서 바로 엽니다.</li>
          <li>비경 지도는 원정 보급품으로도 챙깁니다. 15분~2시간 2장·4시간 3장·8시간 6장을 쓰고 원정 장신구가 더 잘 나옵니다.</li>
          <li>3시간 동안 그 지역에서 탐색·채집하면 채집량이 크게 늘고 희귀품·단서도 더 나옵니다. 같은 파티원도 함께 누립니다.</li></ul></li>
      <li><b>원정 장신구</b>: 끼지 않고 가방에 넣어 두면, 2시간 이상 원정을 끝까지 다녀왔을 때 저절로 씁니다. 그 기술에 다음 단계까지 필요한 경험의 몫(2시간 10%·4시간 15%·8시간 20%)을 채우고, 두 번 쓰면 부서집니다. 종류마다 하나씩(닳은 것부터) 씁니다. 아껴 두고 싶은 종류는 가방 줄의 「활성」 단추를 눌러 「비활성」으로 바꾸면 원정에서 쓰지 않습니다(종류마다 기억, 다시 누르면 활성).</li>
    </ul>
    <table class="guide-table"><tr><th>원정 장신구</th><th>경험이 들어가는 기술</th></tr>
      <tr><td>행군 노리개</td><td>지금 직업의 전투 계열</td></tr>
      <tr><td>비경 호신부</td><td>생활 전문화에서 고른 채집 갈래(채집·채광·낚시)</td></tr>
      <tr><td>야행 탈</td><td>생활 전문화에서 고른 제작 분야</td></tr></table>
    <ul>
      <li><b>원정 짐 보따리</b>: 돌아올 때 가방이 넘치면, 넘친 전리품을 버리지 않고 보따리에 담습니다.
        <ul><li>현장의 「정리하기」에서 골라 챙기거나 버리세요.</li>
          <li>보따리가 비기 전에는 길 떠나기·지역 안 이동·탐색·채집·낚시·전투·원정 출발을 할 수 없습니다.</li>
          <li>물품 쓰기·버리기·팔기·장비 바꾸기는 됩니다.</li></ul></li>
    </ul>
    <h4>원정 전투와 일지</h4>
    <ul>
      <li>원정 전투는 여러 합을 주고받습니다. 무기 갈래에 맞는 공격, 치명타, 직업 기술, 요괴의 수법, 회피, 막기가 차례로 적힙니다.</li>
      <li><b>막기</b>: 기술 「막기」 단계가 높을수록 자주 막습니다. 막으면 그 공격의 피해가 절반입니다.</li>
      <li>승패는 전투력·장비·태세·상성으로 정해집니다. 밀린 싸움도 체력이 넉넉하면 버텨 이길 때가 있습니다. 그 싸움은 더 많이 다치고, 일지에 「버팀」으로 적힙니다.</li>
      <li>같은 영역 이웃 지역의 요괴도 가끔 섞여 나옵니다.</li>
      <li>장비뿐 아니라 칭호·상태·날씨·소속·직업·침식 단계 같은 효과도 원정에 그대로 적용됩니다.</li>
      <li><b>합동 전투</b>: ${PARTY_EXP.who}와는 ${PARTY_EXP.fight}. ${PARTY_EXP.flee}. ${PARTY_EXP.apart}. 이기면 더 나온 요괴마다 경험치·전리품을 조금 더 얻고, 전리품은 각자 굴립니다.</li>
      <li><b>일지</b>: 원정 창의 일지는 수색 회차·건량·날씨와 시간대 변화·주변 기척을 시간순으로 위에서 아래로 쌓습니다.
        <ul><li>「파티 원정」으로 함께 떠난 동료의 일지만 섞어 보입니다. 따로 떠난 원정은 같은 지역이어도 섞이지 않습니다.</li>
          <li>전투는 테를 두른 칸으로 묶여 결과 한 줄만 보이고, 누르면 주고받은 내용이 펼쳐집니다.</li></ul></li>
    </ul>
    <h4>위험</h4>
    <ul>
      <li>쓰러지면 원정이 멈추고 <b>챙긴 전리품의 절반을 잃으며</b> 구조가 필요합니다.</li>
      <li>정신이 바닥나도 원정이 멈춥니다. 둘 다 바로 결과를 받을 수 있습니다.</li>
      <li>원정 중에는 이동·전투·채집·제작·거래를 할 수 없고, 자율 활동과 동시에 할 수 없습니다.</li>
      <li>「일찍 귀환」하면 지난 회차만큼의 성과만 얻습니다.</li>
    </ul>
    <h4>무엇이 결과를 바꾸나</h4>
    <table class="guide-table"><tr><th>무엇이</th><th>무엇을 바꾸나</th></tr>
      <tr><td>근력·민첩·무기 단계·전투 숙련</td><td>전투 승률</td></tr>
      <tr><td>체질·방어구 단계</td><td>받는 피해</td></tr>
      <tr><td>감각</td><td>발견·답사도·채집량</td></tr>
      <tr><td>의지</td><td>침식 저항</td></tr>
      <tr><td>영성</td><td>영체 요괴 상대 승률</td></tr>
      <tr><td>도구 단계·채집 숙련</td><td>채집량</td></tr></table>
    <ul>
      <li>직업마다 원정 기술이 있고, 익힌 기술도 원정에 보정을 줍니다. 「직업별 원정 기술」 항목을 보세요.</li>
      <li>원정에서는 도구가 없으면 거의 캐지 못합니다. 현장 채집도·월철 곡괭이를 잃거나 분해했다면, 본부 정청·객사를 포함한 상점 여덟 곳에서 50전 안팎에 늘 다시 살 수 있습니다.</li>
    </ul>`],
  ['expskill', '직업별 원정 기술', `
    <p>직업마다 원정에서 <b>저절로</b> 쓰이는 기술이 하나씩 있습니다. 따로 고르거나 영력을 쓰지 않습니다. 쓰일 때마다 원정 일지에 「[기술 이름]」 줄이 남고, 돌아오면 결과에 몇 번 쓰였는지 적힙니다.</p>
    <table class="guide-table"><tr><th>직업</th><th>원정 기술</th><th>하는 일</th></tr>
      <tr><td>퇴마관</td><td>파사 부적</td><td>원정 한 번에 한 번, <b>영체·결계·봉인 파괴</b> 수법을 쓰는 요괴와 맞붙으면 그 싸움을 반드시 이깁니다.</td></tr>
      <tr><td>월궁 사수</td><td>선제 사격</td><td>싸울 때 가끔 요괴가 다가오기 전에 먼저 쏘아 그 싸움에서 이기기 쉬워집니다.</td></tr>
      <tr><td>의무관</td><td>야전 처치</td><td>체력이 치료할 선 아래로 내려가면 보급품보다 먼저 주변 약초로 체력을 되찾습니다. 원정 한 번에 몇 번만 씁니다.</td></tr>
      <tr><td>봉인술사</td><td>결계 야영</td><td>스며드는 요기에 휩쓸릴 때 결계로 막아 침식·정신이 깎이지 않을 때가 있습니다. 막지 못해도 침식이 덜 오릅니다.</td></tr>
      <tr><td>호위 무사</td><td>반격 태세</td><td>싸움에서 밀리면 그 싸움을 되새겨, 다음 싸움 한 번에서 이기기 쉬워집니다.</td></tr>
      <tr><td>암영 검객</td><td>급소 찌르기</td><td>싸울 때 가끔 요괴의 급소를 짚어 그 싸움에서 이기기 쉬워집니다.</td></tr>
      <tr><td>조련사</td><td>동무의 코</td><td>데리고 다니는 동무가 싸움을 거들어 이기기 쉬워지고, 갈림길·발견을 먼저 찾아냅니다. 동무의 갈래(지키기·물기·쪼기·홀리기)마다 거드는 모습이 다릅니다.</td></tr>
      <tr><td>혈기사</td><td>베어 버티기</td><td>싸움에서 다쳤을 때 가끔 베어 낸 기운으로 그 싸움에서 받은 피해의 절반을 되찾습니다.</td></tr>
      <tr><td>여명 창객</td><td>새벽 돌파</td><td>싸울 때 가끔 요괴가 다가오기 전에 창끝이 먼저 닿아 그 싸움에서 이기기 쉬워집니다.</td></tr>
      <tr><td>진법가</td><td>길흉 셈</td><td>싸움에서 다칠 때 가끔 미리 셈해 둔 자리로 비켜서 받는 피해를 줄이고 침식이 덜 오릅니다.</td></tr></table>
    <h4>그 밖의 원정 보정</h4>
    <ul>
      <li><b>직업 보정</b>
        <ul>          <li>의무관: 회복 보급품이 더 많이 채웁니다.</li>
          <li>퇴마관·봉인술사: 황지가 다른 직업보다 더 잘 듣습니다.</li></ul></li>
      <li><b>원정 전투 묘사의 직업 기술</b>: 원정 일지의 전투 칸에 적히는 호위 일격 같은 직업 기술은 싸움의 모습을 보여 주는 것입니다. 승패와 주고받는 피해는 위의 원정 기술과 전투력으로 정해집니다.</li>
      <li><b>익힌 기술</b>: 직업과 상관없이 기술 계열에서 익힌 추가·택일·숙달·조합 기술도 원정에 보정을 줍니다. 전투력·피해 감소·승률·채집·발견·회복·침식에 붙고, 「[기술]」 줄로 일지에 적힙니다. 보정마다 상한이 있습니다.</li>
      <li><b>협동 기술</b>: 파티 원정의 합동 전투에서는 열린 협동 기술도 확률로 나옵니다. 「합동 토벌 · 결전 · 협동 기술」 항목을 보세요.</li>
    </ul>`],
  ['survival', '생존과 침식', `
    <h4>몸 상태</h4>
    <ul>
      <li><b>체력</b>: 0이면 전투불능입니다. 레벨과 상관없이 최대 100입니다.</li>
      <li><b>영력</b>: 술법 공격과 직업·협동 기술에 씁니다. 근접 무기를 들면 기력으로 바뀝니다.</li>
      <li><b>정신</b>은 마음이 버티는 힘입니다.
        <ul><li><b>40 아래면 공격력 ×0.85, 20 아래면 ×0.7</b>로 떨어집니다. 무기 종류와 상관없습니다.</li>
          <li>원정 중 0이 되면 원정이 그 자리에서 멈춥니다.</li>
          <li>줄어드는 때: 영체 요괴 · 정신을 깎는 수법 · 허기 · 침식이 위험 단계인 55 이상일 때 행동마다 −1. 침식이 100에 닿으면 0이 됩니다.</li>
          <li>채우는 길: 휴식 · 마음 다잡기 · 청심환 · 음식</li></ul></li>
      <li><b>줄이는 효과의 한도</b>: 장비·칭호·기술·음식을 모두 합쳐도 받는 피해는 −60%, 침식과 정신 손실은 −75%, 이동 시간은 −50%까지만 줄어듭니다.</li>
    </ul>
    <h4>침식이 오르는 때</h4>
    <p>침식은 변칙 현상에 오래 노출되면 쌓입니다.</p>
    <ul>
      <li><b>탐색</b> 한 번
        <ul><li>위험도 1~2는 반쯤 +1, 3~4는 +1, 5 이상은 +2</li>
          <li>삼경과 어두운 곳은 +0.5씩 더합니다. 어두운 곳은 사당·폐단·묘역·지하·심연 등입니다.</li>
          <li>혈무 같은 날씨에서는 그만큼 더 오릅니다.</li></ul></li>
      <li><b>토벌</b>: 위험도 3 이상에서 이기면 +1, 지면 +3. 영체·독성·반사·매복 요괴나 정예·우두머리는 +2가 더 붙습니다.</li>
      <li><b>원정</b>: 위험도·깊이에 따라 오릅니다.</li>
      <li>장비·칭호·음식의 침식 보정이 이 값을 줄이거나 늘립니다.</li>
    </ul>
    <h4>침식 단계</h4>
    <table class="guide-table"><tr><th>단계</th><th>불이익</th><th>덤</th></tr>
      <tr><td>주의 30</td><td>회복량 −15% · 공격력 −10%</td><td>희귀품·단서 +5%</td></tr>
      <tr><td>위험 55</td><td>회복량 −25% · 받는 피해 +10% · 공격력 −20% · 행동마다 정신 −1</td><td>희귀품·단서 +10%</td></tr>
      <tr><td>붕괴 직전 80</td><td>회복량 −35% · 받는 피해 +20% · 주는 피해 −10% · 요괴 조우 +20% · 공격력 −30%</td><td>희귀품·단서 +15%</td></tr>
      <tr><td>100</td><td>정신이 0이 됩니다.</td><td></td></tr></table>
    <ul>
      <li>지금 단계 효과는 캐릭터 › 상태에 보입니다.</li>
      <li>귀허도에서는 불이익이 줄어듭니다. 「귀허도」 항목을 보세요.</li>
    </ul>
    <h4>침식 낮추기</h4>
    <ul>
      <li><b>부적 정화</b>: 캐릭터 › 상태에서 합니다.
        <ul><li>정화 부적 1개로 ${SURVIVAL.cleanse}. 가방에서 쓰거나 토벌 중 물품으로 써도 같습니다.</li>
          <li>정화 부적으로 풀리는 흉한 상태인 중독·심신 동요·사념 침식도 함께 풉니다. 침식이 없어도 그런 흉한 상태가 있으면 쓸 수 있습니다.</li>
          <li>보통 정화 부적을 먼저 쓰고, 없으면 우수품을 씁니다. 우수품은 ${SURVIVAL.cleanseHq}입니다.</li></ul></li>
      <li><b>마음 다잡기</b>: 본부 정청·객사·연무장에서 ${SURVIVAL.ground}. ${SURVIVAL.groundEvery}분마다 할 수 있고, 정신이 가득하고 침식이 없으면 쓸 수 없습니다.</li>
      <li>휴식·음식·망각 향으로도 내려갑니다.</li>
    </ul>
    <h4>요화(妖化)</h4>
    <ul>
      <li><b>걸리는 때</b>
        <ul><li>침식이 80·90·100에 처음 닿을 때 한 번씩 0.1% · 1% · 5% 확률로 걸립니다. 내려갔다가 다시 닿으면 다시 판정합니다.</li>
          <li>침식이 100으로 가득 찬 채 탐색·토벌·원정으로 더 오르면, 넘친 1점마다 0.25%씩 더 판정합니다.</li>
          <li>100에 닿으면 알림으로 알려 줍니다(하루 한 번).</li>
          <li>귀허도 섬에 있는 동안은 걸리지 않습니다.</li></ul></li>
      <li><b>진행</b>: 1단계 요기 스밈 3일 → 2단계 요문 발현 2일 → 3단계 반요 1일 → <b>요괴화</b> 1시간. 그 뒤 쓰러지고, 풀기 전까지 하루마다 다시 쓰러집니다.</li>
      <li><b>단계마다 쌓이는 효과</b>: 회복량 −10% · 정신 손실 +10% · 받는 피해 +6% · 침식 +8%, 대신 주는 피해 +4%</li>
      <li><b>요괴화</b> 동안은 요괴의 힘이 몸을 차지합니다. 요화와 합쳐 주는 피해 +42% · 받는 피해 −12% · 정신 손실 −20% · 민첩 +15% · 침식 +24%가 됩니다.</li>
      <li><b>남에게 보이는 것</b>
        <ul><li>1·2단계: 나만 봅니다.</li>
          <li>3단계 반요: 조사원 카드에 보입니다.</li>
          <li>요괴화: 조사원 카드와 채팅 이름 옆에 붉은 표식으로 보입니다.</li></ul></li>
      <li>요화는 상태 칸 10칸을 차지하지 않고 상태판에 따로 보입니다.</li>
    </ul>
    <h4>요화 풀기</h4>
    <ul>
      <li><b>귀령초</b>를 쓰면 바로 풀리고 침식도 20 내려갑니다. 요괴화 중에도 됩니다.</li>
      <li><b>안전지대 봉인</b>
        <ul><li>요화로 쓰러지면 <b>목숨은 잃지 않습니다</b>. 하지만 동료의 구조·본부 구조대·회생 부적으로는 일어날 수 없고, 쓰러진 채 「안전지대 봉인」을 골라야 합니다.</li>
          <li>가장 가까운 안전지대로 옮겨져 24시간 동안 봉인술사들이 요기를 해독합니다. 끝나면 요화가 풀리고 침식이 40 아래로 내려갑니다.</li>
          <li><b>봉인 동안 되는 것</b>: 채팅 · 귓속말 · 친구 · 파티 맺기 · 프로필 · 칭호 · 꾸미기</li>
          <li><b>봉인 동안 막히는 것</b>: 이동·탐색·채집·거래·자율 활동·비무 같은 활동 모두</li></ul></li>
    </ul>
    <h4>귀령초</h4>
    <p>거래할 수 있는 물품입니다. 위험도 7 이상 지역에서 드물게 나옵니다.</p>
    <p class="gw-can" data-gw-can hidden></p>
    <table class="guide-table"><tr><th>얻는 길</th><th>확률</th></tr>
      <tr><td>채집</td><td>${gwPct(0.02)}</td></tr>
      <tr><td>일반 요괴</td><td>${gwPct(0.02)}</td></tr>
      <tr><td>정예</td><td>${gwPct(0.08)}</td></tr>
      <tr><td>우두머리</td><td>${gwPct(0.3)}</td></tr>
      <tr><td>구중 봉연 우두머리</td><td>${gwPct(1)}</td></tr>
      <tr><td>원정 완주</td><td>${gwPct(0.15)}</td></tr>
      <tr><td>합동 토벌·결전·귀허의 주인 승리</td><td>${gwPct(1)}</td></tr>
      <tr><td>탐사 36단계 「영초 감별」</td><td>${gwPct(0.2)}</td></tr></table>
    <ul>
      <li>위험도 10 지역에서는 채집·토벌·원정 확률이 ×1.5입니다.</li>
      <li>요화에 걸린 조사원은 위 확률이 ×${GD.gwiryeong.yohwa_mul}, 그 파티원은 ×${GD.gwiryeong.party_mul}입니다.</li>
      <li>${GWIRYEONG.hold}</li>
      <li>${GWIRYEONG.supply}</li>
      <li>${GWIRYEONG.trade}</li>
      <li>${GWIRYEONG.wither}</li>
    </ul>
    <h4>휴식</h4>
    <ul>
      <li><b>쉬는 곳</b>: 안전지대 숙소의 잠깐 쉬기·푹 쉬기 · 바깥의 야영 · 자율 활동의 휴식</li>
    </ul>
    <table class="guide-table"><tr><th>휴식</th><th>체력</th><th>정신</th><th>영력</th><th>침식</th></tr>
      <tr><td>잠깐 쉬기</td><td>+25, 좋은 숙소는 +5씩 더</td><td>+20</td><td>+27</td><td>−6</td></tr>
      <tr><td>푹 쉬기</td><td>+65, 좋은 숙소는 더</td><td>+50</td><td>+50</td><td>−18</td></tr></table>
    <ul>
      <li>숙소에서 푹 쉬면 탐색력이 가득 찹니다.</li>
      <li>바깥 야영은 위 값의 ⅔이고, 탐색력은 잠깐 +3 · 푹 +6입니다. 야영 중에는 요괴에게 습격받을 수 있고, 요괴 조우 보정이 습격 확률에도 듭니다.</li>
      <li>쉬기·야영의 체력·정신·영력에는 회복량 보정(침식 단계·날씨·소속·연리·세력 등)이 붙습니다.</li>
      <li><b>잠깐 쉬기는 10분, 푹 쉬기는 30분</b>이 지나야 같은 방식으로 다시 쉴 수 있습니다. 본부의 무료 휴식도 같습니다.</li>
      <li>단추에 예상치와 남은 시간이 보이고, 쉬고 나면 실제로 오른 만큼이 뜹니다.</li>
      <li><b>안전지대에 머물면</b> 10분마다 체력 +12 · 정신 +6 · 영력(기력) +15가 저절로 오릅니다. 이 값은 보정 없이 고정입니다. 전투불능·이동·원정 중에는 오르지 않습니다.</li>
    </ul>`],
  ['mukjeok', '묵적 봉쇄령과 「묵적록」', `
    <p>「요인록」 다섯 장을 모두 마치면 본부 정청에서 「묵적록」 1장을 받을 수 있습니다. 1장을 받으면 지도 왼쪽 위, 빙혼곡 너머로 <b>묵적 봉쇄령</b>의 묵창 나루·빈칸 벌판이 나타나고, 2·3·4장을 마칠 때마다 먹비 숲·명부 탑·아홉 칸 뜰이 더해집니다. 열리기 전 구역은 지도에 보이지 않고 갈 수도 없습니다.</p>
    <h4>지역</h4>
    <ul>
      <li>묵창 나루 안전지대 Lv40 · 빈칸 벌판 Lv40(안쪽은 41·43·45) · 먹비 숲 Lv42 · 명부 탑 Lv44 · 아홉 칸 뜰 Lv45</li>
      <li>묵창 나루는 반요촌처럼 <b>빈약한 안전지대</b>입니다. 거래소·창고·마구간이 없고, 주막 상점은 품목이 적고 사람마다 하루 개수가 정해져 있습니다. 되팔기·판매 한도 절반, 수리비 세 배, 대장간은 월철 주괴·정련 숯만 팝니다.</li>
      <li>7단계 장비(장착 Lv42)와 7단계 생활 도구는 묵적 봉쇄령 재료로 만들고, 묵창 나루에서 만들면 품질이 오릅니다.</li>
    </ul>
    <h4>이름 흐림</h4>
    <p>묵적 봉쇄령(나루 포함)에 있는 동안 늘 걸리는 약화입니다. 상태 칸 10칸에 세지 않고, 떠나면 바로 사라집니다. 상태판에 단계와 남은 이름 획이 따로 보입니다.</p>
    <p>${DOMAIN_FX.blur} 침식 단계의 원래 불이익과 함께 걸립니다.</p>
    <ul>
      <li>침식 ${mukStages()[0]?.er ?? 30} 아래 · ${esc(GD.domains?.mukjeok?.fx?.name || '이름 흐림')}: ${mukFx()}</li>
      ${mukStages().map(s => `<li>침식 ${s.er}~ · ${esc(s.name)}: ${effectText(s.effects).join(' · ')}</li>`).join('')}
      <li>가볍게 하는 법: 이름 먹 부적(1시간 「이름 지킴」) · 명어 「문패 잉어」로 끓인 이름 새김 탕(2시간 「또렷한 이름」) — 한 단계 가볍게, 침식 ${mukStages()[0]?.er ?? 30} 아래면 막음</li>
      <li>단계가 깊어질 때마다 알림이 뜹니다. 「${esc(mukStages().find(s => s.nameless)?.name || '이름 잃음')}」이면 다른 조사원에게 내 이름이 깨진 글자로 보입니다.</li>
      <li>이름 흐림의 주는 피해 감소는 피해 % 상한과 따로 빠져, 주는 피해가 높아도 그대로 줄어듭니다. 묵적 봉쇄령에는 날씨 말고 침식이 빨리 오르는 보정이 없습니다.</li>
      <li>먹그림자에게 가기 전에는 침식을 낮춰 두는 것이 좋습니다.</li>
    </ul>
    <h4>명어(名魚)와 미끼</h4>
    <ul>
      <li>낚시터 ${GD.fish.named}곳에 이름을 지킨 물고기 <b>명어</b>가 하나씩 삽니다. 명어 하나는 그 낚시터 한 곳에서만 나옵니다.
        <ul>${NAMED_GROUPS.map(([t, n]) => { const l = (GD.fish.named_list || []).filter(x => t ? x.terr === t : !NAMED_GROUPS.some(([k]) => k && k === x.terr)); return l.length ? `<li>${n} ${l.length}: ${esc(l.map(x => `${x.ground}(${x.region} Lv${x.lv})`).join(' · '))}</li>` : ''; }).join('')}</ul></li>
      <li>바깥 땅의 명어는 낚시터 레벨에 맞춰 일찍부터 노릴 수 있습니다.</li>
      <li>명어는 그 낚시터에서 정해진 <b>시간대·날씨</b>에 <b>미끼</b>를 걸었을 때만 뭅니다. 미끼는 명어마다 따로 정해져 있어, 명어 하나에 미끼가 되는 물고기가 ${baitCount()}종씩 있습니다. 그 가운데 아무것이나 한 종을 걸면 되고(같은 물에 사는 ${baitRange()} 물고기), 걸면 던질 때마다 한 마리씩 씁니다. 가방에 미끼가 될 물고기가 있으면 낚시터 칸에 「미끼」 고르는 칸이 생깁니다.</li>
      <li>입질 뒤 명어는 신품 어종보다도 드물게 나오고, 희귀 어종 보정은 절반만 붙습니다. 용비늘 낚싯대·명목 낚싯대는 무게를 조금 더합니다. 바다·수로처럼 어종이 많은 물에서도 명어가 지나치게 드물어지지 않게 바닥을 둡니다.</li>
      <li>명어와 명어로 만든 것도 거래할 수 있지만, 명어 칭호는 직접 낚아야 얻습니다. 도감은 못 낚은 명어의 이름을 감추고 힌트만 보여 줍니다.</li>
    </ul>`],
  ['geonneo', '건넛누리와 「도해록」', `
    <p>「명등기」를 모두 마친 Lv50부터 본부 정청에서 「도해록」을 받을 수 있습니다. 2장에서 수경루 너머 바다 건너 <b>건넛누리</b>로 처음 건너가고, 이야기가 나아갈 때마다 지역이 하나씩 지도에 나타납니다. 열리기 전 지역은 지도에 보이지 않고 갈 수도 없습니다. 지도 위 「건넛누리」 단추로 본토와 건넛누리를 나눠 봅니다.</p>
    <h4>권역과 지역</h4>
    <table class="guide-table"><tr><th>권역</th><th>지역</th></tr>
      <tr><td>파도너울성</td><td>파도너울성 안전지대 Lv50 · 밀물 둑길 Lv50 · 쪽빛 앞바다 Lv51 · 뒤집힌 물목 Lv51</td></tr>
      <tr><td>불씨들녘</td><td>화덕골 안전지대 Lv51 · 재 갈라진 골 Lv51 · 김 오르는 비탈 Lv52</td></tr>
      <tr><td>잿빛그늘숲</td><td>억새 나루 안전지대 Lv52 · 검은 고목 숲 Lv52 · 먹빛 강 나루터 Lv53</td></tr>
      <tr><td>구름성</td><td>바람 재는 누각 Lv52 · 구름성 안전지대 · 흰등성이 바깥길 · 그늘잰 벼랑 · 날개쉼턱 Lv55</td></tr>
      <tr><td>눈마루</td><td>눈마루 돌마을 안전지대 Lv53 · 서리꽃 골짜기 Lv52 · 얼어붙은 하늘못 Lv52 · 천둥 우는 등성이 Lv52 · 깃발 설원 Lv53</td></tr>
      <tr><td>달맞이성</td><td>달맞이성 안전지대 Lv53 · 일곱 아치 돌다리 Lv53 · 달그늘 대숲 · 달맞이 들녘 · 왕실 장부 서고 · 재 덮인 옛 관문 · 잿길 대상 숙소 Lv54 · 땅 밑 옛 물길 Lv55</td></tr>
      <tr><td>고임터</td><td>달맞이성 땅 밑, 지도에 핀 하나로 보입니다 · Lv55</td></tr>
      <tr><td>해오름성</td><td>해오름성 안전지대 Lv55 · 연밥 둑 · 첫볕 물가 Lv55</td></tr>
      <tr><td>붉은바람벌</td><td>대추샘 안전지대 · 붉은 소금벌 · 모래잠긴 사당터 · 철엇갈 숲 · 비친낯 골 · 갈무리 터 Lv55</td></tr>
      <tr><td>밤울림골</td><td>밤울림골 안전지대 · 종잦은 굽이 · 마른물턱 · 방벽 연구 시설 Lv55</td></tr>
      <tr><td>너울끝섬</td><td>너울끝섬 안전지대 · 재갈대숲 · 흰띠 바위턱 · 방벽 안 · 물돌이목 Lv55</td></tr></table>
    <p>구름성 안쪽과 붉은바람벌·밤울림골·너울끝섬은 「도해록」 다음 이야기 「수결전」(Lv55, 본부 정청)이 나아가며 열립니다.</p>
    <ul>
      <li>처음 여섯 안전지대는 거래소·창고·마구간을, 5.0에 열린 구름성·대추샘·밤울림골·너울끝섬도 거래소·창고·마구간을 쓰는 온전한 안전지대입니다.</li>
      <li>바깥 지역마다 답사 지점·채집터(들머리 「어귀의 …」 포함)·원정지·조사 지점이 있고, 새 요괴가 나옵니다. 요괴 레벨 상한은 본토 Lv${GD.level.mon_cap ?? 50}, 건넛누리 ${hanulCaps()}입니다.</li>
      <li>건넛누리 공용 재료 「흐름 맺힌 정」은 고임터·뒤집힌 물목·깃발 설원의 채집터에서 캐고(한 번에 많아야 5개), 토벌에서는 정예 요괴가 가끔, 우두머리가 늘 떨어뜨립니다. 일반 요괴는 떨어뜨리지 않습니다. 지역마다 그 고장 재료(야자 껍질 섬유·푸른 소금 결정·화산 유리·강황 뿌리·털소 털 뭉치·연밥 등)가 납니다.</li>
      <li>최고 레벨은 ${GD.level.cap}, 쌓아 둘 수 있는 능력치 포인트는 ${GD.level.stat_points_cap}점까지입니다.</li>
      <li>9단계 장비는 장착 Lv53이고, 9단계 무기·방어구는 지금 직업 전투 기술 ${(GD.weaponRank?.steps || []).find(x => x[0] === 53)?.[1] ?? 44}단계부터 낍니다. 건넛누리 재료와 흐름 맺힌 정으로 만들고 달맞이성에서 만들면 품질이 오릅니다. Lv51부터 요괴에게서도 나옵니다. 9단계 생활 도구도 있습니다.</li>
      <li>10단계 장비는 장착 Lv55이고, 10단계 무기·방어구는 직업 전투 기술 ${(GD.weaponRank?.steps || []).find(x => x[0] === 55)?.[1] ?? 50}단계부터 낍니다. 밤울림골에서 만들면 품질이 오르고, 「수결전」 지역 요괴에게서도 나옵니다. 10단계 생활 도구도 있습니다.</li>
      <li>탈것은 제 땅에서만 탑니다(「탈것과 노정패」). 배는 탈것과 따로라 어느 땅에서나 씁니다(「교역선」).</li>
      <li>함께 보기: 「도해수 · 「도해록」 5장」 · 「땅울이 · 「도해록」 13장」 · 「권역 인연」 · 「합동 토벌 · 결전 · 협동 기술」(엉긴 너울) · 「나눔 잔칫상」 · 「등불 편지」.</li>
    </ul>
  `],
  ['beast', '큰 짐승과 등 위 쉼터', `
    <p>${esc(BEAST.tip())}</p>
    <h4>${esc(BEAST.careTitle)}</h4>
    <ul><li>${esc(BEAST.careTip)}</li></ul>
    <h4>${esc(BEAST.kinderTitle)}</h4>
    <ul><li>${esc(BEAST.kinderNote())}</li></ul>
    <h4>${esc(BEAST.stallTitle)}</h4>
    <ul><li>${esc(BEAST.stallNote(0).replace(/^지금 펼친 가판 0곳 · /, ''))}</li></ul>
    <h4>쉼터에 들어가기</h4>
    <ul><li>${esc(BEAST.enterTip)}</li><li>${esc(BEAST.leaveTip)}</li></ul>`],
  ['village', '마을 되살리기 — 주민의 집', `
    <p>건넛누리에는 사람이 떠나 빈 마을 넷이 있습니다. 조사원들이 함께 주민의 집을 한 채씩 지으면, 열세 갈래 요괴 기운을 타고난 주민이 차례로 이사 와 마을이 되살아납니다. 서버 전체가 한 번에 한 채만 짓습니다.</p>
    <table class="guide-table"><tr><th>마을</th><th>들어오는 주민 갈래(차례대로)</th><th>단계</th><th>살 수 있는 주민</th></tr>
      ${(VILLAGE.villages || []).map(v => `<tr><td>${esc(v.name)}</td><td>${(v.kinds || []).map(k => esc(VILLAGE.kindName(k))).join(' → ')}</td><td>${v.stages}</td><td>${v.cap}명</td></tr>`).join('')}</table>
    <h4>집 짓기</h4>
    <ul>
      <li>집마다 칸 여덟을 채웁니다: ${(VILLAGE.slots || []).map(x => `${esc(VILLAGE.groupName(x.g))} ${x.need}`).join(' · ')}.</li>
      <li>집 재료는 그 주민 갈래에 맞는 건넛누리 재료, 살림은 그 마을 음식과 주민 일솜씨로 만든 물건, 뱃짐은 본토 먹거리입니다.</li>
      <li>손 보태기는 이 집 짓기가 시작된 뒤 그 마을 둘레 지역에서 한 탐색과, 주민 갈래에 맞는 일(조용히 살피기 탐색·토벌·채집·낚시)을 셉니다. 마을에서 「손 보태기 알리기」를 누르면 그동안 한 만큼 더합니다.</li>
      <li>한 사람이 하루에 칸마다 보탤 수 있는 몫은 그 칸 목표의 1/${VILLAGE.day_div}입니다. 넘는 물품은 넘기지 않고 돌려받습니다.</li>
      <li>마을이 아직 열리지 않았어도 본부 정청에서 뱃짐 칸은 보탤 수 있습니다. 나머지 칸은 그 마을에 가서 보탭니다. 가방에 모자란 물품은 창고에서 꺼내 씁니다.</li>
      <li>칸이 모두 차면 주민이 이사 오고 다음 집 짓기가 바로 시작됩니다. 칸마다 보탠 몫을 고르게 따져 목표의 ${Math.round((VILLAGE.share_min || 0.01) * 100)}% 넘게 보탠 사람에게는 주민이 이사 편지를 보냅니다. 이사·오랜 벗·작별 편지는 하루에 한 통, 「○○ 마을 소식」으로 묶여 옵니다(같은 날 더 생기면 그 서신에 한마디씩 더해짐).</li>
      <li>집 한 채가 찰 때마다 마을 단계가 오르고 마을 모습이 바뀝니다. 네 마을이 다 차면 처음 마을부터 다시 돕니다.</li>
    </ul>
    <h4>주민과 어울리기</h4>
    <ul>
      <li>이사 온 주민과 하루에 한 사람씩 어울립니다 — 이야기(친밀도 +${VILLAGE.aff?.talk}) · 선물(+${VILLAGE.aff?.gift}, 주민 일솜씨로 만든 물건이면 +${VILLAGE.aff?.liked}) · 부탁 들어주기(+${VILLAGE.aff?.ask}).</li>
      <li>친밀도 ${(VILLAGE.aff?.stages || []).slice(1).join(' · ')}에서 ${VILLAGE.affNames.slice(1).join(' · ')} 사이가 되고, 오랜 벗이 되면 편지가 옵니다.</li>
      <li>마을이 가득 차면 가장 오래 산 주민이 떠납니다. 오랜 벗이었다면 작별 편지를 남기고, 마을 화면 「떠난 오랜 벗」에 남습니다.</li>
      <li>칭호 ${VILLAGE.titles}개(분류 「마을」)와, 열세 갈래 주민 모두와 오랜 벗이 되면 이름 색 「${esc(VILLAGE.style_name || '')}」을 받습니다.</li>
    </ul>
  `],
  ['deungdo', '등도 옛터와 「명등기」', `
    <p>「묵적록」 5장을 마친 Lv45부터 「명등기」를 받을 수 있습니다. 5장 첫 장면을 보고하면 봉인고 아래 옛 물길 너머로 <b>등도 옛터</b>가 열리고, 이야기가 나아갈 때마다 구역이 하나씩 지도에 나타납니다. 열리기 전 구역은 지도에 보이지 않고 갈 수도 없습니다.</p>
    <h4>지역</h4>
    <ul>
      <li>남문 수로 선착 안전지대 Lv45 · 꺼진 관아 터 Lv45 · 무관 거리 Lv46 · 붉은 사당 골목 Lv47 · 옛 나루 저자 Lv48 · 등지기 쉼막 안전지대 Lv48 · 첫 관상대 Lv49 · 잿빛 왕궁 터 Lv49 · 맹약 마당 Lv${GD.level.cap}</li>
      <li>두 안전지대는 묵창 나루처럼 <b>빈약한 안전지대</b>입니다(거래소·창고·마구간 없음, 상점 하루 개수, 수리비 세 배).</li>
      <li>8단계 장비(장착 Lv47)와 8단계 생활 도구는 등도 재료와 명등 심지로 만들고, 남문 수로 선착에서 만들면 품질이 오릅니다. 명소 「등불 서린」 재료로는 명장 장신구·생활 도구를 만듭니다.</li>
      <li>레벨 상한은 ${GD.level.cap}입니다. Lv${GD.level.cap}에 받는 명등기 장면은 경험치 없이 전·물품만 줍니다.</li>
      <li><b>이야기를 따라온 요괴:</b> 장면 할 일이 등도 요괴를 쓰러뜨리라고 하면, 그 할 일이 걸린 동안에만 그 요괴가 할 일에 적힌 구역에도 나타납니다. 이 요괴는 할 일에만 세고 경험치·전·전리품을 남기지 않습니다(다시하기 중에도 같음).</li>
    </ul>
    <h4>백야(白夜)</h4>
    <p>등도에서는 밤이 오지 않습니다. 흰 하늘 아래 있는 동안 늘 걸리고, 상태 칸 10칸에 세지 않습니다.</p>
    <ul>
      <li>${effectText(Object.fromEntries(Object.entries(GD.domains?.deungdo?.fx?.effects || {}).filter(([k]) => !k.startsWith('wn_')))).join(' · ')}</li>
      <li><b>그림자 없음:</b> 기척 숨기기 +${GD.domains?.deungdo?.fx?.effects?.wn_sneak ?? 15}%p · 조용히 살피기 상한 +${GD.domains?.deungdo?.fx?.effects?.wn_quiet ?? 10} · 회피 +${GD.domains?.deungdo?.fx?.effects?.wn_eva ?? 3}</li>
      <li><b>불러 줄 이 없음:</b> 등도에서 쓰러지면 본부 구조대가 오지 못합니다. 같은 곳 조사원의 구조·회생 부적, 또는 하루 ${GD.domains?.deungdo?.fx?.recall?.per_day ?? 1}번 「제 이름 외기」(체력 ${GD.domains?.deungdo?.fx?.recall?.hp ?? 1}로 가장 가까운 등도 안전지대에서 일어남 · 소지금·경험치 손실 없음 · 1시간 「바랜 이름」)로 일어납니다. 쓰러진 지 ${GD.rescue?.death_h ?? 4}시간이 지나도록 일어나지 못하면 숨집니다.</li>
      <li>명등 등롱(1시간 「등불 아래」)이나 등어 기름 명등(3시간 「꺼지지 않는 등빛」, 정신 손실 −10%)을 켜면 그동안 백야를 받지 않습니다.</li>
      <li><b>밤 되찾기:</b> 정해진 장을 마치면 그 구역에서는 백야가 걷힙니다 — 무관 거리 6장 · 붉은 사당 골목 8장 · 옛 나루 저자 10장 · 첫 관상대 11장 · 잿빛 왕궁 터 13장 · 꺼진 관아 터·맹약 마당 16장. 안전지대에는 백야가 없습니다.</li>
    </ul>
    <h4>등도 명소</h4>
    <ul>
      <li>무관 거리·첫 관상대·잿빛 왕궁 터에 명소가 하나씩 있습니다. 흰 밤에는 시간대가 없어, <b>그 구역의 밤을 되찾은 뒤에만</b> 보입니다.</li>
      <li>명소 기술 ${GD.meisho?.lamp?.rank ?? 50}단계부터 등도 명소에서 「등불 서린 …」 재료가 함께 나옵니다.</li>
    </ul>`],
  ['growth', '성장과 캐릭터 빌드', `
    <h4>레벨</h4>
    <ul>
      <li>최고 레벨은 <b>${GD.level.cap}</b>입니다. 쌓아 둘 수 있는 능력치 포인트는 ${GD.level.stat_points_cap}점까지입니다.</li>
      <li>다음 레벨까지 <b>100 × 레벨 + 12 × 레벨²</b> 경험치가 듭니다. 높은 레벨일수록 천천히 오릅니다.
        <ul><li>Lv10 2,200 · Lv20 6,800 · Lv30 13,800 · Lv40 23,200 · Lv45 28,800 · Lv49 33,712</li></ul></li>
      <li>레벨이 오르면 능력치 ${GD.level.per_level}점을 받습니다. 체력은 레벨과 상관없이 최대 100입니다.</li>
    </ul>
    <h4>능력치</h4>
    <table class="guide-table"><tr><th>능력치</th><th>하는 일</th></tr>
      <tr><td>근력</td><td>근접 무기 위력</td></tr>
      <tr><td>민첩</td><td>원거리 위력 · 기민. 이목을 낮춥니다.</td></tr>
      <tr><td>체질</td><td>방어력 · 응급 회복. 이목을 높입니다.</td></tr>
      <tr><td>감각</td><td>치명타 · 원거리 위력 · 단서 발견</td></tr>
      <tr><td>의지</td><td>술법 위력 · 응급 회복 · 기민</td></tr>
      <tr><td>영성</td><td>술법 무기 위력 · 기민</td></tr></table>
    <p class="muted small">${AGILE.rule}. ${AGILE.eva} · ${AGILE.flee} · ${AGILE.hazard}. 조용히 살피기·기척 숨기기도 기민을 봅니다.</p>
    <ul>
      <li><b>위력에 드는 몫</b>: 근접은 근력 ×1.0, 술법은 영성 ×0.75 + 의지 ×0.4, 원거리는 민첩 ×0.6 + 감각 ×0.45입니다.</li>
      <li>캐릭터 › 성장에서 + / − 로 쌓아 두고, 바뀔 전투 능력치를 본 뒤 「확정」을 누르면 한 번에 반영됩니다.</li>
      <li>능력치 포인트는 직업마다 정해진 <b>주 능력치 셋</b>에만 넣습니다. 나머지 셋은 직업 기본값에 머뭅니다. ${mainStatsHtml()}</li>
      <li><b>주 능력치 한 가지의 상한</b>은 직업 기본값 + 레벨×1.5입니다. 기본값이 9인 능력치라면 Lv10 24 · Lv20 39 · Lv30 54 · Lv40 69 · Lv45 76 · Lv50 84 · Lv55 91입니다.</li>
      <li>주는 피해 %는 칭호·장비·기술을 모두 합쳐 +35%에서 멈춥니다. 칭호의 피해 %는 칭호에 적힌 값 그대로 붙습니다. 치명타는 1.5배입니다.</li>
    </ul>
    <h4>기술 계열</h4>
    <ul>
      <li><b>기술</b>은 25계열입니다.
        <ul><li>전투(직업 계열): 호위 무사 <b>근접</b> · 월궁 사수 <b>사격</b> · 봉인술사 <b>봉인술</b> · 퇴마관 <b>퇴마술</b> · 암영 검객 <b>단도</b> · 의무관 <b>의술</b> · 조련사 <b>조련</b> · 혈기사 <b>혈투</b> · 여명 창객 <b>창술</b> · 진법가 <b>진법</b></li>
          <li>전투(공통): 분석 · 막기 · 응급 처치</li>
          <li>채집: 채집 · 채광 · 낚시</li>
          <li>제작: 단조 · 목공 · 법구 공예 · 봉인 공예 · 직조 · 가죽 공예 · 연금 · 요리</li>
          <li>조사: 탐사</li></ul></li>
      <li><b>전투 기술 경험은 직업 계열에</b> 쌓입니다(든 무기와 상관없이). 토벌 승리·원정 귀환의 전투 경험 절반·자율 수련이 모두 직업 계열로 갑니다.</li>
      <li><b>무기는 직업마다 정해진 두 갈래만</b> 듭니다(아래 표). 물품 정보 「장착 조건」에 적혀 있습니다.</li>
      <li>직업을 바꾸면 새 직업의 계열만 쓰입니다. 지난 직업의 전투 계열은 단계가 남지만 효과·고유 동작·전투 숙련에 들지 않습니다(같은 계열이 드는 조합 기술도). ${esc(scrollText())}</li>
      <li>그 행동을 할 때만 경험이 쌓입니다: 토벌 승리 · 채집·채광 · 제작은 아래처럼 대상 레벨에 따라 · 낚시 한 번 +8 · 분해 +12 · 탐색 +5 · 이야기 +10 · 이동 +3</li>
      <li><b>대상 레벨에 따른 경험</b>: 요괴 레벨·제작법 레벨·채집터 레벨이 높을수록 더 쌓입니다. ${(() => { const x = GD.skillXp || {}, f = (k, n) => { const r = x[k] || {}; return `${n} ${r.floor}(대상 Lv${Math.ceil((r.floor - r.base) / r.per)}까지) → Lv50 ${Math.round(r.base + 50 * r.per)}`; }; return [f('combat', '토벌 승리'), f('craft', '제작'), f('gather', '채집')].join(' · '); })()}. 정예는 ×${GD.skillXp?.rank?.elite}, 우두머리는 ×${GD.skillXp?.rank?.guardian}입니다. 내 레벨보다 낮은 대상은 사냥 경험치처럼 줄어듭니다(6 이상 낮으면 0.2배).</li>
      <li><b>토벌 행동 경험</b>: 토벌에서 쓴 행동도 함께 셉니다. 한 전투에 행동마다 +8이고, 종류마다 3번까지입니다.
        <ul><li>요괴가 수법 낌새를 보인 턴에 행동하기(암영 검객은 「약점 간파」도) → 분석. 누구나 오릅니다.</li>
          <li>방어 → 막기</li>
          <li>회복품·의무관 처치 → 응급 처치</li></ul></li>
      <li><b>필요 경험</b>: 단계 r에서 다음 단계까지 80+8r입니다. 30단계부터는 6×(r−29)²가 더 듭니다.
        <ul><li>누적 30단계 5,800 · 40단계 11,670 · 50단계 30,940</li>
          <li>50단계는 최고 레벨 무렵에, 55단계는 그 뒤로 더 쌓아 닿습니다.</li></ul></li>
    </ul>
    <h4>단계 보상</h4>
    <ul>
      <li>3·8·13·18·24·30·36·43·50·55단계에서 기술을 익힙니다.</li>
      <li><b>기본 기술</b> 9가지: 단계에 따라 상시 효과가 오릅니다. 피해·치명타·채집량·희귀품·단서·회복·제작 품질·받는 피해·정신·침식·이동에 붙고, 효과마다 상한이 있습니다.</li>
      <li><b>13·30단계</b>: 생활·공통 계열은 추가 기술, 열 직업의 전투 계열은 택일 기술입니다.</li>
      <li><b>24·43단계</b>: 택일 기술. 두 가지 가운데 하나를 고릅니다. 처음은 무료이고, 바꾸기는 13단계 1,000전 · 24단계 2,000전 · 30단계 3,000전 · 43단계 5,000전입니다.</li>
      <li><b>사격 계열</b>(월궁 사수)은 ① 겨눔(응시 · 저격 · 풍향 사격 · 관통시) / ② 연사(잇는 시위 · 속사 · 겹시위 · 연환시), <b>조련 계열</b>(조련사)은 ① 사냥(눈짓 · 물고 늘어지기 · 군충몰이 · 사냥 본능) / ② 돌봄(곁 지키기 · 몸 낮춰 · 약초 물어 오기 · 끝까지 곁에)입니다.</li>
      <li><b>50단계</b>: 숙달 기술</li>
      <li><b>근접 계열</b>(호위 무사, 방패·수호)은 13·24·30·43단계가 모두 택일입니다. 기본 기술은 받는 피해 감소가 중심입니다(50단계까지 받는 피해 −15%·근접 피해 +16%·회복 +5%).
        <ul><li>① 방패·이목: 호령 · 도발 · 철갑 강기 · 사자후</li>
          <li>② 수호: 반격 자세(방어하며 맞으면 되받아침) · 버팀 기세(받아 낸 뒤 다음 공격 +20%) · 불굴(체력 30 아래 받는 피해 −25%) · 수호신(방어할 때 더 줄이고 보호막)</li>
          <li>숙달 「금강 수호」: 방어한 턴에 30% 확률로 공격을 완전히 받아 냅니다.</li></ul></li>
      <li><b>봉인술 계열</b>도 모두 택일입니다. 바꾸기는 13단계 1,000전 · 30단계 3,000전입니다.
        <ul><li>A 몰아치기: 연쇄부 · 폭렬부 · 연환부 · 천뢰부</li>
          <li>B 북돋기·약화: 부적 접기 · 호체부 · 겹술식 · 청정결계</li></ul></li>
      <li><b>단도 계열</b>(암영 검객, 근접 공격)도 모두 택일입니다. 근접 공격 기술은 이 계열에 있습니다(50단계까지 근접 피해 +36%·치명타 +10%). 기본 기술 넷(손목 놀림·잔칼질·일점·무음 찌르기)이 이목을 낮춰(합 −45%) 요괴 눈에 덜 띕니다.
        <ul><li>A 공격: 선수 찌르기 · 마무리 찌르기 · 흘려 찌르기 · 해체의 일격</li>
          <li>B 암습: 급소 해부(같은 적에게 피해가 쌓임) · 독 바른 날(독) · 그림자 덫(적 공격 약화) · 꿰뚫는 눈(치명타가 껍질·결계를 무시)</li>
          <li>8단계 기본 기술은 은형·경요 요괴에게 피해를 더 줍니다. 숙달 「천수비도」 세 번 찌르기</li></ul></li>
      <li><b>퇴마술 계열</b>(퇴마관)도 모두 택일입니다. 기본 기술 수치는 봉인술과 같습니다.
        <ul><li>A 몰아치기: 연격 진언 · 진언 폭발 · 겹진언 · 천벌 뇌화</li>
          <li>B 정화: 파사안(영귀·은형·파봉 +26%, 그 밖 +8%) · 퇴마 진언(40% 확률로 결계·허상을 걷고 요괴 다음 공격 약화) · 정화의 불(침식 −1 · 25% 확률로 2턴 매턴 요괴 최대 체력 4%) · 금강 결계(받는 피해 −26%)</li>
          <li>8단계 기본 기술은 영귀·파봉에게 더 듭니다. 숙달 「멸마」 술법 치명타 200%</li></ul></li>
      <li><b>의술 계열</b>(의무관, 치유)도 모두 택일입니다. 기본 기술은 회복 중심입니다(50단계까지 회복량 +35%·술법 피해 +25%·침식 −10%).
        <ul><li>A 침술: 연침 · 파혈침 · 연환침 · 뇌침</li>
          <li>B 처방: 맥 짚기(회복품 +20%) · 보신 처방(공격마다 체력 +3) · 해독 처방(흉한 상태 풀기) · 회춘(한 번 체력 20으로 버팀)</li>
          <li>8단계 기본 기술은 독충·수귀에게 더 듭니다. 숙달 「화타의 손」 응급 처방 ×1.5</li></ul></li>
      <li><b>혈투 계열</b>(혈기사, 방패·피흡)도 모두 택일입니다. 기본 기술은 받는 피해 감소·피흡·근접 피해 중심입니다.
        <ul><li>A 베어 버팀: 휘둘러 마시기 · 피바람 · 끊기지 않는 숨 · 마지막 한 모금</li>
          <li>B 피 갑주: 나눠 두른 갑주 · 두꺼운 피 · 갑주 되갚기 · 피로 잇는 맹세</li>
          <li>8단계 기본 기술은 거괴·갑각 요괴에게 더 듭니다. 숙달 「혈해(血海)」 피흡 상한 두 배·피 갑주에 체력을 깎지 않음</li></ul></li>
      <li><b>창술 계열</b>(여명 창객, 근접 공격)도 모두 택일입니다. 연달아 공격할수록 쌓이는 「창끝 기세」를 키웁니다.
        <ul><li>A 찌르기: 세 번 찌르기 · 급소 꿰기 · 창끝 표식 · 꿰뚫는 새벽</li>
          <li>B 휘두르기: 반달 베기 · 자루 쳐내기 · 휘몰이 · 언월 회전</li>
          <li>숙달 「여명일섬(黎明一閃)」 요괴 체력 30% 아래에서 마무리 찌르기 +15%</li></ul></li>
      <li><b>진법 계열</b>(진법가, 막는 치유)도 모두 택일입니다. 기본 기술은 보호막 세기·술법 피해 중심입니다.
        <ul><li>A 진 치기: 겹진 · 두른 진 · 진 안의 숨 · 무너지지 않는 진</li>
          <li>B 셈 맞추기: 낌새 셈 · 허를 셈 · 수 읽기 · 판 뒤집기</li>
          <li>8단계 기본 기술은 금주·수귀 요괴에게 더 듭니다. 숙달 「구궁팔괘진(九宮八卦陣)」 진이 걷힐 때 회복 두 배·보호막 15</li></ul></li>
    </ul>
    <h4>고유 효과와 조합 기술</h4>
    <ul>
      <li>추가·택일·숙달·조합 기술은 <b>행동이 바뀌는 고유 효과</b>입니다. 예를 들면 이렇습니다.
        <ul><li>근접 「도발」: 이목을 끌고, 방어로 요괴의 수법을 끊습니다.</li>
          <li>사격 「속사」 연사 · 「천궁」 꿰뚫림</li>
          <li>봉인술 「천뢰부」 벼락</li>
          <li>막기 「금강불괴」 버티기</li>
          <li>채집 「대풍」 세 배 · 「길목 기억」 대기 4분</li>
          <li>제작 「구전금단」 10% 확률로 재료를 쓰지 않음 · 「천하명장」 재료 없이</li>
          <li>탐사 「샛길」 운임 면제 · 「기척 숨기기」 요괴 피하기</li></ul></li>
      <li><b>조합 기술</b>: 두 계열이 모두 18단계에 닿으면 열립니다.</li>
    </ul>
    <table class="guide-table"><tr><th>두 계열</th><th>조합 기술</th></tr>
      <tr><td>근접 · 단조</td><td>대장장이 검객</td></tr>
      <tr><td>사격 · 탐사</td><td>사냥꾼의 눈</td></tr>
      <tr><td>봉인술 · 봉인 공예</td><td>겹봉인</td></tr>
      <tr><td>단도 · 가죽 공예</td><td>칼집 손질</td></tr>
      <tr><td>퇴마술 · 봉인 공예</td><td>부적 퇴마진</td></tr>
      <tr><td>의술 · 연금</td><td>약선 처방</td></tr>
      <tr><td>분석 · 채집</td><td>영맥 판독</td></tr>
      <tr><td>응급 처치 · 채집</td><td>야전 약방</td></tr>
      <tr><td>채집 · 연금</td><td>현장 조제</td></tr>
      <tr><td>막기 · 채광</td><td>바위 몸</td></tr>
      <tr><td>채광 · 법구 공예</td><td>영맥 세공</td></tr>
      <tr><td>채광 · 가죽 공예</td><td>짐꾼의 요령</td></tr>
      <tr><td>낚시 · 직조</td><td>그물 짓기</td></tr>
      <tr><td>낚시 · 요리</td><td>갯가 주방</td></tr>
      <tr><td>낚시 · 목공</td><td>낚싯대 깎는 손</td></tr></table>
    <h4>기술 화면과 숙련</h4>
    <ul>
      <li><b>캐릭터 › 기술 화면</b>: 전투 | 채집·조사 | 제작 갈래별로, 계열마다 단계·경험 게이지와 익히는 단계를 ㅁ-ㅁ-ㅁ 네모로 보여 줍니다.
        <ul><li>네모를 누르면 아래에 그 단계 기술과 효과가 펼쳐집니다.</li>
          <li>지금 직업이 아닌 전투 계열은 「다른 직업 기술」 칸에 접혀 흐리게 보입니다. 그 직업일 때만 효과가 있습니다.</li>
          <li>익힌 네모는 초록으로 이어집니다.</li>
          <li>고를 택일 기술이 있으면 캐릭터 탭·기술 칸·그 네모에 빨간 점이 찍힙니다.</li></ul></li>
      <li><b>숙련</b>: 전투·채집·제작·조사 숙련은 따로 오르지 않고, 그 갈래 기술 가운데 <b>가장 높은 단계</b>입니다.
        <ul><li>전투 숙련: 공격력 단계마다 +0.6% · 원정 전투력 · 협동 기술</li>
          <li>채집 숙련: 채집량</li>
          <li>조사 숙련: 단서 · 답사</li>
          <li>제작 품질·분해는 숙련이 아니라 그 분야 계열 단계를 봅니다.</li></ul></li>
      <li><b>생활 전문화</b>: 채집 분야와 제작 분야를 하나씩 고릅니다. 「생활 기술과 전문화」 항목을 보세요.</li>
      <li>직업·소속·대세력·능력치 분배에 따라 원정과 전투의 강점이 달라집니다. 「직업과 역할」 표를 참고해 자신만의 조사원을 키우세요.</li>
    </ul>`],
  ['titles', '칭호와 이름 색', `
    <ul>
      <li><b>칭호</b>는 ${GD.titles?.total ?? 300}가지가 넘습니다. ${Object.keys(GD.titles?.cat || {}).filter(k => !['비밀', '운영', '레거시'].includes(k)).join('·')}으로 나뉩니다(얻기 전에는 감춰진 칭호도 있습니다).</li>
      <li><b>등급</b>: 범품 회색 · 양품 초록 · 진품 파랑 · 명품 보라 · 신품 주홍. 얻기 어려울수록 높고 효과도 큽니다.</li>
      <li><b>장착</b>: 최대 3개를 장착해 효과를 받습니다. 따로 대표 칭호 하나를 정하면 채팅과 프로필에 보입니다.</li>
      <li>숨김 칭호는 얻기 전까지 이름·조건이 가려져 있습니다. 못 얻은 칭호에는 진행 게이지가 보입니다.</li>
      <li>새 칭호는 캐릭터 탭에 빨간 점으로 알립니다.</li>
      <li><b>칭호 묶음</b>: 지금 장착한 칭호(효과 칭호 셋)를 이름 붙여 저장하고 한 번에 바꿉니다. 대표 칭호는 묶음과 따로라 묶음을 바꿔도 그대로입니다.
        <ul><li>칭호 화면 위 칸에서 저장합니다. 전투용·채집용처럼 나눠 둘 수 있습니다.</li>
          <li>「바꿔 끼기」로 한 번에 바꾸고, 상태판의 「칭호 바꾸기」로도 바꿉니다.</li>
          <li>처음 3칸이고 최대 6칸입니다. 「믿음직한 해결사」 의뢰 50건 · 「대지의 손」 채집 500회 · 「공방의 주인」 제작 200회를 얻을 때마다 한 칸씩 늘어납니다.</li></ul></li>
      <li><b>기술 칭호</b>: 기술 계열 단계로 얻는 칭호입니다. 「생활 기술과 전문화」 항목을 보세요.</li>
      <li><b>요화 칭호</b>: 귀령초로 요화를 풀면 성장 분류의 「귀령의 손길」을 얻습니다. 요화에 걸리거나 깊어지거나 봉인을 받는 데서 얻는 숨김 칭호가 더 있습니다.</li>
    </ul>
    <h4>비무 칭호</h4>
    <table class="guide-table"><tr><th>칭호</th><th>조건</th></tr>
      <tr><td>초출 무인</td><td>비무 1번</td></tr>
      <tr><td>첫 승리의 맛</td><td>1승</td></tr>
      <tr><td>연무장 단골</td><td>20번</td></tr>
      <tr><td>무명 고수</td><td>10승</td></tr>
      <tr><td>일격필살</td><td>쓰러뜨려 10승</td></tr>
      <tr><td>천하 주유</td><td>서로 다른 상대 10명</td></tr>
      <tr><td>백전노장</td><td>100번</td></tr>
      <tr><td>무림 명숙</td><td>50승</td></tr></table>
    <ul><li>그 밖에 숨김 칭호 둘이 있습니다.</li></ul>
    <h4>이름 색</h4>
    <ul>
      <li>게임 설정 › 프로필 › 채팅 이름 색에서 색상환으로 고릅니다. 비우면 이름마다 정해진 색이 됩니다.</li>
      <li>저장한 뒤 보내는 말부터 바뀌고, 밝기는 테마가 맞춥니다.</li>
      <li><b>특별 이름 색</b> 17가지는 칭호로 엽니다. 채팅과 조사원 카드에서 이름 앞에 작은 마름모와 함께 보입니다.</li>
    </ul>
    <table class="guide-table"><tr><th>이름 색</th><th>여는 칭호</th></tr>
      <tr><td>자개빛</td><td>명품 이상 칭호 1</td></tr>
      <tr><td>주홍 칠</td><td>신품 칭호 1</td></tr>
      <tr><td>금박</td><td>칭호 30</td></tr>
      <tr><td>청자빛</td><td>칭호 15</td></tr>
      <tr><td>물비늘</td><td>낚시 3</td></tr>
      <tr><td>월백</td><td>이야기 5</td></tr>
      <tr><td>묵영</td><td>비밀 5</td></tr>
      <tr><td>단풍</td><td>탐사 5</td></tr>
      <tr><td>송화</td><td>채집 3</td></tr>
      <tr><td>무쇠</td><td>제작 3</td></tr>
      <tr><td>혈홍</td><td>전투 6</td></tr>
      <tr><td>무혼</td><td>비무 3</td></tr>
      <tr><td>도화</td><td>교류 2</td></tr>
      <tr><td>바람결</td><td>이동 4</td></tr>
      <tr><td>성운</td><td>성장 4</td></tr>
      <tr><td>먹빛 금</td><td>묵적록 6</td></tr>
      <tr><td>흰 밤 은</td><td>명등기 6</td></tr></table>
    <ul><li>세력·귀허의 주인·먹그림자 처치, 선배의 챙김, 무용담 교환으로 여는 색도 있습니다.</li></ul>`],
  ['affil', '소속 (생성 시 고정)', `
    <p>캐릭터를 만들 때 고르는 <b>소속</b>은 야행국 안의 부서입니다.</p>
    <ul>
      <li>대세력과는 별개로 늘 붙는 <b>소속 효과</b>가 있습니다.</li>
      <li>하루 한 번 받는 <b>소속 보급</b>과 소속 전용 <b>소속 임무</b>가 소속마다 다릅니다. 둘 다 캐릭터 › 세력에 있습니다.</li>
      <li>소속은 한 번 고르면 바꿀 수 없습니다(직업 바꾸기는 직업만 바꿉니다).</li>
    </ul>
    <table class="guide-table"><tr><th>소속</th><th>소속 효과</th><th>하루 보급과 소속 임무</th></tr>
      <tr><td>본부 직속</td><td>제작 품질 +4<br>회복량 +5%<br>상점 판매 한도 +500전</td><td><b>보급</b> 야령초 2 · 황지 2 · 청심환 1<br><b>임무</b> 본부 보급 검수, 제작 2번</td></tr>
      <tr><td>현장대응국</td><td>채집량 +6%<br>이동 시간 −6%<br>요괴 조우 −5%</td><td><b>보급</b> 야령초 2 · 부적목 2 · 정화 부적 1<br><b>임무</b> 잿빛 들녘 표본 확보, 채집 3번</td></tr>
      <tr><td>기록감찰국</td><td>단서 +8%<br>희귀품 +3%<br>주는 피해 +2%</td><td><b>보급</b> 황지 3 · 요기 결정 1<br><b>임무</b> 붉은 인장 기록 대조, 이야기 2번</td></tr>
      <tr><td>봉인관리국</td><td>정신 손실 −10%<br>침식 −8%<br>주는 피해 +3%</td><td><b>보급</b> 정화 부적 2 · 요기 결정 1<br><b>임무</b> 사당 잔류 요기 정화, 토벌 2번</td></tr>
      <tr><td>의무지원국</td><td>회복량 +10%<br>받는 피해 −4%<br>채집량 +3%</td><td><b>보급</b> 야령초 3 · 청심환 1<br><b>임무</b> 응급 물자 준비, 채집 2번</td></tr>
      <tr><td>외부 협력자</td><td>이동 시간 −5%<br>희귀품 +2%<br>상점 판매 수수료 3%, 보통은 5%</td><td><b>보급</b> 야령초 1 · 부적목 1 · 황지 1<br><b>임무</b> 자유 계약 수행, 아무 행동 3번</td></tr></table>`],
  ['monsters', '요괴 갈래와 도감', `
    <h4>갈래와 수법</h4>
    <ul>
      <li>요괴는 <b>열세 갈래</b>입니다: 비금 · 갑각 · 영귀 · 독충 · 목령 · 은형 · 수귀 · 군충 · 금주 · 경요 · 파봉 · 천상 · 거괴.</li>
      <li>갈래마다 잘 듣는 무기가 근접·원거리·술법 가운데 있습니다. 갈래에 맞는 직업이면 피해가 20% 더 들어갑니다(한 갈래에 유리한 직업이 둘인 곳도 있습니다). 원정에서도 같은 상성이 승패에 반영됩니다.
        ${kindJobsHtml()}</li>
      <li>갈래마다 <b>수법</b>이 셋입니다. 정예·우두머리일수록 자주 씁니다.
        <ul><li>Lv1부터: 단순한 한 방이나 가벼운 흉한 상태</li>
          <li>Lv10부터: 붙잡기·결계·허상 같은 까다로운 수</li>
          <li>Lv20부터: 기를 모았다 터뜨리는 큰 기술</li></ul></li>
      <li><b>현장 토벌</b>에서 수법은 다음 행동 칸에 <b>이름과 낌새</b>로 드러납니다. 어떻게 대처할지는 직접 겪거나 도감에서 확인하세요. <b>방어</b>는 어느 수법이든 피해를 줄입니다.</li>
      <li><b>원정</b>에서는 캐릭터가 수법에 <b>저절로 대처</b>합니다.
        <ul><li>수법마다 맞는 기술인 막기·응급 처치·봉인술(퇴마관·의무관은 자기 계열)·탐사·분석의 단계, 레벨 차, 능력치에 따라 10~75% 확률로 성공합니다.</li>
          <li>상성 무기를 들었거나 맞는 직업이면 25%p 더 잘 대처합니다.</li>
          <li>실패하면 체력을 더 잃고, 때로 정신·침식도 잃습니다.</li></ul></li>
    </ul>
    <h4>도감</h4>
    <ul>
      <li><b>요괴 도감</b>은 일지 › 도감 › 요괴에 있습니다.
        <ul><li>만난 요괴: 이름 · 사는 곳 · 레벨 · 설명</li>
          <li>한 번 쓰러뜨린 요괴: <b>상성 · 수법 대처법 · 전리품</b></li>
          <li>전투 화면의 상성 배율도 쓰러뜨린 요괴에만 보입니다.</li>
          <li>갈래를 1·10마리 쓰러뜨릴 때마다 인물들의 목격담이 열립니다.</li></ul></li>
      <li><b>채집 도감</b>은 일지 › 도감 › 채집에 있습니다.
        <ul><li>현장 채집터에서 거둔 재료 32가지가 적힙니다.</li>
          <li>재료마다 나는 지역과 채집터가 한 줄로 보이고, 찾은 채집터 수와 출입 레벨도 적힙니다.</li>
          <li>아직 못 거둔 재료는 분류와 레벨만 보입니다.</li></ul></li>
      <li><b>도감 칭호</b> ${GD.titles.cat['도감']}개
        <ul><li>갈래마다 하나. 예를 들어 비금 6종을 토벌하면 「매사냥꾼」입니다.</li>
          <li>요괴 20종·50종 토벌</li>
          <li>13갈래를 하나씩 토벌: 「백귀야행 기록관」</li>
          <li>채집 재료 10·20·32가지</li>
          <li>숨겨진 칭호 하나</li></ul></li>
    </ul>
    <h4>지역 정보 공개</h4>
    <table class="guide-table"><tr><th>답사도</th><th>출몰 요괴</th><th>이 지역에서 얻는 것</th></tr>
      <tr><td>처음</td><td>갈래만</td><td></td></tr>
      <tr><td>30%</td><td>일반 요괴</td><td>채집 재료</td></tr>
      <tr><td>70%</td><td>우두머리</td><td>요괴 전리품</td></tr>
      <tr><td>100%</td><td></td><td>희귀품</td></tr></table>
    <ul><li>이미 만난 요괴는 답사도와 상관없이 바로 보입니다.</li></ul>`],
  ['lore-world', '야행국은 어떤 곳인가', `${primerHtml()}<p class="muted small">${AFFIL_VS_FACTION}</p>`],
  ['lore-jobs', '직업 이야기', `<p>직업마다 야행국 안에서 맡아 온 일과 이야기, 싸우는 방식, 어울리는 사람이 다릅니다. 수치는 「직업과 역할」 표가 기준입니다.</p>${Object.keys(JOBS).map(jobLoreHtml).join('')}`],
  ['lore-affil', '소속 이야기', `<p>${AFFIL_VS_FACTION}</p>${Object.keys(FACTIONS).map(affilLoreHtml).join('')}`],
  ['jobs', '직업과 역할', `
    <p>직업은 ${JOB_ORDER.length}가지이고 저마다 역할이 다릅니다.</p>
    <ul>
      <li>무기는 직업마다 정해진 두 갈래만 듭니다.</li></ul>${weaponFormsHtml()}<ul>
      <li>기본 능력치는 합이 모두 30이고, 직업마다 배분이 다릅니다.</li>
      <li>능력치 포인트는 직업의 <b>주 능력치 셋</b>에만 넣고, 한 능력치의 상한은 <b>직업 기본값 + 레벨×1.5</b>입니다. 직업을 바꾸면 레벨로 받은 몫이 새 직업의 주 능력치에 저절로 놓입니다.</li>
      <li>이름·소속은 만든 뒤 바꿀 수 없습니다. 직업은 다시 고를 수 있습니다 — ${esc(scrollText())}</li>
    </ul>
    ${jobTableHtml()}
    <p class="muted small">기본 능력치는 높은 순으로 적었고, 나머지 능력치는 3~4입니다. 원정 기술이 하는 일은 「직업별 원정 기술」에 있습니다.</p>
    <h4>직업별 협동 기술</h4>
    <p class="muted small">합동 토벌·10장 결전·귀허의 주인·먹그림자·값귀·백야·무용담에서 그 턴의 행동으로 고릅니다. 전투 숙련 단계에 닿으면 열리고, 영력이 들며 다시 쓰기까지 시간이 있습니다.</p>
    ${coopTableHtml()}
    <h4>시작 장비</h4>
    <table class="guide-table"><tr><th>직업</th><th>시작 장비</th></tr>
      ${JOB_ORDER.map(k => `<tr><td>${esc(JOBS[k].name)}</td><td>${esc(JOBS[k].kit || '')}</td></tr>`).join('')}</table>
    <ul><li>모든 직업이 현장 채집도·월철 곡괭이를 가지고 시작합니다.</li><li>직업 바꾸기로 조련사가 되면 그 창에서 데리고 다닐 동무를 고릅니다 — 동무가 없으면 첫 동무 넷 가운데 하나를 받고, 있으면 가진 동무 가운데 하나를 고릅니다. 가진 조련사 무기(원거리)가 있으면 저절로 끼고, 없으면 맨손이니 미리 마련해 두세요.</li></ul>
    <h4>조련사와 동무</h4>
    <ul>
      <li>조련사는 공격하는 차례(공격·휘파람·공격이 되는 협동 기술)마다 <b>데리고 다니는 동무</b>가 한 번 덧붙어 싸웁니다. 별채에 둔 동무는 싸우지 않습니다.</li>
      <li>동무의 힘은 등급이 아니라 <b>친밀도</b>로만 정해집니다: 친밀도 0이면 ${Math.round((GD.petPartner?.pow_base || 0.3) * 100)}% · 300이면 100%. 동무 피해·동작이 터질 확률이 이 힘을 따릅니다.</li>
      <li>동무는 탄약·영력을 쓰지 않고, 요괴에게 노려지지 않으며, 치명타가 없습니다. 요괴의 방어는 화살보다 덜 받습니다.</li>
      <li>협동 기술의 세기도 동무의 힘에 따라 ${Math.round((GD.petPartner?.coop_base || 0.6) * 100)}~100%입니다. 귀허의 주인·10장 결전·사슬 벗은 그림자의 체력은 동무 몫까지 셈합니다.</li>
      <li>조련사가 돌보면 친밀도가 ${GD.petPartner?.care_mul || 1.5}배로 오르고(손님으로 돌볼 때는 ${GD.petPartner?.guest_tamer || 2}), 동무와 함께 이긴 토벌마다 ${GD.petPartner?.win_aff || 1}씩 오릅니다(하루 ${GD.petPartner?.win_day || 10}까지).</li>
    </ul>
    ${petPartnerHtml()}`],
  ['lore-factions', '세력 이야기', factionLoreHtml()],
  ['realmbond', '권역 인연', (() => { const R = REALM_BOND, first = (R.order || [])[0], fn = R.realmName(first); return `
    <p>${esc(R.intro)} 건넛누리 권역(${esc((R.order || []).map(k => R.realmName(k)).join(' · '))})의 안전지대에 처음 닿으면 그 권역과 인연이 시작되고, 캐릭터 › 권역에서 권역마다 카드로 봅니다. 그 권역 안전지대 현장에는 「인연」 칸이 있습니다.</p>
    <h4>단계와 혜택</h4>
    <table class="guide-table"><thead><tr><th>단계</th><th>인연도</th><th>오를 때</th><th>혜택(그 권역 안에서만)</th></tr></thead><tbody>
      ${(R.stages || []).map(st => `<tr><td>${st.n} ${esc(st.name)}</td><td>${R.num(st.need)}</td><td>${st.n > 1 ? `문턱 + 권역 이야기 ${st.n}편째` : '처음 닿을 때'}</td><td>${esc(R.perk_text?.[st.n] || '—')}</td></tr>`).join('')}
    </tbody></table>
    <p class="muted small">혜택은 낮은 단계 것이 그대로 쌓입니다. 휴식 회복 +10%는 그 권역 안전지대에서만 붙습니다.</p>
    <h4>쌓는 법</h4>
    <ul>
      <li>${esc(R.help())}</li>
      <li>${esc(R.reqNote())} 할 일은 토벌·채집·원정·특산 납품·항구 교역(항구가 있는 권역만) 가운데서 나옵니다.</li>
      <li>특산 재료: ${(R.order || []).map(k => `${esc(R.realmName(k))} ${esc((R.realms[k]?.specials || []).map(nameOf).join('·'))}`).join(' / ')}.</li>
      <li>의뢰 보고·특산 기부·비고 교환은 그 권역 안전지대에서만 하고, 이동·원정·자율 활동 중이거나 쓰러진 동안에는 할 수 없습니다.</li>
    </ul>
    <h4>권역 비고 (인연 표)</h4>
    <table class="guide-table"><thead><tr><th>품목</th><th>단계</th><th>인연 표</th></tr></thead><tbody>
      ${(R.vault || []).filter(v => v.realm === first).map(v => `<tr><td>${esc(R.kinds[v.kind] || '')} · ${esc(String(v.name).replace(fn, '권역'))}</td><td>${v.stage} ${esc(R.stageName(v.stage))}</td><td>${fmt.num(v.price)}</td></tr>`).join('')}
    </tbody></table>
    <p class="muted small">${esc(R.vaultNote)} 인연 표는 권역마다 따로 쌓이고, 쓴 만큼만 줄어듭니다(인연도는 그대로).</p>
    <h4>칭호</h4>
    <ul>${(R.titles || []).filter(t => !/^rb_(?!all)/.test(t.key) || t.key.includes(`_${first}_`)).map(t => `<li>「${esc(t.key.startsWith('rb_all') ? t.name : t.name.replace(fn, '…'))}」 — ${esc(t.key.startsWith('rb_all') ? t.cond : t.cond.replace(fn, '그'))}${t.key.startsWith('rb_all') ? '' : ' (권역마다 하나)'}</li>`).join('')}
      <li>권역 비고의 「…의 손님」 칭호(권역마다 하나, 2단계)</li></ul>`; })()],
  ['fproject', '거점 사업', `
    <p>대세력마다 거점을 함께 다시 세우는 사업이 있습니다. 세력 거점에서 정한 물품을 넘깁니다(캐릭터 › 세력 「거점 사업」 또는 거점 현장의 띠). 그 세력 조사원(가입 퀘스트를 마친)은 공훈을, 다른 세력이나 대세력이 없는 조사원은 「돕기」로 전을 받습니다.</p>
    <h4>단계와 혜택</h4>
    <ol>${(PROJECT.perk_text?.faction || []).map((t, i) => `<li><b>${i + 1}단계</b>: ${esc(t)}</li>`).join('')}</ol>
    <ul>
      <li>단계는 한 번 차면 그대로 남습니다. 혜택(상점·지역 효과·지름길·비고·꾸미기)은 그 세력 조사원만 받습니다.</li>
      <li>단계마다 받는 물품은 제작품 넷과 채집 재료 넷, 모두 여덟 가지입니다. 날마다 그중 둘이 「급히 필요」(몫 ×${PROJECT.urgent?.mul ?? 1.5})로 바뀌고, 급히 필요한 채집 재료는 현장 채집터에 「사업」 칩이 붙습니다.</li>
      <li>단계 목표는 모든 세력이 같습니다: ${pjBase('faction')}몫. 사람이 적은 세력은 다른 세력의 도움으로 채울 수 있습니다.</li>
    </ul>
    <h4>넘기기와 보상</h4>
    <ul>
      <li>${PROJECT.multTip()} 내 세력 사업은 몫 ${fmt.num(PROJECT.pay?.faction?.per_merit ?? 100)}마다 공훈 1. 한 사람이 하루에 넘길 수 있는 몫은 거점·공동·남의 세력 사업을 모두 합쳐 ${fmt.num(PROJECT.pay?.day_cap ?? 16000)}까지이고, 그 가운데 내 세력 사업에는 ${fmt.num(PROJECT.pay?.own_cap ?? 6000)}까지만 넣을 수 있으며, 상한을 넘는 물품은 돌려받습니다.</li>
      <li>남의 세력 사업 돕기: ${PROJECT.gilPer(PROJECT.pay?.help?.gil_rate)}, 몫은 그 세력 단계에 쌓입니다. 단계가 찰 때 기여가 ${PROJECT.memento?.pct ?? 1}% 넘으면 낙성 떡을 받고, 누계는 사업 칭호에 셉니다. 내 세력이 있으면 몫 1,000마다 두 세력 관계가 +${PROJECT.help_rel?.per_k ?? 0.1} 오릅니다(한 사람 하루 +${PROJECT.help_rel?.person_day ?? 0.5}, 두 세력 사이 하루 +${PROJECT.help_rel?.pair_day ?? 2}까지).</li>
      <li>우수품은 몫 ×${PROJECT.hq_mul ?? 1.5}(급히와 겹쳐도 ×${PROJECT.mul_cap ?? 2}까지). 가방에 모자란 것은 창고에서 꺼내 넘깁니다. 장착 중·잠금·강화한 장비·임무 물품은 넘기지 않습니다.</li>
      <li>단계가 차는 순간 그 단계 목표의 ${PROJECT.memento?.pct ?? 1}% 넘게 넘긴 사람은 낙성 떡(그 세력 조사원은 공훈 +${PROJECT.memento?.faction_merit ?? 20}도)을 창고로 받고, 마지막 단계에는 「낙성 기념패」 가구도 받습니다.</li>
      <li>다섯 단계를 다 마친 뒤에도 같은 보상으로 넘길 수 있고 기여·칭호에 셉니다. 마지막 단계 목표만큼 찰 때마다 한 바퀴로 세어, 그 바퀴에 목표의 ${PROJECT.memento?.pct ?? 1}% 넘게 낸 조사원에게 낙성 떡(아직 없으면 기념패·낙관도)을 나눕니다 — 늦게 온 조사원도 받을 수 있습니다.</li>
    </ul>
    <h4>세력마다</h4>
    <ul>${pjList('faction', p => `${esc(MAJOR_FACTIONS[p.faction]?.name || '')} 「${esc(p.name)}」 · ${esc((p.hubs || []).join('·'))} — 상점 ${esc((p.shop || []).join('·'))} · 지역 효과 ${esc(effectText(p.area_fx || {}).join(', '))} · 바탕 무늬 「${esc(p.pattern || '')}」`)}</ul>
    <h4>비고 공통 품목</h4>
    <ul>${(PROJECT.vault || []).map(v => `<li>${esc(v.name)} · 공훈 ${v.price} · ${v.rank}등급 · 사업 ${v.stage}단계부터</li>`).join('')}</ul>
    <p class="muted small">사업 칭호 ${PROJECT.titles ?? 9}개(분류 「사업」)는 넘긴 몫의 누계로 얻습니다.</p>`],
  ['cproject', '공동 사업', `
    <p>빈약한 안전지대가 있는 먼 땅 셋에는 모든 조사원이 함께 채우는 공동 사업이 있습니다. 그 땅이 열린 조사원은 누구나 그 땅 안전지대에서 넘길 수 있고, 보상은 전입니다.</p>
    <ul>${pjList('common', p => `「${esc(p.name)}」 · ${esc((p.hubs || []).join('·'))} — 혜택은 「${esc(p.story_name || '')}」 마지막 장까지 마친 조사원만`)}</ul>
    <h4>단계마다 풀리는 것</h4>
    <ol>${(PROJECT.perk_text?.common || []).map((t, i) => `<li><b>${i + 1}단계</b>: ${esc(t)}</li>`).join('')}</ol>
    <ul>
      <li>상점 품목 수가 느는 것은 모두에게 보이고, 새 품목·하루 개수·지름길·창고·거래소·마구간·수리비·되팔기는 그 땅 이야기를 마친 사람에게만 풀립니다. 마치지 않은 사람에게는 빈약한 안전지대 그대로입니다.</li>
      <li>단계 목표(세 땅 모두 같음): ${pjBase('common')}몫.</li>
      <li>${PROJECT.multTip()} ${PROJECT.gilPer(PROJECT.pay?.common?.gil_rate)}. 하루 상한 ${fmt.num(PROJECT.pay?.day_cap ?? 16000)}몫은 거점 사업과 합쳐 셉니다. 급히 필요·우수품 배수와 상한을 넘는 물품을 돌려받는 것은 거점 사업과 같습니다.</li>
      <li>단계가 차면 전체 채팅 「사업 소식」에 알리고, 그 단계 목표의 ${PROJECT.memento?.pct ?? 1}% 넘게 넘긴 사람은 단계 목표의 ${PROJECT.memento?.common_gil_pct ?? 0.5}%만큼 전과 낙성 떡을 받습니다. 마지막 단계에 힘을 보태면 낙관 「拓」.</li>
      <li>다섯 단계를 다 마친 뒤에도 같은 보상으로 넘길 수 있습니다. 마지막 단계 목표만큼 찰 때마다 한 바퀴로 세어, 그 바퀴에 목표의 ${PROJECT.memento?.pct ?? 1}% 넘게 낸 조사원에게 전과 낙성 떡(아직 없으면 낙관도)을 나눕니다 — 늦게 온 조사원도 받을 수 있습니다.</li>
    </ul>`],
  ['regular', '연담', `
    <p>채집·제작 분야마다, 그리고 싸움 쪽 기술(분석·막기·응급 처치·지금 직업의 전투 기술)마다 연담을 맺을 사람이 한 명씩 있습니다. 인물마다 여는 퀘스트를 마치면 그 사람이 있는 곳 현장에 「연담」 칸이 생기고, 날마다 주문을 받아 납품합니다. 일지 › 의뢰에서 맺은 연담을 모아 봅니다.</p>
    <ul>
      <li>${REGULAR.tip()}</li>
      <li>주문 물품은 내 그 분야 단계에 맞춰 나옵니다(제작은 그 분야 제작품 — 장비 ${REGULAR.qty?.gear}개·소모품과 재료 ${REGULAR.qty?.item}개, 채집·채광은 재료 ${REGULAR.qty?.gather}개, 낚시는 물고기 ${REGULAR.qty?.fish}마리). 가방에 모자라면 창고에서 꺼내 넘깁니다(창고를 쓸 수 있는 곳에서).</li>
      <li>싸움 쪽 연담은 날마다 주문 셋을 하나씩 냅니다 — 오늘 탐사 토벌에서 그 기술을 쓴 횟수(분석 「${REGULAR.combat?.act_name?.analysis}」 ${REGULAR.combat?.act?.analysis?.[1]}번·막기 「${REGULAR.combat?.act_name?.guarding}」 ${REGULAR.combat?.act?.guarding?.[1]}번·응급 처치 「${REGULAR.combat?.act_name?.first_aid}」 ${REGULAR.combat?.act?.first_aid?.[1]}번·직업 전투는 이긴 토벌 ${REGULAR.combat?.act?.job?.[1]}번), 정한 지역에서 그 지역에 나오는 갈래 요괴 ${REGULAR.combat?.kill}마리 물리치기(지역은 날마다 내 레벨로 갈 수 있는 열린 바깥 지역 가운데서 정해지고, 다른 지역에서 잡은 것은 세지 않음), 그리고 물품(분석은 요괴 전리품 재료 ${REGULAR.combat?.item?.analysis?.[1]}개·막기는 몸·관모·신 방어구 ${REGULAR.combat?.item?.guarding?.[1]}벌·응급 처치는 체력 회복약 ${REGULAR.combat?.item?.first_aid?.[1]}개·직업 전투는 원거리 무기면 그 탄 ${REGULAR.combat?.ammo_n}발, 아니면 영력·기력 회복약 ${REGULAR.combat?.item?.job?.[1]}개). ${REGULAR.countRule} 행동·처치 주문은 다 채우면 그 사람 곳에서 「보고」하고, 전은 그 사람 물품 주문 평균 시세로 셉니다(직업 전투는 원거리 무기여도 영력·기력 회복약 값으로).</li>
      <li>친밀도가 ${(REGULAR.aff?.stages || []).slice(1).join('·')}에 닿을 때마다 그 인물과 둘이서 보내는 이야기가 하나씩 열립니다(인물마다 다섯 편). 다섯째 이야기를 마치면 그 인물만의 칭호와 기념품(가구·옷·장신구, 거래 불가)을 받습니다.</li>
      <li><table class="guide-table"><tr><th>분야</th><th>인물</th><th>곳</th><th>첫 이야기</th><th>칭호</th><th>기념품</th></tr>${Object.values(REGULAR.npcs || {}).sort((a, b) => a.sort - b.sort).map(n => `<tr><td>${esc(n.line_name)}</td><td>${esc(n.name)}</td><td>${esc(n.place)}</td><td>Lv${n.lv}</td><td>${esc(n.title)}</td><td>${esc(n.reward || '')}</td></tr>`).join('')}</table></li>
      <li>한 사람과 친밀도가 가장 높은 단계에 닿을 때마다 연담 칭호(「첫 연담」·「다섯 연담」·「열한 연담」·「열다섯 연담」)에 셉니다.</li>
    </ul>`],
  ['kin', '백년지기', `
    <p>연담 다섯째 이야기를 마친 사람 가운데 한 명과 백년지기를 맺으면, 그 사람이 내 별채에 머물며 말을 주고받습니다. 연담 창(그 사람이 있는 곳 현장의 「연담」 칸)에서 맺고 끊습니다.</p>
    <ul>
      <li>${KIN.tip()}</li>
      <li>별채에서 백년지기를 누르거나 아래 줄의 「말 걸기」를 누르면 그때그때 맞는 말을 합니다 — 시간대·날씨, 내 처지(쓰러짐·침식·요화·원정에서 돌아옴·먼 길·레벨 오름), 별채(초상·동무·새 가구·함께 사는 정인), 맺은 지 이레·한 달·백 날 같은 날.</li>
      <li>백년지기가 머무는 방은 동무처럼 고를 수 있습니다(다른 방에 있으면 줄의 「부르기」). 혼례 정인과 한 지붕이면 두 사람의 백년지기가 함께 지내고, 정인의 백년지기를 누르면 인사를 건넵니다. 말 걸기·선물·이점은 저마다 자기 백년지기에게만.</li>
      <li><table class="guide-table"><tr><th>인물</th><th>정표</th><th>반기는 선물(분야 물품)</th><th>좋아하는 음식</th><th>답례 ×${KIN.reward?.n}(분야 물품·좋아하는 음식을 건넸을 때 · 우수품이 있으면 우수품)</th></tr>${Object.entries(KIN.npcs || {}).sort(([a], [b]) => (REGULAR.npcs?.[a]?.sort ?? 0) - (REGULAR.npcs?.[b]?.sort ?? 0)).map(([k, n]) => `<tr><td>${esc(REGULAR.npcs?.[k]?.name || k)}</td><td>${kinTokenSvg(k, 16)} ${esc(n.token)}</td><td>${esc(kinGiftOf(k))}</td><td>${esc(n.food || '')}</td><td>${esc(n.reward || '')}</td></tr>`).join('')}</table></li>
    </ul>`],
  ['feast', '세력 행사', `
    <ul>
      <li>일곱 대세력이 요일마다 거점에서 행사를 엽니다. 매일 ${GD.feast?.start}부터 ${GD.feast?.min}분 동안 열립니다(한국 시각).</li>
      <li><table class="guide-table"><tr><th>요일</th><th>행사</th><th>장소</th><th>기운</th></tr>${(GD.feast?.feasts || []).map(f => `<tr><td>${'월화수목금토일'[f.dow - 1]}</td><td>${f.name}(${f.hanja})</td><td>${f.place}</td><td>${f.buff} · ${effectText(f.effects).join(' · ')}</td></tr>`).join('')}</table></li>
      <li><b>장면</b>: 행사 창 맨 위에 그 거점의 장면이 나오고, 함께하는 조사원들이 내 모습 그대로 섭니다(나는 앞줄). 「함께하기」·「동무 나서기」를 누르면 그 사람 머리 위에 짧게 표시가 뜹니다. 혼례·비무회·사슬 벗은 그림자 모집 창에도 같은 장면이 있습니다.</li>
      <li><b>함께하기</b>: 세력과 상관없이 누구나 행사 동안 그곳에서 「함께하기」를 누르면 참여자가 됩니다. 도중에 와도 됩니다.</li>
      <li><b>받는 것</b>: 끝나는 순간 그곳에 있는 참여자는 그 행사의 기운을 ${GD.feast?.buff_h}시간 동안 받습니다. 끝나기 전에 자리를 뜨면 받지 못합니다. 상태 칸 10칸이 모두 차 있어도 받지 못하니(같은 기운은 이어짐) 길한 상태를 꺼 칸을 비워 두세요.</li>
      <li><b>동무 나서기</b>: 데리고 다니는 꼬마 동무가 있으면 함께하는 동안 ${GD.feast?.pet_max}번까지 재롱을 보일 수 있습니다(혼례에서도).</li>
      <li>${GD.feast?.notify_min}분 전에 그 세력 조사원에게 알림이 가고, ${GD.feast?.chat_min}분 전과 시작할 때 전체 채팅 「세력 소식」에 올라갑니다. 현장 위 띠에서 오늘의 행사를 볼 수 있습니다.</li>
    </ul>`],
  ['factions', '대세력', `
    <p>대세력은 Lv5부터 캐릭터 › 세력에서 가입합니다. 가입은 그 세력 거점·본부 정청·그 세력의 들머리 지역에서 하고, Lv5가 되면 알림이 옵니다.</p>
    <ul>
      <li>세력마다 거점·임무·평판과 이점이 있습니다. 세력별 이점·등급 효과·가입 받는 곳은 「세력 이야기」에 있습니다.</li>
      <li><b>이점</b>은 가입만으로 받습니다.</li>
      <li><b>등급 효과</b>는 가입 퀘스트를 마친 지금 세력에서 2~5등급마다 붙습니다.</li>
    </ul>
    <h4>세력 화면</h4>
    <ul>
      <li>캐릭터 › 세력 화면은 칸 단추로 묶여 있고, 누르면 팝업으로 열립니다.
        <ul><li>칸: 소속 임무 · 일일 보급 · 거점 · 등급과 퀘스트 · 의뢰판 · 비고 · 기부 · 수련장 · 세력 인물</li>
          <li>할 일이 있는 칸에는 빨간 점이 찍힙니다.</li>
          <li>세력 판도만 화면 아래에 그대로 보입니다.</li></ul></li>
    </ul>
    <h4>가입 퀘스트와 등급</h4>
    <ul>
      <li><b>가입 퀘스트</b>: 세력에 처음 들면 세 장면짜리 가입 퀘스트가 열립니다.
        <ul><li>세력 인물들과 대화창으로 이야기합니다.</li>
          <li>맡은 일을 마친 뒤 정해진 곳에서 「보고하기」를 누르면 다음 장면이 나옵니다. 보고는 세력 안전지대나 본부 정청에서 합니다.</li>
          <li>마치면 회복약 묶음과 공훈을 받고 <b>비고·수련장</b>이 열립니다.</li>
          <li>떠났다 다시 들면 퀘스트 없이 짧은 재가입 대사만 나옵니다.</li></ul></li>
      <li><b>등급</b>은 5단계이고, 이름은 세력마다 다릅니다.
        <ul><li>프로필·조사원 카드의 세력 표식에 「세력 · 등급」으로 보입니다. 숨길 수도 있습니다.</li>
          <li>평판 300 · 800 · 1,600 · 3,000과 레벨 조건을 채우면 <b>등급 퀘스트</b>가 열리고, 마쳐야 오릅니다.</li>
          <li>할 일은 퀘스트가 열린 뒤부터 셉니다.</li></ul></li>
      <li><b>평판과 공훈</b>
        <ul><li><b>평판</b>은 세력 일로 쌓이는 누적 값으로, 등급의 기준입니다. 최대 5,000입니다.</li>
          <li><b>공훈</b>은 의뢰판·퀘스트·수련장·기부로 모아 비고에서 쓰는 몫입니다.</li>
          <li>공훈을 써도 평판은 줄지 않습니다.</li></ul></li>
    </ul>
    <h4>의뢰판 · 비고 · 기부 · 수련장</h4>
    <ul>
      <li><b>의뢰판</b>: 가입하면 언제든 씁니다. 한국 시각 매일 0시에 세 가지가 바뀌고, 그날 한 토벌·채집·탐색·원정·제작 등을 셉니다. 다 되면 평판과 공훈을 받습니다.</li>
      <li><b>비고(秘庫)</b>: 세력 안전지대에서 공훈으로 회복약·부적·강화 재료·원정 물품을 삽니다.
        <ul><li>등급이 오를수록 품목이 늘어납니다. 물건을 사들이지는 않습니다.</li>
          <li>칭호·테두리·이름 색·탈것은 하나만 받고, 세력을 떠나도 남습니다.</li>
          <li>세력 탈것은 모두 넷이 함께 타고 노정패 운임이 2입니다. 수향연맹 화방선이 ×2.5, 나머지는 ×2.4입니다.</li></ul></li>
      <li><b>귀한 진열</b>: ${MERIT.rare}. 품목과 공훈: ${esc(MERIT.rareNames())}.</li>
      <li><b>돌봄 의식</b>: ${MERIT.rite}.</li>
      <li><b>공훈으로 사업 보태기</b>: ${MERIT.project}.</li>
    </ul>
    <table class="guide-table"><tr><th>등급</th><th>세력마다 하나씩 있는 비고 물품</th></tr>
      <tr><td>2등급</td><td>세력 칭호</td></tr>
      <tr><td>3등급</td><td>세력 테두리 · 세력 장비. 장비는 4단계이고 거래할 수 없습니다.</td></tr>
      <tr><td>4등급</td><td>채팅 이름 색</td></tr>
      <tr><td>5등급</td><td>세력 탈것</td></tr></table>
    <ul>
      <li><b>수향연맹 뱃길</b>: 가입 퀘스트를 마친 수향연맹 조사원이 수향 나룻배·화방선을 타면 운임이 없고, 이동 속도가 등급마다 빨라집니다. 1등급 ×1.10부터 5등급 ×1.30까지이고, 탈것 단련과 곱해집니다.</li>
      <li><b>세력 기부</b>: 세력 안전지대에서 필요 없는 물품을 넘기면 기준 시세 ${FACTION_DONATE.rate}전마다 공훈 1을 받습니다.
        <ul><li>거래할 수 없는 물품도 됩니다.</li>
          <li>하루 공훈 ${FACTION_DONATE.cap}까지 받습니다.</li>
          <li>장착 중인 마지막 하나 · 잠가 지키는 몫 · 강화한 장비 · 임무 물품은 넘길 수 없습니다.</li>
          <li>넘긴 물품은 돌려받지 못합니다. 진품 이상이 섞이면 한 번 더 묻습니다.</li></ul></li>
      <li><b>수련장</b>: 세력 안전지대에서 하루 한 번 지금 등급의 시련을 치릅니다.
        <ul><li>내 공격력·방어·치명타·회피로 시련 상대와 12합까지 겨룹니다.</li>
          <li>그 모습이 한 줄씩 펼쳐지고, 건너뛸 수 있습니다.</li>
          <li>이기면 공훈을 받습니다. 3·5등급 시련을 처음 넘으면 세력 칭호를, 5등급이면 세력 낙관도 받습니다.</li></ul></li>
    </ul>
    <h4>세력 안전지대</h4>
    ${factionHomeTableHtml()}
    <ul>
      <li>퀘스트에서 만난 인물은 「세력 인물」에 남습니다.</li>
      <li><b>세력 떠나기·옮기기</b>: 거점 칸의 「세력 떠나기」로 나옵니다.
        <ul><li>평판이 0이 되고 세력 채팅·거점·세력 효과가 사라집니다. 그동안 돌본 기록은 남습니다.</li>
          <li>떠난 뒤 12시간이 지나면 다른 세력에 가입할 수 있습니다.</li>
          <li>원정 중에는 떠날 수 없습니다.</li></ul></li>
    </ul>`],
  ['contest', '세력 판도와 돌봄', `
    <h4>땅</h4>
    <ul>
      <li>${CARE.land}. 지도의 땅 색이 그 땅의 주인 세력이고, 회색은 중립 직할령입니다.</li>
    </ul>
    <table class="guide-table"><tr><th>곳</th><th>효과</th></tr>
      <tr><td>내 세력 땅</td><td>${CARE.own}</td></tr>
      <tr><td>동맹 세력 땅</td><td>${CARE.ally}</td></tr>
      <tr><td>적대 세력의 바깥 지역</td><td>${CARE.foe}</td></tr></table>
    <h4>돌봄</h4>
    <p>${CARE.what}. 캐릭터 › 세력 › 세력 판도와 현장 머리에서 봅니다.</p>
    <table class="guide-table"><tr><th>활동</th><th>돌봄 몫</th></tr>
      <tr><td>토벌 승리</td><td>1 · 정예 2 · 우두머리 4</td></tr>
      <tr><td>탐색</td><td>0.3</td></tr>
      <tr><td>채집</td><td>0.3</td></tr>
      <tr><td>원정</td><td>20분마다 1, 최대 24</td></tr></table>
    <ul>
      <li>${CARE.gauge}.</li>
      <li>${CARE.fx}.</li>
      <li>${FACTION_CAP}. 현장 머리의 「돌봄 n%」가 지금 있는 지역의 돌봄도이고, 눌러 보면 이번 정산·오늘 쌓은 내 몫이 나옵니다. 내 몫이 다 차면 「내 몫 가득」이 붙습니다. 매시 정각에 정산합니다.</li>
      <li><b>주간 정산</b>: ${CARE.merit}.</li>
      <li><b>돌봄 의식</b>: ${MERIT.rite}.</li>
    </ul>
    <h4>세력 관계</h4>
    <ul>
      <li>관계는 −100~100입니다: 동맹 40 이상 · 우호 15 이상 · 중립 · 경계 −15 이하 · 적대 −40 이하.</li>
      <li>두 세력 조사원이 한 파티로 활동하면 한 시간에 최대 +1 움직입니다.</li>
      <li>${CARE.rel}.</li>
      <li>그리고 천천히 처음 값으로 돌아갑니다.</li>
      ${relStartHtml()}
    </ul>`],
  ['bag', '가방', `
    <ul>
      <li>기본 <b>${GD.bag.base}칸</b>입니다. 같은 물품은 한 칸에 묶음으로 쌓입니다. 한 칸에 몇 개가 드는지는 물품 정보에 적혀 있습니다.
        <ul><li>장비·가구·옷·동무 바구니: 1개</li>
          <li>그 밖의 재료·소모품·임무 물품: 50개</li></ul></li>
      <li>장착한 장비는 칸을 차지하지 않습니다.</li>
      <li><b>넓히기</b>
        <ul><li>1장 「붉은 인장」 해결 +5</li>
          <li>2~5장 해결 +3씩</li>
          <li>지역 답사 보고서 +4</li>
          <li>지역 완전 답사마다 +1 — 가방은 150칸까지 늘고, 그 뒤로는 완전 답사 세 곳마다 탐색력 최대치가 +1 늘어납니다</li>
          <li>수향연맹 가입 +6</li></ul></li>
      <li><b>가방이 넘칠 때</b>
        <ul><li>사기·제작처럼 무언가를 내주는 행동은 거절됩니다.</li>
          <li>줍기·전리품은 넘치는 만큼 두고 오며, 알림이 옵니다.</li>
          <li>원정 귀환만은 넘친 몫을 짐 보따리에 담습니다.</li></ul></li>
      <li><b>보기</b>
        <ul><li>정렬: 기본인 단계순 · 획득순 · 이름순 · 희귀도순. 정순·역순을 고릅니다.</li>
          <li>「칸대로 나눠 보기」를 켜면 같은 물품을 묶음 크기만큼 한 줄씩 나눠 보입니다.</li>
          <li>「효과」 칩으로 체력·정신·영력·침식·치료·탐색력 같은 회복 종류를 거릅니다. 「기운」 칩(전투·발견·버팀·이동·회복)으로는 물품이 주는 기운 갈래를 거릅니다.</li>
          <li>재료는 「갈래」 칩(어류·식재료·채집·전리품·기타)으로 나눠 봅니다. 창고도 같은 갈래로 나뉩니다.</li>
          <li>물품마다 창고에 든 수도 함께 적힙니다.</li></ul></li>
      <li><b>물품 정보</b>: 물품을 누르면 설명·효과·기준 시세·<b>얻는 곳</b>과 <b>그 물품이 들어가는 제작법</b>이 나옵니다. 얻는 곳의 지역 이름을 누르면 지도에서 짚고, 제작법에서 바로 제작 화면으로 갈 수 있습니다. 얻는 곳 맨 위에는 내가 찾은 채집터 가운데 가장 가까운 곳이 나오고, 「외 n곳」은 지역별로 모아 보여 줍니다.</li>
      <li><b>잠금</b>: 잠글 때 지킬 수를 고릅니다(처음엔 가방·창고에 가진 수 전부). 지킬 수만큼은 팔거나 버리거나 거래할 수 없고, 넘게 가진 몫만 내줄 수 있습니다. 강화한 것·장착 중인 것·덜 닳은 것이 먼저 지켜지고, 새로 얻은 것은 잠기지 않습니다. 사용·제작 재료로는 쓸 수 있습니다. 장착 중인 장비의 마지막 한 개도 팔거나 버릴 수 없습니다.</li>
      <li><b>버리기</b>: 필요 없는 물품을 수량을 정해 버립니다. 버린 물품은 되찾을 수 없고, 임무 물품은 버릴 수 없습니다.</li>
      <li><b>다시 시작하는 물품</b>: 귀속 물품이라 거래할 수 없고, 창고에는 맡길 수 있습니다.
        <ul><li><b>직업 바꾸기</b>: ${esc(scrollText())} 새 직업이 못 드는 장비는 벗겨지고, 무기 칸이 비면 가진 새 직업 무기 가운데 가장 높은 단계를 저절로 낍니다. 새 직업 무기가 하나도 없으면 맨손이 됩니다(무기는 따로 주지 않음). 한 사람에 한 번, 대장간에서 강화한 무기의 강화를 같은 단계거나 그 밑 단계의 다른 무기로 옮길 수 있습니다.</li>
        <li><b>세심단</b>: 직업은 그대로 두고 능력치 포인트를 모두 돌려받아 다시 나눕니다. 모든 안전지대 상점에서 늘 팝니다(${GD.jobChange?.price_base ?? 500}전, 거래 불가). 싸우는 동안에는 쓸 수 없습니다.</li>
          <li>이름은 바꿀 수 없습니다.</li></ul></li>
    </ul>`],
  ['economy', '경제와 거래', `
    <ul>
      <li>화폐는 <b>전</b>입니다. 상점과 거래소는 안전지대에서만 열립니다. 빈약한 안전지대(${esc(WEAK_NAMES)})에는 거래소가 없습니다.</li>
    </ul>
    <h4>상점에 팔기</h4>
    <ul>
      <li>기준가의 약 45%에 팔리고, 세금 5%가 붙습니다.</li>
      <li>장비도 팝니다. 임무 물품은 팔 수 없습니다.</li>
      <li>상점 판매 수익은 24시간 한도가 있고, 소속·세력에 따라 늘어납니다. 내 한도와 받은 돈·남은 한도는 상점 팔기 칸 위에 보입니다.</li>
      <li>사기·팔기는 칸에서 항목마다 수량을 고른 뒤 한꺼번에 처리합니다.</li>
    </ul>
    <h4>거래소</h4>
    <ul>
      <li>거래소에 올린 물품은 누구나 사 갈 수 있습니다.</li>
      <li>한 사람이 동시에 ${GD.market.open_max}건까지 올려 둡니다.</li>
      <li>올린 물품은 기한 없이 팔리거나 직접 내릴 때까지 올라 있습니다.</li>
      <li>올릴 때 등록 수수료 1%, 팔리면 판매 세금 5%가 붙습니다.</li>
      <li>가격은 0전이 안 되고, 기준 시세의 10배를 넘을 수 없습니다. 범위 밖이면 가장 가까운 값으로 고쳐 줍니다.</li>
      <li><b>거래할 수 없는 것</b>: 물품 정보에 「거래 불가」로 적힌 것만입니다.
        <ul><li>이야기·토벌·세력 비고·사업에서 받은 장비와 가구·옷</li>
          <li>세심단 · 낙성 떡처럼 그 사람에게 묶인 소모품</li>
          <li>임무 물품과 이야기에서만 쓰는 재료</li></ul></li>
      <li>희귀 재료(응축 영핵·봉연 파편·성진사·요핵 등)·동무 정표·명어(명어로 만든 것 포함)도 거래소·직접 거래·정인 선물·서신으로 주고받을 수 있습니다. 명어 칭호는 직접 낚아야 얻습니다.</li>
    </ul>
    <h4>직접 거래</h4>
    <ul>
      <li>상대와 같은 곳에만 있으면 안전지대 밖에서도 할 수 있습니다.</li>
      <li>거래소의 「직접 거래」 칸이나 조사원 카드의 「거래 제안」으로 주고받을 물품·전을 정해 제안합니다. 상대가 수락하면 한 번에 맞바꿉니다.</li>
      <li>전을 받는 쪽이 거래세 5%를 냅니다.</li>
      <li>제안은 30분 동안 유효하고, 응답을 기다리는 제안은 3건까지입니다.</li>
    </ul>
    <h4>세력 경제 효과</h4>
    <ul>
      <li>가입 퀘스트를 마친 뒤부터 붙습니다.</li>
      <li><b>수향연맹</b>: 등급마다 상점 판매세·거래소 거래세·직접 거래세가 20%씩 줄어듭니다. 5등급은 −80%입니다.</li>
      <li><b>흑련회</b>: 「그림자 장부」로 등급마다 상점 하루 판매 한도가 300전씩 늘어납니다.</li>
    </ul>`],
  ['commission', '상시 의뢰와 조사원 의뢰', `
    <h4>상시 의뢰</h4>
    <ul>
      <li>일지 › 의뢰에 한국 시각 매일 0시마다 세 가지가 새로 붙습니다: 토벌 · 채집이나 정찰 · 납품.</li>
      <li>토벌 지역은 내 레벨에 맞는 바깥 지역에서 고릅니다.</li>
      <li>납품은 안전지대에서 건넵니다.</li>
      <li>레벨은 그날 처음 의뢰판을 연 때의 레벨로 정해집니다.</li>
    </ul>
    <table class="guide-table"><tr><th>의뢰</th><th>보상</th></tr>
      <tr><td>토벌</td><td><b>160 + 레벨×25전</b></td></tr>
      <tr><td>채집·정찰</td><td><b>110 + 레벨×19전</b></td></tr>
      <tr><td>납품</td><td><b>물품 시세×수량×1.2 + 30 + 레벨×5전</b></td></tr></table>
    <ul>
      <li>경험치도 함께 받습니다.</li>
      <li>하루 세 가지를 모두 하면 Lv10은 약 1,000전, Lv30은 약 2,000전입니다. 납품 물품에 따라 조금 다릅니다. 돈이 모자랄 때 먼저 챙기세요.</li>
    </ul>
    <h4>조사원 의뢰</h4>
    <p>상시 의뢰 아래에 있습니다. 조사원끼리 필요한 물품을 맡기고 구해 주는 의뢰입니다.</p>
    <ul>
      <li><b>올리기</b>: 빈약한 안전지대(${esc(WEAK_NAMES)})를 뺀 안전지대에서 물품·수량·보수를 정해 올리면, 보수를 바로 맡깁니다.
        <ul><li>수량은 1~999입니다.</li>
          <li>보수는 기준 시세×수량의 절반 이상, 10전 이상입니다.</li>
          <li>한 사람이 동시에 5건, 3일 뒤 마감됩니다.</li>
          <li>원하면 짧은 글(60자까지)을 남길 수 있습니다. 게시판의 그 의뢰 아래에 보이고, 차단한 사이에는 의뢰가 서로 보이지 않습니다. 알맞지 않은 글은 운영진이 내릴 수 있습니다.</li></ul></li>
      <li><b>넘기기</b>: 다른 조사원이 안전지대에서 물품을 넘기면 보수에서 수수료 10%를 뺀 전을 받습니다.
        <ul><li>경험치 20 + 레벨×3도 받습니다. 경험치는 한국 시각 하루 세 번까지입니다.</li>
          <li>올린 사람에게 알림이 갑니다.</li></ul></li>
      <li><b>거두기</b>: 받은 물품은 안전지대에서 거둡니다. 가방에 다 들어가야 합니다.</li>
      <li>거두기 전에 내리거나 마감이 지나면 보수를 모두 돌려받습니다.</li>
    </ul>`],
  ['case', '사건과 일지', `
    <p><b>본편</b>은 여섯 이야기가 차례로 이어집니다. 일지 › 주 이야기 위쪽 단추로 이야기를 고르고, 장 단추를 누르면 그 장이 아래에 펼쳐집니다.</p>
    <table class="guide-table"><tr><th>이야기</th><th>장</th><th>레벨</th><th>무대</th></tr>
      <tr><td>홍인사</td><td>10장</td><td>Lv1~30</td><td>일곱 세력의 땅과 구중 봉연</td></tr>
      <tr><td>요인록</td><td>5장</td><td>Lv30~38</td><td>귀허도</td></tr>
      <tr><td>묵적록</td><td>5장</td><td>Lv40~45</td><td>묵적 봉쇄령</td></tr>
      <tr><td>명등기</td><td>17장</td><td>Lv45~50</td><td>등도 옛터</td></tr>
      <tr><td>도해록</td><td>15장</td><td>Lv50~55</td><td>본토와 바다 건너 건넛누리</td></tr>
      <tr><td>수결전</td><td>15장</td><td>Lv55</td><td>건넛누리 깊은 곳(구름성·붉은바람벌·밤울림골·너울끝섬)</td></tr></table>
    <h4>진행 방식</h4>
    <ul>
      <li>장마다 인물들과의 장면을 따라가며 진행합니다. 장면에서는 이동·토벌·채집·제작·탐색·원정·낚시·쉬기를 맡습니다.</li>
      <li>장을 마치면 다음 장이 그 레벨에 열리고, 마지막 장을 마치면 다음 이야기가 이어집니다.</li>
      <li><b>홍인사</b>는 장면을 모두 마치면 그 장의 단서가 탐색에서 나옵니다. 짝이 맞는 단서 두 개로 가설을 세우고, 가설을 모두 세우면 장이 끝납니다. 단서가 있는 지역으로 <b>바로 이동</b>할 수 있습니다.</li>
      <li>장 보상 물품이 가방에 들어갈 자리가 없으면 장을 마칠 수 없습니다. 가방을 조금 비워 두세요.</li>
    </ul>
    <h4>홍인사</h4>
    <p>정청 장부에서 붉은 인장(紅印)이 찍힌 부적 기록이 사라진 밤에 시작합니다. 젖은 장부와 적월의 서약, 북령의 얼음 인장, 이름 없는 종을 차례로 쫓다 보면 일곱 세력의 땅 곳곳에서 문이 열린 흔적이 드러납니다. 마지막에는 구중 봉연으로 내려가, 붉은 인장을 품고 먼저 내려간 자보다 앞서 마지막 문을 닫아야 합니다.</p>
    <table class="guide-table"><tr><th>장</th><th>제목</th><th>레벨</th></tr>
      <tr><td>1장</td><td>붉은 인장의 실종</td><td>Lv1</td></tr>
      <tr><td>2장</td><td>물 밑의 장부</td><td>Lv5</td></tr>
      <tr><td>3장</td><td>적월의 서약</td><td>Lv8</td></tr>
      <tr><td>4장</td><td>북령의 얼음 인장</td><td>Lv12</td></tr>
      <tr><td>5장</td><td>이름 없는 종</td><td>Lv15</td></tr>
      <tr><td>6장</td><td>월식의 문</td><td>Lv18</td></tr>
      <tr><td>7장</td><td>물 밑의 등불</td><td>Lv21</td></tr>
      <tr><td>8장</td><td>재의 바다</td><td>Lv24</td></tr>
      <tr><td>9장</td><td>등잔 밑</td><td>Lv27</td></tr>
      <tr><td>10장</td><td>구중 봉연</td><td>Lv30</td></tr></table>
    <ul>
      <li><b>열림</b>: 처음부터 본부 정청에서 받습니다.</li>
      <li><b>장 보상</b>: 장마다 경험치·전·재료에 더해
        <ul><li>1장: 가방 +5칸 · 탈것 「홍인 해태」</li>
          <li>2~5장: 가방 +3칸씩</li>
          <li>6~10장: 창고 +2칸씩 · 능력치 포인트 6·8·9장 +2, 10장 +3</li>
          <li>7장: 탈것 「연화 거북」</li>
          <li>8장: 고유 장비 「구등대 등불 노리개」(거래 불가)</li>
          <li>9장: 낙관 「燈」과 강화 재료</li></ul></li>
    </ul>
    <h4>요인록</h4>
    <p>구중 봉연 아래 검은 물길 끝, 요화된 이들이 모여 사는 반요촌에 닿으며 시작합니다. 옛 조사원 여울과 함께 섬으로 흘러온 이름들을 따라가다, 귀허 끝 빈 왕좌에서 그 이름을 모두 기억하는 자와 마주합니다.</p>
    <table class="guide-table"><tr><th>장</th><th>제목</th><th>레벨</th></tr>
      <tr><td>1장</td><td>반요촌의 밤</td><td>Lv30</td></tr>
      <tr><td>2장</td><td>갈대 속의 이름</td><td>Lv32</td></tr>
      <tr><td>3장</td><td>거꾸로 선 기도</td><td>Lv34</td></tr>
      <tr><td>4장</td><td>달 없는 장</td><td>Lv36</td></tr>
      <tr><td>5장</td><td>귀허의 주인</td><td>Lv38</td></tr></table>
    <ul>
      <li><b>열림</b>: 「홍인사」 10장을 마치면 귀허도가 열리고, 반요촌에서 받습니다.</li>
      <li><b>우두머리</b>: 5장 「귀허의 주인」(도움말 귀허도 항목)</li>
      <li><b>장 보상</b>: 장마다 창고 +2칸</li>
    </ul>
    <h4>묵적록</h4>
    <p>묵창 나루의 주민 명부에서 이름이 하나둘 흐려지며 시작합니다. 정청 서리 희수와 함께 먹빛 강가의 나루로 가, 지워지는 이름의 끝을 쫓아 아홉 칸 명부에 이릅니다.</p>
    <table class="guide-table"><tr><th>장</th><th>제목</th><th>레벨</th></tr>
      <tr><td>1장</td><td>먹 거둔 땅</td><td>Lv40</td></tr>
      <tr><td>2장</td><td>빈칸 벌판</td><td>Lv41</td></tr>
      <tr><td>3장</td><td>먹비 숲</td><td>Lv42</td></tr>
      <tr><td>4장</td><td>명부 탑</td><td>Lv44</td></tr>
      <tr><td>5장</td><td>아홉 칸 뜰</td><td>Lv45</td></tr></table>
    <ul>
      <li><b>열림</b>: 「요인록」 5장을 마치면 본부 정청에서 1장을 받고, 1장을 받으면 묵창 나루·빈칸 벌판이 열립니다.</li>
      <li><b>우두머리</b>: 5장 「먹그림자」(도움말 먹그림자 항목)</li>
      <li><b>장 보상</b>: 장마다 창고 +2칸</li>
    </ul>
    <h4>명등기</h4>
    <p>정청 장서각 봉인 서가에 불이 나며 시작합니다. 불 속에서 건진 반쯤 탄 종이 한 장을 따라 일곱 세력의 수장을 찾아가고, 흰 밤이 걷히지 않는 옛 도읍 등도로 내려가 꺼진 등을 다시 밝힙니다.</p>
    <table class="guide-table"><tr><th>장</th><th>제목</th><th>레벨</th></tr>
      <tr><td>1장</td><td>불탄 서가</td><td>Lv45</td></tr>
      <tr><td>2장</td><td>검은 끈</td><td>Lv45</td></tr>
      <tr><td>3장</td><td>두 통의 서신</td><td>Lv45</td></tr>
      <tr><td>4장</td><td>다섯 갈래 길</td><td>Lv45</td></tr>
      <tr><td>5장</td><td>꺼진 관아</td><td>Lv45</td></tr>
      <tr><td>6장</td><td>바람 방향</td><td>Lv46</td></tr>
      <tr><td>7장</td><td>묻은 이름</td><td>Lv46</td></tr>
      <tr><td>8장</td><td>끊긴 기름</td><td>Lv47</td></tr>
      <tr><td>9장</td><td>달 반쪽</td><td>Lv47</td></tr>
      <tr><td>10장</td><td>마른 물길</td><td>Lv48</td></tr>
      <tr><td>11장</td><td>값을 치른 배</td><td>Lv48</td></tr>
      <tr><td>12장</td><td>잘못 읽은 별</td><td>Lv49</td></tr>
      <tr><td>13장</td><td>앉게</td><td>Lv49</td></tr>
      <tr><td>14장</td><td>첫 부름이</td><td>Lv49</td></tr>
      <tr><td>15장</td><td>검은 끈의 장</td><td>Lv50</td></tr>
      <tr><td>16장</td><td>맹약 마당</td><td>Lv50</td></tr>
      <tr><td>17장</td><td>명등</td><td>Lv50</td></tr></table>
    <ul>
      <li><b>열림</b>: 「묵적록」 5장을 마치면 Lv45부터 받습니다. 5장 첫 장면을 보고하면 등도 옛터가 열리고, 이야기가 나아갈 때마다 구역이 하나씩 지도에 나타납니다.</li>
      <li><b>우두머리</b>: 8장 「값귀」, 16장 「백야」(도움말 값귀·백야 항목)</li>
      <li><b>장 보상</b>: 3·6·9·12·15장 창고 +3칸</li>
    </ul>
    <h4>일지</h4>
    <ul>
      <li><b>주 이야기</b>: 위쪽 단추로 홍인사·요인록·묵적록·명등기·도해록·수결전을 고릅니다. 이야기마다 마친 장 수와 장 단추가 있고, 장을 누르면 그 장이 아래에 펼쳐집니다. 진행 중인 이야기가 먼저 열립니다.</li>
      <li><b>다시하기</b>: 마친 장과 퀘스트는 처음부터 다시 겪을 수 있습니다(「퀘스트」 항목).</li>
      <li><b>보조 퀘스트</b>: 분야별로 퀘스트를 거르고 정렬합니다. 마친 장면과 장 결말은 「다시 보기」로 다시 읽습니다.</li>
      <li><b>기록</b>: 지역별 답사도 · 처음 들어갈 때 본 지역 내력 · 지난 원정 · 도감을 봅니다.</li>
    </ul>`],
  ['quests', '퀘스트', `
    <ul>
      <li>현장 화면의 <b>퀘스트</b> 칸에 진행 중인 주 이야기·보조 퀘스트·세력 퀘스트가 한데 보입니다.
        <ul><li>접고 펼 수 있고, 지금 지역과 관계있는 것이 위로 올라옵니다.</li>
          <li>장면마다 할 일·넘길 물품·보고할 곳이 적혀 있습니다.</li>
          <li>대사 창은 「이전」·「다음」 단추(키보드 ← →)로 앞뒤 줄을 오갑니다.</li>
          <li>다 마치면 알림이 뜨고, 「보고하기」를 누르면 인물들과의 대화가 이어집니다.</li></ul></li>
      <li><b>갈래</b>: 퀘스트 이름 앞에 전투 · 채집 · 제작 · 조사 · 낚시 · 이야기가 붙습니다. 그 밖에 그 조사원만 받는 직업 퀘스트(직업마다 세 편 + 화덕골의 넷째 편 「두 갈래의 길」)와 소속 퀘스트(소속마다 하나)가 있습니다. 건넛누리에는 지역마다 보조 퀘스트가 있어, 그 지역에 처음 가는 도해록 장을 마치면 열립니다.</li>
      <li><b>보조 퀘스트</b>는 지역마다 두 개쯤 있습니다.
        <ul><li>일부는 주 이야기를 마친 뒤에 열려 그 뒷이야기를 들려줍니다.</li>
          <li>의뢰인이 있는 곳이나 할 일이 있는 지역에 가면 「퀘스트 지역」 안내가 뜹니다.</li>
          <li>지역을 정하지 않고 물품을 모으라는 할 일에는, 그 물품이 나는 곳으로 가는 바로 가기가 붙습니다.</li></ul></li>
      <li><b>할 일 세기</b>
        <ul><li>그 장면을 받은 뒤부터 셉니다. 도착은 이미 그곳에 있으면 마친 것으로 봅니다.</li>
          <li>「요괴 물리치기」·채집 할 일은 원정에서 이긴 싸움·채집도 셉니다. 원정은 돌아온 뒤에 셉니다.</li>
          <li>물품을 정한 채집·제작은 횟수가 아니라 얻은 개수로 셉니다. 「0/3개」·「0/3회」처럼 단위가 붙습니다.</li>
          <li>맡은 퀘스트의 처치 대상은 탐색에서 더 자주 마주치고, 모을 물품은 그 물품이 나는 채집터에서 더 잘 나옵니다.</li></ul></li>
      <li><b>맡은 일의 실마리</b>: 보조·세력 퀘스트에서 단서를 찾으라는 할 일을 맡고 있으면, 탐색에서 「맡은 일의 실마리」가 나옵니다. 주 이야기 단서가 먼저 나옵니다.</li>
      <li><b>보고</b>: 넘길 물품은 보고할 때 가방에서 나갑니다. 잠가 지키는 몫·장착 중인 마지막 하나는 넘기지 않습니다. 보상 물품이 가방에 들어갈 자리가 없거나 이동 중이면 보고할 수 없습니다.</li>
      <li><b>동시 진행</b>: ${esc(QUEST_CAP.tip({ max: GD.questCap?.max ?? 30 }))} 퀘스트 칸과 일지에 「${esc(QUEST_CAP.line({ n: 'n', max: GD.questCap?.max ?? 30 }))}」이 보이고, 가득 차면 진행 중인 것을 마치거나 포기해야 새로 받습니다.</li>
      <li><b>포기하기</b>: 보조 퀘스트는 일지 › 보조 퀘스트의 진행 중 카드에서 「포기하기」로 처음부터 다시 받을 수 있습니다. 이미 보상을 받은 장면은 다시 보고해도 보상이 없습니다.</li>
      <li><b>다시하기</b>: 마친 퀘스트(본편 장·보조·직업·소속)는 일지의 마친 카드에서 「다시하기」로 처음부터 다시 겪을 수 있습니다. ${esc(QUEST_REPLAY.ask)} 중간에 「다시하기 그만두기」를 해도 처음 마친 기록·칭호는 그대로이고, 이야기 단서·가설은 다시하지 않습니다.</li>
      <li>경험치는 퀘스트가 중심입니다. 사냥은 경험치가 낮고, 레벨보다 쉬운 곳일수록 더 줄어듭니다.</li>
      <li>${QUEST_XP}.</li>
    </ul>`],
  ['fights', '함께 싸우는 방식', `
    <p>여럿이 함께 싸우는 전투는 네 가지이고, 저마다 노리는 재미가 다릅니다. 자세한 규칙은 아래 각 항목에 있습니다.</p>
    <table class="guide-table"><tr><th>전투</th><th>어떤 싸움인가</th><th>쓰러지면</th></tr>
      <tr><td><b>파티 현장 토벌</b></td><td>탐색하다 만난 요괴를 「동료 부르기」로 파티원과 함께 칩니다. 정예·우두머리도 됩니다. 빠른 사람부터 차례로 칩니다. 혼자보다 쉽게 이기고, 보상은 각자 받습니다.</td><td><b>진짜 전투불능</b>입니다. 구조를 받아야 합니다.</td></tr>
      <tr><td><b>사슬 벗은 그림자</b></td><td>건넛누리의 「엉긴 너울」과 번갈아, 한국 시각 ${GD.shadow.from}~${GD.shadow.to} 사이에 한 지역에 나타나는 서버 전체의 필드 보스입니다. 체력이 아주 많아, 그 자리에 모인 조사원 모두가 2시간 동안 실시간으로 몰아칩니다. 행동은 1초 간격이고, 보스는 2초마다 움직입니다. 레벨과 상관없이 누구나, 늦게 와도 합류합니다. 어렵다기보다 회복약·영력약을 많이 먹는 싸움이고, 끝날 때까지 몇 번이고 다시 덤빌 수 있습니다.</td><td>체력 1로 1분 물러났다가 <b>쉬는 중</b>이 됩니다. 행동하면 다시 싸웁니다.</td></tr>
      <tr><td><b>구중 봉주 결전</b></td><td>이야기 10장의 마지막 싸움입니다. 혼자 또는 파티원 4명까지 20분 안에 체력 하나를 함께 깎습니다. 보스는 행동 수, 곧 차례에 맞춰 움직입니다. 체력 회복품은 한 싸움에 다섯 개까지입니다. 혼자 이기기는 열에 셋~넷, 둘이면 조합에 따라 열에 다섯~여덟로 맞췄습니다.</td><td>30초 물러났다가 쉬는 중이 됩니다. 행동하면 체력 30으로 돌아옵니다.</td></tr>
      <tr><td><b>귀허의 주인</b></td><td>「요인록」의 마지막 보스입니다. 5초 라운드마다 낌새를 읽고, 거기에 맞는 행동을 정확히 고르는 <b>명령 방식</b>입니다. 수법 라운드는 10초입니다. 쉬운 <b>이야기판</b>과 어려운 <b>깊은 귀허</b>가 있고, 깊은 귀허에서는 회복품을 한 싸움에 두 개까지만 씁니다. 묵적록의 먹그림자도 같은 방식입니다.</td><td>인원에 따라 몇 라운드 물러났다가 쉬는 중이 됩니다. 행동을 고르면 돌아옵니다.<br><b>혼자</b>(깊은 귀허): 쓰러짐 10번까지. 그다음에 쓰러지면 실패합니다. 이야기판은 제한이 없습니다.<br><b>둘 이상</b>: 모두가 물러나 있으면 실패합니다.</td></tr></table>
    <ul>
      <li>그림자·결전·귀허에서 「쉬는 중」에는 보스가 나를 노리지 않습니다. 물품으로 체력을 채운 뒤 돌아가세요.</li>
      <li>의무관의 [야전 소생]도 곧바로 싸움에 넣지 않고, 쉬는 중으로만 바꿔 줍니다.</li>
      <li>그림자·결전·귀허류 우두머리 싸움은 받는 피해 계산과 기여도 계산이 같습니다. 기여도는 공격·버팀·치유·북돋움 네 갈래 몫을 따로 재어 합칩니다(아래 「기여도와 기록판」). 한 사람을 노린 공격을 맞으면 자기 방어로 줄인 몫의 절반도 막아 준 피해로 셉니다.</li>
    </ul>`],
  ['pfight', '파티 현장 토벌', `
    <ul>
      <li><b>부르기</b>: 현장에서 요괴와 싸우는 중에 전투 행동 칸의 <b>「동료 부르기」</b>를 누르면, 같은 곳에 있는 파티원에게 60초 동안 합류 알림이 갑니다. 합류하면 탐색력 1을 씁니다.</li>
      <li>동료가 한 명 들어올 때마다 요괴 체력이 처음 체력의 70%만큼 늘어납니다. 4명까지 함께합니다.</li>
      <li>기다리지 않고 바로 시작할 수도 있고, 아무도 오지 않으면 혼자 싸웁니다.</li>
      <li><b>속도순 차례</b>
        <ul><li>라운드마다 빠른 사람부터 한 사람씩 차례가 옵니다. 속도는 민첩 + 감각÷2입니다.</li>
          <li>내 차례에 공격·직업 기술·방어·물품·달아나기 가운데 하나를 고르면 바로 풀립니다.</li>
          <li>세는 시계는 없지만, 30초 동안 고르지 않으면 방어로 넘어갑니다.</li></ul></li>
      <li><b>요괴의 반격</b>
        <ul><li>요괴는 라운드마다 이목이 높은 사람을 더 자주 노립니다.</li>
          <li><b>노린 사람의 차례 바로 뒤에</b> 그 한 명에게만 반격합니다. 노림받은 사람이 그 차례에 방어하면 막습니다.</li>
          <li>수법 예고·기술·탄약·내구도·흉한 상태는 혼자 토벌과 같습니다.</li></ul></li>
      <li>여기서 쓰러지면 혼자 토벌처럼 <b>실제 전투불능</b>이 되어 구조가 필요합니다. 합동 토벌처럼 물러났다 돌아오지 않습니다.</li>
      <li><b>보상</b>: 이기면 각자 혼자 토벌과 같은 보상을 받고, 전리품은 저마다 굴립니다. 경험치는 함께한 사람 한 명마다 +10%, 3명까지입니다.</li>
      <li>피해 기록판에 각자 준 피해·받은 피해·회복이 보입니다.</li>
    </ul>`],
  ['well', '깊은 우물', `${(() => { const W = WELL.rules || {}, m = Object.values(W.mechs || {}), t = Object.values(W.tools || {}), g = W.tangles || []; return `
    <p>밤울림골 마을 한가운데 마른 우물 밑으로 끝없이 내려가는 층이 있습니다. 무엇이 기다리는지는 내려가 보아야 압니다.</p>
    <ul><li>${esc(WELL.rule)}</li><li>${esc(WELL.saveOnly)}</li><li>${esc(WELL.restore)}</li>${WELL.stanceRule(k => JOBS[k]?.name || k) ? `<li>${esc(WELL.stanceRule(k => JOBS[k]?.name || k))}</li>` : ''}<li>${esc(WELL.mark)}</li><li>${esc(WELL.noLoot)}</li><li>${esc(WELL.turnHelp())}</li><li>${esc(WELL.rushHelp())}</li></ul>
    <h4>${esc(WELL.howHead)}</h4>
    <ul>${WELL.howTo().map(x => `<li>${esc(x)}</li>`).join('')}</ul>
    <h4>${esc(WELL.depthHead)}</h4>
    <ul>${(WELL.depthGuide || []).map(([a, b]) => `<li><b>${esc(a)}</b>: ${esc(b)}</li>`).join('')}</ul>
    <p>${esc(WELL.playtime)}</p>
    <h4>${esc(WELL.partyHead)}</h4>
    <ul>${(WELL.party || []).map(x => `<li>${esc(x)}</li>`).join('')}<li>${esc(WELL.deepStart)}</li></ul>
    <h4>쓰러짐과 벼림</h4>
    <ul><li>${esc(WELL.saveOnly)}</li>
      <li>쓰러졌다 일어나면 걸려 있던 우물 상태가 모두 풀리는 대신, 두 층 동안 「기가 꺾임」으로 힘이 빠집니다. 그사이 또 쓰러지면 「넋이 나감」으로 크게 꺾입니다.</li>
      <li>${esc(WELL.temper)}</li></ul>
    <p class="muted">${esc(WELL.noBook)}</p>
    <h4>우물 징표와 교환</h4>
    <ul><li><b>징표 얻기</b>: ${esc(WELL.token)}</li><li><b>교환</b>: ${esc(WELL.shopRule)} 교환은 우물 어귀 「우물 징표 교환」 칸에서 묶음(세트)마다 펼쳐 고르고, 바꾸기 전에 한 번 묻습니다.</li>
      <li><b>물빛 들이기</b>: 교환 칸 아래에서 가진 우물 옷과 물빛을 골라 「들이기」(징표 ${W.dye?.price ?? 0}개). 처음 옷은 그대로 두고 색이 다른 한 벌을 옷장에 더 받습니다.</li>
      <li><b>유물첩</b>: ${esc(WELL.relicBook)}</li><li><b>징표 주머니</b>: ${esc(WELL.pouch)} 캐릭터 › 상태 화면에 있습니다.</li>
      <li><b>깊이 기념</b>: ${WELL.firsts().map(f => esc(WELL.firstLine(f))).join(' · ')}</li></ul>
`; })()}`],
  ['bijang', '비장도와 비장고', `${(() => { const B = GD.bijang || {}, maps = B.maps || [], f = B.final || {}, t = B.titles || [1, 5, 20]; return `
    <p>명부 정리 전에 사람들이 이름을 지키려 재물과 함께 흙에 묻은 곳간을 비장고(祕藏庫), 그 자리를 그린 옛 그림을 비장도(祕藏圖)라 합니다.</p>
    <ul>
      <li><b>비장도</b>: ${maps.map(m => `${esc(m.name)}(Lv${m.lv}~)`).join(' · ')}. 거래할 수 있습니다. ${esc(BIJANG.hold)}</li>
      <li><b>얻기</b>: 명소가 열려 있는 동안 흙을 살피면 늘 나옵니다(명소마다 하루 한 번, 등급마다 한 장까지 지님).</li>
      <li><b>펼치기</b>: 가방에서 펼치면 <b>${B.open?.pct ?? 30}%</b> 확률로 비장고가 열려, 그 등급 레벨대의 바깥 지역 하나가(건넛누리 비장도는 건넛누리, 나머지는 본토 지역만) 펼친 사람의 지도에만 금빛 ✕로 드러납니다. 명장 탈의 「비장고가 열릴 확률」로 최대 ${B.open?.cap ?? 60}%까지 오릅니다. 열리지 않으면 비장도는 빈 그림으로 사라지고, 지도 틈에 끼어 있던 재료를 조금 챙깁니다. 펼친 지도는 거래할 수 없습니다.</li>
      <li><b>따라 파기</b>: 그 지역 현장의 「비장도 따라 파기」(탐색력 ${B.stamina ?? 1}). 비장고를 지키던 파수꾼이 일어나고, 같은 곳의 파티원은 ${B.gather_s ?? 60}초 안에 합류할 수 있습니다(${B.party_max ?? 4}명까지, 혼자도 됩니다). 싸움은 파티 현장 토벌과 같습니다. 첫 파수꾼에게 지면 비장도는 남아 다시 팔 수 있습니다. ${esc(BIJANG.guardRule)}</li>
      <li><b>상자</b>: 파수꾼을 쓰러뜨리면 함께 선 이 모두가 저마다 상자를 엽니다(전과 재료 한 가지 1~2개, 드물게 빛나는 알).</li>
      <li><b>숨은 문</b>: 상자 밑에서 숨은 문이 나올 수 있습니다(등급이 높을수록 잘 나옴). ${esc(BIJANG.rule)}</li>
      <li><b>방과 문</b>: 비장고는 방 ${B.rooms ?? 5}칸입니다. 방마다 문 셋 가운데 맞는 문 하나를 길잡이(비장도를 펼친 사람, 들지 못했으면 함께 든 사람)가 고릅니다. 맞으면 다음 방으로 가는데, 방마다 그 지역 우두머리가 파수꾼으로 막아섭니다. 파수꾼을 쓰러뜨리면 상자를 열고 다음 문을 고릅니다, 틀리면 비장고가 무너져 끝나지만 얻은 것은 모두 가집니다. 방에 들어서면 드물게 맞는 문 틈으로 먹빛 이름이 비칩니다.</li>
      <li><b>마지막 방</b>: 맨 끝 방도 파수꾼이 지킵니다. 쓰러뜨리면 함께 든 이 모두가 큰 몫을 받습니다(${(f.gil || []).map((g, i) => `${esc(maps[i]?.name || '')} ${g}전`).join(' · ')} ). 등급이 높을수록 나오는 물건이 좋아집니다. 낡은 비장도는 「…의 정」 재료·빛나는 알·빈 도안 조각·비장도 액자와 비장고 동무 네 종, 귀한 비장도는 「이름 서린」 재료·비장고 문 가구·옷 「비단 철릭」과 동무 여덟 종, 봉인된 비장도는 이름을 적은 함·「비단 철릭」과 이 등급에서만 만나는 동무 다섯 종까지 나오고, 건넛누리 비장도는 봉인된 비장도 몫에 「흐름 서린」 재료·흐름 맺힌 정이 더해집니다(가구 그리기 도안은 모든 등급). 봉인된·건넛누리 비장도는 두 가지를 받습니다. 마지막 방에 ${t.join('·')}번 닿으면 칭호(분류 「비장고」), 다섯 번이면 낙관 「藏」을 얻습니다.</li>
    </ul>`; })()}`],
  ['raid', '합동 토벌 · 결전 · 협동 기술', `
    <p><b>합동 토벌</b>은 여러 조사원이 요괴 하나의 체력을 함께 깎는 큰 싸움입니다.</p>
    <ul>
      <li>참가자는 1초에 한 번씩 공격·방어·물품·협동 기술 가운데 하나를 고릅니다.</li>
      <li>요괴는 행동한 사람에게 반격합니다. 사람이 많을수록 한 번 행동에 반격받을 확률은 줄어듭니다.</li>
      <li>요괴는 때때로 모두를 치거나, 사슬로 묶거나, 기운을 모읍니다. 체력이 70%·40% 아래로 내려가면 다음 단계로 거세집니다.</li>
      <li>싸우는 동안 가방·퀵슬롯 물품은 「물품」 행동으로만 씁니다.</li>
      <li>참가하지 않은 사람도 같은 화면에서 지켜볼 수 있습니다.</li>
    </ul>
    <h4>요괴의 박자</h4>
    <ul>
      <li><b>사슬 벗은 그림자</b>는 2초 박자로 움직여, 인원과 상관없이 같은 빠르기입니다.
        <ul><li>14초마다 모두를 칩니다.</li>
          <li>2단계부터 10초마다 사슬로 묶습니다.</li>
          <li>3단계부터 22초마다 기운을 모읍니다.</li></ul></li>
      <li><b>기운 모으기</b>는 <b>8초</b> 동안 이어지고, 화면에 남은 초와 줄어드는 막대가 보입니다.
        <ul><li>그사이 일정한 피해를 몰아치면 끊깁니다. 필요한 피해는 지난 2분 안에 행동한 참가자 공격력 합의 <b>${GD.shadow?.charge_mul ?? 5}배</b>, 최소 500입니다. 물러난 사람은 빼고 셉니다.</li>
          <li>못 끊으면 큰 한 방이 터집니다.</li>
          <li>「흐름 끊기」는 6초를 늦춥니다.</li></ul></li>
      <li><b>10장 결전</b>은 참가자 행동 수인 턴으로 셉니다.
        <ul><li>7턴마다 모두를 칩니다.</li>
          <li>2단계부터 5턴마다 사슬로 묶습니다.</li>
          <li>3단계부터 11턴마다 기운을 모읍니다. 끊으려면 최대 체력의 4%를 몰아쳐야 합니다.</li></ul></li>
    </ul>
    <h4>물러남과 자리 비움</h4>
    <ul>
      <li><b>물러남과 쉬는 중</b>
        <ul><li>쓰러지면 전투불능이 되지 않고 체력 1로 60초 물러납니다.</li>
          <li>60초가 지나도 <b>저절로 돌아가지 않고</b> 「쉬는 중」이 됩니다. 요괴가 노리지 않고, 모두에게 거는 효과에서도 빠집니다.</li>
          <li>준비되면 아무 행동이나 하면 다시 싸웁니다.</li>
          <li>물러나 있거나 쉬는 동안에는 가방·퀵슬롯 물품을 행동 간격 없이 씁니다. 써도 싸움에 돌아가지 않습니다.</li>
          <li>동료의 회복·소생 기술도 받습니다. 의무관의 「야전 소생」은 물러난 동료를 곧바로 쉬는 중으로 바꿔 줍니다.</li></ul></li>
      <li><b>자리 비움</b>
        <ul><li>토벌 지역을 떠나거나 이동·원정·전투불능이면 물러난 것으로 봅니다.</li>
          <li>쌓은 기여도는 그대로입니다.</li>
          <li>그 지역에 돌아오면 다시 합류하지 않고 이어서 싸웁니다. 현장 띠에서 「토벌로 돌아가기」를 묻습니다.</li></ul></li>
    </ul>
    <h4>10장 최종 결전 「구중 봉주」</h4>
    <ul>
      <li>10장을 마치면 구중 봉연에서 퀘스트 「구중 봉주」가 열립니다. Lv30부터입니다.</li>
      <li>「결전 시작」을 누르면 혼자, 또는 같은 곳의 파티원 4명까지와 들어갑니다. 파티원에게 합류 알림이 가고, 90초 뒤나 「지금 시작하기」를 누르면 시작합니다.</li>
      <li>요괴 체력은 인원에 따라 늘어납니다: 혼자 2.4 · 둘 3.3 · 셋 2.9 · 넷 3.3배(받는 피해는 인원이 적을수록 큰 몫이 한 사람에게 갑니다). 혼자는 열에 셋~넷, 둘은 조합에 따라 열에 다섯~여덟입니다.</li>
      <li><b>체력 회복품</b>은 한 싸움에 <b>다섯 개까지</b> 결전 화면의 「물품」으로 씁니다(가방·퀵슬롯에서는 못 씀). 영력·기력 회복품은 세지 않습니다.</li>
      <li>결전에서 <b>회복 기술</b>은 절반만 채웁니다. 술법 공격은 영력을 2만 씁니다(근접 기력과 같음).</li>
      <li>쓰러지면 30초 물러났다가 쉬는 중이 됩니다. 행동하면 체력 30으로 돌아옵니다.</li>
      <li>20분 안에 이겨야 합니다.</li>
      <li>받는 피해는 참가자 평균 레벨·전투력으로 모두 같게 정해집니다.</li>
      <li>모두 물러나 있으면 요괴가 체력을 1.5% 되찾습니다.</li>
      <li><b>포기하고 나오기</b>: 혼자면 바로 실패로 끝납니다. 함께면 60초 동안 모두가 동의해야 함께 물러납니다.</li>
      <li><b>보상</b>: 처음 이기면 400전 · 필요 경험치 0.5배 · 응축 영핵 3 · 천령 감로 2 · 봉연 파편 5. 다시 이기면 100전 · 봉연 파편 2.</li>
    </ul>
    <h4>동료 봇</h4>
    <ul><li>${esc(BOT.deep)}</li>
      <li>대기실의 「동료 봇과 함께 서기」에서 내 직업을 넣어 방패 ${BOT.comp.tank}·치유 ${BOT.comp.heal}·공격 ${BOT.comp.dps}이 되도록, 남은 ${BOT.max}자리에 설 동료를 역할마다 고릅니다. 봇의 레벨은 데려간 조사원과 같고, 그 레벨에서 갖출 수 있는 그 직업 장비 한 벌의 능력으로 싸웁니다.</li>
      <li>봇은 실제 조사원들이 싸운 기록대로 공격·버티기·협동 기술·회복품을 고르고, 수법은 대부분 제대로 처리하지만 가끔 사람처럼 놓칩니다. 같은 인원의 사람끼리보다 조금 더 어렵습니다.</li>
      <li>봇도 노림을 받고 쓰러지며, 회복품은 한 싸움에 둘까지 씁니다. 보상·기여도는 받지 않고, 처치 인정과 보상은 사람끼리 깬 것과 같습니다. 무용담에는 데려갈 수 없습니다.</li>
      <li>함께 서는 이: ${JOB_ORDER.filter(k => BOT.names[k]).map(k => `${esc(JOBS[k].name)} 「${esc(BOT.names[k])}」`).join(' · ')}</li></ul>
    <h4>혼자 도전할 때의 직업 보정</h4>
    <p>구중 봉주 결전에 혼자 들어가면 직업마다 보정이 붙습니다. 둘 이상이면 없습니다. 귀허의 주인·먹그림자 같은 깊은 판은 둘 이상(혼자라면 동료 봇과)이 함께 서므로 이 보정이 붙지 않습니다. 혼자 이길 확률이 직업마다 비슷하게(열에 셋~넷) 맞춘 값입니다.</p>
    <p><b>레벨 조율</b> — 구중 봉주 결전·깊은 판·무용담은 그 판의 입장 레벨보다 높으면 싸우는 동안 레벨로 받은 능력치만 입장 레벨에 맞춰 낮춥니다(싸움 화면 내 막대 아래 「레벨 조율 · Lv○○」). 장비·강화·기술은 그대로 둡니다. 보스 체력은 참가자마다 「입장 레벨에 맞는 장비를 갖춘 정도」까지만 세므로, 그보다 잘 갖춘 만큼 보스를 더 빨리 쓰러뜨립니다.</p>
    ${soloAidHtml()}
    <ul><li>직업의 힘(방어·공격·회복)은 현장·원정·보스 싸움 모두에서 같고, 혼자 보스와 싸울 때 남는 차이만 이 보정으로 메웁니다. 혼자일 때는 직업마다 주는 피해와 받는 피해를 함께 맞췄습니다(위 표).</li>
      <li>결전은 회복품을 다섯 개까지 쓰므로 회복·회피가 있는 직업이 혼자서도 강해, 그 점을 함께 따져 맞췄습니다.</li></ul>
    <h4>서버 보스 「사슬 벗은 그림자」</h4>
    <ul>
      <li><b>나타나는 때</b>: 건넛누리의 「엉긴 너울」과 번갈아 나옵니다. 한국 시각 ${GD.shadow.from}~${GD.shadow.to} 사이에 세상 어딘가에 나타납니다. 모임 30분 뒤 토벌이 열리고, 늦게 나타나면 토벌이 새벽 1시 반 무렵까지 이어질 수 있습니다.</li>
      <li><b>알림</b>: 전체 채팅 「그림자 소식」과 알림으로 옵니다.
        <ul><li>24시간 전: 후보 지역 셋</li>
          <li>12시간 전: 확정 지역</li>
          <li>6시간·3시간 전: 다시 알림</li></ul></li>
      <li><b>검은 낙인</b>: 약 ${(GD.shadow?.mk2?.brand?.every ?? 10) * 2}초마다 이목이 가장 높은 이에게 낙인을 새기고, ${GD.shadow?.mk2?.brand?.delay ?? 6}초 뒤 그때 이목이 가장 높은 이에게 반격의 ${GD.shadow?.mk2?.brand?.mul ?? 5}배짜리 한 방을 내리꽂습니다. 방어 태세면 크게 줄고, 같은 사람이 잇달아 받으면 한 번마다 ${Math.round((GD.shadow?.mk2?.brand?.streak ?? 0.5) * 100)}%씩 더 아픕니다(${GD.shadow?.mk2?.brand?.cap ?? 2}겹까지). 방패가 둘이면 철벽 수호·꺾이지 않는 몸으로 번갈아 끌어오세요. 낙인을 받아 낸 몫은 기여도의 버팀에 ${Math.round((GD.shadow?.mk2?.brand?.hold ?? 0.5) * 100)}%만 셉니다.</li>
      <li><b>그림자 손아귀</b>: 약 ${(GD.shadow?.mk2?.grip?.every ?? 8) * 2}초마다 이목이 낮은 이 하나를 움켜쥡니다. 떼어 낼 때까지 2초마다 체력 −${GD.shadow?.mk2?.grip?.dmg ?? 6}, 공격은 절반입니다. 호위 무사의 대신 막기·철벽 수호, 혈기사의 꺾이지 않는 몸, 의무관의 해독 침으로 떼어 냅니다(떼어 낸 몫은 막아 준 피해로 기여에 듦).</li>
      <li><b>번지는 묵흔</b>: 모두를 덮치는 공격을 맞으면 묵흔이 남아 ${(GD.shadow?.mk2?.ink?.beats ?? 3) * 2}초 동안 2초마다 체력 −${GD.shadow?.mk2?.ink?.dmg ?? 2}. 응급 처치·해독 침·회춘 진맥·진법가 방위 진·구궁 진·회복품으로 회복하면 바로 지워집니다(지워 준 몫은 회복으로 기여에 듦). 진법가 보호막도 묵흔을 먼저 받아 냅니다.</li>
      <li><b>반격</b>: 한 사람을 노리는 반격은 이목이 높은 이를 더 자주 노리고, 전보다 ${GD.shadow?.mk2?.counter_mul ?? 2}배 아픕니다.</li>
      <li><b>진행</b>: 나타나면 그 지역에 30분 동안 모인 뒤, 2시간 동안 토벌합니다.</li>
      <li><b>늦은 합류</b>: <b>토벌 도중에도 그 지역에 가면 바로 합류</b>할 수 있습니다. 늦게 합류하면 남은 시간만큼 그림자의 체력이 늘고, 기여도는 합류한 뒤부터 쌓입니다.</li>
      <li><b>퇴장</b>: 토벌 화면 위 「퇴장」으로 언제든 나올 수 있습니다. 그때까지 쌓은 기여도는 남아 <b>토벌이 끝날 때 그 몫만큼 보상</b>을 받습니다(기여 1% 이상). 나간 동안은 요괴가 노리지 않고 가방 물품도 씁니다. 「다시 참가」하면 그림자 체력을 더 늘리지 않고 쉬는 중으로 돌아옵니다. 모집 중의 퇴장은 신청을 거두는 것입니다.</li>
      <li>레벨과 상관없이 누구나 들 수 있습니다. 요괴는 지역 레벨 +3으로 치고, 기여도는 레벨로 깎지 않습니다. 레벨이 낮아도 성실하게 싸우면 기여 1등을 할 수 있습니다.</li>
      <li><b>네 구역</b>: ${SHADOW.zone}. ${SHADOW.swing}. ${SHADOW.brandZone}.</li>
      <li><b>세기</b>: ${SHADOW.hp}. ${SHADOW.hit}. ${SHADOW.charge}.</li>
      <li><b>놓쳤을 때</b>: ${SHADOW.miss}.</li>
    </ul>
    <h4>건넛누리 서버 보스 「${esc(NEOL.name)}」</h4>
    <ul>
      <li><b>정체</b>: 마른 해에 요기가 흐르지 못하고 한곳에 고여 굳은 거대한 덩이입니다. 이름도 바탕도 없어서, 쓰러뜨리는 것이 아니라 <b>흩어 보내면</b> 요기가 땅과 물로 돌아갑니다. 파도너울성 보조 퀘스트 「흩어 보내는 사람들」에서 처음 이야기를 듣습니다(참가 조건은 아님).</li>
      <li><b>나타나는 때</b>: ${esc(NEOL.when)}. 모임 30분 뒤 2시간 동안 흩어 보내고, 도중에도 그 지역에 가면 합류합니다. 알림은 전체 채팅 「${esc(NEOL.news)}」과 알림으로 그림자와 같은 때(24·12·6·3시간 전)에 옵니다.</li>
      <li><b>고임 무게</b>(방패의 일): ${esc(NEOL.weight)}. 방패 하나로는 버겁습니다 — 둘째 방패나 곁의 동료가 그 구역으로 모여 함께 지세요.</li>
      <li><b>마름</b>(치유의 일): ${esc(NEOL.dry)}. 체력 막대 위 금이 그 선입니다.</li>
      <li><b>고임 심</b>(공격의 일): ${esc(NEOL.core)}. 혼자 몰아쳐서는 트이지 않습니다.</li>
      <li><b>엇박 해일</b>(모두의 일): ${esc(NEOL.tide)}. 맵에 물이 올 구역과 남은 초가 뜨고, 띠에 「첫 물 · 동·남 구역 — 비키세요」처럼 크게 뜹니다.</li>
      <li><b>놓쳤을 때</b>: ${esc(NEOL.miss)}.</li>
      <li><b>네 구역</b>: ${esc(SHADOW.zone)}. 너울에는 크게 휘두르기의 정면 구역이 없습니다.</li>
      <li>그림자의 반격·크게 휘두르기·사슬·기운 모으기도 그대로 섞여 나옵니다. 받는 피해·기여도·물러남·퇴장은 그림자와 같습니다.</li>
      <li><b>흩어 보낸 뒤</b>: 이기면 ${esc(NEOL.win)}. 지면 ${esc(NEOL.fail)}. 다음 ${esc(NEOL.short)}까지 이어지고, 이웃은 같은 땅 안에서만 셉니다.</li>
      <li><b>보상</b>: 그림자처럼 기여도 1% 이상이면 받습니다. 전·경험치는 그림자와 같은 식이고, 재료 「흩은 너울 방울」(거래 가능)이 기여에 따라 나옵니다. 9단계 너울 노리개·호패·탈(Lv53, 거래 불가)은 이길 때 확률로 나오거나, 흩은 너울 방울 12개와 흐름 맺힌 정 2개로 달맞이성에서 만듭니다.</li>
    </ul>
    <h4>기여도와 기록판</h4>
    <ul>
      <li><b>기여도</b>: 합동 토벌·결전·귀허의 주인·파티 토벌이 모두 같은 셈법을 씁니다. 네 갈래에서 각자 차지한 몫을 따로 재어 합칩니다.
        <ul><li><b>공격</b>(가장 큼): 준 피해. 실제로 깎은 피해도 조금 보지만, 대부분은 <b>내 공격력으로 얼마나 성실히 쳤나</b>로 셉니다. 레벨·장비가 앞선 사람은 같은 노력이면 조금 앞서고, 덜 싸우면 뒤집힙니다.</li>
          <li><b>버팀</b>: 나를 노린 공격을 받아 낸 피해와 동료 대신 막아 준 피해(결계 · 연막 · 대신 막기 · 퇴마 결계, 봉인 사슬과 흐름 끊기로 요괴가 놓친 반격, 철벽 수호 등), 혈기사가 피흡으로 버틴 체력. 모두가 함께 맞는 광역은 셈하지 않습니다.</li>
          <li><b>치유</b>: 동료를 회복시킨 양. 자기 회복은 셈하지 않습니다.</li>
          <li><b>북돋움</b>: 내 기술로 늘어난 동료의 피해와 채워 준 영력. 그 몫은 때린 사람이 아니라 기술을 건 사람에게 갑니다.</li></ul></li>
      <li>갈래 무게는 대략 ${CONTRIB.weights}입니다. ${CONTRIB.deal}.${CONTRIB.guard ? ` ${CONTRIB.guard}.` : ''}${CONTRIB.hit1 ? ` ${CONTRIB.hit1}.` : ''}${CONTRIB.leech ? ` ${CONTRIB.leech}.` : ''}${CONTRIB.act ? ` ${CONTRIB.act}.` : ''}</li>
      <li>요괴가 거의 아프게 치지 않은 싸움에서는 버팀·치유 갈래가 작게, 많이 친 싸움에서는 크게 셈합니다. 북돋움도 동료가 실제로 친 만큼만 셉니다. 그래서 방패·의무관도 제 몫을 다하면 기여 1등을 할 수 있습니다.</li>
      <li>「내 기여」와 피해 기록판의 「기여」 칸에 보입니다.</li>
      <li><b>피해 기록판</b>: 합동 토벌·파티 토벌·귀허의 주인 화면에서 참가자마다 준 피해·받은 피해·회복을 수치·몫·막대로 봅니다. 갈래 단추로 정렬하고, 휴대폰은 오른쪽 끝 손잡이로 펼칩니다.</li>
    </ul>
    <h4>보상과 잠김</h4>
    <ul>
      <li><b>보상</b>: 기여도 1% 이상이면 받습니다.
        <ul><li>전·경험치·봉연 파편은 기여도에 따라 정해집니다. ${SHADOW.stay}. 끝무렵에 들어오면 기본 몫이 그만큼 줄어듭니다.</li>
          <li>회복약·강화 재료·토벌 전용 장비는 확률로 나옵니다. 토벌 장비는 노리개·호신부·탈이고, 5단계이며 거래할 수 없습니다.</li>
          <li>지면 작은 위로 보상만 받습니다.</li></ul></li>
      <li><b>봉연에 잠김</b>: 사슬 벗은 그림자를 막지 못하면, 다음 회차까지 출현 지역이 잠깁니다. 다음 그림자를 물리치면 풀립니다. 지도와 현장 띠에 「봉연에 잠김」이 보입니다.</li>
    </ul>
    <table class="guide-table"><tr><th>곳</th><th>잠김 효과</th></tr>
      <tr><td>출현 지역</td><td>침식 +30% · 요괴 조우 +10% · 채집량 −25% · 받는 피해 +10%. 채집·원정은 됩니다.</td></tr>
      <tr><td>바로 이웃한 지역</td><td>침식 +30% · 조우 +10%</td></tr>
      <tr><td>그 이웃</td><td>침식 +10% · 조우 +5%</td></tr></table>
    <h4>협동 기술</h4>
    <ul>
      <li>캐릭터 › 기술 아래에 있습니다. 직업마다 네 가지가 전투 숙련 ${coopRanks()}단계에서 열립니다.</li>
    </ul>
    ${coopTableHtml()}
    <ul>
      <li>합동 토벌·결전·귀허의 주인·먹그림자에서 행동으로 고릅니다. 영력이 들고, 다시 쓰기까지 시간이 있습니다.</li>
      <li>동료에게 거는 기술은 참가자 이름을 눌러 대상을 고릅니다.</li>
      <li>${COOP_RULE.strike}. ${COOP_RULE.sure}.</li>
      <li>${COOP_RULE.all}.</li>
      <li>${COOP_RULE.expose}.</li>
      <li>기술·효과 아이콘에 마우스를 올리거나 누르면 짧은 설명이 뜹니다.</li>
      <li>파티 원정(함께 떠난 원정)의 합동 전투에서는 열린 기술이 확률로 저절로 나옵니다.</li>
      <li>관련 칭호는 분류 「토벌」에 ${GD.titles.cat['토벌']}가지 있습니다. 참가·승리 횟수·최다 기여·치료·협동·결전 등이고, 일부는 숨김입니다.</li>
    </ul>`],
  ['gwiheo', '귀허도와 「요인록」', `
    <p>10장 「구중 봉연」을 마치면 구중 봉연 아래 검은 물길 너머로 <b>귀허도</b>가 지도에 나타납니다. 그 전에는 지도에 보이지 않고 갈 수도 없습니다.</p>
    <h4>섬의 지역</h4>
    <ul>
      <li>반요촌 안전지대 · 잿빛 갈대숲 Lv30 · 거꾸로 선 사당 Lv33 · 달 없는 저잣거리 Lv36 · 귀허 Lv38</li>
      <li>모두 위험도가 높고, 섬에서는 <b>침식이 바깥보다 60% 빨리</b> 쌓입니다.</li>
      <li>대신 섬에 있는 동안은 <b>요화에 새로 걸리지 않고</b>, 이미 걸린 요화도 다음 단계로 넘어가지 않습니다.</li>
    </ul>
    <h4>요기 순응</h4>
    <p>섬에서는 침식이 늘 높을 수밖에 없어, <b>침식으로 공격력이 줄지 않고</b> 다른 불이익도 절반입니다.</p>
    <table class="guide-table"><tr><th>단계</th><th>섬에서의 효과</th></tr>
      <tr><td>주의 30</td><td>회복량 −8%</td></tr>
      <tr><td>위험 55</td><td>회복량 −12% · 받는 피해 +5%, 대신 <b>주는 피해 +4%</b></td></tr>
      <tr><td>붕괴 직전 80</td><td>회복량 −18% · 받는 피해 +10% · 요괴 조우 +10%, 대신 <b>주는 피해 +8%</b>. 바깥에서는 −10%입니다.</td></tr></table>
    <ul>
      <li>바깥과 같은 것: 희귀품·단서 덤 · 위험 단계부터 행동마다 정신 −1 · 100에 닿으면 정신 0 · 정신이 낮을 때의 공격력 감소</li>
    </ul>
    <h4>반요촌</h4>
    <ul>
      <li><b>상점</b>: 품목이 적고 비싸며, 사람마다 품목별로 하루에 살 수 있는 개수가 정해져 있습니다.</li>
      <li><b>되팔기</b>: 절반 값이고, 24시간 판매 수익 한도도 절반입니다.</li>
      <li><b>대장간</b>: 수리비 세 배. 강화 재료는 월철 주괴·정련 숯만 팝니다.</li>
      <li>거래소·창고·마구간이 없습니다. 반요촌에서 만들거나 강화할 때는 창고 재료를 쓰지 않습니다.</li>
      <li><b>여기서만 파는 것</b>: 반요 고약 체력 70·정신 15 · 망각 향 침식 −30·정신 20</li>
    </ul>
    <h4>섬의 장비와 「요인록」</h4>
    <ul>
      <li>섬 재료 8가지로 <b>6단계 장비</b>(직업마다 무기 두 갈래·방어구·장신구·생활 도구)를 반요촌에서 만듭니다. 장착은 Lv32부터입니다.</li>
      <li>6단계 장비는 섬 요괴에게서도 아주 드물게 떨어집니다. 섬 토벌의 희귀 전리품은 반요 비늘입니다.</li>
      <li><b>「요인록」</b>: 일지 › 주 이야기의 「요인록」 단추에 다섯 장이 차례로 열립니다. Lv30·32·34·36·38이고, 1장은 반요촌에서 시작합니다.</li>
    </ul>
    <h4>귀허의 주인 · 「요인록」 5장</h4>
    ${(() => { const G = GD.boss?.gwiheo || {}, st = G.story || {}, md = G.modes || {}; return `<table class="guide-table"><tr><th>판</th><th>규칙</th></tr>
      <tr><td>${esc(md.story || '이야기판')}</td><td>누구든 깰 수 있는 쉬운 판입니다. 혼자면 마감이 없고(여럿이면 ${st.round_s}초 안에 안 고른 사람은 방어), 회복품도 마음껏 씁니다. 수법은 ${(st.phases || []).map(x => `「${esc(x)}」`).join(' · ')} — 낌새 문구가 할 일을 그대로 알려 줍니다. 밀려나도 잃는 것이 없고, 처음 쓰러뜨리면 ${(st.first?.gil || 0).toLocaleString()}전. 「요인록」 5장은 이 판으로도 이어집니다(처치 보상·칭호·꾸미기·하루 처치는 ${esc(md.hard || '어려움')}만).</td></tr>
      <tr><td>${esc(md.hard || '어려움')}</td><td>아래 규칙·수치는 모두 이 판 기준입니다.</td></tr></table>`; })()}
    <ul>
      <li><b>들어가기</b>
        <ul><li>「요인록」 4장을 마치고 Lv38이 되면, 귀허의 현장에서 「귀허의 주인」 칸으로 들어갑니다.</li>
          <li>같은 곳의 파티원 4명까지 60초 동안 모읍니다. 4명을 권합니다. ${esc(BOT.deep)}</li>
          <li>입장 물품은 필요 없습니다.</li>
          <li>단계가 넷이고, 15분 안에 쓰러뜨려야 합니다.</li></ul></li>
      <li><b>라운드</b>
        <ul><li>라운드마다 행동 하나를 고릅니다: 공격 · 방어 · 버티기 · 물품 · 협동 기술. 수법이 나오면 그 라운드에만 이름 부르기·사슬 끊기도 고를 수 있습니다.</li>
          <li>보통 5초, 수법이 나오면 10초 안에 고르지 않으면 방어합니다. 모두 고르면 바로 다음 라운드로 갑니다.</li>
          <li>「버티기」는 몸을 낮춰 막기만 합니다. 쏟아지는 물살·소용돌이에는 방어보다 강합니다.</li>
          <li>모두를 치는 물살은 정해진 라운드에 미리 알립니다. 라운드 띠의 낌새 문구가 다음 수를 넌지시 알려 줍니다. 「기를 모으기 시작했다」 같은 문구입니다.</li></ul></li>
      <li><b>물품</b>: 체력 회복품을 <b>한 싸움에 두 개까지</b> 행동으로 씁니다. 나 또는 고른 동료에게 씁니다. ${(GD.battleItems?.gw?.items || []).map(itemName).join(' · ')}이 됩니다.</li>
      <li><b>물러남과 쉬는 중</b>
        <ul><li>쓰러지면 잠시 물러납니다. 둘 2 · 셋 4 · 넷 5라운드입니다(이야기판을 혼자 설 때는 1라운드).</li>
          <li>물러남이 끝나거나 「야전 소생」을 받으면 체력 30으로 <b>쉬는 중</b>이 됩니다.</li>
          <li>쉬는 동안은 주인이 노리지 않고, 모두에게 거는 효과·수법·라운드 기다림에서 빠집니다. 한 사람에게 거는 회복은 받습니다.</li>
          <li>저절로 돌아가지 않으니, 준비되면 행동을 골라 돌아가세요.</li>
          <li>함께 선 사람이 모두 물러나면 실패합니다. 쉬는 사람은 세지 않습니다.</li></ul></li>
      <li><b>인원 맞춤</b>
        <ul><li>주인의 손아귀, 곧 반격은 인원에 맞춰 늘어납니다. 셋이면 라운드를 번갈아 하나·둘, 넷이면 둘을 노리고, 같은 사람을 두 번 노리지 않습니다.</li>
          <li>주인의 체력과 공격은 인원에 맞춰 달라집니다: 둘 체력 1.7배·공격 1.4배 · 셋 0.8배 · 넷 0.85배. 깊은 귀허는 둘 이상이 함께 서고, 혼자라면 대기실에서 동료 봇 셋을 데리고 넷이서 섭니다.</li>
          <li>귀허의 물살 속에서는 의무관의 회복 기술이 0.65배만 채웁니다.</li>
          <li>술법 무기를 든 사람은 회피가 15 오릅니다.</li>
          <li>공략을 알면 넷은 거의 이기고, 둘은 절반쯤 이기도록 맞췄습니다. 동료 봇과 넷이면 사람 넷보다 조금 어렵습니다.</li></ul></li>
      <li><b>협동 기술</b>은 그림자 토벌과 같습니다. 영력이 들고, 다시 쓰기는 라운드로 셉니다. 주인의 수법과 맞물리는 기술이 있지만, 어떻게 막는지는 쓰러뜨린 사람만 볼 수 있습니다.</li>
      <li>끝난 싸움은 대기실의 「지난 도전 기록 보기」로 라운드별로 되짚어 볼 수 있습니다.</li>
      <li><b>지면</b>: 장착 장비가 10% 닳고 침식이 10 오르지만, 바로 다시 도전할 수 있습니다. 경험치·물품은 잃지 않습니다.</li>
      <li><b>이기면</b>: ${esc(GW_DAILY)}
        <ul><li>처음: 1,500전 · 경험치 · 탈것 「달 없는 배」 · 이름 색 「귀허청」</li>
          <li>그 뒤: 120전과 적은 경험치</li>
          <li>처치 횟수에 따라 분류 「외전」 칭호 · 테두리 · 바탕 무늬 · 낙관을 받습니다.</li></ul></li>
    </ul>`],
  ['party', '동료와 파티', `
    <h4>친구와 차단</h4>
    <ul>
      <li><b>친구</b>: 조사원 카드에서 신청하고, 상대가 받으면 맺어집니다. 친구는 50명까지, 기다리는 신청은 20건까지입니다. 동료 화면에서 친구마다 있는 곳·상황·최근 활동을 봅니다.</li>
      <li><b>차단</b>: 조사원 카드에서 합니다. 차단하면 친구가 끊기고, 그 사람의 귓속말·친구 신청·파티 초대·직접 거래가 막히며, 채팅에서도 그 사람의 말이 숨겨집니다.</li>
    </ul>
    <h4>파티</h4>
    <ul>
      <li>위의 동료 단추에서 파티를 만들고 같은 지역의 조사원을 초대합니다. 파티 이름은 필요 없습니다.</li>
      <li>파티원은 동승·파티 채팅·전리품 분배를 함께 씁니다. 분배는 기여도순·지정순·균등 가운데 고릅니다.</li>
      <li>파티 없이도 모든 핵심 콘텐츠를 진행할 수 있습니다.</li>
      <li>동료 초대·거래 제안·원정 귀환은 화면 위에 바로 떠서 그 자리에서 답합니다.</li>
      <li><b>동승</b>: 파티원끼리만 한 탈것에 함께 탈 수 있고, 정원·탈것 조건을 확인합니다. 이웃 지역뿐 아니라 여러 구간 떨어진 곳도 함께 갑니다 — 파티원 누구나 지도에서 목적지를 고르고 요청할 수 있고, 길과 시간은 요청한 사람의 탈것 기준이며 둘 다 들어갈 수 있는 지역(레벨·열린 영역)만 지납니다. 받은 사람이 ${GD.ride?.wait_s ?? 60}초 안에 수락하면 함께 출발해 같은 때 도착하고(지나면 요청이 사라짐), 보낸 요청이 답을 기다리는 동안에는 새 요청을 보낼 수 없습니다. 한 사람에게 요청이 겹치면 나중에 들어온 것만 남고 앞 요청을 보낸 사람에게 알림이 갑니다. 「모두에게 동승 요청」은 같은 곳의 파티원 모두에게 한 번에 보내고(탈것 정원 안에서만), 모두 답하거나 ${GD.ride?.wait_s ?? 60}초가 지나면 수락한 사람이 함께 출발합니다 — 요청한 사람은 「지금 출발」로 먼저 떠날 수 있고, 출발할 때 조건이 맞지 않는 사람은 빠집니다. 함께 떠난 뒤에는 각자 따로 취소할 수 있습니다. 준비금은 함께 가는 사람 모두 구간마다 5전, 노정패가 모자라면 함께 떠날 수 없습니다. 전투·자율 활동 중인 사람은 동승할 수 없습니다.</li>
      <li><b>구조</b>: 쓰러진 동료나 같은 지역 조사원을 「구조」할 수 있습니다. 누군가 쓰러지면 전체 채팅에 구조 알림이 올라옵니다. 그 사람이 다시 일어나면 초록 줄로 「다시 일어났습니다」가 올라오니 헛걸음하지 않아도 됩니다.</li>
      <li><b>현장의 파티 칸</b>
        <ul><li>동료마다 있는 곳·상황·체력·정신·영력(기력)·침식과 세력 색이 보입니다. 상황은 원정 남은 시간·전투·전투불능 등입니다.</li>
          <li>같은 곳의 쓰러진 동료는 그 자리에서 구조하고, 「돌보기」로 약·부적·영력 회복약을 써 줍니다.</li></ul></li>
      <li><b>같은 곳의 동료</b>: 전투불능이 아닌 동료 한 명마다 받는 피해 −3%, 세 명까지입니다. 함께 있으면 회복량 +4%입니다.
        <ul><li>같은 세력·동맹 세력 동료와 함께: 단서 +5% · 희귀품 +2%</li>
          <li>적대 세력 동료와 함께: 정신 손실 +5%</li></ul></li>
    </ul>
    <h4>파티 원정</h4>
    <ul>
      <li><b>제안</b>: 파티장이 원정 창에서 원정지·기간·태세를 고르고 「같은 곳의 동료와 함께 출발 제안」을 누르면, 같은 곳에서 떠날 수 있는 동료에게 제안이 갑니다. 제안은 3분 동안 유효합니다.</li>
      <li><b>출발</b>: 동료가 「함께 가기」를 누르고 모두 답한 순간 <b>모두 같은 시각에 출발해 같은 시각에 돌아옵니다</b>.
        <ul><li>둘이면 동료가 수락해야만 출발합니다.</li>
          <li>셋 이상이면 거절·무응답을 빼고 출발합니다.</li>
          <li>파티장은 「지금 출발」로 기다리지 않고 떠나거나, 제안을 거둘 수 있습니다.</li></ul></li>
      <li><b>합동 전투</b>: ${PARTY_EXP.who}끼리 ${PARTY_EXP.fight}. 승률은 함께 싸우는 사람들의 평균 전투력·방어로 정합니다. ${PARTY_EXP.flee}.</li>
      <li><b>함께한 덤</b>: ${PARTY_EXP.bonus}. 각자 따로 떠난 원정에는 없습니다.</li>
      <li>일찍 귀환은 각자 할 수 있습니다.</li>
    </ul>
    <h4>비무(比武)</h4>
    <ul>
      <li>같은 곳에 있는 조사원의 카드에서 「비무 신청」을 누릅니다. 상대가 5분 안에 받으면 그 자리에서 겨룹니다.</li>
      <li>야행 비무회와 같은 계산으로 겨룹니다(기세·레벨 보정·직업 보정·조련사 동무). 작전은 정하지 않고, 균형 태세로 몰릴 때(기세 ${Math.round((GD.tourney?.skill_at?.mid ?? 0.6) * 100)}% 아래) 직업 기술을 한 번 쓰며 회복품은 쓰지 않습니다.</li>
      <li>목숨을 걸지 않는 겨루기라 체력·물품·전·경험치는 줄지도 늘지도 않습니다.</li>
      <li>같은 상대와는 3분에 한 번입니다. 결과는 한 줄씩 펼쳐집니다.</li>
      <li>같은 곳에 있던 조사원은 비무를 관전할 수 있습니다. 비무가 벌어지면 알림이 가고(설정 › 알림 「비무 관전」에서 끔), 현장 띠의 「비무 n판 · 관전」에서 ${SPAR_WATCH.keepMin}분 동안 여러 판을 골라 봅니다. 두 사람은 관전을 막을 수 없습니다.</li>
    </ul>`],
  ['idle', '자율 활동', `
    <p>캐릭터 › 자율에서 활동을 맡겨 둡니다. 접속하지 않아도 진행되고, 끝나면 직접 보상을 받습니다.</p>
    <table class="guide-table"><tr><th>활동</th><th>오르는 것</th></tr>
      <tr><td><b>수련</b></td><td>전투 숙련 · 직업 계열 기술</td></tr>
      <tr><td><b>조사</b></td><td>조사 숙련 · 탐사 기술</td></tr>
      <tr><td><b>정비</b></td><td>제작 숙련 · 생활 전문화 제작 분야의 기술</td></tr>
      <tr><td><b>휴식</b></td><td>체력 · 정신 · 영력 회복</td></tr></table>
    <p class="muted small">수련·정비는 카드에서 올릴 기술을 고를 수 있습니다(수련: 직업 계열·막기·응급 처치·분석 / 정비: 제작 분야 여덟). 고르지 않으면 직업 계열·생활 전문화 분야가 오릅니다.</p>
    <ul>
      <li>시간은 ${durList(IDLE_MINUTES)} 가운데 고릅니다. 시간 단추마다 받을 것이 미리 보입니다.</li>
      <li><b>보상</b>은 시간에 비례합니다.
        <ul><li>고른 기술(숙련) 경험은 시간당 ${GD.idle?.skill_h ?? 20}, 휴식의 체력·정신·영력 회복은 시간당 ${GD.idle?.rest_h ?? 10}입니다.</li>
          <li>경험치는 같은 레벨에서 원정 1시간에 받는 경험치(덤 빼고)의 수련 ${IDLE_PCT.training}% · 조사 ${IDLE_PCT.research}% · 정비 ${IDLE_PCT.maintenance}% · 휴식 ${IDLE_PCT.rest}%를 시간만큼 받습니다. 원정보다 훨씬 적어, 자율만으로 크게 자라지는 않습니다. 최고 레벨이면 경험치가 없습니다.</li>
          <li>끝나기 전에 「그만두기」를 누르면 지난 시간만큼만 받습니다.</li></ul></li>
      <li><b>자율 활동 중에 못 하는 것</b>: 이동 · 탐색 · 전투 · 채집 · 낚시 · 휴식 · 제작 · 분해 · 강화 · 수리 · 상점 · 거래소 · 직접 거래 · 원정 · 구조 · 의뢰 같은 현장 행동, 그리고 퀘스트 받기·보고 · 세력 일 · 창고 · 물품 사용처럼 그 자리에서 하는 일(이동·원정 중과 같습니다)</li>
      <li><b>자율 활동 중에도 되는 것</b>: 능력치 · 칭호 · 꾸미기 · 채팅 · 장비 바꾸기 · 전리품 분배</li>
      <li>자율 활동과 원정은 동시에 할 수 없고, 자율 활동 중에는 동승할 수 없습니다.</li>
      <li>현장의 <b>자율 휴식</b> 칸을 누르면 캐릭터 › 자율의 휴식으로 바로 갑니다. 안전지대에서도 같은 이름의 칸이 있습니다. 자리를 비울 때 눌러 두세요.</li>
    </ul>`],
  ['chat', '채팅', `
    <ul>
      <li><b>갈래</b>: 전체 · 지역 · 세력 · 파티 · 모임
        <ul><li>전체는 모든 조사원이 봅니다. 도배를 막으려고 2초에 한 번까지 보냅니다.</li>
          <li>지역은 같은 지역, 세력은 같은 대세력끼리 봅니다.</li>
          <li>별도의 방을 만들 필요가 없습니다.</li></ul></li>
      <li>다른 칸을 보는 동안 새 말이 오면 그 칸에 빨간 점이 찍힙니다. 목록을 맨 위로 올리면 더 이전 말을 읽어 옵니다.</li>
      <li><b>귓속말</b>은 채팅과 따로, 위쪽 귓속말 단추로 여는 창에서 상대별로 나눠 주고받습니다. 안 읽은 귓속말이 있으면 단추에 빨간 점이 찍힙니다. 어느 기기에서나 같습니다.</li>
      <li><b>모임</b>은 세력·지역·파티와 상관없이 마음 맞는 조사원끼리 꾸리는 채팅방입니다.
        <ul><li>동료 화면의 「모임」 칸에서 만듭니다. Lv.5부터입니다.</li>
          <li>조사원 카드의 [모임에 초대]로 부르고, 초대는 24시간 안에 수락해야 합니다.</li>
          <li>모임장인 모임은 2개, 든 모임은 만든 것을 포함해 5개, 모임마다 정원은 20명까지입니다.</li>
          <li>직위는 모임장 · 총무 · 모임원입니다. 총무는 3명까지입니다.</li>
          <li>모임장은 총무를 정하고, 모임장을 넘기거나 해산할 수 있습니다. 총무는 초대하고 모임원을 내보낼 수 있습니다.</li>
          <li>채팅의 「모임」 칸은 모임에 든 사람에게만 보입니다. 여기서 볼 모임을 고릅니다.</li>
          <li>모임 › 관리에서 모임마다 내 화면의 채팅 색을 정할 수 있어 섞이지 않습니다.</li></ul></li>
      <li><b>이름 색</b>과 특별 이름 색은 「칭호와 이름 색」 항목을 보세요.</li>
      <li>채팅에서 내 캐릭터 이름이 @이름으로 불리면 알림음이 울립니다.</li>
      <li>채팅·귓속말·모임·파티 대화는 <b>2일</b> 동안 남고, 그 뒤에는 지워집니다.</li>
    </ul>`],
  ['mentor', '선배와 새내기', `
    <p>레벨이 ${MENTOR.gap} 이상 차이 나는 파티원과 같은 곳에서 함께하면 새내기는 경험치 덤을 받고, 선배는 「챙김」을 쌓습니다. 동료 화면 「선배와 새내기」에서 봅니다.</p>
    <h4>셈하는 것</h4>
    <ul>
      <li><b>함께 토벌</b>: 파티 현장 토벌에서 둘 다 끝까지 서서 이기면 새내기 경험치 +${MENTOR.kinds?.pfight?.pct ?? 25}%, 선배 챙김 ${MENTOR.kinds?.pfight?.merit ?? 2}.</li>
      <li><b>곁에서 토벌</b>: 새내기가 혼자 토벌로 이기고, 같은 곳의 선배가 ${MENTOR.near_min}분 안에 무엇이든 움직였으면 +${MENTOR.kinds?.win?.pct ?? 15}%, 챙김 ${MENTOR.kinds?.win?.merit ?? 1}.</li>
      <li><b>파티 원정</b>: 「파티 원정」으로 함께 떠나 완주하면 완주 경험치 +${MENTOR.kinds?.exp?.pct ?? 25}%, 챙김은 보낸 시간에 따라 ${(MENTOR.kinds?.exp?.merit || []).map(([m, n]) => `${m >= 60 ? m / 60 + '시간' : m + '분'} ${n}`).join('·')}.</li>
      <li><b>퀘스트</b>: 할 일이 있는 장면을 보고할 때 같은 곳에 선배가 있으면 그 장면 경험치 +${MENTOR.kinds?.quest?.pct ?? 25}%, 챙김 ${MENTOR.kinds?.quest?.merit ?? 2}.</li>
      <li>셈하지 않는 것: ${(MENTOR.skip || []).join('·')}.</li>
      <li>같은 파티·같은 곳이어야 하고, 쓰러졌거나 이동 중이면 셈하지 않습니다. 운영진은 셈하지 않습니다.</li>
      <li>하루 챙김은 ${MENTOR.day_cap}(같은 새내기에게서 ${MENTOR.pair_cap})까지, 새내기 덤은 하루 그 레벨 필요 경험치의 ${MENTOR.xp_day}%까지입니다. 덤은 아래 「성장 덤」과 더해지고 상한이 있습니다.</li>
    </ul>
    <h4>선배 찾기</h4>
    <ul>
      <li>「선배를 찾아요」(새내기)·「같이 가요」(선배) 글을 한 사람 하나, ${MENTOR.post?.hours || 2}시간 동안 올립니다. 나와 레벨이 ${MENTOR.gap} 이상 차이 나는 반대편 글만 보입니다.</li>
      <li>하루 처음 올릴 때 전체 채팅 「선배 소식」에 한 줄 알립니다. 글에서 바로 파티 초대·귓속말을 보냅니다.</li>
      <li>현장 파티 칸에서 같은 곳의 선배·새내기 옆에 「선배 덤」·「챙김」이 붙습니다.</li>
    </ul>
    <h4>챙김 쓰기</h4>
    <ul>${(MENTOR.shop || []).map(x => `<li><b>${esc(x.name)}</b> ${x.price} — ${esc(x.desc || '')}</li>`).join('')}</ul>
    <p class="muted small">모두 거래할 수 없고 능력치 효과가 없습니다. 칭호는 분류 「선배와 새내기」에 있습니다(챙김 누계·함께한 새내기 수·덤을 받은 횟수).</p>
    <h4>익명 후원 · 등롱 꾸러미</h4>
    <p>${esc(MENTOR.gift.note)} 동료 화면 「선배와 새내기」의 「꾸러미 보내기」에서 삽니다. 새내기도 살 수 있습니다.</p>
    <table class="guide-table"><tr><th>꾸러미</th><th>값</th><th>받는 것</th><th>챙김</th></tr>
    ${MENTOR.gift.packs.map(p => `<tr><td>${esc(p.name)}</td><td>${p.price.toLocaleString()}전</td><td>${p.feast ? `새내기 ${p.n}명에게 저마다 ` : ''}${esc(MENTOR.gift.line(p))}</td><td>${p.merit}</td></tr>`).join('')}</table>
    <ul>
      <li>${esc(MENTOR.gift.help)}</li>
      <li>보낸 사람은 「n명에게 닿았습니다」만 보고, 받는 사람은 누가 보냈는지 알 수 없습니다. 꾸러미에는 글을 붙일 수 없습니다.</li>
      <li>잔칫상을 차리면 전체 채팅 「선배 소식」에 이름 없이 한 줄 알리고, 잔칫상 횟수로 얻는 칭호가 있습니다(효과 없음).</li>
    </ul>
    <h4>성장 덤</h4>
    <p>최근 활동한 조사원 평균 레벨보다 많이 뒤처진 조사원은 얻는 경험치를 더 받습니다. 차이가 클수록 더 받고, 평균에 가까워지면 저절로 줄어듭니다. 상태판 경험치 칸에 「덤 n%」로 보입니다.</p>`],
  ['letter', '서신(친구 우편)', `
    <ul>
      <li><b>서신</b>은 친구에게 부치는 우편입니다. 동료 화면의 「서신」 칸, 친구 목록의 「서신」, 조사원 카드의 「서신 보내기」로 씁니다.</li>
      <li>친구가 아니거나 차단한 사이면 보낼 수 없습니다.</li>
      <li><b>보내기</b>
        <ul><li>하루 <b>10통</b>까지 보냅니다. 하루는 한국 시각 0시 기준입니다.</li>
          <li>제목 24자 · 본문 400자</li>
          <li>글만 적은 서신은 어디서나 부칩니다.</li></ul></li>
      <li><b>물품 붙이기</b>
        <ul><li><b>다섯 가지</b>까지, 가지마다 999개까지 붙입니다.</li>
          <li>거래할 수 있는 물품만 됩니다. 잠가 지키는 몫 · 장착 중이거나 강화한 장비의 마지막 하나 · 임무 물품은 붙일 수 없습니다.</li>
          <li>물품이 든 서신은 빈약한 안전지대(${esc(WEAK_NAMES)})를 뺀 <b>안전지대</b>에서 부치고 받습니다.</li>
          <li>부치는 즉시 가방에서 빠집니다.</li>
          <li>받을 때는 가방에 들어가는 만큼 받습니다. 못 들어간 몫은 서신에 남아, 가방을 비운 뒤 이어서 받습니다.</li></ul></li>
      <li><b>서신함</b>
        <ul><li>받은 서신함은 <b>10통</b>까지입니다. 새 서신이 와 넘치면, 고정하지 않은 서신 중 <b>읽은 서신부터</b>, 그다음 오래된 서신부터 지워집니다. 읽지 않은 서신은 맨 나중에 지워집니다.</li>
          <li>고정하지 않은 서신은 받은 지 <b>3일</b>이 지나면 지워집니다.</li>
          <li>지우기 싫은 서신은 <b>고정</b>하세요. 다섯 통까지 됩니다.</li>
          <li>지워지는 서신에 아직 받지 않은 물품이 있으면 <b>개인 창고</b>에 넣어 드립니다. 창고 칸이 차 있어도 넣고, 그 뒤 맡기기만 막힙니다.</li>
          <li>물품을 받지 않은 서신은 직접 지울 수 없습니다.</li>
          <li>서신이 지워지면 알림이 옵니다. 알림의 「지워진 서신 보기」로 지워진 서신의 글을 다시 읽을 수 있습니다(서신함으로 되돌리지는 못합니다).</li></ul></li>
      <li>새 서신은 알림으로 옵니다. 설정 › 알림에서 「서신」 갈래를 끌 수 있습니다.</li>
    </ul>`],
  ['yeonri', '연리(정인)', `
    <ul>
      <li><b>연리</b>는 마음이 맞는 친구와 맺는 연인 관계이고, 상대를 <b>정인</b>이라 부릅니다.</li>
      <li><b>조건</b>: 둘 다 Lv.5 이상이고 서로 친구여야 합니다. 정인은 한 명뿐입니다.</li>
      <li><b>맺기</b>: 친구의 조사원 카드에서 [연리 맺기]를 눌러 <b>정표</b>를 골라 건넵니다.
        <ul><li>정표: 연리 매듭 · 반쪽 옥패 · 동심결 · 쌍가락지 · 원앙 노리개 · 달 거울 조각</li>
          <li>정표 짓는 값 300전이 듭니다. 거절되거나 24시간 안에 답이 없으면 돌려받습니다.</li></ul></li>
      <li><b>정표 칸</b>: 정표는 가방을 차지하지 않고, 가방 › 장비와 캐릭터 › 상태의 정표 칸에 따로 지닙니다.</li>
      <li><b>연리의 기운</b>: 둘 다 정표를 착용하고 같은 곳·같은 파티에 있으면 회복량 +5% · 침식 −5%를 받습니다.</li>
      <li>정인을 구조하면 체력 50으로 일어납니다.</li>
      <li><b>인연도</b>는 하루 100까지 오릅니다.</li>
    </ul>
    <table class="guide-table"><tr><th>함께 한 일</th><th>인연도</th></tr>
      <tr><td>함께 토벌</td><td>+2</td></tr>
      <tr><td>함께 탐색·채집</td><td>+1</td></tr>
      <tr><td>하루 한 번 안부 귓속말</td><td>+5</td></tr>
      <tr><td>선물</td><td>+10</td></tr>
      <tr><td>함께 원정 완주</td><td>+20</td></tr>
      <tr><td>구조</td><td>+20</td></tr>
      <tr><td>별채 상호작용(하루 처음 한 번)</td><td>+${GD.bondEmote?.gain ?? 2}</td></tr></table>
    <ul>
      <li>마음이 이어짐 100 · 연리 300 · 백년해로 700에 이르면 둘 다 연리 무늬·연리 테두리·낙관 「緣」을 받습니다.</li>
      <li>7·30·100·365일에는 기념일 알림이 옵니다.</li>
      <li><b>선물</b>은 하루 한 번, 거래 가능한 물품이나 전을 정인에게 보냅니다.</li>
      <li><b>정표 파기</b>: 어느 한쪽이 언제든 파기하면 연리가 끝납니다.
        <ul><li>상대에게는 파기되었다는 알림과 깨진 정표가 남습니다. 직접 정리할 때까지 남습니다.</li>
          <li>차단하면 자동으로 파기됩니다.</li>
          <li>끝난 뒤 ${REBOND} 동안은 새 연리를 맺을 수 없습니다. 혼례를 올린 연리도 같습니다.</li></ul></li>
      <li><b>별채 상호작용</b>: 별채에서 정인의 모습을 누르면 ${(GD.bondEmote?.emotes || []).map(e => e.name).join(' · ')} 가운데 하나를 고를 수 있습니다.
        <ul><li>내 모습이 정인 곁으로 걸어가고, 정인이 폴짝 뛰며 반응합니다. 반응은 인연도(${(GD.bondEmote?.tiers || []).map(t => `${t.name} ${t.min}~`).join(' · ')})와 시간대·날씨·내 처지에 따라 달라집니다.</li>
          <li>한 지붕 별채, 또는 정인의 별채를 구경할 때 정인의 모습이 보이면 쓸 수 있습니다.</li>
          <li>하루 ${GD.bondEmote?.day ?? 10}번까지이고, 연달아 누르면 ${GD.bondEmote?.gap_s ?? 3}초를 기다려야 합니다. 하루 처음 한 번은 인연도가 오릅니다.</li>
          <li>정인에게 알림이 갑니다. 설정 › 알림 「연리」 갈래에서 끌 수 있습니다.</li></ul></li>
      <li>연리는 동료 화면의 「연리」 칸에서 다룹니다. [연리 숨기기]를 하면 다른 조사원의 카드에 보이지 않습니다.</li>
    </ul>`],
  ['wedding', '혼례', `
    <ul>
      <li><b>조건</b>: 인연도 300 · 둘 다 Lv20 · 「홍인사」 6장 마침. 인연도는 「연리」 항목을 보세요.</li>
      <li><b>청하기</b>: 본부 정청이나 두 사람 가운데 한 사람의 세력 거점에 둘이 함께 있을 때, 한 사람이 청하고 정인이 받습니다. 비용은 3,000전이고, 1,500전씩 냅니다.</li>
      <li><b>시작 시각</b>: 청할 때 정인이 받은 뒤 ${(GD.wedding?.delays || []).map(m => m < 60 ? `${m}분` : `${m / 60}시간`).join(' · ')} 뒤 가운데 고릅니다. 정해지면 두 사람의 친구·모임원에게 초대 알림이 가고 전체 채팅에 「연리 소식」이 올라갑니다. 1시간 이상 뒤로 정하면 시작 ${GD.wedding?.remind_min}분 전에 한 번 더 알립니다.</li>
      <li><b>장면</b>: 혼례 창 맨 위에서 두 사람이 초례상 양쪽에 서고 하객이 둘러섭니다. 박수·꽃잎·술잔·절하기·떡 돌리기·동무 나서기·축사를 누르면 그 사람 머리 위에 짧게 표시가 뜹니다.</li>
      <li><b>진행</b>: ${GD.wedding?.run_min}분 동안 혼례 창에 주례·전안례·교배례·합근례가 차례로 오릅니다.</li>
      <li><b>하객</b>: 그 시각 그곳에 있는 사람은 박수 ${GD.wedding?.guest?.clap}번 · 꽃잎 ${GD.wedding?.guest?.petal}번 · 술잔 올리기 ${GD.wedding?.guest?.cup}번 · 데리고 다니는 동무 나서기 ${GD.wedding?.guest?.pet ?? 3}번 · ${GD.wedding?.wish_max}자 축사 1번을 보낼 수 있고(단추 사이 ${GD.wedding?.gap_s}초), 끝나면 혼례 떡을 받습니다.</li>
      <li><b>두 사람</b>: 혼례 동안 하객에게 절하기 ${GD.wedding?.couple?.bow}번 · 떡 돌리기 ${GD.wedding?.couple?.cake}번 · 데리고 다니는 동무 나서기 ${GD.wedding?.couple?.pet ?? 3}번을 할 수 있습니다.</li>
      <li><b>두 사람이 받는 것</b>
        <ul><li>칭호 「백년가약」 · 테두리 「연리 매듭 테」 · 낙관 「合」 · 별채 가구 「연리목 분재」·「원앙금침」</li>
          <li>서로의 별채를 꾸밀 수 있는 권한</li>
          <li>한 별채로 모여 사는 <b>한 지붕</b>을 고를 수 있습니다. 「별채」 항목을 보세요.</li></ul></li>
      <li>혼례를 올린 연리가 끝나도 ${REBOND} 뒤에 다시 맺을 수 있고, 새 연리로 인연도 300을 채우면 혼례를 다시 올릴 수 있습니다.</li>
    </ul>`],
  ['tourney', '야행 비무회', `
    <ul>
      <li><b>신청</b>: 매주 ${TOURNEY_WEEK.signup}, 안전지대의 <b>비무 방</b>에서 합니다. 현장의 비무 방 칸으로 들어갑니다.</li>
      <li><b>경기</b>: ${TOURNEY_WEEK.solo} 1:1, ${TOURNEY_WEEK.team} 팀전. ${esc(TOURNEY_TEAM)}</li>
      <li><b>개최지</b>: 주마다 바뀌는 안전지대 하나입니다. 빈약한 안전지대(${esc(WEAK_NAMES)})는 빠집니다.
        <ul><li>1시간·30분 전에 알림이 옵니다.</li>
          <li>신청만 해 두면 <b>개최지에 없어도</b> 나섭니다.</li>
          <li>시작 ${TOURNEY_WEEK.absent}분 전에 쓰러져 있거나 목숨을 잃었으면 불참이 되고, 상대가 부전승입니다.</li>
          <li>${TOURNEY_WEEK.min}명, 팀전은 짝을 지은 뒤 ${TOURNEY_WEEK.min}팀 이상이어야 열립니다.</li></ul></li>
      <li><b>방식</b>: 단판 토너먼트입니다. 겨루기는 서버가 자동으로 펼칩니다. 한 라운드의 겨루기는 하나씩 차례로 열리고, 합마다 ${GD.tourney?.exchange_s ?? 3}초, 겨루기 사이에 ${GD.tourney?.between_s ?? 8}초 쉽니다.</li>
      <li><b>작전</b>: 시작 전에 정해 둡니다. 태세는 공격·균형·수비 가운데 고르고, 회복품 ${GD.battleItems?.tourney?.pick || 2}가지와 직업 기술 쓰는 때를 정합니다. 고를 수 있는 회복품은 ${(GD.battleItems?.tourney?.items || []).map(itemName).join(' · ')}(우수품도 됨)입니다.</li>
      <li><b>레벨 보정</b>: 기세는 경기 평균 레벨로 같게 둡니다. 레벨 차 1마다 2%만 유리하고, 최대 20%입니다. 합마다 누가 먼저 칠지 새로 정하며, 민첩이 높으면 먼저 칠 가능성이 조금 높습니다(최대 ${Math.round(50 + (GD.tourney?.init?.cap ?? 0.1) * 100)}% 안팎). 능력치·장비 차이는 ${Math.round((GD.tourney?.spread ?? 0.5) * 100)}%만 반영합니다. 음식·비약·행사 등으로 얻은 기운과 흉한 상태는 비무에 들어가지 않습니다.</li>
      <li><b>기세와 합</b>: 기세는 (100+8×평균 레벨)×${GD.tourney?.hp_mul ?? 2}입니다. 1:1은 ${GD.tourney?.rounds?.solo ?? 20}합, 팀전은 ${GD.tourney?.rounds?.team ?? 27}합 안에 승부가 안 나면 기세가 더 남은 쪽이 이깁니다. 피해 감소는 ${GD.tourney?.red_cap ?? 80}%, 치명타는 ${GD.tourney?.crit_cap ?? 60}%, 회피는 ${GD.tourney?.eva_cap ?? 40}%까지 셉니다. ${(GD.tourney?.pierce_keep ?? 0) >= 1 ? '현장에서 상대 방어를 무시하는 기술(파갑참·관통 찌르기)은 비무에서는 방어를 무시하지 않고 피해 배수만 셉니다.' : `상대 방어를 무시하는 기술(파갑참·관통 찌르기)은 피해 감소를 ${Math.round((1 - (GD.tourney?.pierce_keep ?? 0)) * 100)}%만 무시합니다.`}</li>
      <li><b>직업 보정</b>: 직업마다 비무에서만 주는 피해·받는 피해에 작은 배수가 붙어, 어느 직업이든 이길 기회가 비슷하게 맞춰져 있습니다. 조련사는 공격이 맞을 때 데리고 다니는 동무도 함께 덮칩니다(「휘파람」을 쓴 차례에는 두 배).</li>
      <li>${TOURNEY_STREAK.rule}</li>
      <li><b>관람</b>: 개최지에 있으면 같은 회차 경기 가운데 골라 봅니다. 결과는 전체 채팅 「비무 소식」으로 알리고, 비무 방에 일주일 남깁니다.</li>
      <li>목숨·체력·물품·전·경험치는 그대로입니다.</li>
      <li><b>보상</b>: 분류 「비무회」 칭호 · 꾸미기 · 세 번 우승하면 탈것 「비무 장원 백마」 · 일주일 동안 조사원 카드의 「비무 장원」 표식</li>
    </ul>`],
  ['notify', '알림 설정', `
    <ul>
      <li>설정 › 알림에서 갈래별로 끌 수 있습니다. 어느 기기에서나 같습니다.
        <ul><li>갈래: 같은 곳의 구조 요청 · 친구 구조 · 파티 · 친구 · 거래 · 토벌 · 칭호 · 보상 · 가방 · 모임 · 비무 · 연리 · 세력 · 서신 · 별채 · 명소 · 사업</li>
          <li>끈 알림은 화면 위에 뜨지 않고, 알림 창의 「지난 알림」에만 남습니다.</li></ul></li>
      <li>친구가 쓰러지면 다른 곳에 있어도 「친구 구조 요청」이 옵니다. 같은 곳에 있으면 긴급 구조 요청이 대신 옵니다. 「지도에서 보기」로 그 지역을 바로 짚습니다.</li>
      <li>운영 공지·제보 답장·원정 귀환·요화 같은 알림은 끌 수 없습니다.</li>
      <li>화면 위에 뜬 알림 팝업 가운데 초대·신청처럼 답해야 하는 것은 「나중에」로 미뤄 둘 수 있고(알림 창에 남음), 알리기만 하는 것은 「확인」을 누르면 읽은 것으로 정리됩니다. 한 번 닫은 팝업은 그 기기에서 다시 뜨지 않습니다.</li>
      <li>알림음은 설정 › 소리에서 따로 켜고 끕니다.</li>
    </ul>`],
  ['growth-note', '성장 알림', `
    <ul>
      <li>레벨이 오르거나, 전투·조사·채집·제작 숙련 단계가 오르거나, 가방이 넓어지면 화면 위에 잠깐 알림이 떴다 사라집니다. 누르면 해당 화면으로 갑니다.</li>
      <li>원정·자율 활동 보상처럼 접속하지 않은 사이 자란 것도, 다음에 들어왔을 때 알려 줍니다.</li>
    </ul>`],
  ['house', '별채', `
    <p>본부 객사 뒤뜰의 빈 별채를 내 방으로 꾸밉니다. 능력치 효과는 없고, 꾸미기·구경·방명록을 즐기는 곳입니다. 캐릭터 › 별채 또는 조사원 카드의 「별채 구경」으로 들어갑니다.</p>
    <h4>열기와 넓히기</h4>
    <ul>
      <li><b>열기</b>: 「홍인사」 4장을 마치고 Lv15가 되면 본부 객사의 살림꾼 순덕에게서 「객사 별채」를 받습니다.
        <ul><li>부적목 6 · 황지 4를 채집합니다.</li>
          <li>오방색 방석을 만듭니다.</li>
          <li>수리비 1,000전을 치르면 6×6 별채와 기본 세트 「단청 별채」를 받습니다.</li></ul></li>
      <li><b>${hrN(0)}·${hrN(1)}·${hrN(2)}</b>: ${josa(`처음 받는 방이 ${hrN(0)}입니다. ${hrN(0)}을(를) 9×9로 넓히면 ${hrN(1)}을(를), ${hrN(1)}을(를) 열면 ${hrN(2)}을(를) 열 수 있습니다.`)}
        <ul><li>별채 화면 머리의 방 단추로 한 방씩 보고 꾸밉니다. 아직 열지 않은 방은 단추를 누르면 여는 값이 나옵니다.</li>
          <li>방마다 크기·벽지·바닥재가 따로이고, 놓을 수 있는 가구 수와 같은 가구 한도도 방마다 셉니다.</li>
          <li>방을 열 때마다 곳간이 ${HR.store?.per_room ?? 20}칸 늘어납니다.</li>
          <li>${josa(`${hrN(2)}을(를) 열면 「${HR.item_names?.['hf_' + HR.stair] || ''}」이(가) 곳간에 들어옵니다.`)} ${hrN(0)} 바닥에 놓아야 ${hrN(2)}에 오를 수 있고, 다른 방에는 놓을 수 없습니다. 버릴 수 없으며, 잃어도 별채를 열면 곳간에 다시 들어옵니다.</li>
          <li>넓히는 재료는 가방에서 먼저, 모자라면 창고에서 꺼내 씁니다.</li>
          <li>내 모습은 「방 쓰임」에서 고른 방에서 지냅니다. 별채 동무는 동무마다 머무는 방이 따로이고, 다른 방에 있는 동무 칸의 「부르기」로 데려옵니다.</li></ul></li>
    </ul>
    <h4>${esc(ROOM_LIGHT_TEXT.name)}</h4>
    <p>${esc(ROOM_LIGHT_TEXT.tip)}</p>
    <p>${esc(ROOM_LIGHT_TEXT.yardTip)}</p>
    ${houseRoomsHtml()}
    <h4>꾸미기</h4>
    <ul>
      <li><b>놓기</b>: 가구는 가방에 들어오는 물품이고, 만들면 언제나 1개입니다. 꾸미기에서 고르고 칸을 누르면 놓이고 가방에서 빠집니다.</li>
      <li>소품은 탁자·서안·서가처럼 윗면이 있는 가구 위에만 올라갑니다. 깔개는 다른 가구 밑에 깔립니다.</li>
      <li><b>움직이는 가구</b>: 분류 「장치」는 숨 쉬듯 부풀거나 모래가 흐르는 등 스스로 움직이고, 「벽 너머」는 틈 너머 빛이 떠다닙니다. 「함께 쓰는 자리」(그물 침상 등)에는 동무가 올라가 낮잠을 잡니다.</li>
      <li><b>같은 가구 한도</b>(방마다): 범품 4 · 양품 3 · 진품 2 · 명품·신품 1개</li>
      <li>벽지·바닥재는 방마다 하나만 바릅니다. 바꾸면 전에 바른 것은 곳간으로 갑니다.</li>
      <li><b>곳간</b>: 거둔 가구가 들어가는 곳이고 방이 여럿이어도 하나입니다. ${HR.store?.base ?? 50}칸이고, ${josa(`${hrN(0)}을(를)`)} 넓힐 때마다 +${HR.store?.per_size ?? 10}칸, 방을 열 때마다 +${HR.store?.per_room ?? 20}칸입니다.
        <ul><li>곳간에서 꺼내면 가방으로 갑니다.</li>
          <li>칭호·이야기 보상으로 받은 가구는 곳간으로 들어옵니다.</li>
          <li><b>버리기는 어디서나</b> 됩니다.</li>
          <li>토벌·원정에서 얻은 가구는 가방에 먼저 들어옵니다. 가방이 가득 차 있으면 곳간으로 가고, 곳간도 차 있으면 다른 전리품처럼 두고 오며 알림이 갑니다.</li>
          <li>칭호·이야기 보상처럼 한 번만 받는 가구는 곳간이 차 있어도 넘쳐서 들어옵니다.</li></ul></li>
      <li><b>기본 세트 「단청 별채」</b>: 주칠 좌식 탁자 · 청사초롱 · 단청 들보 · 오방 꽃살창 · 단청 벽지 · 대청마루. 만들 수 없는 대신 백등 야시장 상점에서 140~350전에 늘 팝니다. 귀속 물품입니다. 오방색 방석은 만들 수 있습니다.</li>
      <li>놓기·옮기기·거두기·곳간 넣기·꺼내기·넓히기는 빈약한 안전지대(${esc(WEAK_NAMES)})를 뺀 <b>안전지대</b>에서만 됩니다. 구경은 어디서나 됩니다.</li>
    </ul>
    <h4>가구 얻는 곳</h4>
    <table class="guide-table"><tr><th>등급</th><th>얻는 곳</th></tr>
      <tr><td>범품</td><td>안전지대 상점 · 제작. 목공·직조·법구 공예·봉인 공예·단조로 만듭니다.</td></tr>
      <tr><td>양품</td><td>제작 · 토벌 전리품</td></tr>
      <tr><td>진품</td><td>제작 · 우두머리 · 원정 완주 · 세력 비고</td></tr>
      <tr><td>명품·신품</td><td>제작(명어 탁본·명장 가구) · 이야기 6~10장 · 칭호 · 우두머리 첫 처치(그림자·결전·귀허·먹그림자·값귀·백야) · 비장고 · 무용담 교환 · 거점 사업 · 연담 · 선배 챙김 · 비무회 · 혼례</td></tr></table>
    <ul><li>조건을 채워 얻은 가구는 거래·상점 판매가 안 되고, 세력 기부는 됩니다.</li></ul>
    <h4>유리 수조</h4>
    <ul>
      <li>건넛누리 가구 「작은 유리 수조」(2칸)·「큰 유리 수조」(5칸)에 낚은 물고기를 넣어 둘 수 있습니다. 놓인 수조를 누르면 넣기·꺼내기 창이 열리고, 꺼내면 가방으로 돌아옵니다.</li>
      <li>물고기는 한 마리에 한 칸입니다. <b>명어는 두 칸을 차지하고, 수조 하나에 한 마리만</b> 넣을 수 있습니다. 그래서 작은 수조에는 명어가 혼자 들어가고, 큰 수조에는 명어 하나와 물고기 셋이 들어갑니다.</li>
      <li>물고기는 어종마다 제 모습과 빛깔로 수조 안을 천천히 오가며 헤엄칩니다. 명어는 저마다 따로 그린 모습입니다.</li>
      <li>넣기·꺼내기는 별채 주인과 혼례를 올린 정인이 안전지대에서 합니다. 물고기가 든 수조는 옮기거나 거둘 수 없습니다.</li>
    </ul>
    <h4>손님과 한 지붕</h4>
    <ul>
      <li><b>대문</b>: 활짝 엶은 누구나 · 벗에게만은 친구만 · 닫음은 나와 혼례를 올린 정인만 들어옵니다. 차단한 사람은 늘 못 들어옵니다.</li>
      <li><b>방명록</b>
        <ul><li>한 줄 80자, 한 별채에 하루 3개까지 씁니다. 별채마다 최근 20개를 남깁니다.</li>
          <li>주인은 모든 글을, 쓴 사람은 자기 글을 지울 수 있습니다.</li>
          <li>손님이 다녀가면 <b>발걸음</b>이 오릅니다. 오늘과 전체를 세고, 사람마다 하루 한 번입니다.</li></ul></li>
      <li><b>한 지붕</b>: 혼례를 올린 정인은 서로의 별채를 꾸밀 수 있습니다.
        <ul><li>둘 중 한 별채를 골라 함께 살자고 청하고, 24시간 안에 받으면 함께 삽니다.</li>
          <li>함께 사는 집은 놓을 수 있는 가구 수·곳간·같은 가구 한도가 두 사람 몫이 됩니다.</li>
          <li>들어온 정인의 별채는 그대로 남습니다.</li>
          <li>갈라서면 들어온 정인이 들여온 가구만큼 그 사람 곳간으로 돌아갑니다. 곳간 → ${hrN(1)} → ${hrN(2)} → ${hrN(0)} 순서로 거둡니다.</li>
          <li>${HOUSE_SPLIT.guide}</li>
          <li>동무는 두 사람이 저마다 자기 동무 자리만큼 둡니다.</li></ul></li>
    </ul>
    <h4>${HOUSE_MOVE.title}</h4>
    <ul>
      <li>옮겨 갈 수 있는 곳: ${(GD.houseMove?.sites || []).map(k => (GD.houseMove?.names || {})[k] || k).join(' · ')}. 옮겨 갈 곳에 서서 별채 아래 「${HOUSE_MOVE.title}」 칸에서 옮깁니다(가 본 적 있고 열린 곳만).</li>
      <li>가구·곳간·방·마당·동무·뒤뜰 밭은 그대로 따라갑니다. 마당과 방 창밖의 먼 풍경과 날씨가 그 고장을 따릅니다(시간대는 어디나 같음). 효과는 꾸미기뿐입니다.</li><li>다른 조사원의 별채를 구경하면 머리줄에 그 별채가 선 자리가 보입니다.</li>
      <li>드는 것: 처음 한 번은 없음. 그 뒤로 안채 ${Number(GD.houseMove?.base?.gil || 0).toLocaleString()}전과 ${HOUSE_MOVE.costLine({ items: GD.houseMove?.base?.items })}, 연 방(옆방·2층·2층 둘째 방) 하나마다 +${Number(GD.houseMove?.per_room?.gil || 0).toLocaleString()}전·${HOUSE_MOVE.costLine({ items: GD.houseMove?.per_room?.items })}, 마당을 열었으면 +${Number(GD.houseMove?.yard?.gil || 0).toLocaleString()}전·${HOUSE_MOVE.costLine({ items: GD.houseMove?.yard?.items })}.</li>
      <li>한 번 옮기면 ${GD.houseMove?.cd_h || 24}시간 뒤에 다시 옮길 수 있습니다.</li>
      <li>한 지붕이면 한 사람이 옮기자고 하고 다른 사람이 ${GD.houseMove?.ask_h || 24}시간 안에 그곳에 서서 받아야 옮겨 갑니다. 전은 둘이 반씩, 재료는 받는 사람이 냅니다.</li>
    </ul>
    <h4>곳간</h4>
    <ul>
      <li>곳간 가구는 그림으로 미리 보이고, 「공용·실내·객실·마당」으로 나눠 볼 수 있습니다(공용 = 두 곳 넘게 놓을 수 있는 가구, 실내 = 별채 방 안에만, 객실 = 배 객실에만, 마당 = 마당에만).</li>
      <li>같은 가구가 여럿이면 버릴 때 몇 개를 버릴지 고릅니다.</li>
    </ul>`],
  ['look', '내 모습', `
    <p>캐릭터 › 「내 모습」에서 조사원의 피부·머리·눈·입과 옷·장신구를 고릅니다. 능력치 효과는 없는 꾸미기입니다.</p>
    <ul>
      <li><b>보이는 곳</b>: 별채에서 걸어 다니고(한 지붕이면 정인도 함께), 조사원 카드에 온몸이 보입니다. 「별채에 세우기」를 끄면 별채에 나오지 않습니다.</li>
      <li><b>얼굴로 쓰기</b>: 머리 부분을 채팅·목록·카드의 얼굴로 씁니다. 사진을 새로 올리면 그 사진이 얼굴이 됩니다.</li>
      <li><b>색 직접 고르기</b>: 피부·머리·눈 색은 정해진 색 말고도 줄 끝의 「직접 고르기」에서 원하는 색을 고를 수 있습니다. 밝고 어두운 부분은 그 색에 맞춰 저절로 칠해집니다.</li>
      <li><b>눈·입 그리기</b>: 눈·입 칸에서 「+」를 누르면 눈과 입을 직접 그립니다. 담으면 바로 쓸 수 있고, 한 사람이 ${GD.outfit.face?.keep || 3}장까지 둡니다. 색은 ${GD.outfit.face?.colors || 8}가지까지 고릅니다. 직접 그린 눈은 깜빡이지 않습니다.</li>
      <li><b>머리 그리기</b>: 「빈 도안 조각」 한 장을 쓰면 머리 모양과 색을 마음대로 그립니다(색 ${GD.outfit.hair?.colors || 16}가지까지). 얼굴 위에 칠한 칸은 눈·입보다 앞으로 그려져 앞머리를 눈썹·콧등까지 내릴 수 있고, 머리 밖으로 나간 칸은 몸 뒤로 그려집니다. 담으면 바로 쓸 수 있고 ${GD.outfit.hair?.keep || 10}장까지 둡니다. 빈 도안은 비장고 상자·마지막 방에서 나오고 사고팔 수 있으며, 그린 머리는 옷 도안처럼 친구에게 사본을 보낼 수 있습니다.</li>
      <li><b>도안 다른 쓰임</b>: 빈 도안 조각은 등불 편지의 「그리기」로 등불을 새로 그릴 때도 한 장씩 쓰고, 다섯 장을 가구 그리기 도안 한 장으로 바꿀 수도 있습니다(가방·물품 정보).</li>
      <li><b>옷 얻기</b>: 직업 기본 옷은 처음부터 입을 수 있습니다. 그 밖의 옷·장신구는 옷마다 얻는 곳이 다릅니다 — 상점·제작·옷 꾸러미·퀘스트(연담 다섯째 이야기·「묵적록」 연작 마지막 편 포함)·세력 비고·비장고 마지막 방·무용담 교환·선배와 새내기 챙김은 물품으로 받아 가방에서 「옷장에」를 누르고, 몇몇 칭호(주 이야기 1·5장·우두머리 처치·요리·낚시·채집·탐사·도감·별채·동무·비무·비무회 4강·혼례)를 얻거나 세력 행사에 ${GD.outfit?.feast?.n ?? 5}번 함께하면 그 옷이 옷장에 바로 들어갑니다. 「내 모습」에서 아직 없는 옷을 누르면 얻는 곳이 보입니다. 갓·두건·족두리 같은 머리쓰개는 장신구 칸에 씁니다.</li>
    </ul>`],
  ['outfit', '내 도안', `
    <p>옷장에 있는 윗옷·아랫옷을 바탕으로 무늬를 직접 칠해 나만의 옷을 짓습니다. 「내 모습」 › 「내 도안」에서 그립니다.</p>
    <ul>
      <li><b>그리기</b>: 옷감 칸만 칠할 수 있고, 밝고 어두운 부분은 원래 옷의 명암을 따라 저절로 들어갑니다. 색은 ${GD.outfit.colors}가지까지 고르고(색판 또는 직접 고르기), 장식·신 색도 바꿀 수 있습니다. 걷는 모습은 한 장만 그리면 저절로 따라 움직입니다.</li>
      <li><b>한도</b>: 새 도안은 하루 ${GD.outfit.per_day}장, 도안첩에는 받은 도안까지 ${GD.outfit.keep}장까지 둡니다. 지운 도안도 그날 그린 장수에 들어갑니다. 지운 도안은 「지운 도안」에서 되살릴 수 있습니다.</li>
      <li><b>고치기·지우기</b>: 내가 그린 도안(옷·눈·입·머리)은 도안첩의 「고치기」로 다시 열어 고칠 수 있고, 「내 모습」의 눈·입·머리 칸에서도 쓰고 있는 도안을 바로 고치거나 지울 수 있습니다. 고쳐도 하루 새 도안 수에 들지 않고 빈 도안 조각도 쓰지 않습니다. 이미 지은 옷은 고친 모습으로 바뀌고, 친구에게 보낸 사본과 받은 도안은 그대로입니다(받은 도안은 고칠 수 없음).</li>
      <li><b>옷 짓기</b>: 도안은 지어야 입을 수 있습니다(그린 사람도 같음). 재료는 ${['top', 'bottom'].map(k => `${k === 'top' ? '윗옷' : '아랫옷'} ${GD.outfit.weave[k].mats.map(([n, c]) => `${n} ${c}`).join('·')}`).join(' / ')}이고 Lv.${GD.outfit.weave.top.level}부터 됩니다. 안전지대에서는 창고 재료도 씁니다. 지은 옷은 옷장에 들어가고, 도안은 도안첩에 그대로 남습니다. 도안을 지워도 지은 옷은 계속 입습니다.</li>
      <li><b>보내기</b>: 내가 그린 도안의 사본을 친구에게 하루 ${GD.outfit.give_day}번까지 보낼 수 있습니다. 받은 사람은 직접 지어 입고, 받은 사본은 다시 넘길 수 없습니다. 이미 가진(지운 것 포함) 도안은 다시 받지 않습니다.</li>
      <li><b>제보</b>: 부적절한 도안은 도안첩에서 「제보」로 운영진에게 알릴 수 있고, 그 도안은 내 화면에서 숨겨집니다. 운영진이 내린 도안은 사본과 지은 옷까지 모두 원래 옷으로 보입니다.</li>
    </ul>`],
  ['furn', '가구 도안', `
    <p>별채에 놓을 가구를 도트로 직접 그려 짓습니다. 별채 머리의 「가구 도안」이나 가방의 「가구 그리기 도안」 → 「그리기」에서 엽니다.</p>
    <table class="guide-table"><tr><th>크기</th><th>그림판</th><th>쓰는 가구 그리기 도안</th><th>짓는 재료(한 개)</th></tr>
      ${Object.entries(GD.furn?.sizes || {}).map(([k, z]) => `<tr><td>${k.replace('x', '×')} 칸</td><td>${z.pw}×${z.ph}점</td><td>${z.w * z.d}장</td><td>${Object.entries(GD.furn.mats || {}).map(([m, n]) => `${esc(GD.furn.mat_names?.[m] || m)} ${n * z.w * z.d}`).join(' · ')}</td></tr>`).join('')}</table>
    <ul>
      <li><b>그리기</b>: 앞모습 한 장을 그리고, 뒷모습을 따로 그리거나 「앞뒤 같음」으로 둡니다. 별채에서 돌리면 앞 → 앞 좌우 뒤집기 → 뒤 → 뒤 좌우 뒤집기로 보입니다. 그림판의 붉은 점선이 바닥 칸, 푸른 점선이 윗면 높이입니다. 색은 ${GD.furn?.colors || 16}가지까지 고릅니다.</li>
      <li><b>쓰임</b>: 보통 가구 · 탁자(윗면에 소품을 올림, 낮은 상·탁자·장 높이 가운데 하나) · 깔개(다른 가구 밑에 깔림) · 동무 가구(잠자리·밥그릇·장난감·횃대, 좋아하는 갈래를 고르면 그 갈래 동무가 자주 찾아감)를 고릅니다. 크기와 쓰임은 담은 뒤 바꿀 수 없습니다.</li>
      <li><b>가구 그리기 도안</b>: 담을 때 바닥 칸 하나에 한 장씩 씁니다. 비장고 마지막 방에서 나오고(1등급 1장 · 2등급 2장 · 3등급 4장), 거래소에서 사고팔 수 있습니다. 고칠 때는 쓰지 않습니다.</li>
      <li><b>짓기</b>: 도안첩의 「짓기」로 한 번에 10개까지 지어 별채 곳간에 넣습니다. 안전지대에서 짓고, 창고 재료도 씁니다. 도안은 남으므로 몇 번이든 다시 지을 수 있습니다. 지은 가구는 곳간에만 두고(가방으로 꺼낼 수 없음), 거래할 수 없습니다. 한 방에 같은 가구는 3개까지 놓습니다.</li>
      <li><b>보내기·제보</b>: 내가 그린 도안의 사본을 친구에게 보낼 수 있고(옷 도안과 함께 하루 ${GD.outfit?.give_day ?? ''}번), 받은 사람도 지어 놓을 수 있습니다. 도안첩에는 받은 것까지 ${GD.furn?.keep || 20}장을 둡니다. 남의 별채에 놓인 직접 그린 가구는 별채 그림 칸의 깃발로 제보할 수 있고, 운영진이 내린 가구는 회색 받침으로만 보입니다.</li>
      <li><b>고치기</b>: 내가 그린 도안을 고치면 이미 지은 가구도 모두 고친 모습으로 바뀝니다.</li>
    </ul>`],
  ['trade', '교역선', `
    <p>${esc(TRADE.help)}</p>
    <h4>항구</h4>
    <p>항구가 있는 지역 현장에 「항구」 칸이 있습니다. 시세판을 보고, 교역품을 사서 싣고 팔고, 배를 띄우고 고치며, 조선소가 있는 항구에서는 배를 짓습니다. 교역·조선·수리는 그 항구에 내가 서 있고 배도 그 항구에 대 있을 때만 합니다.</p>
    <table class="guide-table"><tr><th>항구</th><th>배 대는 곳</th><th>특산 교역품</th><th>조선소</th></tr>
      ${Object.values(TRADE.ports || {}).sort((a, b) => (a.realm !== 'main') - (b.realm !== 'main') || (TRADE.goods?.[a.good]?.base || 0) - (TRADE.goods?.[b.good]?.base || 0)).map(p => `<tr><td>${esc(p.name)}${p.realm !== 'main' ? ' <small class="muted">건넛누리</small>' : ''}</td><td>${esc(p.dock)}</td><td>${esc(TRADE.goods?.[p.good]?.name || '')} <small class="muted">정가 ${TRADE.goods?.[p.good]?.base ?? ''}전</small></td><td>${p.shipyard ? '있음' : ''}</td></tr>`).join('')}</table>
    <h4>시세</h4>
    <ul>
      <li>교역품은 산지 항구에서만 삽니다. 짐칸 한 칸에 ${TRADE.slot_n}개씩 싣고, 교역품은 가방이 아니라 배 짐칸에만 실립니다. 거래소·직접 거래로 넘길 수 없습니다.</li>
      <li>시세판 꼬리표: ${Object.entries(TRADE.tags).map(([k, t]) => `<b>${esc(t)}</b> ${esc(TRADE.tagTip[k])}`).join(' ')}</li>
      <li>다른 항구의 값은 그 항구에 들렀을 때(배로 닿거나 걸어서 가거나) 본 값이 「n시간 전」으로 남습니다. 들른 적 없는 항구는 「?」입니다.</li>
      <li>${esc(TRADE.dayTip(TRADE.day_cap || 3000))}</li>
      <li>${esc(TRADE.foodTip)}</li>
    </ul>
    <ul><li>내 배가 어디 있는지는 상태판 소지금 아래 「배」 줄에 「○○에 정박」·「○○(으)로 항해 중」으로 늘 보입니다. 정박 중이면 누르면 지도에서 그 항구를 짚어 줍니다.</li></ul>
    <h4>배 띄우기</h4>
    <ul>
      <li><b>${esc(TRADE.modeName.direct)}</b>: ${esc(TRADE.modeTip.direct)}</li>
      <li><b>${esc(TRADE.modeName.send)}</b>: ${esc(TRADE.modeTip.send)}</li>
      <li>어느 쪽이든 한 번 띄울 때 노정패 ${TRADE.sail?.tokens ?? 2}개가 듭니다. 직접 타고 가면 뱃길 시간이 보내 두기의 ${TRADE.sail?.direct_div ? `${TRADE.sail.direct_div}분의 1` : '몇 분의 1'}입니다.</li>
      <li>${esc(TRADE.boardTip)} 덤은 하나만 고릅니다: ${['time', 'guard', 'haggle'].map(k => `<b>${esc(TRADE.bonus?.[k]?.name || k)}</b> ${esc(TRADE.bonusTip(k))}`).join(' · ')}.</li>
      <li>${esc(TRADE.raidTip())}</li>
      <li>항해 중에는 이동·원정·자율 활동·현장 토벌 같은 다른 일을 할 수 없습니다. 습격을 받으면 그 싸움만 합니다.</li>
    </ul>
    <h4>배</h4>
    <table class="guide-table"><tr><th>배</th><th>짐칸</th><th>내구도</th><th>뱃길 시간</th><th>태울 사람</th><th>짓는 조건</th></tr>
      ${(TRADE.ships || []).map(x => `<tr><td>${esc(x.name)}</td><td>${x.slots}칸</td><td>${x.dur}</td><td>${x.speed < 1 ? `${Math.round((1 - x.speed) * 100)}% 빠름` : '기준'}</td><td>${x.crew}명</td><td>${x.tier === 1 ? '조선소에서 받음' : `Lv.${x.lv} · ${Number(x.gil).toLocaleString('ko-KR')}전`}</td></tr>`).join('')}</table>
    <p>${esc(TRADE.yardTip)} 내구도는 항해마다 ${TRADE.dur?.voyage ?? 2}, 습격을 받으면 ${TRADE.dur?.raid ?? 10} 닳습니다. ${esc(TRADE.repairTip(TRADE.dur?.repair_gil ?? 2))}</p>
    <table class="guide-table"><tr><th>갈래</th>${Object.keys(TRADE.parts || {}).map(t => `<th>${esc(TRADE.ship(Number(t))?.name || t)}</th>`).join('')}</tr>
      ${Object.entries(TRADE.part_names || {}).map(([k, n]) => `<tr><td>${esc(n)}</td>${Object.values(TRADE.parts || {}).map(c => `<td>${c[k] ? Object.entries(c[k]).map(([i, q]) => `${esc(i)} ${q}`).join(' · ') : '—'}</td>`).join('')}</tr>`).join('')}</table>
    <h4>장부와 교역 칭호</h4>
    <p>항구 화면 맨 끝 「장부」 칸과 일지 › 기록 › 교역에 판 교역품·항구별 벌이·가장 큰 한 번 벌이·뱃길·습격·함께 쓴 덤이 쌓입니다. 칭호는 캐릭터 › 칭호의 「${esc(TRADE.title_cat || '교역')}」 분류에 있습니다.</p>
    <table class="guide-table"><tr><th>칭호</th><th>얻는 법</th><th>등급</th><th>효과</th></tr>
      ${(TRADE.titles || []).map(t => `<tr><td>${esc(t.name)}</td><td>${esc(t.cond)}</td><td>${esc(GRADES[t.grade] || '')}</td><td>${esc(effectText(t.bonus || {}).join(' · ') || '없음')}</td></tr>`).join('')}
      ${TRADE.titles_hidden ? `<tr><td>???</td><td>숨겨진 칭호 ${TRADE.titles_hidden}개</td><td></td><td></td></tr>` : ''}</table>
    ${(TRADE.cosmetics || []).length ? `<p>꾸미기: ${TRADE.cosmetics.map(c => `<b>${esc(c.name)}</b> ${esc(c.cond)}`).join(' · ')}.</p>` : ''}
  `],
  ['cabin', '배 객실', `
    <p>${esc(CABIN.small || '')} 객실은 별채처럼 가구를 놓아 꾸미는 배 안의 방입니다. 항구 화면의 「객실 꾸미기」로 들어갑니다.</p>
    <table class="guide-table"><tr><th>배</th><th>객실</th><th>놓을 수 있는 가구</th></tr>
      ${(TRADE.ships || []).map(x => `<tr><td>${esc(x.name)}</td><td>${x.cabin > 0 ? `${x.cabin}×${x.cabin}` : '없음'}</td><td>${x.cabin > 0 ? (CABIN.cap?.[x.cabin] ?? '—') : '—'}</td></tr>`).join('')}</table>
    <ul>
      <li>${esc(CABIN.editTip)}</li>
      <li>배를 더 큰 단계로 지으면 객실이 넓어지고 놓던 가구는 그대로 남습니다.</li>
      <li>배 전용 가구는 별채에 놓을 수 없고, 별채 가구 가운데 객실에도 놓을 수 있는 것은 가방·물품 정보에 「객실」 칩이 붙습니다. ${esc(`${(CABIN.fit?.no_cat || []).join('·')}은(는) 객실에 놓을 수 없습니다.`)}</li>
      <li>배 전용 가구는 목공·직조·단조 제작법으로 만듭니다(구름나루·철벽 고찰·잔불촌에서 만들면 품질이 오릅니다). ${(CABIN.sources?.cross || []).length ? esc(`「${CABIN.sources.cross.join('」·「')}」은(는) 배를 직접 타고 처음 바다를 건널 때 받고, `) : ''}${(CABIN.sources?.raid || []).length ? esc(`「${CABIN.sources.raid.join('」·「')}」은(는) 뱃길 습격을 물리치면 드물게 얻습니다.`) : ''}</li>
      <li>${esc(CABIN.viewTip)}</li>
    </ul>
  `],
  ['yard', '별채 마당', `
    <p>${esc(YARD.help)}</p>
    <ul>
      <li><b>열기</b>: ${josa(`${hrN(0)}을(를)`)} 9×9로 넓힌 뒤 Lv${HR.rooms?.[3]?.steps?.[8]?.level ?? 50}부터 엽니다. 처음 8×8이고 10×10·12×12로 넓힙니다. 값은 위 「별채」 표에 있습니다.</li>
      <li><b>놓는 것</b>: 마당 가구(앉고 쉬는 것·불과 빛·물과 돌·나무와 꽃·살림과 풍속·바람·하늘·별·동무를 위한 것), 동무 가구, 밖에 둘 수 있는 일부 가구(석등·화분·칸막이 몇 가지·빨래 가구 등). 방 안 가구 대부분은 마당에 못 놓고, 마당 가구는 방 안에 못 놓습니다.</li>
      <li><b>담장·마당 땅</b>: 벽지·바닥재 대신 담장과 마당 땅을 고릅니다. 처음에는 돌담·잔디 마당이 깔려 있습니다.</li>
      <li>마당 가구는 백등 야시장·건넛누리 달맞이성에서 만들고, 일부는 상점·토벌·원정에서 얻습니다.</li>
      <li>마당이 있는 별채를 구경하러 오면 마당부터 보입니다.</li>
      <li><b>${hrN(4)}</b>: ${josa(`${hrN(2)}을(를)`)} 연 뒤 Lv${HR.rooms?.[4]?.steps?.[6]?.level ?? 50}부터 여는 방입니다. ${hrN(2)}과 같은 누마루 계단으로 오릅니다.</li>
    </ul>`],
  ['masil', '동무 마실', `
    <p>${esc(MASIL.help)}</p>
    <ul>
      <li>꼬마 동무 창 「동무 마실」에서 별채에 둔 동무를 골라 보냅니다. 돌아올 때는 누구의 별채에 다녀왔는지와 무엇을 하고 왔는지 한 줄로 남습니다. 마실을 나가면 별채 자리가 비고, 돌아와도 별채로 저절로 들어오지 않으니 다시 두려면 동무 도감에서 「별채」를 누릅니다.</li>
      <li>${esc(MASIL.hostTip)}</li>
      <li>처음 다녀온 별채 수로 칭호와 동무 무늬를, 마실을 다녀온 횟수와 내 별채에 놀러 온 손님 동무 수로도 동무 무늬를 얻습니다(무늬와 조건은 꼬마 동무 창 「${esc(PET_SKIN.book)}」에서 봅니다).</li>
    </ul>`],
  ['garden', '뒤뜰 밭', `
    <p>별채 뒤뜰의 밭에 가진 식재료를 심어 키웁니다. 별채가 있으면 별채 머리의 「뒤뜰 밭」 단추로 들어갑니다. 수확은 채집 숙련·퀘스트 셈에 들지 않습니다.</p>
    <h4>심기와 물 주기</h4>
    <ul>
      <li>빈 칸을 누르고 「심기」에서 식재료 하나와 비료(골라도 되고 안 골라도 됨)를 골라 심습니다. 심을 수 있는 것은 식재료 ${GD.garden.crops.length}가지입니다. 식재료·비료는 가방을 먼저 쓰고 모자라면 개인 창고에서 꺼냅니다.</li>
      <li>심기·거두기·허수아비 세우기는 안전지대에서만 됩니다. 물 주기·까마귀 쫓기·치우기는 어디서나 됩니다.</li>
      <li>물 한 번이 ${GD.garden.water_h}시간 갑니다. 물이 마른 동안은 자라지 않습니다. 「모두 물 주기」로 한꺼번에 줄 수 있습니다.</li>
      <li>다 자라면 칸 위에 「!」가 뜹니다. 한 칸에서 ${GD.garden.yield[0]}~${GD.garden.yield[1]}개를 거두어 가방에 넣습니다. 「모두 거두기」는 다 자란 칸만 거두고, 가방에 자리가 모자라면 그 칸은 남겨 둡니다.</li>
      <li>다 자란 뒤 ${GD.garden.rot_h}시간 안에 거두지 않으면 썩습니다. 썩은 칸은 치워야 다시 심을 수 있고, 치워도 아무것도 나오지 않습니다.</li>
    </ul>
    <h4>작물 단계와 자라는 시간</h4>
    <p>밭 그림의 칸 위 숫자와 작물 목록의 「n단계」가 작물 단계입니다.</p>
    <table class="guide-table"><tr><th>단계</th><th>다 자라기까지</th><th>비료</th><th>작물</th></tr>
      ${[1, 2, 3, 4].map(t => `<tr><td>${t}단계</td><td>${GD.garden.hours[t]}시간</td><td>${GD.garden.fert_n[t]}개</td><td>${GD.garden.crops.filter(c => c.tier === t).map(c => c.name).join(' · ')}</td></tr>`).join('')}</table>
    <h4>비료</h4>
    <ul>
      <li>심을 때만 함께 고를 수 있고, 심은 뒤에는 더 줄 수 없습니다. 위 표의 개수만큼 듭니다.</li>
      ${GD.garden.fert.map(f => `<li><b>${f.name}</b>: ${f.kind === 'speed' ? `남은 자라는 시간 −${f.pct}%` : `거둘 양 +${f.n}개`}</li>`).join('')}
    </ul>
    <h4>까마귀와 허수아비</h4>
    <ul>
      <li>${GD.garden.crow.every_h}시간마다 한 번씩, 까마귀가 자라는 작물에 내려앉을 때가 있습니다. 앉을 때 한 입 먹고, 쫓지 않으면 ${GD.garden.crow.every_h}시간마다 한 입씩 더 먹습니다. 다 먹으면 작물이 사라집니다.</li>
      <li>앉은 까마귀를 누르거나 「쫓기」를 누르면 날아갑니다. 별채 손님도 쫓아 줄 수 있습니다.</li>
      <li><b>${GD.garden.scare.name}</b>: 안전지대에서 빈 칸 하나에 세우면(가방·창고에서 꺼냄) ${GD.garden.scare.days}일 동안 까마귀가 내려앉지 않습니다. 날이 지나면 낡아 쓰러지고 그 칸은 다시 밭이 됩니다. 안전지대 상점(${GD.garden.scare.price}전)에서 사거나 목공으로 만듭니다(${Object.entries(GD.garden.scare.recipe || {}).map(([k, v]) => `${k} ${v}`).join(' · ')}).</li>
    </ul>
    <h4>넓히기</h4>
    <ul>
      <li>2×2에서 시작해 ${GD.garden.max}×${GD.garden.max}까지 넓힙니다. 안전지대에서만 넓힐 수 있고, 재료는 가방을 먼저 쓰고 모자라면 창고에서 꺼냅니다.</li>
      ${(GD.garden.expand || []).map(e => `<li>${e.size}×${e.size}: ${Number(e.gil).toLocaleString('ko-KR')}전 · ${Object.entries(e.items).map(([k, v]) => `${k} ${v}`).join(' · ')}</li>`).join('')}
    </ul>
    <h4>누가 가꾸나</h4>
    <ul>
      <li>별채 주인과 한 지붕 정인이 심기·물 주기·거두기를 합니다. 이동·원정·자율 활동 중에는 가꿀 수 없습니다.</li>
      <li>손님은 밭을 구경하고 까마귀를 쫓아 줄 수 있습니다.</li>
    </ul>`],
  ['hfeast', '나눔 잔칫상', (() => { const H = HFEAST, ks = (H.order || []).map(k => [k, H.kinds?.[k] || {}]); return `
    <p>항구마다 여럿이 요리를 한 그릇씩 올려 한 상을 차립니다. 상이 다 차면 올린 사람과 그 뒤 찾아온 사람이 함께 기운을 받습니다. 항구가 있는 곳의 현장에 「나눔 잔칫상」 칸이 있습니다(${esc(H.portNames())}).</p>
    <h4>상 차리기</h4>
    <ul>
      <li>${esc(H.help)}</li>
      <li>${esc(H.dishNote)}</li>
      <li>상이 열리면 전체 채팅 「잔치 소식」과 요리를 올린 사람에게 알림이 갑니다(설정 › 알림의 「보상」 갈래). 시각은 모두 한국 시각입니다.</li>
      <li>이동·원정·자율 활동 중이거나 쓰러진 동안에는 요리를 올리거나 먹을 수 없습니다. 쓰러져 있었거나 상태 칸(${H.cap}칸)이 차 기운을 못 받았으면, 열린 시간 안에 그 항구에서 「상에서 먹기」를 하면 됩니다.</li>
    </ul>
    <h4>상 종류와 기운 (${H.buff_h}시간)</h4>
    <table class="guide-table"><thead><tr><th>상</th><th>기운</th><th>효과</th><th>정해지는 때</th></tr></thead><tbody>
      ${ks.map(([k, x]) => `<tr><td>${esc(x.name || '')}</td><td>${esc(x.buff || '')}</td><td>${esc(effectText(x.effects).join(' · '))}</td><td>${esc(x.desc || '')}${k === H.tie ? ' · 갈래 수가 같을 때' : ''}</td></tr>`).join('')}
    </tbody></table>`; })()],
  ['lantern', '등불 편지', (() => { const L = GD.lantern || {}; const sh = (L.shapes || []).map(x => x.name), co = (L.colors || []).map(x => x.name); return `
    <p>항구 물가에서 글을 적은 등불을 띄우고, 다른 항구에서 흘러온 남의 등불을 건져 읽습니다. 항구가 있는 곳의 현장에 「등불 편지」 칸이 있습니다(${esc((L.ports || []).map(p => p.name).join(' · '))}).</p>
    <h4>띄우기와 건지기</h4>
    <ul>
      <li>글은 ${L.body_max}자까지 적습니다. 띄운 등불은 물살을 타고 다른 항구로 흘러가고, 그곳 물가에서 누군가 건져 읽습니다. 같은 항구에서 띄운 등불은 그 항구에서 건지지 않습니다.</li>
      <li>하루(한국 시각)에 띄우기 ${L.day?.send}번 · 건지기 ${L.day?.catch}번입니다. 아무도 건지지 않은 등불은 ${L.days}일 동안 떠돌다 꺼집니다.</li>
      <li>띄운 이의 이름은 끝까지 밝혀지지 않습니다. 글에 스스로 이름을 적는 것은 됩니다.</li>
      <li>건진 등불에는 답등을 한 번 띄울 수 있습니다. 답등은 그 등불을 띄운 이에게만 닿고${L.reply?.counts_send ? ', 오늘 띄우기 수에 듭니다' : ''}. 답등이 닿으면 알림이 옵니다(설정 › 알림의 「서신」 갈래).</li>
      <li>이동·원정·자율 활동 중이거나 쓰러진 동안에는 띄우거나 건질 수 없습니다. 지난 등불과 등불첩은 어디서나 볼 수 있습니다.</li>
    </ul>
    <h4>등불첩</h4>
    <ul>
      <li>등 모양 ${sh.length}가지(${esc(sh.join(' · '))})와 색 ${co.length}가지(${esc(co.join(' · '))})로 ${sh.length * co.length}칸입니다.</li>
      <li>처음에는 한 칸만 열려 있습니다. 남이 띄운 등불을 건지면 그 등불의 모양·색이 열리고, 이미 열린 등을 ${L.dup_open || 2}번 건질 때마다 아직 열리지 않은 등 하나가 열립니다. 열린 등으로 띄울 수 있습니다.</li>
    </ul>
    <h4>칭호와 걸개</h4>
    <ul>
      ${(L.titles || []).map(t => `<li>「${esc(t.name)}」: 등불을 ${t.n}번 건짐</li>`).join('')}
      <li>${esc(L.hanger?.name || '')}: 등불을 ${L.hanger?.n}번 건지면 별채 곳간에 들어오는 가구입니다.</li>
    </ul>
    <h4>제보와 숨기기</h4>
    <ul>
      <li>건진 등불·답등의 깃발로 운영진에게 알릴 수 있습니다. 제보한 등불은 내 화면에서 숨겨지고, 운영진이 내린 등불은 글이 보이지 않습니다.</li>
      <li>「숨기기」를 하면 그 등불이 내 화면에서 사라지고, 같은 이가 띄운 등불은 앞으로 건지지 않습니다.</li>
    </ul>`; })()],
  ['portrait', '초상 화첩', `
    <p>이야기에서 만난 인물 쉰네 명의 초상을 모으는 화첩입니다. 모은 초상은 액자로 꺼내 별채 벽에 겁니다. 능력치 효과는 없습니다.</p>
    <h4>여는 곳</h4>
    <ul>
      <li>별채 머리 단추 줄의 「초상 화첩」(캐릭터 › 별채). 내 별채에서만 보입니다.</li>
      <li>별채가 아직 없으면 별채 화면의 「초상 화첩」 칸에서 엽니다. 화첩은 볼 수 있고, 액자는 별채를 얻은 뒤에 꺼냅니다.</li>
    </ul>
    <h4>초상이 열리는 때</h4>
    <ul>
      <li>그 인물이 처음 크게 나오는 본편 장(홍인사·요인록·묵적록·명등기·도해록·수결전)을 마치면 열립니다. 보조 이야기·세력 이야기·연담으로는 열리지 않습니다.</li>
      <li>열리기 전 칸은 이름과 얼굴이 가려진 「???」이고, 어느 장(이름·레벨)을 마치면 되는지 적혀 있습니다.</li>
      <li>칸 맨 위에 열린 초상 수가 보이고, 열린 칸이 앞에 옵니다.</li>
    </ul>
    <h4>보기와 꺼내기</h4>
    <ul>
      <li>열린 칸을 누르면 큰 초상이 액자에 담겨 뜨고, 인물 소개가 함께 나옵니다.</li>
      <li>「꺼내기」를 누르면 그 인물의 초상 액자가 별채 곳간에 들어옵니다. 이미 가지고 있으면 단추가 「액자 있음」으로 바뀝니다.</li>
      <li>같은 인물 액자는 가방·창고·곳간·벽에 놓인 것을 모두 합쳐 열린 방 수만큼(안채·옆방·2층, 한 지붕이면 두 배) 가질 수 있습니다.</li>
      <li>버리거나 잃어도 화첩에서 다시 꺼낼 수 있습니다. 액자는 거래하거나 상점에 팔 수 없습니다.</li>
    </ul>
    <h4>벽에 걸기</h4>
    <ul>
      <li>별채 「꾸미기」에서 곳간의 초상 액자를 골라 벽에 겁니다(벽 장식처럼 왼쪽·오른쪽 벽, 높이를 고를 수 있음).</li>
      <li>벽에 걸린 액자를 누르면 큰 초상과 소개를 다시 볼 수 있습니다. 내 별채를 구경 온 조사원도 볼 수 있습니다.</li>
    </ul>
    <p class="muted small">초상 그림은 생성형 AI로 만든 이미지입니다.</p>`],
  ['pets', '꼬마 동무', `
    <p>별채에서 함께 살거나 데리고 다니는 작은 동무입니다. 능력치·보상 효과는 없고, 모으고 보여 주는 즐거움입니다(조련사만 데리고 다니는 동무와 함께 싸웁니다 — 「직업과 역할」의 「조련사와 동무」). ${GD.pets.total}종이 있고, 그 가운데 열둘은 조사원 제보로 들어온 동무입니다.</p>
    <h4>얻는 곳</h4>
    <table class="guide-table"><tr><th>등급</th><th>얻는 곳</th></tr>
      <tr><td>${petCount(1)}</td><td>안전지대 상점의 바구니. 파는 상점은 별채 › 동무 도감에 적혀 있습니다.</td></tr>
      <tr><td>${petCount(2)}</td><td>탐색·채집·낚시 중 드물게 줍는 「얼룩무늬 알」</td></tr>
      <tr><td>${petCount(3)}</td><td>퀘스트 · 아주 드문 「빛나는 알」</td></tr>
      <tr><td>${petCount(4)}</td><td>어려운 퀘스트(「요인록」 「거꾸로 선 기도」·「홍인사」 8장 「재의 바다」 포함) · 칭호 · 비장고 마지막 방(비장고 동무 — 갈래마다 하나) · 무용담 교환(갈래마다 하나)</td></tr>
      <tr><td>${petCount(5)}</td><td>아주 어려운 칭호 · 귀허의 주인 첫 처치</td></tr></table>
    <ul>
      <li>바구니·알은 가방에서 「열기」로 엽니다. 바구니·알은 거래할 수 있습니다.</li>
      <li><b>겹친 동무</b>: 같은 동무는 한 마리씩입니다.
        <ul><li>이미 함께하는 동무가 알에서 나오면 친밀도가 30 오릅니다.</li>
          <li>친밀도를 가득 채운 동무면 「동무 정표」 하나를 받습니다. 거래할 수 있습니다.</li>
          <li>정표 5개는 빛나는 알 하나로 바꿉니다. 가방이나 별채 › 꼬마 동무에서 바꿉니다.</li>
          <li>조건을 채워 얻는 동무는 바로 도감에 들어옵니다. 이미 있으면 동무 주먹밥 3개를 개인 창고에 넣어 줍니다.</li></ul></li>
    </ul>
    <h4>함께 지내기</h4>
    <ul>
      <li><b>두 곳</b>: 동무는 데리고 다니거나 별채에 둡니다.
        <ul><li><b>데리고 다니는 동무</b>: 한 마리로, 조사원 카드에 함께 보입니다. 별채가 없어도 정할 수 있습니다.</li>
          <li><b>별채 동무</b>: 동무 자리만큼 둡니다. 방 안을 돌아다니며 방석·이부자리에서 자고, 먹이 그릇·놀잇감에 들립니다. 장롱·서가·층대·횃대 같은 높은 가구에는 비금·천상·은형·경요·군충·영귀 갈래만 올라앉고, 새집 횃대·그루터기·너럭바위처럼 갈래를 정한 동무 가구에는 그 갈래만 올라갑니다. 어질러진 자리·배탈은 동무마다 따로입니다.</li>
          <li>같은 동무를 두 곳에 함께 둘 수는 없습니다. 다른 곳으로 고르면 앞 자리에서 빠집니다.</li>
          <li>혼례 정인과 한 지붕에 살면 두 사람이 저마다 자기 동무를 자기 자리만큼 둡니다. 갈라서면 각자의 동무는 각자의 별채로 돌아갑니다.</li></ul></li>
      ${(() => { const PS = GD.petSlot || { base: 1, buy: [] }; return `<li><b>동무 자리</b>: 처음에는 한 사람에 ${PS.base}자리이고, 별채 › 동무 창의 「동무 자리 늘리기」로 ${(PS.buy || []).length}자리를 더 늘립니다(모두 ${PS.base + (PS.buy || []).length}자리).
        <ul>${(PS.buy || []).map((b, i) => `<li>${PS.base + i + 1}째 자리: ${[b.gil ? `${Number(b.gil).toLocaleString()}전` : '', ...Object.entries(b.items || {}).map(([id, n]) => `${esc(itemName(id))} ×${n}`)].filter(Boolean).join(' · ')}</li>`).join('')}
          <li>별채를 고칠 수 있는 곳(안전지대, 빈약한 안전지대 제외)에서 늘리고, 재료는 가방 먼저, 모자라면 창고에서 씁니다.</li>
          <li>자리가 하나뿐일 때 「별채에 두기」를 누르면 별채 동무를 바꿉니다.</li>
          <li>동무 도감은 별채 화면의 「동무」에서 엽니다.</li></ul></li>`; })()}
      <li><b>무늬</b>: ${esc(PET_SKIN.guide)}</li>
      <li><b>놀기</b>: 별채 안에서 쓰다듬기 하루 5번 · 놀아 주기 3번 · 먹이 주기 3번으로 친밀도가 오릅니다.
        <ul><li>데리고 다니는 동무도 별채 › 동무 도감의 「돌보기」로 똑같이 돌볼 수 있습니다(별채가 없어도 됩니다). 하루 횟수는 그 동무 몫으로 함께 셉니다.</li></ul>
        <ul><li>친밀도는 최대 300이고, 100이 되면 다 자란 모습이 됩니다.</li>
          <li>손님도 동무마다 하루 한 번씩 쓰다듬고 놀아 줄 수 있습니다.</li></ul></li>
      <li><b>먹이</b>: 동무 주먹밥 10전은 상점에 늘 있습니다. 별미는 다섯 가지로 생선포 · 쌀 강정 · 꿀 약과 · 풀단 · 육포, 30~50전입니다. 거점 사업에서 받는 「동무 새참 바구니」는 어느 동무에게나 좋아하는 별미처럼 듣습니다.
        <ul><li>동무마다 좋아하는 별미를 주면 더 많이 오릅니다.</li>
          <li>안 먹여도 불이익은 없습니다.</li></ul></li>
      <li>별명은 8자까지 지을 수 있고, 비우면 원래 이름으로 돌아갑니다.</li>
      <li>별채 칭호 가운데에는 알에서 같은 동무가 잇달아 나올 때 얻는 것도 있습니다.</li>
    </ul>`],
  ['mkboss', '먹그림자 · 「묵적록」 5장', `${(() => { const B = GD.boss?.mukjeok || {}, b = B.board || {}, f = B.first || {}, g = B.again || {}, x = B.fail || {}, st = B.story || {}; return `
    <p>「묵적록」 4장을 마치면 Lv${B.lv}부터 ${B.place}의 현장에서 「먹그림자」 칸으로 들어갑니다. 같은 곳의 파티원 4명까지 60초 동안 모입니다. ${esc(BOT.deep)} 판은 둘입니다.</p>
    <table class="guide-table"><tr><th>판</th><th>여는 조건과 규칙</th></tr>
      <tr><td>${esc(B.modes?.story || '이야기판')}</td><td>「묵적록」 5장의 싸움으로, 누구든 깰 수 있는 쉬운 판입니다. 혼자면 마감이 없고(여럿이면 ${st.round_s}초 안에 안 고른 사람은 방어), 회복품도 마음껏 씁니다. 같은 아홉 칸 판이지만 수법은 따로입니다: ${(st.phases || []).map(x => `「${esc(x)}」`).join(' · ')} — 떨어지는 칸에서 비키고, 점 찍힌 칸에 서서 지키고, 웅덩이를 피하고, 가운데 칸에서 방어·버티기로 이름을 지킵니다. 밀려나도 잃는 것이 없고, 처음 보내면 ${(st.first?.gil || 0).toLocaleString()}전.</td></tr>
      <tr><td>${esc(B.modes?.hard || '깊은 명부')}</td><td>${esc(B.hard_quest_name || '')}을 마치면 열립니다(보조 퀘스트 「다시 쓰는 명부」). 입장 물품은 필요 없습니다. 라운드·물품·협동 기술·물러남·쉬는 중은 귀허의 주인과 같고, ${B.min}분 안에 보내야 합니다. 아래 수치·보상은 깊은 명부 기준입니다.</td></tr></table>
    <h4>아홉 칸 명부</h4>
    <ul>
      <li>바닥이 3×3 진법 판입니다. <b>가운데 칸의 이름 획 ${b.strokes}개</b>가 다 지워지면 집니다. 머리에 「빛나는 칸 n/8 · 이름 획 n/${b.strokes}」이 보입니다.</li>
      <li><b>발걸음</b>: 라운드마다 가로·세로 이웃 칸 하나로 옮겨 설 수 있습니다(행동과 따로, 공짜). 판에서 테 두른 칸을 누르면 정해지고, 내 칸을 다시 누르면 취소합니다.</li>
      <li><b>빛나는 칸</b>에 서면 받는 피해가 ${b.lit_ward}% 줄고, 빛나는 칸이 ${b.lit_base}칸보다 많을수록 한 칸마다 그림자가 받는 피해가 ${b.lit_pct}% 늘어납니다(적으면 줄어듭니다).</li>
      <li><b>되찾기</b>: 지워진 빈칸에 서 있으면 공격 대신 고릅니다. 그 칸이 다시 빛나고 이름 획이 하나 돌아오며, 기억 조각이 한 줄 끼어듭니다.</li>
      <li><b>가운데 칸</b>에 서면 그림자가 그 사람을 더 노립니다(이목 +${b.center_pres}).</li>
    </ul>
    <h4>네 단계</h4>
    <table class="guide-table"><tr><th>단계</th><th>귀띔</th></tr>
      <tr><td>1 지워지는 칸</td><td>그림자가 판 위에 먹을 긋습니다. 어디에 서 있는지가 중요합니다.</td></tr>
      <tr><td>2 따라 쓰는 붓</td><td>그림자가 조사원들이 하는 것을 따라 합니다.</td></tr>
      <tr><td>3 발자국</td><td>한자리에 너무 오래 머물지 마세요.</td></tr>
      <tr><td>4 가운데 칸</td><td>이름을 지키는 것은 불러 주는 목소리입니다.</td></tr>
    </table>
    <ul>
      <li>그림자가 무엇을 하려는지는 라운드 띠의 낌새로 미리 보입니다. 어떻게 받아칠지는 직접 겪으며 찾아보세요.</li>
      <li>협동 기술 가운데 몇몇은 수법을 늦추거나 꺾습니다.</li>
      <li>싸우는 동안 기억 조각과 그림자의 말은 화면 아래에 잠깐 떴다 사라지고, 끝나면 전투 기록에서 모두 다시 볼 수 있습니다.</li>
    </ul>
    <h4>보상</h4>
    <ul>
      <li>처음 보내면 ${(f.gil || 0).toLocaleString()}전 · 탈것 「${f.mount_name}」 · 이름 색 「${f.name_style_name}」 · 별채 가구 「아홉 칸 명부 병풍」(Lv${B.xp_cap_lv} 이상이면 경험치는 없습니다). 그 뒤에는 하루 한 번 ${g.gil}전 · ${g.item_name} ${g.qty}개.</li>
      <li>칭호·꾸미기는 보낸 횟수·흠 없이(이름 획을 잃지 않고 아무도 물러나지 않음)로 얻습니다. 혼자 깨는 칭호는 이미 얻은 사람만 갖고, 새로 얻을 수 없습니다. 귀령초는 귀허의 주인과 같은 길(${gwPct(1)})로 나옵니다.</li>
      <li>지면 장착 장비 내구도 −${x.dur}% · 침식 +${x.er}, 바로 다시 도전할 수 있습니다. 처치 인정·보상은 하루 한 번이고, 그 뒤로는 보상 없이 다시 설 수 있습니다.</li>
    </ul>`; })()}`],
  ['ggboss', '값귀 · 「명등기」 8장', `${(() => { const B = GD.boss?.gapgwi || {}, b = B.board || {}, f = B.first || {}, g = B.again || {}, x = B.fail || {}, st = B.story || {}, d = b.delta || {}, nm = B.mech_names || {}; return `
    <p>「명등기」 7장을 마치면 Lv${B.lv ?? 47}부터 ${esc(B.place || '붉은 사당 골목')}의 현장에서 「값귀」 칸으로 들어갑니다. 같은 곳의 파티원 4명까지 60초 동안 모입니다. ${esc(BOT.deep)} 판은 둘입니다.</p>
    <table class="guide-table"><tr><th>판</th><th>여는 조건과 규칙</th></tr>
      <tr><td>${esc(B.modes?.story || '이야기판')}</td><td>8장의 싸움으로, 누구든 깰 수 있는 쉬운 판입니다. 혼자면 마감이 없고(여럿이면 ${st.round_s ?? 60}초 안에 안 고른 사람은 방어), 입장 물품이 필요 없으며 회복품도 마음껏 씁니다. 떨이 바구니·값표 맞추기만 나오고, 밀려나도 잃는 것이 없습니다. 처음 쓰러뜨리면 ${(st.first?.gil || 0).toLocaleString()}전.</td></tr>
      <tr><td>${esc(B.modes?.hard || '깊은 장부')}</td><td>${esc(B.hard_quest_name || '명등기 8장')}을 마치면 열립니다. 입장 물품은 필요 없습니다. ${B.min ?? 18}분 안에 쓰러뜨려야 합니다.</td></tr></table>
    <h4>장터와 값(섬)</h4>
    <ul>
      <li>골목은 위아래 좌판 두 줄과 가운데 거리 한 줄, 다섯 칸씩 열다섯 칸입니다. 라운드마다 가로·세로 바로 옆 칸으로 한 칸 옮겨 섭니다(행동과 따로, 맵을 눌러서). 좌판마다 값표가 붙어 있습니다.</li>
      <li>저마다 머리 위에 0~${b.max ?? 9}섬의 값이 붙습니다. 공격하면 +${d.attack ?? 1}, 협동 기술은 +${d.coop ?? 1}섬 오릅니다.</li>
      <li><b>흥정</b>: 공격 대신 값귀에게 흥정을 걸어 내 값을 ${-(b.haggle ?? -5)}섬 깎습니다. <b>값 매기기</b>: 바로 옆 칸 동료의 이름을 누르고 골라 그 값을 ${b.price ?? 3}섬 올려 줍니다.</li>
    </ul>
    <h4>깊은 장부의 수법 — 귀띔</h4>
    <table class="guide-table"><tr><th>수법</th><th>귀띔</th></tr>
      <tr><td>${esc(nm.judge || '판결 망치')}</td><td>망치는 내려칠 자리를 먼저 붉게 칠해 둡니다.</td></tr>
      <tr><td>${esc(nm.bargain || '바가지')}</td><td>몸값이 비싼 사람이 값을 치릅니다.</td></tr>
      <tr><td>${esc(nm.ledger || '장부 맞추기')}</td><td>장부는 셈이 맞아야 덮입니다.</td></tr>
      <tr><td>${esc(nm.tether || '외상 줄')}</td><td>외상으로 묶인 사이는 너무 멀어도, 너무 가까워도 탈이 납니다.</td></tr>
      <tr><td>${esc(nm.close || '장 닫힘')}</td><td>장은 한쪽 끝부터 파합니다.</td></tr></table>
    <ul>
      <li>무엇이 언제 떨어지는지는 맵 위 숫자로 미리 보이고, 체력이 줄수록 수법이 겹쳐 쌓입니다. 귀띔은 여기까지입니다 — 어떻게 받아칠지는 장부를 몇 번 덮여 보며 직접 알아내세요.</li>
    </ul>
    <h4>보상</h4>
    <ul>
      <li>깊은 장부에서 처음 쓰러뜨리면 ${(f.gil || 0).toLocaleString()}전과 필요 경험치의 ${f.xp ?? 0.5}배(Lv${B.xp_cap_lv} 이상이면 경험치 없음) · 탈것 「${f.mount_name}」 · 이름 색 「${f.name_style_name}」 · 별채 가구 「값을 덮은 대저울」, 그 뒤에는 하루 한 번 ${(g.gil || 0).toLocaleString()}전.</li>
      <li>칭호는 쓰러뜨린 횟수·흠 없이(아무도 물러나지 않음)로 얻습니다. 혼자 깨는 칭호는 이미 얻은 사람만 갖고, 새로 얻을 수 없습니다. 테두리는 처음, 바탕 무늬는 3번, 낙관 「價」는 10번 쓰러뜨리면 받습니다.</li>
      <li>지면 장착 장비 내구도 −${x.dur ?? 10}% · 침식 +${x.er ?? 10}, 바로 다시 도전할 수 있습니다. 처치 인정·보상은 하루 한 번이고, 그 뒤로는 보상 없이 다시 설 수 있습니다.</li>
    </ul>`; })()}`],
  ['byboss', '백야 · 「명등기」 16장', `${(() => { const B = GD.boss?.baekya || {}, b = B.board || {}, f = B.first || {}, g = B.again || {}, x = B.fail || {}, st = B.story || {}, nm = B.mech_names || {}, wn = b.wn || {}; return `
    <p>「명등기」 16장에서 맹약 마당의 「백야」와 싸웁니다(Lv${B.lv ?? 50}부터, 맹약 마당 현장의 「백야」 칸). 같은 곳의 파티원 4명까지 60초 동안 모이고(${esc(BOT.deep)}), 깊은 판은 ${B.min ?? 18}분 안에 이겨야 합니다. 판은 둘입니다.</p>
    <table class="guide-table"><tr><th>판</th><th>여는 조건과 규칙</th></tr>
      <tr><td>${esc(B.modes?.story || '이야기판')}</td><td>16장의 싸움으로, 누구든 깰 수 있는 쉬운 판입니다. 마감이 없고(여럿이면 ${st.round_s ?? 60}초), 밀려나도 잃는 것이 없습니다. 멈춘 물방울·흔들리는 등만 나오고 흰 밤에 시간 제한이 없습니다. 처음 이기면 ${(st.first?.gil || 0).toLocaleString()}전.</td></tr>
      <tr><td>${esc(B.modes?.hard || '깊은 흰 밤')}</td><td>${esc(B.hard_quest_name || '명등기 17장')}을 마치면 열립니다. 입장 물품은 필요 없습니다.</td></tr></table>
    <h4>맹약 마당</h4>
    <ul>
      <li>바깥 고리 등 기둥 일곱 칸, 안쪽 마당 일곱 칸, 가운데 백야로 되어 있습니다. 라운드마다 바로 옆 칸으로 한 칸 옮겨 섭니다(행동과 따로, 맵을 눌러서).</li>
      <li>켜진 등이 많을수록 주는 피해가 크고 받는 피해가 작습니다. 꺼진 등은 그 등 기둥 칸에서 「등 켜기」로 다시 켭니다.</li>
      <li>백야의 공격은 허공에 멈춰 숫자를 셉니다. 등이 꺼진 쪽의 화살은 숫자가 줄지 않습니다(멈춤).</li>
      <li><b>등 켜기</b>·<b>걷어 내기</b>는 늘 쓸 수 있지만, 정확한 라운드(!)에 눌러야 통합니다. 일찍 누르면 그 라운드를 버립니다.</li>
      <li><b>바램</b>: 화살·가루에 닿으면 쌓여 받는 피해가 늘고, 세 겹이면 다음 라운드에 꼼짝 못 합니다. 회복품이나 의무관·진법가의 협동 기술이 덜어 줍니다.</li>
    </ul>
    <h4>깊은 판의 수법 — 귀띔</h4>
    <table class="guide-table"><tr><th>수법</th><th>귀띔</th></tr>
      <tr><td>${esc(nm.arrow || '화살비')}</td><td>허공에 멈춘 화살도 언젠가는 떨어집니다.</td></tr>
      <tr><td>${esc(nm.brush || '붉은 붓')}</td><td>붓이 칠한 쪽을 눈여겨보세요.</td></tr>
      <tr><td>${esc(nm.drop || '물방울·흰 가루')}</td><td>물은 모이고, 가루는 흩어집니다.</td></tr>
      <tr><td>${esc(nm.tower || '등 기둥 탑')}</td><td>하얀 기둥은 곁에 선 사람 수를 셉니다.</td></tr>
      <tr><td>${esc(nm.gust || '꺼져 가는 등')}</td><td>흔들리는 불은 제때 손봐야 꺼지지 않습니다.</td></tr>
      <tr><td>${esc(nm.big || '굵은 화살')}</td><td>혼자 피하기 어려운 화살도 곁에서는 손이 닿습니다.</td></tr>
      <tr><td>${esc(nm.clock || '멈춤 시계')}</td><td>모래시계가 다하면 걸음이 묶입니다.</td></tr>
      <tr><td>${esc(nm.wn || '흰 밤')}</td><td>마지막에는 마당이 모두 어두워집니다. 밤을 밝히는 것은 등입니다.</td></tr></table>
    <ul>
      <li>체력이 줄수록 수법이 겹쳐 쌓입니다. 귀띔은 여기까지입니다 — 흰 밤을 몇 번 겪으며 받아치는 법을 직접 알아내세요.</li>
    </ul>
    <h4>보상</h4>
    <ul>
      <li>깊은 판에서 처음 이기면 ${(f.gil || 0).toLocaleString()}전과 필요 경험치의 ${f.xp ?? 0.5}배(Lv${B.xp_cap_lv} 이상이면 경험치 없음) · 탈것 「${f.mount_name}」 · 이름 색 「${f.name_style_name}」 · 별채 가구 「맹약 마당 등 기둥」, 그 뒤에는 하루 한 번 ${(g.gil || 0).toLocaleString()}전.</li>
      <li>칭호는 이긴 횟수·흠 없이로 얻습니다. 혼자 깨는 칭호는 이미 얻은 사람만 갖고, 새로 얻을 수 없습니다. 테두리는 처음, 바탕 무늬는 3번, 낙관 「宵」는 10번 이기면 받습니다.</li>
      <li>지면 장착 장비 내구도 −${x.dur ?? 10}% · 침식 +${x.er ?? 10}, 바로 다시 도전할 수 있습니다. 처치 인정·보상은 하루 한 번이고, 그 뒤로는 보상 없이 다시 설 수 있습니다.</li>
    </ul>`; })()}`],
  ['dhboss', '도해수 · 「도해록」 5장', `${(() => { const B = GD.boss?.dohaesu || {}, b = B.board || {}, f = B.first || {}, g = B.again || {}, x = B.fail || {}, st = B.story || {}, nm = B.mech_names || {}; return `
    <p>「도해록」 5장에서 ${esc(B.place || '뒤집힌 물목')}의 「${esc(B.name || '도해수')}」와 싸웁니다(Lv${B.lv ?? 51}부터, 현장의 「${esc(B.name || '도해수')}」 칸). 틈에 끼어 버둥대는 바다 거인을 떼어 내 제 바다로 돌려보내는 싸움입니다. 판은 둘입니다.</p>
    <table class="guide-table"><tr><th>판</th><th>여는 조건과 규칙</th></tr>
      <tr><td>${esc(B.modes?.story || '이야기판')}</td><td>5장의 싸움으로, 혼자서도 깰 수 있는 쉬운 판입니다. 혼자면 마감이 없고(여럿이면 ${st.round_s ?? 60}초), 입장 물품이 필요 없으며 회복품도 마음껏 씁니다. 해류·물보라·머리 들기만 나오고, 틈에 빨려 들어도 떨어지지 않고 체력 ${st.board?.fall_hp ?? 40}을 잃은 채 모서리로 돌아옵니다. 처음 돌려보내면 ${(st.first?.gil || 0).toLocaleString()}전.</td></tr>
      <tr><td>${esc(B.modes?.hard || '깊은 물목')}</td><td>${esc(B.hard_quest_name || '도해록 5장')}을 마치면 열립니다. 같은 곳의 파티원 ${B.hard_min ?? 2}명에서 4명까지 함께 섭니다(입장 물품은 필요 없음). ${B.min ?? 18}분 안에 돌려보내야 합니다.</td></tr></table>
    <h4>물목</h4>
    <ul>
      <li>쪽빛 바다 네 칸 네 줄, 가운데 네 칸은 갈라진 틈입니다. 라운드마다 가로·세로 바로 옆 칸으로 한 칸 옮겨 섭니다(행동과 따로, 맵을 눌러서). 틈 칸에 서 있으면 받는 피해가 ${b.rift_hurt ?? 20}% 늘어납니다.</li>
      <li><b>밀림</b>: 물살은 라운드 이동이 끝난 뒤 정한 방향으로 사람을 밉니다. 가장자리에 등을 대면 벽에 막히고, 「버티기」를 고르면 한 칸 덜 밀립니다. 밀린 길은 맵에 화살표로 남습니다.</li>
      <li><b>떨어짐</b>: 깊은 물목에서 틈으로 밀려 들어가면 빨려 들어 그 싸움에서 빠지고, 다시 합류할 수 없습니다(체력·회생 부적과 상관없음). 이야기판은 떨어지는 대신 체력 ${st.board?.fall_hp ?? 40}을 잃습니다.</li>
      <li><b>길 알려 주기</b>: 빛나는 모서리 칸(머리 칸)에 서서, 도해수가 머리를 드는 정확한 라운드(!)에 누르면 크게 휘청입니다. 단추는 늘 떠 있지만 때가 아니면 그 라운드를 버립니다. 머리 칸은 체력 구간마다 옮겨 갑니다.</li>
      <li>정해진 라운드까지 체력을 75·50·25% 아래로 깎지 못하면 도해수가 거세져 받는 피해가 늘어납니다(맵 아래에 남은 라운드가 보입니다).</li>
    </ul>
    <h4>방패 없이 서는 파티의 태세</h4>
    <ul>
      <li>도해수·땅울이의 깊은 판에서, 방패 직업(호위 무사·혈기사)이 없는 파티는 모이는 동안 대기실에서 태세를 고를 수 있습니다. 싸움이 시작되면 바꿀 수 없습니다.</li>
      <li><b>버팀 태세</b>: 받는 피해가 줄고 이목이 오르는 대신 주는 피해가 줄어, 내가 방패 노릇을 합니다. 치유 직업(의무관·진법가)도 없을 때만 고를 수 있습니다.</li>
      <li><b>몰아치기 태세</b>: 주는 피해가 늘고 받는 피해도 늘어납니다.</li>
      <li>정확한 수치는 대기실 단추에 적혀 있습니다.</li>
    </ul>
    <h4>깊은 물목의 수법 — 귀띔</h4>
    <table class="guide-table"><tr><th>수법</th><th>귀띔</th></tr>
      <tr><td>${esc(nm.current || '해류')}</td><td>물은 화살표 쪽으로 흐르고, 흐르는 쪽 끝에 틈이 있는지 보세요.</td></tr>
      <tr><td>${esc(nm.surge || '해류 뒤집힘')}</td><td>뒤집힌 물은 더 멀리 밉니다.</td></tr>
      <tr><td>${esc(nm.spray || '물보라 덮침')}</td><td>물보라는 떨어질 자리를 미리 부풀립니다.</td></tr>
      <tr><td>${esc(nm.tentacle || '촉수 감기')}</td><td>묶인 두 사람은 서로 멀어져야 풀립니다.</td></tr>
      <tr><td>${esc(nm.whirl || '소용돌이 기둥')}</td><td>기둥은 물을 따라 흘러 다닙니다.</td></tr>
      <tr><td>${esc(nm.wet || '젖은 몸')}</td><td>젖은 몸은 물살에 더 멀리 떠밀립니다(${b.wet?.max ?? 3}겹까지). 바다 쪽 길을 알려 주면 마릅니다.</td></tr>
      <tr><td>${esc(nm.breath || '틈의 숨')}</td><td>마지막에는 틈이 숨을 들이쉽니다. 여럿이 함께 길을 알려 줘야 막힙니다.</td></tr></table>
    <ul>
      <li>체력이 줄수록 수법이 겹쳐 쌓입니다. 귀띔은 여기까지입니다 — 물목을 몇 번 겪으며 받아치는 법을 직접 알아내세요.</li>
    </ul>
    <h4>보상</h4>
    <ul>
      <li>깊은 물목에서 처음 돌려보내면 ${(f.gil || 0).toLocaleString()}전과 필요 경험치의 ${f.xp ?? 0.5}배(Lv${B.xp_cap_lv ?? 55} 이상이면 경험치 없음)${f.mount_name ? ` · 탈것 「${esc(f.mount_name)}」` : ''}${f.furniture_name ? ` · 별채 가구 「${esc(f.furniture_name)}」` : ''}, 그 뒤에는 하루 한 번 ${(g.gil || 0).toLocaleString()}전.</li>
      <li>처음 돌려보내면 칭호 「물목을 연 이」를 받고, 10번 돌려보내면 낙관 「渡」를 받습니다. 땅울이도 깊은 판에서 잠재우면 칭호 「도해록의 끝」과 이름 색 「${esc(B.both?.name_style_name || '물때')}」.</li>
      <li>지면 장착 장비 내구도 −${x.dur ?? 10}% · 침식 +${x.er ?? 10}, 바로 다시 도전할 수 있습니다. 처치 인정·보상은 하루 한 번이고, 그 뒤로는 보상 없이 다시 설 수 있습니다.</li>
    </ul>`; })()}`],
  ['duboss', '땅울이 · 「도해록」 13장', `${(() => { const B = GD.boss?.ttangul || {}, b = B.board || {}, f = B.first || {}, g = B.again || {}, x = B.fail || {}, st = B.story || {}, nm = B.mech_names || {}; return `
    <p>「도해록」 13장에서 ${esc(B.place || '고임터')}의 「${esc(B.name || '땅울이')}」와 싸웁니다(${st.lv != null && st.lv !== B.lv ? `${esc(B.modes?.story || '이야기판')}은 Lv${st.lv}부터, ${esc(B.modes?.hard || '깊은 고임터')}은 Lv${B.lv ?? 55}부터` : `Lv${B.lv ?? 55}부터`}, 현장의 「${esc(B.name || '땅울이')}」 칸). 막힌 지맥에 아파 날뛰는 땅울이를, 돌판 위에서 버티며 진정시키는 싸움입니다. 판은 둘입니다.</p>
    <table class="guide-table"><tr><th>판</th><th>여는 조건과 규칙</th></tr>
      <tr><td>${esc(B.modes?.story || '이야기판')}</td><td>13장의 싸움으로, 혼자서도 깰 수 있는 쉬운 판입니다. 혼자면 마감이 없고(여럿이면 ${st.round_s ?? 60}초), 입장 물품이 필요 없으며 회복품도 마음껏 씁니다. 땅울음·산사태와 마지막 몸부림 ${st.board?.final?.rounds ?? 2}라운드만 나오고, 구덩이로 미끄러져도 떨어지지 않고 체력 ${st.board?.fall_hp ?? 40}을 잃은 채 기어 올라옵니다. 처음 잠재우면 ${(st.first?.gil || 0).toLocaleString()}전.</td></tr>
      <tr><td>${esc(B.modes?.hard || '깊은 고임터')}</td><td>${esc(B.hard_quest_name || '도해록 13장')}을 마치면 열립니다. 같은 곳의 파티원 ${B.hard_min ?? 2}명에서 4명까지 함께 섭니다(입장 물품은 필요 없음). ${B.min ?? 18}분 안에 잠재워야 합니다.</td></tr></table>
    <h4>고임터 돌판</h4>
    <ul>
      <li>육각 돌판 열아홉 칸 — 가운데 땅울이, 안쪽 고리 여섯, 바깥 고리 열둘입니다. 판 밖은 빛이 고인 구덩이입니다. 라운드마다 바로 옆 칸으로 한 칸 옮겨 섭니다(행동과 따로, 맵을 눌러서).</li>
      <li><b>밀림</b>: 산사태·바위·돌주먹은 라운드 이동이 끝난 뒤 사람을 바깥쪽이나 굴러가는 쪽으로 밉니다. 「버티기」를 고르면 한 칸 덜 밀립니다. 밀린 길은 맵에 화살표로 남습니다.</li>
      <li><b>떨어짐</b>: 깊은 고임터에서 판 밖이나 무너진 칸으로 밀리거나 디디면 구덩이로 떨어져 그 싸움에서 빠지고, 다시 합류할 수 없습니다. 이야기판은 떨어지는 대신 체력 ${st.board?.fall_hp ?? 40}을 잃습니다.</li>
      <li><b>끌개 멈추기</b>: 바깥 고리 네 곳의 끌개가 돌면 땅울이가 기운을 끌어옵니다. 쐐기돌(무너진 칸 둘레에 굴러 나옴, 그 칸으로 옮겨 서면 줍고 한 사람 하나)을 든 채 끌개 칸에서, 끌개가 도는 정확한 라운드(!)에 누르면 끌개가 한동안 멈추고 땅울이가 휘청입니다.</li>
      <li>정해진 라운드까지 체력을 75·50·25% 아래로 깎지 못하면 땅울이가 거세져 받는 피해가 늘어납니다.</li>
    </ul>
    <h4>깊은 고임터의 수법 — 귀띔</h4>
    <table class="guide-table"><tr><th>수법</th><th>귀띔</th></tr>
      <tr><td>${esc(nm.slide || '산사태 밀기')}</td><td>흙더미는 땅울이가 기우는 쪽에 쌓입니다.</td></tr>
      <tr><td>${esc(nm.weight || '땅의 무게')}</td><td>내려앉는 돌판은 한동안 구멍으로 남고, 금 간 자리는 두 번째에 영영 무너집니다.</td></tr>
      <tr><td>${esc(nm.pull || '끌개')}</td><td>도는 끌개는 손에 든 돌로만 멈춥니다.</td></tr>
      <tr><td>${esc(nm.fist || '돌주먹')}</td><td>주먹은 가장 눈에 띄는 이를 노리고, 맞은 이를 뒤로 밉니다.</td></tr>
      <tr><td>${esc(nm.boulder || '굴러오는 바위')}</td><td>바위는 한 줄로만 굴러갑니다.</td></tr>
      <tr><td>${esc(nm.shave || '판 깎기')}</td><td>마지막에는 판이 좁아집니다. 그 뒤 ${esc(nm.final || '마지막 몸부림')} ${b.final?.rounds ?? 3}라운드는 돌판이 기웁니다.</td></tr></table>
    <ul>
      <li>체력이 줄수록 수법이 겹쳐 쌓입니다. 귀띔은 여기까지입니다 — 돌판에서 몇 번 버텨 보며 받아치는 법을 직접 알아내세요.</li>
    </ul>
    <h4>보상</h4>
    <ul>
      <li>깊은 고임터에서 처음 잠재우면 ${(f.gil || 0).toLocaleString()}전과 필요 경험치의 ${f.xp ?? 0.5}배(Lv${B.xp_cap_lv ?? 55} 이상이면 경험치 없음)${f.mount_name ? ` · 탈것 「${esc(f.mount_name)}」` : ''}${f.furniture_name ? ` · 별채 가구 「${esc(f.furniture_name)}」` : ''}, 그 뒤에는 하루 한 번 ${(g.gil || 0).toLocaleString()}전.</li>
      <li>처음 잠재우면 칭호 「땅울음을 잠재운 이」와 테두리 「땅울림」을 받습니다. 도해수도 깊은 판에서 돌려보내면 칭호 「도해록의 끝」과 이름 색 「${esc(B.both?.name_style_name || '물때')}」.</li>
      <li>지면 장착 장비 내구도 −${x.dur ?? 10}% · 침식 +${x.er ?? 10}, 바로 다시 도전할 수 있습니다. 처치 인정·보상은 하루 한 번이고, 그 뒤로는 보상 없이 다시 설 수 있습니다.</li>
    </ul>`; })()}`],
  ['cxboss', '천형수 · 「수결전」 6장', `${(() => { const B = GD.boss?.cheonhyeong || {}, b = B.board || {}, f = B.first || {}, g = B.again || {}, x = B.fail || {}, st = B.story || {}, nm = B.mech_names || {}, fl = b.fall?.inside || {}; return `
    <p>「${esc(B.arc || '수결전')}」 6장에서 ${esc(B.place || '갈무리 터')}의 「${esc(B.name || '천형수')}」와 싸웁니다(Lv${B.lv ?? 55}부터, 현장의 「${esc(B.name || '천형수')}」 칸). 한 몸에 붙은 여러 발로 아파 몸부림치는 천형수의 숨을 틔워 가라앉히는 싸움입니다. 판은 둘입니다.</p>
    <table class="guide-table"><tr><th>판</th><th>여는 조건과 규칙</th></tr>
      <tr><td>${esc(B.modes?.story || '이야기판')}</td><td>6장의 싸움으로, 혼자서도 깰 수 있는 쉬운 판입니다. 혼자면 마감이 없고(여럿이면 ${st.round_s ?? 60}초), 입장 물품이 필요 없으며 회복품도 마음껏 씁니다. 몸에 엉겨 붙어도 빠지지 않고 체력 ${st.board?.fall_hp ?? 40}을 잃은 채 옆구리로 돌아옵니다. 처음 가라앉히면 ${(st.first?.gil || 0).toLocaleString()}전.</td></tr>
      <tr><td>${esc(B.modes?.hard || '깊은 보관실')}</td><td>${esc(B.hard_quest_name || '「수결전」 6장')}을 마치면 열립니다. 같은 곳의 파티원 ${B.hard_min ?? 2}명에서 4명까지 함께 섭니다(혼자라면 동료 봇과, 입장 물품은 필요 없음). ${B.min ?? 18}분 안에 가라앉혀야 합니다.</td></tr></table>
    <h4>보관실</h4>
    <ul>
      <li>다섯 칸 다섯 줄 보관실입니다. 네 모서리는 벽, 가운데 세 칸이 천형수의 몸, 그 위아래 빛나는 두 칸이 옆구리입니다. 라운드마다 가로·세로 바로 옆 칸으로 한 칸 옮겨 섭니다(행동과 따로, 맵을 눌러서).</li>
      <li><b>들숨·날숨</b>: 숫자가 다 되면 모두 몸 쪽으로 한 칸 끌리고, 다음 라운드 날숨에 바깥으로 한 칸 밀립니다. 「버티기」면 한 칸 덜 움직입니다.</li>
      <li><b>엉겨 붙음</b>: 몸 칸(또는 엉긴 살 속으로 잠긴 칸)에 들어가면 몸 안에 갇혀 행동할 수 없고 체력이 깎입니다. 동료가 옆구리 칸에서 「이름 부르기」로 불러 주면 빠져나옵니다. 깊은 보관실에서 ${fl.rounds ?? 3}라운드 안에 아무도 부르지 못하면 그 싸움에서 빠지고, 천형수가 그 사람의 재주를 흉내 냅니다.</li>
      <li><b>숨 틔우기</b>: 옆구리 칸에서, 옆구리가 굳는 정확한 라운드(!)에 누르면 천형수가 크게 휘청입니다. 단추는 늘 떠 있지만 때가 아니면 그 라운드를 버립니다.</li>
      <li><b>한 몸</b>: 깊은 보관실에서는 몸 위쪽과 아래쪽 양쪽에서 함께 쳐야 제 피해가 들어갑니다(한쪽뿐이면 ${Math.round((b.sides?.mul ?? 0.5) * 100)}%).</li>
      <li>정해진 라운드까지 체력을 75·50·25% 아래로 깎지 못하면 천형수가 거세져 받는 피해가 늘어납니다(맵 아래에 남은 라운드가 보입니다).</li>
    </ul>
    <h4>깊은 보관실의 수법 — 귀띔</h4>
    <table class="guide-table"><tr><th>수법</th><th>귀띔</th></tr>
      <tr><td>${esc(nm.breath4 || '들숨·날숨')}</td><td>숨이 가빠질수록 들숨이 잦아지고, 벽가의 칸이 숨에 먹힙니다.</td></tr>
      <tr><td>${esc(nm.feet || '엉킨 발')}</td><td>발이 짚을 칸은 숫자로 미리 보입니다.</td></tr>
      <tr><td>${esc(nm.mark || '이름 지운 표식')}</td><td>같은 표식이 붙은 두 사람은 함께 서면 안 됩니다.</td></tr>
      <tr><td>${esc(nm.stifle || '숨 멎음')}</td><td>마지막에는 숨이 멎습니다. 한 사람으로는 모자랍니다.</td></tr></table>
    <ul><li>체력이 줄수록 수법이 겹쳐 쌓입니다. 귀띔은 여기까지입니다 — 보관실에서 몇 번 겪으며 받아치는 법을 직접 알아내세요.</li></ul>
    <h4>보상</h4>
    <ul>
      <li>깊은 보관실에서 처음 가라앉히면 ${(f.gil || 0).toLocaleString()}전${f.furniture_name ? ` · 별채 가구 「${esc(f.furniture_name)}」` : ''}${f.mount_name ? ` · 탈것 「${esc(f.mount_name)}」` : ''}, 그 뒤에는 하루 한 번 ${(g.gil || 0).toLocaleString()}전.</li>
      <li>처음 가라앉히면 칭호 「숨을 돌려준 이」와 동무 무늬 「갈무리 뒤주 정령」(금 간 장독 정령 동무), 10번 가라앉히면 낙관 「息」. 수계자도 깊은 판에서 이기면 칭호 「${esc(B.arc || '수결전')}의 끝」과 이름 색 「${esc(B.both?.name_style_name || '숨결')}」.</li>
      <li>지면 장착 장비 내구도 −${x.dur ?? 10}% · 침식 +${x.er ?? 10}, 바로 다시 도전할 수 있습니다. 처치 인정·보상은 하루 한 번이고, 그 뒤로는 보상 없이 다시 설 수 있습니다.</li>
    </ul>`; })()}`],
  ['sgboss', '수계자 · 「수결전」 14장', `${(() => { const B = GD.boss?.sugyeja || {}, b = B.board || {}, f = B.first || {}, g = B.again || {}, x = B.fail || {}, st = B.story || {}, nm = B.mech_names || {}, fl = b.fall?.beyond || {}; return `
    <p>「${esc(B.arc || '수결전')}」 14장에서 ${esc(B.place || '방벽 안')}의 「${esc(B.name || '수계자')}」와 싸웁니다(Lv${B.lv ?? 55}부터, 현장의 「${esc(B.name || '수계자')}」 칸). 바위손은 치지 않습니다 — 벽이 그 몸을 빌려 당기는 빛줄기를 끊어 당김을 꺾는 싸움이고, 게이지도 「${esc(B.gauge || '당김')}」입니다. 판은 둘입니다.</p>
    <table class="guide-table"><tr><th>판</th><th>여는 조건과 규칙</th></tr>
      <tr><td>${esc(B.modes?.story || '이야기판')}</td><td>14장의 싸움으로, 혼자서도 깰 수 있는 쉬운 판입니다. 혼자면 마감이 없고(여럿이면 ${st.round_s ?? 60}초), 입장 물품이 필요 없으며 회복품도 마음껏 씁니다. 벽 너머로 넘어가도 빠지지 않고 체력 ${st.board?.fall_hp ?? 40}을 잃은 채 마른 턱으로 돌아옵니다. 처음 끊으면 ${(st.first?.gil || 0).toLocaleString()}전.</td></tr>
      <tr><td>${esc(B.modes?.hard || '깊은 방벽')}</td><td>${esc(B.hard_quest_name || '「수결전」 14장')}을 마치면 열립니다. 같은 곳의 파티원 ${B.hard_min ?? 2}명에서 4명까지 함께 섭니다(혼자라면 동료 봇과, 입장 물품은 필요 없음). ${B.min ?? 18}분 안에 당김을 꺾어야 합니다.</td></tr></table>
    <h4>방벽 앞</h4>
    <ul>
      <li>여섯 칸 네 줄 방벽 앞 바닥과, 그 아래에 그린 벽 너머 네 칸 두 줄. 오른쪽 끝 줄이 벽, 왼쪽 끝 줄이 마른 턱입니다. 라운드마다 가로·세로 바로 옆 칸으로 한 칸 옮겨 섭니다(행동과 따로, 맵을 눌러서).</li>
      <li><b>쓸림</b>: 숫자가 다 되면 마른 턱 밖의 모두가 벽 쪽으로 한 칸 쓸립니다. 「버티기」면 제자리. 마른 턱에서는 공격이 ${Math.round((b.far?.mul ?? 0.5) * 100)}%만 닿습니다.</li>
      <li><b>벽 너머</b>: 벽으로 끌려 들어가면 벽 너머 판으로 넘어갑니다. 깊은 방벽에서 ${fl.rounds ?? 6}라운드 안에 「돌아오는 틈」(초록 칸)에 서야 마른 턱으로 돌아오고, 못 가면 그 싸움에서 빠집니다. 벽 너머에서는 수계자에게 공격이 닿지 않습니다.</li>
      <li><b>손 잡기</b>: 이웃 칸끼리 「손 잡기」로 사슬을 이으면, 사슬 한쪽 끝이 마른 턱에 닿아 있는 동안 쓸리지 않습니다. 사슬이 벽 앞까지 닿으면 벽 너머에서 손 잡기를 한 동료가 사슬로 돌아옵니다. 이어진 사슬은 맵에 줄로 보입니다.</li>
      <li><b>당김 끊기</b>: 빛나는 닻 칸에서, 빛줄기가 팽팽한 정확한 라운드(!)에 누르면 당김이 크게 흔들립니다. 깊은 방벽에서는 앞면과 벽 너머 뒷면을 같은 라운드에 함께 끊어야 합니다(둘이 싸울 때는 앞면만).</li>
      <li>정해진 라운드까지 당김을 75·50·25% 아래로 꺾지 못하면 벽이 더 세게 당겨 받는 피해가 늘어납니다.</li>
    </ul>
    <h4>깊은 방벽의 수법 — 귀띔</h4>
    <table class="guide-table"><tr><th>수법</th><th>귀띔</th></tr>
      <tr><td>들썩이는 돌</td><td>방금 떠난 돌은 아직 흔들립니다.</td></tr>
      <tr><td>${esc(nm.debris || '끌려온 것')}</td><td>날아오는 널판은 한 줄을 쓸고, 받아 낸 널판은 그 자리에 걸립니다.</td></tr>
      <tr><td>${esc(nm.hand || '손 바꿔 대기')}</td><td>바위손은 가장 앞에 선 이를 벽 쪽으로 쓸어 냅니다.</td></tr>
      <tr><td>${esc(nm.collapse || '무너지는 벽')}</td><td>마지막에는 벽 앞 줄이 무너지고, 빛줄기 넷이 차례로 당겨집니다.</td></tr></table>
    <ul><li>체력이 줄수록 수법이 겹쳐 쌓입니다. 귀띔은 여기까지입니다 — 방벽 앞에서 몇 번 버텨 보며 받아치는 법을 직접 알아내세요.</li></ul>
    <h4>보상</h4>
    <ul>
      <li>깊은 방벽에서 처음 당김을 끊으면 ${(f.gil || 0).toLocaleString()}전${f.furniture_name ? ` · 별채 가구 「${esc(f.furniture_name)}」` : ''}${f.mount_name ? ` · 탈것 「${esc(f.mount_name)}」` : ''}, 그 뒤에는 하루 한 번 ${(g.gil || 0).toLocaleString()}전.</li>
      <li>처음 끊으면 칭호 「당김을 끊은 이」와 테두리 「방벽」. 천형수도 깊은 판에서 이기면 칭호 「${esc(B.arc || '수결전')}의 끝」과 이름 색 「${esc(B.both?.name_style_name || '숨결')}」.</li>
      <li>지면 장착 장비 내구도 −${x.dur ?? 10}% · 침식 +${x.er ?? 10}, 바로 다시 도전할 수 있습니다. 처치 인정·보상은 하루 한 번이고, 그 뒤로는 보상 없이 다시 설 수 있습니다.</li>
    </ul>`; })()}`],
  ['ugboss', '무용담 · 가장 어려운 판', `${(() => { const U = GD.ultimate || {}, T = U.tokens || {}; return `
    <p>객사 이야기꾼 춘보가 부풀린 무용담이 퍼지자, 보낸 우두머리들이 이야기 속 모습으로 더 사납게 다시 깨어납니다. 이야기판 → 깊은 판 다음의 셋째 판입니다. 판마다 그 이야기를 들려주는 사람의 퀘스트를 마치면 열립니다 — 구중 봉연 나루지기 덕삼(요인록을 마친 뒤), 묵창 주막 홍매댁(묵적록을 마친 뒤), 남문 수로 선착 등지기 차랑(명등기를 마친 뒤). 넷째 판 「무용담 · 도해수」(1막 도해수 → 2막 땅울이)는 Lv55에서 도해록 15장을 마치고 도해수·땅울이의 깊은 판을 모두 이기면 열립니다. 다섯째 판 「${esc(U.boards?.cheonhyeong?.name || '무용담 · 천형수')}」(1막 천형수 → 2막 수계자)는 Lv${U.boards?.cheonhyeong?.level ?? 55}에서 「수결전」 15장을 마치고 천형수·수계자의 깊은 판을 모두 이기면 열립니다.</p>
    <table class="guide-table"><tr><th>판</th><th>순서</th><th>들어가는 곳</th></tr>
      ${['gwiheo', 'mukjeok', 'gapgwi', 'dohaesu', 'cheonhyeong'].map(k => U.boards?.[k]).filter(Boolean).map(b => `<tr><td>${esc(b.name)}</td><td>${b.boss === 'gwiheo' ? '구중 봉주 → 귀허의 주인' : b.boss === 'gapgwi' ? '값귀 → 백야' : b.boss === 'dohaesu' ? '도해수 → 땅울이' : b.boss === 'cheonhyeong' ? '천형수 → 수계자' : '먹그림자'}</td><td>${esc(b.place || '')}${b.level && b.level !== U.level ? ` · Lv${b.level}` : ''}</td></tr>`).join('')}
    </table>
    <h4>들어가기</h4>
    <ul>
      <li>Lv${U.level ?? 50}만, 같은 곳의 파티원 ${(U.party || [2, 4])[0]}~${(U.party || [2, 4])[1]}명이 함께 들어갑니다(혼자는 들어갈 수 없음). 그 보스의 깊은 판을 한 번 이상 깨야 합니다(무용담 · 값귀는 값귀·백야, 무용담 · 도해수는 도해수·땅울이의 깊은 판 둘 다 — 무용담 · 도해수는 Lv${U.boards?.dohaesu?.level ?? 55}부터, 「도해록」 15장을 마친 뒤 · 무용담 · 천형수는 천형수·수계자의 깊은 판 둘 다 — Lv${U.boards?.cheonhyeong?.level ?? 55}부터, 「수결전」 15장을 마친 뒤).</li>
      <li>횟수 제한이 없고, 져도 잃는 것이 없습니다(장비·침식·재도전 대기 없음). 회복품은 한 사람 셋까지입니다.</li>
    </ul>
    <h4>아무것도 알려 주지 않는 판</h4>
    <p>무용담은 이야기꾼이 부풀린 이야기라, 이야기마다 무엇이 튀어나올지 아무도 모릅니다. 이 도움말에도, 싸움 화면에도 수법을 받아치는 법은 적혀 있지 않고 글로 된 낌새도 뜨지 않습니다. 맵 위에 무엇이 떠오르는지 지켜보고, 쓰러지며 하나씩 알아내고, 동료와 역할을 나눠 파훼해 나가는 판입니다.</p>
    <h4>싸우는 법</h4>
    <ul>
      <li>다섯 판 모두 맵 위에서 싸우고, 한 라운드에 이웃 칸 한 칸씩 옮겨 섭니다. 그 판 전용 단추가 늘 떠 있습니다.</li>
      <li>막마다 마지막에 전멸기가 한 번 옵니다. 하나라도 놓치면 그 자리에서 전멸합니다.</li>
      <li>막마다 정해진 라운드 안에 쓰러뜨리지 못해도 전멸합니다. 전멸하면 그 도전은 실패로 끝나고, 다시 열면 첫 막부터 합니다. 수법과 전멸기를 모두 처리하고 최고 장비를 갖추면 반드시 깰 수 있게 맞췄습니다. 우두머리 체력은 함께 선 사람의 실제 공격력이 아니라 그 판의 최고 장비(무용담 셋은 Lv50·8단계, 무용담 · 도해수는 Lv55·9단계, 무용담 · 천형수는 Lv55·10단계·기술 55단계) 공격력으로 정해집니다.</li>
    </ul>
    <h4>수법을 놓치면</h4>
    <ul>
      <li>놓친 수법의 피해와 함께, 함께 선 모두가 조금씩 다칩니다.</li>
      <li>놓친 사람에게는 「${GD.ultimate?.weak?.name ?? '기가 꺾임'}」이 한 겹 붙습니다(겹마다 주는 피해 −${Math.round((GD.ultimate?.weak?.deal ?? 0.12) * 100)}%·받는 피해 +${Math.round((GD.ultimate?.weak?.take ?? 0.2) * 100)}%). 한 겹은 ${GD.ultimate?.weak?.rounds ?? 12}라운드 뒤 풀리고, ${GD.ultimate?.weak?.strong_at ?? 3}겹이 쌓이면 「${GD.ultimate?.weak?.strong_name ?? '넋이 나감'}」으로 바뀌어 훨씬 약해집니다.</li>
    </ul>
    <h4>보상 — 판마다 다른 토큰</h4>
    <ul>
      <li>깰 때마다 그 판의 토큰 ${T.clear ?? 3}개, 처음 깨면 ${T.first ?? 10}개 더(${Object.values(U.boards || {}).map(b => esc(b.token_name)).join(' · ')}). 경험치·전은 없습니다.</li>
      <li>판마다 그 판 퀘스트를 준 사람(구중 봉연·묵창 나루·남문 수로 선착·뒤집힌 물목·갈무리 터)의 「무용담 교환」에서 그 판 토큰으로 꾸미기 물품(가구·벽지·바닥재·옷·장신구·테두리·바탕 무늬·낙관·이름 색·꼬마 동무·동무 무늬)으로 바꿉니다. 동무 무늬는 바탕 동무를 가진 사람만 동무 도감의 「무늬」에서 고릅니다. 물품마다 값이 다르고, 같은 것은 한 번만 바꿀 수 있습니다. 모두 거래할 수 없습니다.</li>
      <li>칭호는 판마다 처음 깸·10번 깸, 그리고 둘이서·흠 없이·여러 판 다로 얻습니다(능력치 효과 없음). 무용담 · 도해수에는 「무용담 속 물목을 건넌 이」·「물때를 다스린 이」, 무용담 · 천형수에는 「무용담 속 보관실을 건넌 이」·「숨과 당김을 다스린 이」가 있습니다.</li>
    </ul>`; })()}`],
];

const GROUPS = [
  ['basic', '처음', 'spark', ['lore-world', 'start', 'screen', 'quests', 'growth-note', 'notify']],
  ['world', '세계·이동', 'map', ['world', 'gwiheo', 'mukjeok', 'deungdo', 'geonneo', 'beast', 'village', 'mount', 'safe', 'weather']],
  ['battle', '탐색·전투', 'sword', ['combat', 'monsters', 'fights', 'pfight', 'bijang', 'well', 'raid', 'mkboss', 'ggboss', 'byboss', 'dhboss', 'duboss', 'cxboss', 'sgboss', 'ugboss', 'gear', 'gearset', 'durability', 'survival']],
  ['life', '생활', 'leaf', ['gather', 'meisho', 'lifeskill', 'lifeslot', 'fishing', 'cooking', 'craft']],
  ['home', '별채', 'home', ['house', 'yard', 'masil', 'garden', 'cabin', 'furn', 'portrait', 'pets', 'look', 'outfit']],
  ['exp', '원정', 'flame', ['expedition', 'expskill', 'idle']],
  ['growth', '성장', 'target', ['growth', 'titles', 'lore-jobs', 'jobs', 'lore-affil', 'affil']],
  ['faction', '세력', 'flag', ['lore-factions', 'factions', 'contest', 'feast', 'fproject', 'realmbond']],
  ['eco', '가방·경제', 'coin', ['bag', 'economy', 'trade', 'commission', 'regular', 'kin', 'cproject']],
  ['social', '교류·사건', 'users', ['case', 'party', 'mentor', 'chat', 'letter', 'lantern', 'hfeast', 'yeonri', 'wedding', 'tourney']],
];
let gsel = 'basic', gq = '', gid = null, gpage = 0;
const GPAGE = 6;
const plain = html => html.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ');

export function render(el, arg) {
  const standalone = !!(arg && typeof arg === 'object' && arg.standalone), want = typeof arg === 'string' ? decodeURIComponent(arg) : '';
  if (!RAID_ON) { const i = S.findIndex(x => x[0] === 'raid'); if (i >= 0) S.splice(i, 1); GROUPS.forEach(g => { const j = g[3].indexOf('raid'); if (j >= 0) g[3].splice(j, 1); }); }
  const byId = Object.fromEntries(S.map(x => [x[0], x]));
  const grouped = new Set(GROUPS.flatMap(g => g[3]));
  const rest = S.filter(x => !grouped.has(x[0])).map(x => x[0]);
  const groups = rest.length ? [...GROUPS, ['etc', '그 밖', 'help', rest]] : GROUPS;
  const groupOf = id => groups.find(g => g[3].includes(id));
  if (want && byId[want]) { gid = want; gsel = groupOf(want)?.[0] || gsel; gq = ''; }
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('help', 14)} 조사원 수첩</p><h1>도움말</h1></div>
      ${standalone ? '<div class="head-actions"><a class="btn" href="maintenance.html">' + icon('back', 16) + '<span>대기 화면으로</span></a></div>' : `<div class="head-actions grid4"><a class="btn" href="#/patch">${icon('scroll', 16)}<span>패치노트</span></a><button class="btn" id="tut-again">${icon('spark', 16)}<span>처음 안내 보기</span></button><button class="btn" id="fs-again">${icon('check', 16)}<span>첫 걸음 목록</span></button><button class="btn" id="bug-open">${icon('flag', 16)}<span>제보·소감</span></button></div>`}</div>
    <div class="guide2">
      <section class="panel gb-list">
        <label class="search guide-search"><span>${icon('search', 16)}</span><input id="g-q" type="search" placeholder="궁금한 것을 찾아보세요 (예: 원정, 침식, 칭호 묶음)" value="${esc(gq)}"></label>
        <nav class="gb-cats" aria-label="도움말 묶음">${groups.map(([k, n, ic]) => `<button class="chip-btn gb-cat" data-gk="${k}">${icon(ic, 14)}<span>${esc(n)}</span></button>`).join('')}</nav>
        <p class="muted small" id="g-info"></p>
        <ol class="gb-rows" id="g-rows"></ol>
        <div class="pb-pager" id="g-pager"></div>
      </section>
      <article class="panel gb-post" id="g-post"></article>
    </div>`;
  const ids = () => {
    const q = gq.trim().toLowerCase();
    if (q) return S.map(([id, t, b], i) => { const tl = t.toLowerCase(), r = tl === q ? 0 : tl.startsWith(q) ? 1 : tl.includes(q) ? 2 : plain(b).toLowerCase().includes(q) ? 3 : -1; return [id, r, i]; }).filter(x => x[1] >= 0).sort((a, b) => a[1] - b[1] || a[2] - b[2]).map(x => x[0]);
    return ((groups.find(x => x[0] === gsel) || groups[0])[3]).filter(id => byId[id]);
  };
  const paint = (scroll, keepPage) => {
    const q = gq.trim().toLowerCase(), list = ids(), rows = $('#g-rows', el), info = $('#g-info', el), post = $('#g-post', el);
    $$('[data-gk]', el).forEach(b => b.classList.toggle('on', !q && b.dataset.gk === gsel));
    if (!list.includes(gid)) gid = list[0] || null;
    const pages = Math.max(1, Math.ceil(list.length / GPAGE));
    if (gid && Math.floor(list.indexOf(gid) / GPAGE) !== gpage && keepPage !== true) gpage = Math.floor(list.indexOf(gid) / GPAGE);
    gpage = Math.min(Math.max(0, gpage), pages - 1);
    const pg = $('#g-pager', el);
    pg.hidden = pages < 2;
    pg.innerHTML = `<button class="btn small ghost" data-gpg="-1" ${gpage <= 0 ? 'disabled' : ''}>${icon('back', 14)}<span>이전</span></button><small class="muted">${gpage + 1} / ${pages}</small><button class="btn small ghost" data-gpg="1" ${gpage >= pages - 1 ? 'disabled' : ''}><span>다음</span>${icon('chevron', 14)}</button>`;
    info.textContent = q ? (list.length ? `「${gq.trim()}」 찾은 항목 ${list.length}개` : `「${gq.trim()}」에 맞는 항목이 없습니다. 다른 말로 찾아보세요.`) : '';
    rows.innerHTML = list.slice(gpage * GPAGE, gpage * GPAGE + GPAGE).map((id, k, _, i = gpage * GPAGE + k) => `<li><button class="gb-row ${id === gid ? 'on' : ''}" data-gid="${esc(id)}"><span class="gb-n">${i + 1}</span><b>${esc(byId[id][1])}</b>${q ? `<small class="muted">${esc(groupOf(id)?.[1] || '')}</small>` : ''}</button></li>`).join('');
    if (!gid) { post.hidden = true; post.innerHTML = ''; return; }
    post.hidden = false;
    const k = list.indexOf(gid), pv = list[k - 1], nx = list[k + 1], g = groupOf(gid);
    post.innerHTML = `<header class="gb-head"><span class="gb-kind">${icon(g?.[2] || 'help', 13)}${esc(g?.[1] || '')}</span><h2>${esc(byId[gid][1])}</h2></header>
      <div class="guide-sec" id="g-${esc(gid)}">${byId[gid][2]}</div>
      <nav class="pb-nav">${pv ? `<button class="btn small ghost" data-gid="${esc(pv)}">${icon('back', 14)}<span>이전 · ${esc(byId[pv][1])}</span></button>` : '<span></span>'}${nx ? `<button class="btn small ghost" data-gid="${esc(nx)}"><span>다음 · ${esc(byId[nx][1])}</span>${icon('chevron', 14)}</button>` : '<span></span>'}</nav>`;
    if (q) mark(post, q);
    if (!standalone && $('[data-gw-can]', post)) import('./item.js').then(m => m.fillGwWhen(post)).catch(() => {});
    if (scroll) post.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };
  const narrow = () => !window.matchMedia('(min-width: 900px)').matches;
  bindSearch($('#g-q', el), v => { gq = v; gid = null; gpage = 0; paint(); });
  el.addEventListener('click', e => {
    if (e.target.closest('[data-credits]')) { import('../credits.js').then(m => m.openCredits()); return; }
    const pb = e.target.closest('[data-gpg]'); if (pb) { gpage += Number(pb.dataset.gpg); paint(false, true); return; }
    const r = e.target.closest('[data-gid]'); if (!r) return;
    gid = r.dataset.gid; if (!standalone) window.history.replaceState(null, '', `#/guide/${encodeURIComponent(gid)}`);
    paint(!r.closest('.gb-list') || narrow());
  });
  $$('[data-gk]', el).forEach(b => b.onclick = () => { gsel = b.dataset.gk; gq = ''; gid = null; gpage = 0; $('#g-q', el).value = ''; paint(); });
  if (standalone) { paint(); return; }
  $('#tut-again', el).onclick = () => startTutorial(0);
  $('#bug-open', el).onclick = () => window.dispatchEvent(new CustomEvent('yh-open-bug'));
  $('#fs-again', el).onclick = () => { reopenChecklist(); toast('현장 화면에 첫 걸음 목록을 다시 띄웠습니다.', 'ok'); window.yahangGo?.('home'); };
  paint(!!want && narrow());
}
function mark(root, q) {
  const walk = document.createTreeWalker(root, NodeFilter.SHOW_TEXT), nodes = [];
  while (walk.nextNode()) if (walk.currentNode.nodeValue.toLowerCase().includes(q)) nodes.push(walk.currentNode);
  for (const n of nodes) {
    const v = n.nodeValue, low = v.toLowerCase(), frag = document.createDocumentFragment(); let at = 0, j;
    while ((j = low.indexOf(q, at)) >= 0) { frag.append(v.slice(at, j)); const m = document.createElement('mark'); m.textContent = v.slice(j, j + q.length); frag.append(m); at = j + q.length; }
    frag.append(v.slice(at)); n.replaceWith(frag);
  }
}
