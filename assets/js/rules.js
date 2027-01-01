import { GAMEDATA as GD } from './gamedata.js';

const PX = GD.partyExp || { flee_hp: 30, threat_pct: 45, bonus_pct: 10, bonus_cap: 3, overlap_min: 10 };

export const EXP_ROUNDS = GD.expXp?.rounds || { 15: 2, 30: 3, 60: 6, 120: 10, 240: 16, 480: 24 };
export const durName = m => m >= 60 && m % 60 === 0 ? `${m / 60}시간` : `${m}분`;
export const EXG = GD.exg || { map_n: { 15: 2, 30: 2, 60: 2, 120: 2, 240: 3, 480: 6 }, xp_pct: { 120: 10, 240: 15, 480: 20 }, drop: { base: {}, map: {} }, two: {} };
export const EXP_MINUTES = (GD.expXp?.minutes || [15, 30, 60, 120, 240, 480]).map(m => [m, durName(m)]);
export const IDLE_MINUTES = (GD.idle?.minutes || [15, 30, 60, 240, 480]).map(m => [m, durName(m)]);
export const durList = list => list.map(([, l]) => l).join(' · ');
const FORECAST_MAIN = {
  who: '천명원 관측관 운경',
  open: '다른 지역 날씨 · 관측관에게 묻기',
  scene: '관성대에서 내려온 관측관 운경이 접은 별판을 펼쳐 손가락으로 영역을 하나씩 짚었다.',
  hello: { dawn: '이른 걸음이구려. 밤새 적은 하늘을 마침 정리하던 참이오.', day: '해가 높을 때는 구름 읽기가 쉽지. 어디 하늘이 궁금하오?', dusk: '해 질 녘엔 구름 끝이 붉어 내일이 잘 보이오.', night: '별이 또렷한 밤이오. 별판 그대로 일러 드리리다.' },
  warn: { blood: '{t}에 곧 혈무가 깔리오. 붉은 안개 속에선 이름이 흐려지기 쉬우니 조심하시오.', snow: '{t}에 곧 눈이 내리겠소. 길이 더디니 짐을 가볍게 하시오.', rain: '{t}에 곧 큰비가 오겠소. 원거리 활은 시위가 젖기 쉽소.', fog: '{t}에 곧 짙은 안개가 끼겠소. 앞이 안 보일 때는 활보다 칼이 낫소.' },
  calm: '당분간 어디도 크게 궂지는 않겠소. 나다니기 좋은 때요.',
  bye: '날씨는 열두 시간마다 바뀌오. 그 뒤의 하늘은 그때 다시 물어 주시오.',
};
const FORECAST_HANUL = {
  who: '구름성 구름지기 해늘',
  open: '다른 지역 날씨 · 구름지기에게 묻기',
  scene: '구름성에서 내려온 구름지기 해늘이 바람 자루를 들어 올려 구름 흐름을 한참 올려다보았다.',
  hello: { dawn: '새벽 구름은 정직해요. 오늘 하늘을 먼저 읽어 둘게요.', day: '한낮엔 구름 그림자가 길을 알려 줘요. 어느 땅이 궁금해요?', dusk: '노을이 길면 내일 바람이 세요. 같이 봐요.', night: '밤엔 구름 대신 별 가리는 모양을 봐요. 그래도 틀린 적은 별로 없어요.' },
  warn: { blood: '{t}에 곧 붉은 안개가 덮여요. 이름을 자주 불러 주며 다니세요.', snow: '{t}에 곧 눈이 와요. 털소 털 옷을 챙기세요.', rain: '{t}에 곧 큰비가 쏟아져요. 물길이 불어나니 나루를 조심하세요.', fog: '{t}에 곧 안개가 끼어요. 물목 가까이는 가지 마세요.' },
  calm: '한동안은 어디나 바람이 순해요. 멀리 다녀오기 좋은 때예요.',
  bye: '구름은 열두 시간마다 얼굴을 바꿔요. 그때 또 물어봐 주세요.',
};
export const FORECAST = { main: FORECAST_MAIN, hanul: FORECAST_HANUL };
export const forecastOf = realm => FORECAST[realm] || FORECAST.main;
export const REALM_NAMES = { main: '본토', hanul: '건넛누리' };
const terrRealm = t => (GD.domains?.[t] || Object.values(GD.domains || {}).find(d => d.name === t))?.realm || 'main';
export const ownerless = t => terrRealm(t) === 'main' ? '무주 금역' : REALM_NAMES[terrRealm(t)] || '무주 금역';
export function expRoundOf(exp, now = Date.now()) {
  if (!exp?.started_at || !exp?.ends_at) return 0;
  const s = new Date(exp.started_at).getTime(), e = new Date(exp.ends_at).getTime(), total = EXP_ROUNDS[exp.minutes] || 24;
  return Math.max(0, Math.min(total, Math.floor(total * (Math.min(now, e) - s) / (e - s))));
}

const AG = GD.agile || { agi_k: 2, tank_k: 0.5, quiet_k: 0.8, quiet_cap: 50, sneak_base: 25, sneak_k: 0.65, sneak_cap: 75, sneak_min: 10, scout_sneak: 10,
  flee_base: 50, flee_k: 0.5, flee_cap: 95, flee_min: 10, scout_flee: 15, hazard_base: 30, hazard_k: 0.75, hazard_cap: 90, hazard_w_k: 0.05, eva_base: 3, eva_k: 0.175, eva_cap: 40, scout_eva: 6 };
export const agileOf = c => { const n = k => Number(c?.[k]) || 0;
  return Math.max(n('agility') + n('perception'), n('agility') * AG.agi_k, n('willpower') + n('spirit_affinity'), (n('strength') + n('vitality')) * AG.tank_k); };
export const quietPctOf = c => Math.min(AG.quiet_cap, Math.floor(agileOf(c) * AG.quiet_k));
export const AGILE = {
  quietCap: AG.quiet_cap,
  rule: `기민 = 민첩+감각, 민첩×${AG.agi_k}, 의지+영성, (근력+체질)×${AG.tank_k} 가운데 가장 큰 값`,
  quiet: `요괴와 마주칠 확률이 기민×${AG.quiet_k}%만큼 줄고(최대 ${AG.quiet_cap}%), 꾸러미도 그 절반만큼 덜 나옵니다`,
  sneak: `성공 확률은 ${AG.sneak_base}% + 기민×${AG.sneak_k}이고, 월궁 사수는 +${AG.scout_sneak}입니다`,
  sneakRange: `${AG.sneak_min}~${AG.sneak_cap}%`,
  flee: `달아나기 ${AG.flee_base}% + 기민×${AG.flee_k}(월궁 사수 +${AG.scout_flee}, 최대 ${AG.flee_cap}%)`,
  eva: `회피 ${AG.eva_base}% + 기민×${AG.eva_k}(월궁 사수 +${AG.scout_eva}, 최대 ${AG.eva_cap}%)`,
  hazard: `위험을 피할 확률 ${AG.hazard_base}% + 기민×${AG.hazard_k}(최대 ${AG.hazard_cap}%)`,
  caps: `치명타율 최대 ${AG.crit_cap}% · 회피율 최대 ${AG.eva_cap}% · 달아날 확률 최대 ${AG.flee_cap}%. 능력치·장비·칭호를 더해도 이 위로는 오르지 않습니다`,
};
const QX = GD.questXp || { grace: 3, mid: 6, mid_pct: 50, low_pct: 20 };
export const QUEST_XP = `퀘스트 경험치는 퀘스트 레벨에 맞춰 들어갑니다. 내 레벨이 퀘스트보다 ${QX.grace}까지 높으면 그대로, ${QX.grace + 1}~${QX.mid} 높으면 ${QX.mid_pct}%, ${QX.mid + 1} 이상 높으면 ${QX.low_pct}%만 받습니다(전·물품은 그대로)`;
const FSR = GD.factionSpread || {};
const CRE = GD.care || {}, CFX = CRE.fx || {}, CRL = CRE.rel || {}, CMR = CRE.merit || {};
const CW = (CRE.window_h || 72) / 24;
export const CARE = {
  what: `누구든(대세력이 없어도) 안전지대 밖에서 토벌·탐색·채집·원정을 하면 그 지역의 돌봄도가 함께 찹니다. 세력끼리 견주거나 빼앗는 것이 아니라 모두가 함께 채우는 게이지입니다`,
  gauge: `돌봄도는 최근 ${CW}일 동안 그 지역에 쌓인 몫의 합으로 셉니다. ${CRE.full || 150}이면 가득(100%)이고, 아무도 찾지 않으면 ${CW}일에 걸쳐 내려갑니다`,
  fx: `돌봄도가 가득 찬 지역에서는 그곳에 있는 모두가 채집량 +${CFX.gather_qty_pct ?? 5}% · 희귀품 +${CFX.rare_loot_pct ?? 2}% · 회복량 +${CFX.healing_pct ?? 3}%를 받습니다(돌봄도에 비례)`,
  rel: `다른 세력의 본래 땅을 돌보면 그 세력과의 관계가 오릅니다. 한 사람이 그날 그 세력 땅에 쌓은 몫 ${CRL.per || 30}마다 +1(한 사람 하루 ${CRL.person_day || 3}까지), 두 세력 사이 하루 ${CRL.pair_day || 10}까지`,
  merit: `매주 월요일 00:00, 세력마다 그 주에 조사원들이 함께 돌본 몫을 모아, 그 주에 돌봄을 쌓은 세력 조사원이 똑같이 나눠 받습니다(나눈 몫 ${CMR.per || 10}마다 공훈 1, 한 사람 한 주 ${CMR.week_cap || 30}까지)`,
  land: '모든 지역은 본래 주인 세력의 땅으로 정해져 있고, 다른 세력이 빼앗을 수 없습니다',
  mapMin: CRE.map_min ?? 30,
  own: `채집량 +${CRE.land?.own?.gather_qty_pct ?? 8}% · 희귀품 +${CRE.land?.own?.rare_loot_pct ?? 3}% · 회복량 +${CRE.land?.own?.healing_pct ?? 5}%`,
  ally: `채집량 +${CRE.land?.ally?.gather_qty_pct ?? 4}% · 회복량 +${CRE.land?.ally?.healing_pct ?? 3}%`,
  foe: `요괴 조우 +${CRE.land?.foe?.encounter_pct ?? 8}% · 정신 손실 +${CRE.land?.foe?.mental_loss_pct ?? 5}%`,
};
const MRT = GD.merit || {}, MRI = MRT.rite || {}, MRP = MRT.project || {};
export const MERIT = {
  rare: `일곱 세력 비고에 같은 물품 ${MRT.rare?.n || 2}가지가 한 주 동안 열려 있고, 매주 월요일 ${String(MRT.reset_h ?? 0).padStart(2, '0')}:00(주간 정산과 같은 때)에 다른 ${MRT.rare?.n || 2}가지로 바뀝니다. 한 사람이 품목마다 한 주에 하나씩만 살 수 있고, 다른 세력 비고에서 샀거나 세력을 옮겨도 그 주에는 다시 살 수 없습니다`,
  rareNames: () => (MRT.rare?.pool || []).map(x => `${MRT.names?.[x.id] || x.id} ${x.price}`).join(' · '),
  rite: `세력 거점 비고에서 공훈 ${MRI.cost ?? 100}을 내고 열린 바깥 지역 한 곳에 의식을 올리면 그 지역 돌봄이 ${MRI.pts ?? 30}몫 오릅니다(다른 돌봄처럼 ${(GD.care?.window_h || 72) / 24}일 뒤 빠짐). 한 사람 하루 ${MRI.person_day ?? 1}번, 한 지역에 하루 ${MRI.region_day ?? 3}번까지 올릴 수 있고, 다른 세력 땅에 올리면 그 세력과의 관계가 +${MRI.rel ?? 1} 오릅니다(돌봄 관계와 같은 하루 상한)`,
  project: `내 세력 거점 사업에 공훈을 보탤 수 있습니다. 공훈 1 = ${MRP.per ?? 50}몫, 한 사람 하루 공훈 ${MRP.day ?? 100}까지이고 사업 하루 몫 상한에 함께 셉니다. 보탠 몫으로 공훈이 다시 생기지는 않습니다`,
  rite_cost: MRI.cost ?? 100, rite_pts: MRI.pts ?? 30, per: MRP.per ?? 50, day: MRP.day ?? 100,
};
const FPK = GD.factionPerk || {};
const FPN = FPK.north_league || {}, FPO = FPK.night_office || {};
export const FACTION_PERK = {
  night_office: `공인 조사 수당: 원정 귀환 경험치 +${FPO.exp_xp_pct ?? 10}%`,
  night_office2: '법적 권한: 본부 구조대가 어디서든 반값·경험치 손실 없음·체력 50으로 데려옵니다',
  north_league: `원정 중 받는 피해 ${FPN.exp_hurt_pct ?? -20}% · 채집·채광 숙련 경험 +${FPN.gather_skill_pct ?? 10}%`,
  north_rank: `받는 피해 ${FPN.rank_hurt_pct ?? -2}%씩`,
};
export const FACTION_DONATE = { rate: FPK.donate?.rate ?? 50, cap: FPK.donate?.cap ?? 60 };
export const FACTION_CAP = `한 사람이 한 시간 정산에 쌓는 돌봄 몫은 지역마다 ${FSR.region_cap || 40}, 모든 지역을 합쳐 ${FSR.person_cap || 60}까지, 하루(한국 시각)에는 지역마다 ${FSR.day_region_cap || 60}, 모든 지역을 합쳐 ${FSR.day_cap || 90}까지`;
export function inflMine(m) {
  if (!m) return null;
  const at = new Date(m.next_at).toLocaleTimeString('ko-KR', { timeZone: 'Asia/Seoul', hour: '2-digit', minute: '2-digit', hour12: false });
  const dayFull = m.day_cap != null && (m.day >= m.day_cap || m.day_all >= m.day_all_cap);
  const full = dayFull || m.n >= m.cap || m.all >= m.all_cap;
  const day = m.day_cap != null ? ` · 오늘 이 지역 ${m.day}/${m.day_cap} · 오늘 모든 지역 ${m.day_all}/${m.day_all_cap}` : '';
  const why = dayFull ? '오늘 몫이 다 찼습니다. 더 해도 오늘은 쌓이지 않고, 한국 시각 자정부터 다시 쌓입니다.'
    : full ? `몫이 다 찼습니다. 더 해도 ${at} 정산에는 들어가지 않고, ${at}부터 다시 쌓입니다.` : '얻는 몫은 도움말 › 세력 › 돌봄.';
  return { full, text: `돌봄 ${Math.round(m.care || 0)}%${dayFull ? ' · 오늘 내 몫 가득' : full ? ' · 이번 정산 내 몫 가득' : ''}`, tip: `이 지역 돌봄도 ${Math.round(m.care || 0)}%(최근 ${CW}일 동안 ${m.people || 0}명이 돌봄). 이번 정산(${at})까지 쌓은 내 몫 ${m.n}/${m.cap} · 모든 지역 합 ${m.all}/${m.all_cap}${day}. ${why} ${CARE.fx}. ${FACTION_CAP}.` };
}
export const PARTY_EXP = {
  who: '「파티 원정」으로 함께 떠난 동료',
  apart: '각자 따로 떠난 원정은 같은 때·같은 곳이어도 각자 싸웁니다',
  fight: `회차마다 한 싸움을 함께 치릅니다. 요괴는 인원만큼 나오고(둘이면 2:2) 동료 한 명마다 위협 +${PX.threat_pct}%, 승패는 함께 정해지며, 요괴는 이목이 높은 사람을 더 자주 노립니다. 기를 모아 터뜨리거나 휩쓰는 수법은 모두를 칩니다`,
  flee: `누구든 체력이 ${PX.flee_hp} 아래면 그 싸움에서는 모두 함께 물러납니다`,
  bonus: `「파티 원정」으로 함께 떠나 ${PX.overlap_min}분 넘게 같이 다닌 동료 한 명마다 귀환 때 경험치·숙련 경험 +${PX.bonus_pct}%(${PX.bonus_cap}명까지)`,
};
const BZ = GD.busy || { travel: { name: '이동', after: '도착한 뒤에 하세요.' }, expedition: { name: '원정', after: '원정에서 돌아온 뒤에 하세요.' },
  idle: { name: '자율 활동', after: '자율 활동을 마치거나 그만둔 뒤에 하세요.' }, downed: { name: '전투불능', after: '구조를 받거나 구조대를 부른 뒤에 하세요.' },
  self: '{name} 중에는 {what}을(를) 할 수 없습니다. {after}', other: '그 동료는 지금 {name} 중입니다.', what: '이 일' };
export function busyText(kind, what, other = false) {
  const k = BZ[kind]; if (!k) return '';
  return (other ? BZ.other : BZ.self).replace('{name}', k.name).replace('{what}', what || BZ.what).replace('{after}', k.after);
}

const CB = GD.contrib || { deal: 0.6, hold: 0.2, heal: 0.1, boost: 0.1, result: 0.2 };
const SH = GD.shadow || { pow_lo: 0.75, pow_hi: 1.5, charge_mul: 5, stay_full: 0.5, gil_lv: 20 };
const CR = GD.coopRules || { sure_crit: 2, all_full: 4, all_pow: 0.5, expose_per: 4 };
const pc = v => Math.round(Number(v) * 100);
const allAt = n => Math.round(100 * Math.min(1, Math.pow(CR.all_full / n, CR.all_pow)));
export const CONTRIB = {
  weights: `공격 약 ${pc(CB.deal)}% · 버팀 약 ${pc(CB.hold)}% · 치유 약 ${pc(CB.heal)}% · 북돋움 약 ${pc(CB.boost)}%`,
  act: CB.act ? `합동 토벌은 여기에 싸움 동안 한 행동 수의 몫(성실 몫)을 ${pc(CB.act)}% 무게로 섞습니다` : '',
  guard: `층을 지키는 파수꾼·문지기·흉내 상자는 저마다 수법을 씁니다. 알린 다음 라운드까지 맞는 대처를 하지 못하면 대가를 치르고, 시한 안에 다 풀지 못하면 물이 모두를 삼킵니다.`,
  hit1: CB.hit1_mul && CB.hit1_mul !== 1 ? `버팀 갈래에서 나를 노린 공격을 직접 받아 낸 피해는 ${CB.hit1_mul}배로 셉니다(막아 준 피해보다 수치가 작게 잡혀서)` : '',
  leech: Object.keys(CB.leech_mul || {}).length ? `혈기사가 피흡으로 채운 체력은 버팀 갈래에서 ${(CB.leech_mul || {}).bloodknight}배로 셉니다(맞고 피흡으로 버티는 방패라서)` : '',
  deal: `공격 갈래 안에서 실제로 깎은 피해는 약 ${pc(CB.result)}%, 내 공격력에 비해 얼마나 꾸준히 쳤나는 약 ${pc(1 - CB.result)}%로 셉니다`,
};
const RM = GD.raidMap || { names: ['북', '동', '남', '서'], swing: { every: 7, mul: 2, warn: 2 }, brand: { splash: 0.25 } };
export const PF_ALLY = {
  pick: '대상',
  tip: '참가자 칸에서 동료를 누르면 그 동료에게 씁니다. 아무도 고르지 않으면 나에게 씁니다.',
};
export const SHADOW = {
  hp: '그림자의 체력은 모인 조사원들의 공격력 합에 맞춰져, 다 함께 쳐도 10~15분쯤 걸립니다. 모인 사람이 열 명보다 적으면 그만큼 조금 더 단단해지고, 도중에 누가 합류해 인원이 바뀌면 남은 체력 비율은 그대로 둔 채 다시 맞춰집니다',
  hit: `그림자의 공격은 맞는 사람의 레벨과 공격력에 맞춰 세기가 바뀝니다(레벨에 비해 공격력이 높을수록 세게, 약 ${SH.pow_lo}~${SH.pow_hi}배)`,
  charge: `기운 모으기를 끊는 데 드는 피해는 최근 2분 동안 싸운 조사원들 공격력 합의 ${SH.charge_mul}배입니다`,
  miss: (() => { const m = (SH.mk2 || {}).miss || {}; return `검은 낙인을 방어하지 않고 받거나 기운 모으기를 끊지 못해 터질 때 방어하지 않았으면, 그 한 방은 받는 피해 감소가 ${pc(1 - (m.pierce ?? 0.25))}%만 듣고 그림자의 체력이 ${m.regrow ?? 1}%(터질 때 아무도 방어하지 않았으면 ${m.regrow_none ?? 2}%) 다시 엉깁니다`; })(),
  zone: `싸우는 동안 모두가 보스를 둘러싼 네 구역(${(RM.names || []).join('·')}) 가운데 하나에 섭니다. 이웃한 구역을 누르면 행동 한 번으로 옮겨 서고, 마주 보는 구역은 두 번 옮겨야 닿습니다`,
  swing: `크게 휘두르기는 약 ${(RM.swing?.every ?? 7) * 2}초마다 모두를 덮치되, 구역 하나를 정면으로 칩니다 — 그 구역에 선 사람은 ${RM.swing?.mul ?? 2}배를 맞습니다. 휘두르기 ${(RM.swing?.warn ?? 2) * 2}초 전부터 맵에 그 구역이 붉게 뜹니다`,
  brandZone: `검은 낙인이 내리꽂힐 때 받는 이와 같은 구역에 선 사람도 그 한 방의 ${pc(RM.brand?.splash ?? 0.25)}%를 맞습니다. 낙인을 받을 방패만 남기고 다른 구역으로 비켜서세요`,
  stay: `토벌 시간의 ${pc(SH.stay_full)}% 넘게 함께했으면 기본 보상을 다 받고, 레벨 ${SH.gil_lv} 아래는 전을 레벨만큼 덜 받습니다`,
};
const NL = GD.neol || { name: '엉긴 너울', short: '너울', news: '너울 소식', mk2: {}, result: { win: { here: {}, near: {} }, fail: { here: {}, near: {} } } };
const NM = NL.mk2 || {}, NW = NM.weight || {}, ND = NM.dry || {}, NC = NM.core || {}, NT = NM.tide || {}, NX = NM.miss || {};
const fxLine = o => Object.entries(o || {}).map(([k, v]) => `${({ gather_qty_pct: '채집', rare_loot_pct: '귀한 것', incoming_damage_pct: '받는 피해', healing_pct: '회복', encounter_pct: '요괴 조우' })[k] || k} ${v > 0 ? '+' : ''}${v}%`).join(' · ');
export const NEOL = {
  name: NL.name, short: NL.short, news: NL.news,
  winName: NL.result?.win?.name || '흐름이 돌아옴', failName: NL.result?.fail?.name || '마름',
  weight: `약 ${(NW.every || 12) * 2}초마다 이목이 가장 높은 이의 머리 위에 물이 고이고, ${NW.delay || 6}초 뒤 떨어집니다. 그때 그 사람과 같은 구역에 선 사람이 모두 함께 나눠 받습니다(호위 무사·혈기사는 ${NW.tank_n || 2}사람 몫, 표적 본인은 방어해야 덜 아픔). 혼자 받으면 ${NW.solo || 1.5}배가 됩니다`,
  stiffTip: `마른 몸이 굳어 주는 피해가 한 겹마다 ${ND.stiff || 15}% 줄었다(${ND.stiff_cap || 2}겹까지). 한 겹마다 ${ND.stiff_s || 60}초가 지나거나 체력을 다시 ${ND.line || 90} 넘게 채우면 한 겹씩 풀린다.`,
  dry: `${ND.from_phase || 2}단계부터 크게 덮치는 공격에 맞은 이 가운데 ${ND.pick || 3}명이 마릅니다. 체력을 ${ND.line || 90} 넘게 채우면 풀리고, 못 풀면 2초마다 체력 −${ND.dmg || 3}, ${(ND.beats || 8) * 2}초 뒤 굳어 주는 피해가 ${ND.stiff || 15}%씩(${ND.stiff_cap || 2}겹까지) 줄어듭니다. 굳음은 한 겹마다 ${ND.stiff_s || 60}초가 지나거나, 굳은 뒤 체력을 다시 ${ND.line || 90} 넘게 채우면 한 겹씩 풀립니다`,
  core: `${NC.from_phase || 3}단계부터 약 ${(NC.every || 20) * 2}초마다 고임 심이 ${NC.secs || 8}초 드러납니다. 그 사이 최근 2분 동안 싸운 이들 공격력 합의 ${NC.mul || 4}배(최소 ${NC.min || 0})를, 서로 다른 ${NC.hits || 3}명 넘게 함께 쳐야 트입니다. 트이면 ${NC.open_s || 12}초 동안 너울이 받는 피해 +${NC.open_pct || 20}%, 못 트면 체력이 ${NC.regrow || 3}% 되살아나고 다음 고임 무게가 ${NC.relock || 1.3}배`,
  tide: `약 ${(NT.every || 9) * 2}초마다 물이 빠져 나가고 ${NT.tell || 4}초 뒤 첫 물이 이웃한 두 구역을 덮칩니다. ${NT.gap || 2}초 뒤 물은 나머지 두 구역으로 되밀려 옵니다(${NT.ebb || 1.5}배·피해 줄임 없음). 첫 물이 올 구역에서 비켜섰다가, 첫 물이 지나가면 물이 지나간 구역으로 옮겨 서세요`,
  miss: `고임 무게를 ${NW.team || 2}명 이상(그 판에 그보다 적으면 모두가) 함께 나눠 지지 못하거나, 기운 모으기를 끊지 못해 터질 때 방어하지 않았거나, 해일의 첫 물이나 되밀린 물이 덮치는 구역에 서 있으면 놓친 것입니다. 놓친 한 방은 받는 피해 감소가 ${Math.round((1 - (NX.pierce ?? 0.25)) * 100)}%만 듣고, ${NL.short || '너울'}의 체력이 ${NX.regrow ?? 1}% 다시 엉깁니다(무게를 혼자 받았거나 해일에 모두가 맞았으면 ${NX.regrow_none ?? 2}%)${NX.cap ? ` — 한 판에 되살아나는 몫은 고임 심까지 합쳐 최대 체력의 ${NX.cap}%까지` : ''}${NM.one ? `. 수법은 한 번에 하나씩만 옵니다 — 해일·무게·심·기운 모으기는 앞 수법이 끝나고 ${NM.one.gap ?? 2}초 뒤에 다음 것이 시작되고, 크게 휘두르기도 수법이 걸린 동안은 미룹니다` : ''}`,
  win: `${(NL.result?.win?.name) || '흐름이 돌아옴'} — 나타난 곳 ${fxLine(NL.result?.win?.here)}, 같은 땅 이웃 ${fxLine(NL.result?.win?.near)}`,
  fail: `${(NL.result?.fail?.name) || '마름'} — 나타난 곳 ${fxLine(NL.result?.fail?.here)}, 같은 땅 이웃 ${fxLine(NL.result?.fail?.near)}`,
  when: `사슬 벗은 그림자와 번갈아, 그림자가 지난 뒤 ${NL.gap_h || 36}~${(NL.gap_h || 36) + (NL.jitter_h || 12)}시간 안에 한국 시각 ${NL.from || '12:00'}~${NL.to || '23:00'} 사이 건넛누리 바깥 지역 한 곳에 고여 일어섭니다(그 지역을 연 조사원이 ${NL.min_open || 3}명 아래인 곳은 빼고)`,
};
export const COOP_RULE = {
  sure: `확정 치명타(그림자 찌르기·약점 진언)는 피해가 ${CR.sure_crit}배입니다`,
  all: `참가자 모두에게 거는 기술(약점 표시·추격 신호)은 받는 사람이 ${CR.all_full}명을 넘으면 한 사람 몫이 줄어듭니다(${CR.all_full * 2}명이면 약 ${allAt(CR.all_full * 2)}%, ${CR.all_full * 3}명이면 약 ${allAt(CR.all_full * 3)}%)`,
  expose: `사슬 벗은 그림자에서 급소 드러내기·봉인 사슬은 최근 2분 동안 싸운 조사원 ${CR.expose_per}명마다 이어지는 횟수가 한 배씩 늘어납니다`,
  strike: '그림자 찌르기는 쓰는 그 행동이 곧 공격 한 번입니다',
};


const ID = GD.idle || { xp_pct: { training: 10, research: 8, maintenance: 7, rest: 2.5 }, skill_h: 20, rest_h: 10 };
const EX = GD.expXp || { searches: 30, fight: 0.42, near: { 60: 0.85 } };
const nearOf = min => { const ks = Object.keys(EX.near || {}).map(Number).filter(k => k <= min).sort((a, b) => b - a); return ks.length ? EX.near[ks[0]] : 0.85; };
export const expHourXp = level => EX.searches * nearOf(60) * (8 + EX.fight * (18 + 3 * Math.max(1, level)));
export const IDLE_PCT = ID.xp_pct;
export const idleGain = (k, h) => Math.floor(h * (k === 'rest' ? ID.rest_h : ID.skill_h));
export const idleXp = (k, h, level) => Math.floor(h * expHourXp(level) * (ID.xp_pct[k] ?? ID.xp_pct.rest) / 100);

const JC = GD.jobChange || { cd_min: 15 };
export const IDENTITY_NOTE = `이름과 소속은 바꿀 수 없습니다. 직업은 아래 「직업 바꾸기」로 값 없이 바꿀 수 있습니다(바꾼 뒤 ${JC.cd_min}분 동안은 다시 바꿀 수 없고, 싸우는 동안에는 못 바꿈).`;
const ACT_NAME = { combat: '토벌', explore: '탐색', gather: '채집', craft: '제작', travel: '이동', investigation: '조사', training: '수련', rest: '쉬기', rescue: '구조', story: '이야기' };
const ACT_ORDER = Object.keys(ACT_NAME);
export const statusActs = key => { const l = GD.statusActs?.[key]; return l?.length ? [...l].sort((a, b) => ACT_ORDER.indexOf(a) - ACT_ORDER.indexOf(b)).map(k => ACT_NAME[k] || k).join('·') : ''; };
export const TOKEN_CAP = Number(GD.tokens?.cap) || 1000;
export const TOKEN_TIP = `노정패는 ${TOKEN_CAP.toLocaleString()}개까지 지닐 수 있습니다. 다 차면 그 뒤로 얻는 노정패는 쌓이지 않습니다.`;

const RS = GD.rescue || { pct: 15, min: 30, per_lv: 80, per_lv_low: 40, low_lv: 15, xp_pct: 5 };
export const RESCUE = {
  fee: `소지금의 ${RS.pct}%. 최소 ${RS.min}전이고, 최대 레벨×${RS.per_lv}전입니다. Lv${RS.low_lv} 미만은 최대 레벨×${RS.per_lv_low}전입니다.`,
  xp: `이번 레벨 경험치의 ${RS.xp_pct}%. 레벨은 내려가지 않습니다.`,
  ask: `본부 구조대를 부를까요? 소지금의 ${RS.pct}%(최소 ${RS.min}전, 레벨×${RS.per_lv}전·레벨 ${RS.low_lv} 미만은 레벨×${RS.per_lv_low}전까지, 오늘 첫 구조 반값, 가까운 안전지대가 내 대세력 지배면 다시 반값)와 이번 레벨에 필요한 경험치의 ${RS.xp_pct}%를 잃고 가장 가까운 안전지대로 옮겨집니다(레벨은 내려가지 않습니다). 그 안전지대가 내 대세력 지배면 경험치는 잃지 않고 체력 50으로 깨어납니다.`,
};

export const MARKET_SOLD = { days: 7, max: 30, toast: (name, qty, stall) => `${stall ? '가판' : '거래소'}에 올린 ${name} ×${qty}이(가) 팔렸습니다` };
export const MARKET_EXPIRED = '등록 기한이 지나 다른 조사원에게 보이지 않습니다. 10분 안에 가방으로 돌아옵니다(자리가 모자라면 창고로).';
export const SHOP_CAP = (cap, bought) => `하루 ${cap}개 · 오늘 ${bought}개 삼`;
export const GW_DAILY = '처치 인정과 보상은 하루 한 번(한국 시각 자정까지)입니다. 그 뒤에도 보상 없이 몇 번이든 다시 설 수 있고, 져도 바로 다시 도전합니다.';
export const FIGHT_KINDS = {
  raid: { route: 'raid', label: '토벌' },
  gw: { route: 'gw', label: '우두머리와 싸우는 중' },
  pfight: { route: 'pfight', label: '파티 토벌' },
  bijang: { route: 'bijang', label: '비장고' },
  well: { route: 'well', label: '깊은 우물' },
};
export const onFightRoute = (h = location.hash) => Object.values(FIGHT_KINDS).some(k => h.startsWith(`#/${k.route}`));
const HD = GD.hold || { stances: { hold: { name: '버팀 태세', guard: 35, dmg: -15, presence: 40, no: ['shields', 'healers'] }, rush: { name: '몰아치기 태세', guard: -10, dmg: 20, presence: 0, no: ['shields'] } }, shields: ['artificer', 'bloodknight'], healers: ['medic', 'formation'] };
const HD_GROUP = { shields: '방패', healers: '치유' };
const sgn = (v, inv) => { const x = inv ? -v : v; return `${x > 0 ? '+' : '−'}${Math.abs(x)}%`; };
const WL = GD.well || { lv: 55, bottom: 200, stone: 10, slots: 5, carry: 2, party_max: 4, aura: { max: 5, dealt: 2, taken: 2, burn: 3 }, mechs: {}, tools: {}, tangles: [], words: [], relics: [], tokens: { floor: 1, boss: 3, week: 1 }, shop: [], dye: { price: 25, colors: [], pieces: [] }, yard: { steps: [0] }, first: [], num: {} };
export const WELL = {
  toastKind: l => /쓰러졌|쓰러지며|쓰러져|빠져나왔|넋이 나/.test(l) ? 'wl-down'
    : /쓰러뜨|되살림 깃이 타|일어섰|찾았|열렸|풀었|풀렸|씻겨|맞췄|잔잔해|드러났/.test(l) ? 'wl-good'
    : /체력 −|덫|틀렸|차올랐|튀었|놓쳤|잃었|흉내 상자|떠밀려|빼앗겼/.test(l) ? 'wl-hurt'
    : /상자|챙겼|징표|도구를 바꿨/.test(l) ? 'wl-gold' : 'info',
  restTip: () => `쉼돌 · 숨을 고르는 곳\n이 방에 들어설 때 이미 쉬었습니다 — 체력·영력 +${WL.rest?.hp ?? 50}, 걸린 우물 상태가 풀림\n따로 누를 것은 없습니다 (도구함이 있으면 손의 도구와 바꿀 수 있습니다)`,
  rules: WL,
  mech: k => WL.mechs?.[k] || { name: k },
  tool: k => WL.tools?.[k] || { name: k },
  turnHelp: () => { const tb = WL.num?.turn_by || []; return `싸움에서 차례마다 고를 시간이 줄어드는 막대로 보이고, 깊이 내려갈수록 짧아집니다(${tb.map(([f, sec], i) => `${f}~${tb[i + 1] ? tb[i + 1][0] - 1 : 200}층 ${sec}초`).join(' · ')}). 시간 안에 고르지 않으면 방어로 넘어갑니다.`; },
  rushHelp: () => `이미 일행 모두가 가 본 층을 지날 때, 층을 넘길 때 가끔 「빠른 물길」이 생깁니다. 타면 다음 층부터 최대 ${WL.num?.rush?.max ?? 3}층을 한 번에 건너뛰고(우두머리 층·쉬는 방 앞에서 멈춤), 건너뛴 층의 상자·징표·벼림은 받지 않습니다.`,
  rushTip: n => `빠른 물길 · 이미 지나 본 ${n}층을 건너뛰기\n건너뛴 층의 상자·징표·벼림은 받지 않습니다`,
  rushAsk: n => `빠른 물길을 타면 이미 지나 본 ${n}층을 단숨에 건너뜁니다.\n건너뛴 층의 상자·징표·벼림은 받지 않습니다. 이 층에서 열지 않은 상자도 두고 갑니다.`,
  curse: k => WL.curses?.[k] || { name: k },
  chestTip: t => ({ bronze: '동 상자', silver: '은 상자', gold: '금 상자' })[t] || '',
  lureLine: n => `파수꾼 깸 ${n}`,
  lureTip: n => `유인 덫을 ${n}번 밟아 이 층 계단 파수꾼이 더 세졌다.`,
  saveOnly: '스스로 나오면 닿은 쉼돌과 손에 든 것이 저장되어 다음에 이어서 내려갑니다. 우물 안에서 쓰러지면 그 층 동안 물가에 누워 있고, 싸움이 끝난 뒤 층을 넘기기 전에 동료가 일으킬 수 있습니다(의무관·진법가는 층마다 한 번 맨손으로, 그 밖에는 되살림 깃으로). 못 일으키고 층을 넘기거나 모두 쓰러지면 우물에서 빠지고, 그 사람의 저장이 흩어져 다음에는 1층부터(100층 우두머리를 넘겨 본 사람은 101층부터 고를 수 있음) 다시 내려갑니다. 「새로 시작」을 고르면 저장을 지우고 1층부터. 바닥은 200층입니다.',
  depthGuide: [
    ['1~50층', '수법이 하나둘씩 나오기 시작합니다. 혼자서도 충분히 내려갈 수 있습니다.'],
    ['51~100층', '한 층에 수법이 둘셋씩 겹치고 우두머리가 거세집니다. 혼자서는 버거워지기 시작해 둘 이상을 권합니다.'],
    ['101~150층', '요괴가 크게 세지고, 우두머리가 새끼 떼를 불러 한꺼번에 덮치는 수법을 씁니다. 셋 이상을 권하고, 둘이라면 손발이 잘 맞아야 합니다.'],
    ['151~200층', '가장 위험한 수법들이 나오고 한 층에 넷 넘게 겹치기도 합니다. 넷을 권합니다. 혼자 바닥에 닿기는 거의 어렵습니다.'],
  ],
  playtime: '한 번에 1층부터 바닥까지 내려가면 넷이 손발을 맞춰도 7시간 안팎이 걸립니다(101층부터 바닥까지는 4~5시간). 10층마다 쉼돌에 저장되니, 스스로 나오면 마지막으로 닿은 쉼돌 다음 층부터 이어서 내려갈 수 있습니다. 끝자리가 5인 층은 쉬는 방입니다.',
  depthHead: '깊이와 권장 인원',
  partyHead: '이어서 내려가기와 파티',
  party: [
    '10층마다 우두머리를 넘기면 그 층 쉼돌이 사람마다 따로 저장됩니다. 스스로 나오면 저장이 남고, 쓰러져 빠지면 그 사람의 저장은 지워집니다.',
    '함께 내려갈 사람은 길잡이가 우물 길을 연 뒤 모이는 동안에만 합류할 수 있습니다. 한 번 내려가기 시작하면 없던 사람이 끼어들 수 없고, 중간에 나간 사람도 그 바퀴에는 다시 들어오지 못합니다.',
    '들어갈 때는 1층부터, 100층 우두머리를 넘겨 본 사람은 101층부터, 저장이 있으면 저장한 쉼돌 다음 층부터 시작할 수 있습니다.',
    '다음에 다시 들어갈 때는 누구와 모여도 되고, 모인 사람 가운데 가장 얕은 쉼돌 다음 층부터 시작합니다. 저장이 없는 사람이 끼면 모두 1층부터(모두 100층을 넘겨 본 사이라면 101층부터) 내려갑니다.',
    '예: 넷이 150층 쉼돌까지 저장한 뒤 한 명이 쓰러져 빠졌다면, 셋이 다시 들어가면 151층부터, 그 한 명과 넷이 함께 들어가면 101층부터 내려갑니다(넷 모두 100층을 넘겨 봤으므로).',
  ],
  noBook: '층에서 무엇을 만나는지, 무엇이 위험하고 어떻게 넘기는지는 여기 적지 않습니다. 우물 안에서 직접 부딪히며 알아내세요.',
  pickRule: '방 수법이 없는 층에서는 계단 앞에 파수꾼이 둘~셋 서 있고, 누구든 그중 하나를 골라 싸웁니다. 겉보기와 달리 파수꾼마다 세기가 다르고, 가장 센 놈을 넘기면 계단 곁에 좋은 상자가 하나 더 놓입니다. 어느 놈이 센지는 겪어 보며 알아내야 합니다.',
  chestRule: '층마다 방 구석에 동·은·금 상자가 놓여 있기도 합니다. 파수꾼과 싸우기 전이나 층을 넘긴 뒤에 누구든 열 수 있고, 열지 않고 내려가도 됩니다. 은 상자는 가끔 열자마자 터지고, 상자가 흉내 상자일 때도 있습니다 — 흉내를 내는 상자는 깊이마다 달라 1~40층 동 상자, 41~80층 동·은 상자, 81~120층 은 상자, 121~160층 은·금 상자, 161층부터 금 상자입니다. 금 흉내 상자의 앙심은 연 사람에게 걸립니다. 살펴보거나 거울을 비추면 미리 알아챌 수 있습니다.',
  fxRule: '층마다 이롭거나 해로운 층 효과가 붙기도 합니다(깊을수록 해로운 것이 겹침). 어떤 도구로는 층 효과를 걷어 낼 수 있습니다.',
  trapRule: '방에서 무언가를 만지면 가끔 방에 깔린 덫이 터집니다. 덫은 만진 사람에게만 걸려 다치게 하거나, 계단 파수꾼을 깨워 세게 만들거나, 우물 상태를 붙입니다. 어떤 도구는 그 층의 덫을 미리 걷어 냅니다.',
  curses: `방에서 실수하면 그 바퀴 안에서만 걸리는 우물 상태가 붙습니다(${Object.values(WL.curses || {}).map(c => c.name).join('·')}). 층을 지날 때마다 남은 층이 줄고, 쉬는 방에 들면 모두 풀리며, 도구나 동료가 풀어 주기도 합니다(동료 풀어 주기는 층마다 한 사람). 우물을 나오면 남지 않습니다.`,
  rooms: '방 수법이 걸린 층은 싸움 대신 방을 풉니다. 방 안의 사물을 눌러 풀고, 둘 이상이면 저마다 다른 사물을 맡을 수 있습니다. 풀지 못하면 우물 상태가 붙거나 다음 층이 어려워지고, 억지로 지나가거나 돌아가는 길은 대가가 따릅니다.',
  relic: k => (WL.relics || []).find(r => r.k === k) || { name: k },
  rule: `Lv.${WL.lv}·도해록 15장을 마친 조사원이 밤울림골 마른 우물로 혼자 또는 파티원 ${WL.party_max}명까지 내려갑니다. 들어가기 횟수 제한은 없고, 한 번 들어가면 나오거나 모두 쓰러질 때까지 시간 제한 없이 이어서 내려갑니다.`,
  floor: `층마다 방(또는 계단) 수법이 걸리거나, 수법이 없는 층에서는 파수꾼 가운데 하나를 골라 싸웁니다. 파수꾼 싸움에 걸리는 수법은 깊이에 따라 ${(WL.count || []).map(([f, k], i, a) => `${f}층부터 ${k}개`).join(', ')}입니다. 방에서 틀리면 물살이 불어나 그 뒤 층들의 싸움이 무거워집니다. 수법 둘이 겹치면 새 규칙(얽힘)이 생깁니다. 10층마다 우두머리 방과 쉼돌, 끝자리가 5인 층은 쉬는 방입니다. 바닥은 ${WL.bottom}층.`,
  tools: `우물 도구는 우물 안에서만 씁니다(가방에 안 들어감). 손에 ${WL.slots}칸까지, 같은 도구는 ${WL.stack ?? 3}개까지 들 수 있어 어디서 쓸지 아껴야 합니다. 새 바퀴를 시작할 때 도구함에서 ${WL.carry}개를 골라 들고 갑니다. 도구마다 무엇에 듣는지는 우물 안에서 직접 겪으며 알게 됩니다.`,
  addsHead: (n, left) => `새끼 ${n}마리${left != null ? ` · ${left}라운드 뒤 터짐` : ''}`,
  addsTip: '눌러서 겨누면 그 새끼를 칩니다. 겨누지 않으면 우두머리를 칩니다.',
  addsLure: n => `몰려든 요괴 ${n}`,
  addsLureTip: '눌러서 겨눌 수 있습니다. 겨누지 않으면 맨 앞부터 칩니다.',
  howHead: '우물에서 하는 법',
  howTo: () => [
    `손에는 도구를 ${WL.slots}칸까지, 같은 도구는 한 칸에 ${WL.stack ?? 3}개까지 듭니다. 손이 찼을 때 새 도구를 받으려면 버릴 칸 하나를 고르고, 겹친 도구는 그 칸째 버려집니다.`,
    '방에서는 방 안의 사물을 눌러 무엇을 할지 고릅니다.',
    '싸움에서는 내 차례에 공격·방어 단추나 그 아래 우물 행동 단추 가운데 하나를 고릅니다.',
    '싸움 중 우두머리 곁에 다른 요괴가 서면 그 요괴를 눌러 겨눌 수 있습니다(노란 테). 다시 누르면 풀립니다.',
    '싸움 중 「나가기」는 달아나기와 같아서 실패할 수 있고, 성공하면 우물에서도 함께 빠집니다.',
  ],
  toadSp: '두꺼비 몸으로는 할 수 없습니다.',
  fleeTip: '나가기는 달아나기와 같아서 실패할 수 있고, 성공하면 이 싸움과 우물에서 함께 빠집니다.',
  savedHand: '쉼돌에서 이어 내려가면 이 손 그대로 들고 갑니다. 도구함에서 새로 고르려면 「새로 시작」',
  save: `스스로 나오면 쉼돌·손에 든 도구·우물 기운이 저장되고, 다음에는 닿은 쉼돌 다음 층부터 시작합니다(파티는 모두가 닿은 가장 얕은 쉼돌). 우물 안에서 쓰러지면 그 층 동안 물가에 누워 있고, 싸움이 끝난 뒤 층을 넘기기 전에 동료가 일으킬 수 있습니다(의무관·진법가는 층마다 한 번 맨손으로, 그 밖에는 되살림 깃으로). 못 일으키고 층을 넘기거나 모두 쓰러지면 우물에서 빠지고, 그 사람의 저장이 흩어져 다음에는 1층부터(100층 우두머리를 넘겨 본 사람은 101층부터 고를 수 있음) 다시 내려갑니다. 「새로 시작」을 고르면 저장을 지우고 1층부터. 바닥에 닿으면 저장·도구함·쉼돌이 모두 처음으로 돌아가고, 바퀴 수·기록·칭호만 남습니다.`,
  restore: '우물 안에서 오르내린 체력·정신·영력(기력)·침식과 걸린 상태는 우물에서 나오는 순간(스스로 나옴·쓰러짐·자리 비움 모두) 들어가기 전으로 돌아갑니다. 우물 안에서 쓰러져도 바깥의 전투불능이 아니어서 구조·회생 부적이 필요 없고, 회생 부적도 타지 않습니다. 우물 안에서는 요화에 새로 걸리지 않습니다.',
  danger: `우물의 수법·덫으로도 체력이 0이 되면 쓰러집니다. 문을 부수거나 수상한 상자를 열면 깨어난 것과 싸워야 합니다.`,
  depth: `깊이 내려갈수록 파수꾼이 세지고, 방이 어려워지고, 덫이 잦아지며, 나쁜 층 효과도 겹쳐 붙습니다 — ${(WL.room_depth || []).map(d => `${d.from}층부터 「${d.name}」`).join(', ')}.`,
  temper: `우물 날·우물 갑은 캐릭터마다 영구로 쌓이는 우물 전용 벼림입니다. 우물 안에서만 듣고, 쓰러져도 잃지 않습니다. 우물 날은 단계마다 주는 피해 +${WL.temper?.blade ?? 0.3}%, 우물 갑은 단계마다 받는 피해 −${WL.temper?.armor ?? 0.25}%(요괴의 공격과 방의 덫·폭발·다리·돌·무너짐·숨 막힘 피해에 듣고, 수법을 놓친 피해에는 안 들음), 둘 다 ${WL.temper?.max ?? 99}단계까지. 어귀에서 우물 징표로 한 단계씩 벼리고(다음 단계 값 = ${WL.temper?.cost ?? 2} + 그 단계÷${WL.temper?.cost_div ?? 10}), 은 상자를 열면 가끔 함께 내려간 모두의 날이나 갑이 한 단계 벼려집니다. ${WL.temper?.every ?? 10}층마다 처음 넘길 때 날·갑 가운데 낮은 쪽이 저절로 한 단계 벼려집니다(같으면 날, 징표 없이).`,
  temperLine: (k, n) => `${k === 'blade' ? '우물 날' : '우물 갑'} ${n}/${WL.temper?.max ?? 99}`,
  temperFx: (k, n) => k === 'blade' ? `주는 피해 +${+(n * (WL.temper?.blade ?? 0.3)).toFixed(2)}%` : `받는 피해 −${+(n * (WL.temper?.armor ?? 0.25)).toFixed(2)}%`,
  temperCost: n => (WL.temper?.cost ?? 2) + Math.floor(n / (WL.temper?.cost_div ?? 10)),
  deepStart: `${WL.deep_start?.need ?? 100}층 우두머리를 한 번이라도 넘긴 캐릭터는 새 바퀴를 ${WL.deep_start?.floor ?? 101}층부터 시작할 수 있습니다(파티는 모두가 넘겼어야 함). 우물 기운 ${WL.deep_start?.aura ?? 2}겹과 길·해제 도구 ${WL.deep_start?.path ?? 2}개·무작위 도구 ${WL.deep_start?.tools ?? 2}개를 쥐고 내려가며, 1~${(WL.deep_start?.floor ?? 101) - 1}층의 징표·상자는 없습니다.`,
  aura: `우물 기운은 그 바퀴 안에서만 쌓입니다(${WL.aura.max}겹까지, 겹마다 주는 피해 +${WL.aura.dealt}%·받는 피해 −${WL.aura.taken}%). 우두머리를 쓰러뜨리거나 갈림길의 어려운 길을 넘기면 한 겹. ${WL.aura.burn}겹을 태우면 그 층 수법 하나를 끕니다(우두머리 방 빼고, 쉼돌 구간마다 한 번).`,
  token: `우물 징표는 한 바퀴 안에서 처음 닿는 층마다 ${WL.tokens?.floor ?? 1}개, 우두머리 층이면 ${WL.tokens?.boss ?? 3}개 더, 「이번 주 물살」 수법이 걸린 층이면 ${WL.tokens?.week ?? 1}개 더 받습니다. 상자를 열거나 흉내 상자를 쓰러뜨리면 함께 내려간 모두가 동 상자 ${WL.chest?.tk?.bronze ?? 1}·은 상자 ${WL.chest?.tk?.silver ?? 2}·금 상자 ${WL.chest?.tk?.gold ?? 3}개씩 받습니다(나올 때 한꺼번에). 쉼돌에서 다시 내려가거나 「새로 시작」으로 같은 층을 또 지나면 받지 않고, 바닥을 찍어 새 바퀴가 되면 다시 받습니다. 가방에 들어가지 않고 수만 쌓이며, 밤울림골 우물 어귀 교환에서만 씁니다.`,
  revivedTitle: (name, n) => `${name}이(가) 물속에서 다시 일어섰습니다${n > 1 ? ` (${n}번째)` : ''}`,
  revivedText: '마지막 라운드에 몰아쳐 끝내지 못해 되살아났습니다. 다시 쓰러뜨려야 이 층을 넘깁니다. 마지막에 체력을 크게 깎거나, 묶는 줄·몸 바꾸기로 끝내면 다시 일어나지 못합니다.',
  noLoot: '우물 속 싸움에서는 전리품·경험치·전이 나오지 않습니다. 층을 넘기면 우물 징표가 쌓입니다.',
  curseCap: `층을 넘기고 가장 오래된 상태가 풀린 뒤에도 함께 내려간 이들에게 서로 다른 우물 상태가 아직 ${WL.curse_cap?.n ?? 2}가지 이상 남아 있으면(같은 상태는 여럿이 걸려도 한 가지) 이름이 흐려져 그 바퀴가 끝납니다(모두 쓰러진 것과 같아 저장이 흩어집니다). 길을 잃어 같은 층을 다시 지날 때도 같습니다. 방 안에서 걸리는 순간에는 끝나지 않으니, 층을 넘기기 전에 풀어 두세요.`,
  curseLine: (n, cap) => `우물 상태 ${n}/${cap}`,
  curseClear: WL.curse_cap?.clear_floor ? `층을 하나 넘길 때마다 함께 내려간 이들에게 걸린 우물 상태 가운데 가장 오래된 것(남은 층이 가장 적은 것) ${WL.curse_cap.clear_floor}가지가 모두에게서 풀립니다.` : '',
  stances: () => Object.entries(HD.stances || {}).map(([k, v]) => ({ k, ...v })),
  stanceFx: st => [st.dmg ? `주는 피해 ${sgn(st.dmg)}` : '', st.guard ? `받는 피해 ${sgn(st.guard, true)}` : '', st.presence ? `이목 +${st.presence}` : ''].filter(Boolean).join(' · '),
  stanceRule: jn => WL.stance ? `파티에 따라 우물 싸움의 태세를 고를 수 있습니다. ${Object.values(HD.stances || {}).map(st => `「${st.name}」 ${WELL.stanceFx(st)} — ${(st.no || []).map(g => `${HD_GROUP[g] || g}(${(HD[g] || []).map(jn).join('·')})`).join('나 ')} 직업이 함께하면 고를 수 없습니다.`).join(' ')} 태세는 우물에 내려가기 전 어귀에서 내려가는 사람이 고르고, 그 바퀴 동안 함께 내려간 모두에게 이어집니다. 우물 안(방·계단·싸움)에서는 바꿀 수 없고, 함께 내려가는 직업 때문에 쓸 수 없게 되면 저절로 풀립니다.` : '',
  stancePick: '내려가기 전에만 고릅니다',
  stanceLine: st => st ? `태세 · ${st.name}` : '',
  grow: `방에서 실패하거나 억지로 지나가면(수문이 가득 참·헤엄쳐 건넘·돌판 지나치기·물거울 틀림·돌아가기) 그 바퀴 동안 물살이 불어나 층마다 걸리는 수법이 하나씩 늘어 쌓입니다(${WL.grow?.max ?? 3}개까지). 쉬는 방에 들 때마다 ${WL.grow?.rest ?? 1}개씩 가라앉습니다. 우두머리 방에는 물살이 붙지 않고, 걸리는 수법은 많아야 ${WL.boss_max ?? 4}개입니다.`,
  growLine: n => `물살 +${n}`,
  guard: `층을 지키는 파수꾼·문지기·흉내 상자는 약하지만 저마다 수법을 씁니다. 수법을 풀기 전에는 쓰러지지 않고, 알린 다음 라운드까지 정해진 대처를 하지 못하면 대가를 치르며 다시 겁니다. 시한(파수꾼 ${WL.gk?.elite?.limit ?? 4}라운드·우두머리 ${WL.gk?.boss?.limit ?? 6}라운드) 안에 다 풀지 못하면 물이 모두를 삼킵니다.`,
  gmKinds: () => Object.entries(WL.gk || {}).map(([k, v]) => ({ k, ...v })),
  gm: k => WL.gm?.[k] || { name: k },
  tapHint: { touch: '방 안에 핀이 뜬 것을 눌러 고릅니다', mouse: '방 안에서 마우스를 올려 금빛 테가 뜨는 것을 눌러 고릅니다' },
  gmOf: n => `${n || '파수꾼'}의 수법`,
  gmWhen: (when, left, now) => now ? '이번 라운드' : when === 'by' ? (left > 1 ? `${left}라운드 안에` : '다음 라운드까지') : left > 1 ? `${left}라운드 뒤` : '다음 라운드에',
  gmMiss: m => `놓치면 · ${m}`,
  gmDone: '대처함',
  castLabel: '준비 중 · ',
  castLeft: (n, now) => now || n <= 0 ? '이번 라운드에 터짐' : `${n}라운드 뒤`,
  gmLimit: (r, n) => `${n}라운드 안에 수법을 모두 풀어야 합니다 (지금 ${r}라운드)`,
  gmNext: l => `다음 수법 · ${l.join(' · ')}`,
  gmClear: '수법을 모두 풀었습니다 — 이제 쓰러뜨릴 수 있습니다',
  gmHidden: '물안개에 가려 아직 수법이 보이지 않습니다',
  hintTo: 50,
  gmHint: {
    heavy: '노려진 사람이 몸을 막으면 덜 아플 듯하다.', sweep: '다 같이 막아 낼 채비를.', ring: '곁에 붙어 있으면 위험해 보인다.',
    puddle: '그 자리를 벗어나는 게 좋겠다.', leech: '빨아들이는 틈을 치면 끊길 것 같다.', poison: '숨을 참거나 약을 쓰면 버틸 만하다.',
    jeer: '이름을 불러 주면 흩어질 것 같다.', para: '몸을 웅크리거나 약으로 버티자.', burst: '여럿이 찔러 바람을 빼야 할 듯하다.',
    adds: '곁의 새끼부터 쓰러뜨리는 게 낫겠다.', field: '웅덩이 밖으로 비키거나 약을 쓰자.', push: '모두 발을 디디고 막아 내자.',
    fear: '숨을 참아 안개를 들이마시지 말자.', blast: '이름을 불러 기운을 끊어야 할 듯하다.', roar: '멀리 물러나 있는 게 좋겠다.',
  },
  gmText: (t, who) => String(t || '').replace(/\{whose\}/g, `${who}의`).replace(/\{who\}/g, `${who}이(가)`),
  shopRule: `우물 징표로 옷·장신구·마당 가구를 바꿉니다(같은 것은 한 번만, 밤울림골에서만). 「바닥 궁 임금의 옷」과 바닥 탈은 우물 바닥을 본 조사원만 바꿉니다. 가진 우물 옷 하나에 징표 ${WL.dye?.price ?? 25}개로 물빛(${(WL.dye?.colors || []).map(c => c.name).join('·')}) 가운데 하나를 들여 색이 다른 옷을 한 벌 더 받습니다.`,
  firstLine: f => f.kind === 'skin' ? `${f.laps}바퀴 · 동무 무늬 「${f.name}」` : `${f.deep}층 · ${f.kind === 'frame' ? '테두리' : f.kind === 'seal' ? '낙관' : '이름 색'} 「${f.name.replace(/^낙관 「|」$/g, '')}」`,
  firsts: () => [...(WL.first || [])].sort((a, b) => (a.laps ? 1e4 + a.laps : a.deep) - (b.laps ? 1e4 + b.laps : b.deep)),
  shopItem: k => (WL.shop || []).find(x => x.k === k),
  shopTabs: [{ k: 'top', name: '윗옷' }, { k: 'bottom', name: '아랫옷' }, { k: 'acc', name: '장신구' }, { k: 'furn', name: '가구' }],
  shopTab: x => x.kind === 'outfit' ? String(x.k).split(':')[0] : 'furn',
  dyeName: k => (WL.dye?.colors || []).find(c => c.k === k)?.name || k,
  wellStage: d => Math.max(0, (WL.yard?.steps || [0]).filter(s => (d || 0) >= s).length - 1),
  relicBook: `우물 바닥(${WL.bottom}층)에 닿을 때마다 아직 없는 유물 하나를 건져 기록에 남깁니다. 가방·창고를 차지하지 않고, 마당 가구 「우물 유물 진열장」을 놓으면 저절로 진열되며 ${(WL.relics || []).length}점을 다 모으면 진열장이 빛납니다.`,
  pouchTokens: () => Object.values(GD.ultimate?.boards || {}).filter(b => b.token).map(b => ({ id: b.token, name: b.token_name || b.token, board: b.name })),
  pouch: '우물 징표와 무용담 교환 토큰을 한곳에서 봅니다. 무용담 토큰은 지금처럼 가방·창고에 들어 있고, 수만 모아 보여 줍니다.',
  mark: '우물에서 쓰러지면 그 층에 낱말을 이은 한마디를 남길 수 있습니다. 그 층을 지나는 다른 조사원이 「도움이 됐다」를 누르면 남긴 사람이 다음 도전에 우물 기운 한 겹을 안고 들어갑니다(한 표시에 하루 한 번).',
  result: { bottom: '우물 바닥에 닿았습니다', lost: '모두 쓰러지거나 물러났습니다', exit: '우물을 나섰습니다', away: '자리를 비워 우물 길이 닫혔습니다', none: '들어간 사람이 없었습니다' },
  downEnd: '쓰러져 이 바퀴 저장(쉼돌·도구·기운)이 흩어졌습니다. 다음에는 1층부터(100층 우두머리를 넘겨 본 사람은 101층부터) 내려갑니다. 체력·정신·영력·침식과 걸린 상태는 들어가기 전으로 돌아왔습니다.',
  backEnd: '체력·정신·영력·침식과 걸린 상태는 들어가기 전으로 돌아왔습니다.',
  fallenMe: '쓰러져 물가에 누워 있습니다. 싸움이 끝난 뒤 이 층을 넘기기 전에 동료가 일으켜 주면 체력 30으로 다시 함께합니다. 못 일으키고 층을 넘기면 우물에서 빠집니다. 쓰러지면 걸려 있던 우물 상태는 모두 풀리고 대신 「기가 꺾임」이 2층 동안 걸리며, 그사이 또 쓰러지면 「넋이 나감」이 됩니다.',
  raise: '쓰러진 동료를 체력 30으로 일으킵니다. 의무관·진법가는 층마다 한 번 깃 없이, 그 밖에는 손의 되살림 깃 하나를 태웁니다. 싸우는 동안에는 못 합니다.',
  raiseFight: '싸우는 동안에는 쓰러진 동료를 일으킬 수 없습니다. 싸움이 끝난 뒤에 일으키세요.',
  out: { fallen: '쓰러져 누움', down: '쓰러져 빠짐', fled: '물러나 빠짐', gone: '자리를 비워 빠짐', exit: '나섬', bottom: '바닥에 닿음', none: '들지 못함' },
  fightChip: (kname, boss) => kname ? `${kname}와(과) 싸우는 중` : boss ? '우두머리와 싸우는 중' : '파수꾼과 싸우는 중',
  phase: { gather: '어귀에 모이는 중', fight: '파수꾼과 싸우는 중', trap: '숨은 덫', lock: '잠긴 문', mimic: '수상한 상자', sluice: '차오르는 물', tablet: '이름 새긴 돌판', plates: '무게 발판', bridge: '흐르는 다리', dark: '어둠 속 손잡이', mirror: '되비치는 물거울', pick: '파수꾼 고르기', pickwait: '파수꾼 고르기', chest: '상자와 계단', rest: '쉬는 방', done: '정리하는 중', end: '끝남' },
};
const BJ = GD.bijang || { entry_day: 3, rooms: 5, party_max: 4, hold: 1, maps: [] };
export const BIJANG = {
  rule: `비장도 한 장으로 함께 선 이(${BJ.party_max}명까지) 모두가 상자를 굴립니다. 비장고 들어가기는 한 사람이 한국 시각 하루 ${BJ.entry_day}번까지이고, 내가 펼친 비장도로 들어갈 때만 셉니다(파티원의 비장도에 함께 들어가는 것은 세지 않음). 다 쓰면 내 비장도의 숨은 문이 열려도 들지 못합니다(파수꾼 싸움·첫 상자는 받음).`,
  how: `비장도는 가방에서 「펼치기」를 하면 ${BJ.open?.pct ?? 30}% 확률로 비장고가 열려 그 등급 레벨대(세력 땅 포함)의 바깥 지역 하나가 드러납니다(건넛누리 비장도는 건넛누리, 나머지는 본토 지역만)(명장 탈로 최대 ${BJ.open?.cap ?? 60}%). 열리지 않으면 비장도는 사라지고 지도 틈의 재료를 조금 챙깁니다. 드러난 지역에서 「비장도 따라 파기」를 하면 파수꾼이 일어납니다.`,
  guardLv: (m, lv) => Math.min((GD.level?.cap ?? 50) + 1, Math.max((m?.lv || 0) + (BJ.guard?.lv_up ?? 3), (lv || 0) + (BJ.guard?.own_up ?? 1))),
  guardRule: `파수꾼 레벨은 지역이 아니라 비장도와 지도 주인에 맞춥니다: 비장도 레벨 + ${BJ.guard?.lv_up ?? 3}과 지도 주인 레벨 + ${BJ.guard?.own_up ?? 1} 가운데 높은 쪽(최고 ${(GD.level?.cap ?? 50) + 1}), 방마다 나오는 파수꾼도 같습니다. 모습과 수법은 그 지역 우두머리입니다.`,
  hold: `비장도는 등급마다 한 사람이 ${BJ.hold}장만 지닐 수 있습니다(가방·창고·보따리·거래소 등록·받지 않은 서신·펼친 지도를 합쳐).`,
  result: { final: '마지막 방에 닿았습니다', wrong: '문을 잘못 골랐습니다', lost: '파수꾼에게 밀렸습니다', nodoor: '숨은 문이 없었습니다', full: '오늘은 들어갈 수 없었습니다' },
  end: { final: '이름을 적은 함과 재물을 함께 간 이들이 나눠 가졌습니다.', wrong: '비장고가 무너졌지만 그때까지 얻은 것은 모두 가졌습니다.',
    lost: '파수꾼과의 첫 싸움에서 졌다면 비장도는 그대로 남아 다시 팔 수 있습니다.', nodoor: '상자만 얻고 끝났습니다. 비장도는 다 썼습니다.',
    full: '함께 선 이 모두 오늘 비장고 들어가기를 다 써서 숨은 문을 다시 덮었습니다.' },
  maps: BJ.maps || [],
};
export const UCOMM_NOTE = { ph: '남길 글 (안 써도 됩니다)', hint: '게시판의 이 의뢰 아래에 보입니다. 다른 조사원이 읽는 글이니 알맞게 적어 주세요.', removed: '운영진이 이 의뢰의 글을 내렸습니다.', ask: '이 의뢰에 남긴 글을 내릴까요? 의뢰는 그대로 남고, 올린 사람에게 알림이 갑니다.' };
const QR = GD.questReplay || { pct: 20, min: 5, max_active: 3 };
export const QUEST_REPLAY = {
  ask: `경험치·물품 보상 없이 처음부터 다시 합니다. 할 일·넘길 물품은 처음과 같고, 다 마치면 그 퀘스트 전 보상의 ${QR.pct}%(최소 ${QR.min}전)를 받습니다. 한 번에 ${QR.max_active}편까지 다시 할 수 있습니다.`,
};
export const QUEST_CAP = {
  line: c => `보조 ${c.n} / ${c.max}`,
  full: c => `보조 퀘스트를 ${c.max}개 진행 중입니다. 진행 중인 것을 마치거나 포기하면 받을 수 있습니다.`,
  tip: c => `보조 퀘스트는 한 번에 ${c.max}개까지 진행할 수 있습니다. 본편과 세력 퀘스트는 따로 셉니다.`,
  blocked: (q, c) => !!(q?.side && c?.full),
};
export const UCOMM_PAST ='받거나 거둔 의뢰입니다. 며칠 지나면 저절로 사라집니다.';
const LT = GD.lantern || { body_max: 60, day: { send: 3, catch: 1 }, days: 7, ports: [], shapes: [], colors: [], start: { shape: 'round', color: 'red' }, reply: { counts_send: true }, hanger: { n: 5, name: '등불 걸개' }, titles: [] };
const LT_SHAPE = Object.fromEntries((LT.shapes || []).map(x => [x.key, x.name]));
const LT_COLOR = Object.fromEntries((LT.colors || []).map(x => [x.key, x.name]));
export const LANTERN = {
  ...LT,
  isPort: r => (LT.ports || []).some(p => p.r === r),
  portNames: () => (LT.ports || []).map(p => p.name).join(' · '),
  lookName: (shape, color) => `${LT_COLOR[color] || ''} ${LT_SHAPE[shape] || ''}`.trim(),
  shapeName: k => LT_SHAPE[k] || k,
  colorName: k => LT_COLOR[k] || k,
  total: () => (LT.shapes || []).length * (LT.colors || []).length,
  tile: '글을 적은 등불 띄우기 · 건지기',
  help: `항구 물가에서 글을 적은 등불을 띄웁니다. 등불은 물살을 타고 다른 항구로 흘러가, 그곳 물가에서 누군가 건져 읽습니다. 글은 ${LT.body_max}자까지이고, 띄운 이의 이름은 끝까지 밝혀지지 않습니다(글에 스스로 적는 것은 됩니다). 「그리기」로 등불을 직접 그려 띄울 수도 있습니다. 새로 그릴 때 빈 도안 조각 한 장을 쓰고, 그린 등불은 그림첩에 남아 몇 번이고 띄웁니다. 건진 등불이나 받은 답등이 그린 등불이면 「그림첩에 담기」(빈 도안 조각 한 장)로 내 그림첩에 담아 나도 띄울 수 있습니다. 하루(한국 시각)에 띄우기 ${LT.day?.send}번·건지기 ${LT.day?.catch}번이고(이야기에서 등불을 띄워야 하는 장면이면 아직 띄우지 않은 동안 하루 띄우기가 한 번 더 늘어납니다), 아무도 건지지 않은 등불은 ${LT.days}일 동안 떠돌다 꺼집니다. 건진 등불에는 답등을 한 번 띄울 수 있고${LT.reply?.counts_send ? ', 답등도 오늘 띄우기 수에 듭니다' : ''}.`,
  bookHelp: `등 모양 ${(LT.shapes || []).length}가지와 색 ${(LT.colors || []).length}가지로 ${(LT.shapes || []).length * (LT.colors || []).length}칸입니다. 처음에는 ${LT_COLOR[LT.start?.color] || ''} ${LT_SHAPE[LT.start?.shape] || ''} 하나만 열려 있고, 남이 띄운 등불을 건지면 그 등불의 모양·색이 열려 내가 띄울 때 고를 수 있습니다.`,
  away: '항구 물가에 있지 않습니다. 등불은 항구가 있는 곳의 물가에서 띄우고 건질 수 있습니다. 지난 등불과 등불첩은 어디서나 볼 수 있습니다.',
  noPool: '지금 이 물가에 흘러온 등불이 없습니다. 다른 항구에 가 보거나 조금 뒤에 다시 와 보세요.',
  status: { float: '떠도는 중', caught: '누군가 건짐', out: '꺼짐', removed: '운영진이 내림' },
  removed: '운영진이 내린 등불입니다.',
  locked: '아직 열리지 않은 등입니다. 남이 띄운 이 모양·색의 등불을 건지면 열립니다.',
  artHideTip: '이 등불의 그림만 숨기고 기본 등불 모양으로 봅니다. 글은 그대로 보입니다.',
  artHideAsk: '이 등불 그림을 내 화면에서 숨길까요? 같은 그림으로 띄운 등불과 그 그림을 건 액자는 모두 기본 모양으로 보입니다. 되돌릴 수 없습니다.',
  hideAsk: '이 등불을 내 화면에서 숨길까요? 같은 이가 띄운 등불은 앞으로 건지지 않습니다. 되돌릴 수 없습니다.',
  reportTip: '불쾌한 글은 깃발로 운영진에게 알려 주세요. 제보한 등불은 내 화면에서 숨겨집니다.',
  replyNote: `건진 등불을 띄운 이에게만 닿습니다. 한 등불에 한 번만 띄울 수 있고${LT.reply?.counts_send ? ', 오늘 띄우기 수에 듭니다' : ''}. 띄운 이도 나도 서로의 이름은 알 수 없습니다.`,
  hangerLine: (n, got) => got ? `${LT.hanger?.name || '등불 걸개'} — 받음 (별채 곳간)` : `${LT.hanger?.name || '등불 걸개'} — 등불을 ${LT.hanger?.n}번 건지면 별채 곳간에 들어옵니다 (${Math.min(n, LT.hanger?.n)}/${LT.hanger?.n})`,
  drawn: '직접 그린 등불',
  keepTip: '건진 그린 등불을 내 그림첩 「등불 그림」 쪽에 담아, 나도 골라 띄울 수 있게 합니다. 빈 도안 조각 한 장을 씁니다. 고칠 수는 없습니다.',
  drawnNote: '내가 그린 등불과, 건진 등불에서 「그림첩에 담기」로 담은 그림입니다. 누르면 띄울 등으로 고릅니다.',
  drawItem: GD.drawing?.lantern?.item || 'hair_pattern',
  editTip: '고른 그림 등불을 고칩니다. 도안 조각은 쓰지 않고, 고친 그림은 앞으로 띄울 등불부터 바뀝니다.',
  drawTip: n => `「그리기」로 등불을 직접 그립니다. 새로 그릴 때 빈 도안 조각 한 장을 씁니다(가진 것 ${n}장). 그린 등불은 그림첩에 남아 몇 번이고 띄울 수 있습니다.`,
  left: ms => { const d = Math.floor(ms / 86400000), h = Math.floor(ms % 86400000 / 3600000); return ms <= 0 ? '곧 꺼짐' : d > 0 ? `${d}일 ${h}시간 남음` : `${Math.max(1, h)}시간 남음`; },
};

const HF = GD.harborFeast || { need: 12, per_person: 3, buff_h: 4, eat_h: 2, slot_h: 12, tie: 'soban', order: ['meat', 'soban', 'sea'], kinds: {}, ports: [], cap: 10 };
const HF_SLOTS = Array.from({ length: Math.max(1, Math.round(24 / (HF.slot_h || 12))) }, (_, i) => `${i * (HF.slot_h || 12)}시`);
const HF_KIND = k => HF.kinds?.[k]?.name || '';
export const HFEAST = {
  ...HF,
  isPort: r => (HF.ports || []).some(p => p.r === r),
  portNames: () => (HF.ports || []).map(p => p.name).join(' · '),
  kindName: HF_KIND,
  minPeople: Math.ceil((HF.need || 12) / Math.max(1, HF.per_person || 3)),
  tile: '요리를 한 상에 모으기 · 다 차면 모두 기운',
  guess: (bowls = []) => {
    const n = {}; for (const b of bowls) n[b.kind] = (n[b.kind] || 0) + 1;
    const mx = Math.max(0, ...Object.values(n)); if (!mx) return null;
    const top = Object.keys(n).filter(k => n[k] === mx);
    return top.length === 1 ? top[0] : HF.tie;
  },
  help: `항구마다 하루 ${HF_SLOTS.length}상(한국 시각 ${HF_SLOTS.join('·')}부터 ${HF.slot_h}시간씩)을 차립니다. 요리를 한 그릇씩 올려 ${HF.need}그릇이 다 차면 상이 열립니다. 한 사람은 한 상에 ${HF.per_person}그릇까지 올릴 수 있어, 상을 채우려면 적어도 ${Math.ceil((HF.need || 12) / Math.max(1, HF.per_person || 3))}명이 함께해야 합니다. 상 종류는 가장 많이 오른 요리 갈래로 정해지고, 같으면 ${HF_KIND(HF.tie)}이(가) 됩니다. 요리를 올린 사람은 상이 열리는 순간 기운을 받고, 그 밖의 사람은 열린 뒤 ${HF.eat_h}시간 안에 그 항구에서 「상에서 먹기」를 한 번 하면 받습니다. 기운은 ${HF.buff_h}시간 갑니다. 칸 시간 안에 다 차지 않은 상은 사라지고, 올린 요리는 돌려받지 못합니다.`,
  dishNote: '요리 분야 제작법으로 만든 음식만 올릴 수 있습니다(노정 건량·말린 생선포 같은 길양식은 빼고). 우수품도 한 그릇입니다.',
  giveAsk: (name, n, need) => `「${name}」 한 그릇을 상에 올릴까요? 올린 요리는 돌려받지 못하고, 이번 칸 안에 ${need}그릇이 다 차지 않으면 상과 함께 사라집니다. (지금 ${n}/${need})`,
  down: '쓰러진 채로는 잔칫상에서 먹을 수도, 요리를 올릴 수도 없습니다. 일어난 뒤 열린 시간 안에 다시 오세요.',
  full: cap => `상태 칸 ${cap}칸이 모두 차 있어 기운을 받을 수 없습니다. 상태 창에서 길한 상태를 꺼 칸을 비운 뒤 「상에서 먹기」를 하세요.`,
  away: '항구에 있지 않습니다. 요리는 그 항구에서 올리고, 「상에서 먹기」도 그 항구에서 합니다.',
  vanish: '칸 시간이 끝날 때 다 차지 않은 상은 사라집니다.',
  kst: t => { const d = new Date(new Date(t).getTime() + 9 * 3600000); return `한국 시각 ${String(d.getUTCHours()).padStart(2, '0')}:${String(d.getUTCMinutes()).padStart(2, '0')}`; },
};

const RT = GD.rate || { gather_s: 12, fish_s: 15, search_ms: 900, battle_ms: 1000, raid_ms: 1000 };
export const CX_NONE = {
  fish: '낚아 본 어종 가운데에는 없습니다. 아직 못 낚은 어종은 이름이 가려져 있어 이름으로는 찾을 수 없습니다.',
  monster: '만나 본 요괴 가운데에는 없습니다. 아직 못 만난 요괴는 이름이 가려져 있어 이름으로는 찾을 수 없습니다.',
  gather: '거둬 본 재료 가운데에는 없습니다. 아직 못 거둔 재료는 이름이 가려져 있어 이름으로는 찾을 수 없습니다.'
};
export const FISH_LOOK = {
  head: '이곳 물고기',
  none: '아직 낚아 본 물고기가 없습니다',
  left: n => `못 낚은 어종 ${n}`
};
export const FOCUS = {
  name: '눈도장',
  panel: '지역 살펴보기',
  cats: [['all', '전체'], ['foraging', '채집'], ['mining', '채광'], ['fishing', '낚시']],
  help: r => `직접 거둔 채집물·광물이나 낚아 본 물고기 하나에 눈도장을 찍으면, 앞으로 ${r.n}번 채집·낚시하는 동안 그 재료가 더 잘 나옵니다(같은 자리의 다른 재료보다 ${r.mul}배). 그 재료가 다른 재료와 함께 나오는 채집터, 그 물고기가 사는 낚시터에서 할 때만 횟수가 줄고, 물고기는 낚였을 때만 줍니다. 물고기는 같은 등급의 다른 어종보다 ${r.mul}배 잘 낚이고, 그 낚시터에 같은 등급 어종이 하나뿐이면 그 등급이 걸리는 빈도가 ${r.solo_mul}배가 됩니다. 한 번에 하나만, 하루 ${r.day}번까지 찍을 수 있고 다른 재료로 바꾸면 남은 횟수는 사라집니다. 명품·신품과 명어는 고를 수 없습니다.`,
  grades: r => Object.entries(r.grades || {}).map(([g, v]) => `${({ common: '범품', uncommon: '양품', rare: '진품' })[g] || g} ${v.rank}단계·${fmtN(v.gil)}전`).join(' · '),
  left: f => `${f.n} · ${f.l}번 남음`,
  away: (f, fish) => `${f.n}은(는) 이 ${fish ? '낚시터' : '곳 채집터'}에서 나오지 않습니다. 여기서는 눈도장 효과가 없고 남은 횟수도 줄지 않습니다.`,
  day: (d, r) => `오늘 남은 눈도장 ${d}/${r}번`,
  swap: (cur, next) => `지금 ${cur.n}에 찍힌 눈도장이 ${cur.l}번 남았습니다. ${next}(으)로 바꾸면 남은 ${cur.l}번은 사라집니다.`,
  again: cur => `${cur.n}에 다시 찍으면 남은 ${cur.l}번 대신 처음부터 다시 셉니다.`,
  none: '아직 찍은 재료가 없습니다.'
};
export const GATHER_GAP = RT.gather_s * 1000;
export const SEARCH_GAP = Math.ceil(RT.search_ms / 1000) * 1000;
const GW = GD.gwiryeong || { hold: 1, cooldown_h: 72, window_days: 3, wither_h: 72, warn_h: 24 };
export const GWIRYEONG = {
  short: `서버 전체에 몇 포기뿐 · 찾은 지 ${GW.wither_h / 24}일이면 시듦 · 쓸 일이 없으면 요화로 곤란한 동료에게 넘겨 주세요`,
  wither: `처음 찾은 때부터 ${GW.wither_h / 24}일이 지나면 쓰지 않은 귀령초는 시들어 사라집니다. 남에게 넘겨도 처음 찾은 때부터 세고, 시들기 ${GW.warn_h}시간 전에 알려 드립니다.`,
  supply: `서버 전체로 나오는 수는 지금 요화에 걸려 있는 조사원 수에 맞춰 정해집니다(지금 남아 있는 귀령초가 그 수에 닿으면 더 나오지 않습니다 — 쓰였거나 시든 귀령초는 세지 않습니다). 요화는 침식을 관리하면 피할 수 있는 위험이라, 귀령초가 걸린 사람보다 많이 쌓이지 않게 해 둔 것입니다.`,
  can: c => !c ? '' : [c.why === 'hold' ? '나는 이미 귀령초를 지니고 있어 새로 나오지 않습니다.' : c.why === 'cooldown' ? `나는 최근에 귀령초를 얻어 ${(t => `${t.getMonth() + 1}월 ${t.getDate()}일 ${String(t.getHours()).padStart(2, "0")}:${String(t.getMinutes()).padStart(2, "0")}`)(new Date(c.until))}까지는 나오지 않습니다.` : '',
    c.open ? '지금은 서버에서 귀령초가 나올 수 있는 때입니다.' : '지금은 서버 전체에서 귀령초가 나오지 않는 때입니다. 시간이 지나거나 요화에 걸린 조사원이 늘면 다시 나옵니다.'].filter(Boolean).join(' '),
  trade: '거래할 수 있게 만든 것은 주고받으라는 뜻입니다. 당장 쓸 일이 없으면 요화로 곤란한 동료에게 넘겨 주세요.',
  hold: `한 사람은 귀령초를 ${GW.hold}포기까지만 지닐 수 있습니다(가방·창고·거래소 등록·받지 않은 서신을 합쳐). 지닌 동안에는 새로 찾지도, 남에게 더 받지도 못합니다. 귀령초끼리 서로 맞바꿀 수도 없습니다. 한 번 얻으면 ${GW.cooldown_h}시간 동안은 다시 나오지 않습니다. 찾을 때 가방이 가득 차 있으면 개인 창고로 들어갑니다.`
};
const MUK_BLUR = GD.domains?.mukjeok?.fx?.blur || { strokes: 9, stages: [] };
const MUK_ER = MUK_BLUR.stages.map(s => s.er);
export const DOMAIN_FX = {
  note: '이 땅에 있는 동안 늘 걸리고, 떠나면 사라집니다. 상태 칸 10칸에 세지 않습니다.',
  guarded: '부적·탕으로 한 단계 가볍게',
  guardedOff: '부적·탕으로 막는 중',
  guard: `이름 새김 탕(또렷한 이름 2시간)·이름 먹 부적(이름 지킴 1시간)은 한 단계 가볍게 하고, 침식 ${MUK_ER[0] ?? 30} 아래면 막습니다.`,
  blur: `묵적 봉쇄령에서는 침식이 이름을 지웁니다. 침식 ${MUK_ER.join('·')}마다 이름 획 ${MUK_BLUR.strokes}개 가운데 ${Math.floor(MUK_BLUR.strokes / Math.max(1, MUK_ER.length))}개씩 지워지며 이름 흐림이 깊어지고, 침식을 낮추면 바로 돌아옵니다.`,
};
const WN = GD.domains?.deungdo?.fx || {};
const WN_DEATH = GD.rescue?.death_h ?? 4, WN_DAY = WN.recall?.per_day ?? 1;
const WN_WARN = `이곳은 본부 구조대가 오지 못합니다. 쓰러진 지 ${WN_DEATH}시간이 지나면 숨집니다 — 「제 이름 외기」(하루 ${WN_DAY}번)·회생 부적·같은 곳 조사원의 구조로 일어나세요.`;
export const WHITE_NIGHT = {
  band: `흰 밤 — ${WN_WARN}`,
  downed: `흰 밤 속입니다. ${WN_WARN}`,
  recall: `하루 ${WN.recall?.per_day ?? 1}번, 체력 ${WN.recall?.hp ?? 1}로 가장 가까운 등도 안전지대에서 일어납니다 · 소지금·경험치 손실 없음 · 1시간 「바랜 이름」(주는 피해 −10%)`,
  ask: '제 이름을 끝까지 외어 스스로 일어날까요? 가장 가까운 등도 안전지대에서 깨어나고, 1시간 동안 주는 피해가 줄어듭니다.',
  phase: n => `백야 · ${n}`,
  phaseTip: '흰 밤이라 하늘은 밝지만 시간은 흐릅니다 — 시간대 효과(낚시·조우 등)는 그대로 받습니다.',
  guardedOff: '등불로 막는 중',
  guarded: '등불로 막는 중',
  tip: `등도 옛터에는 흰 밤이 걷히지 않습니다. 정신 손실 +${WN.effects?.mental_loss_pct ?? 15}% · 받는 피해 +${WN.effects?.incoming_damage_pct ?? 5}% · 요괴 조우 +${WN.effects?.encounter_pct ?? 5}%, 대신 그림자가 없어 기척 숨기기 +${WN.effects?.wn_sneak ?? 15}% · 조용히 살피기 상한 +${WN.effects?.wn_quiet ?? 10}% · 회피 +${WN.effects?.wn_eva ?? 3}%. 밤을 되찾은 지역과 등도의 안전지대에서는 걸리지 않고, 명등 등롱(등불 아래)·등어 기름 명등(꺼지지 않는 등빛)을 켜면 막습니다. ${WN_WARN}`,
};
export const UG_RESULT = {
  title: name => `${name}을(를) 깼습니다`,
  wiped: '이야기꾼의 무용담이 여기서 끊겼습니다',
  won: (tok, n, first) => `${tok}을(를) ${n}개 받았습니다. 이 판을 처음 깼다면 ${first}개를 더 받습니다(가방이 차면 창고로, 받은 수는 알림에). 횟수 제한 없이 다시 설 수 있습니다.`,
  lost: '무용담은 져도 잃는 것이 없습니다(장비 닳음·침식·재도전 대기 없음). 다시 열면 1막부터입니다.',
};
const BROKEN = '▒▣▤▥▦▧▨▩◈■';
export const brokenName = name => [...String(name || '')].map((ch, i) => ch === ' ' ? ' ' : BROKEN[(ch.codePointAt(0) + i) % BROKEN.length]).join('');
const DC = GD.dice || { min: 2, max: 100, def: 100, gap_s: 5 };
export const DICE = { ...DC, hint: () => `「/주사위」 → 1~${DC.def} 중 하나. 「/주사위 20」처럼 숫자를 붙이면 1~20 중 하나(숫자는 ${DC.min}~${DC.max}). 전체·지역·세력·파티·모임 채팅에서, 한 사람 ${DC.gap_s}초에 한 번 굴릴 수 있습니다.`, bad: () => `주사위 면 수는 ${DC.min}~${DC.max} 사이로 적어 주세요. 예: /주사위 20` };
export const READY = {
  hint: '「/준비확인」 → 파티원 모두에게 준비 확인을 올립니다. 60초 안에 「/확인」(「/ㅇㅇ」)이나 「/대기」(「/ㄴㄴ」)로 답하고, 답하지 않으면 대기로 칩니다. 어느 채팅 칸에서 써도 파티 채팅에 올라갑니다.',
  hintAns: '진행 중인 준비 확인에 답합니다. 「/확인」·「/ㅇㅇ」은 준비됨, 「/대기」·「/ㄴㄴ」은 아직 안 됨입니다.',
  loading: '준비 확인을 불러오는 중…',
  title: by => `${by || '파티원'}님의 준비 확인`,
  left: s => `${s}초 남음`,
  result: (ok, n) => `준비 완료 ${ok} / ${n}`,
  state: (a, late) => a === 'y' ? '확인' : a === 'n' ? (late ? '대기(시간 초과)' : '대기') : '기다리는 중',
  saidYes: '준비됐다고 답했습니다.',
  saidNo: '아직 준비가 안 됐다고 답했습니다.',
};
export const ITEM_LINK = {
  hint: '문장 안에 「/"물품 이름"」을 쓰면 그 부분이 물품 링크가 되고, 누르면 물품 정보가 뜹니다. 「/"」 뒤에 글자를 치면 맞는 물품을 골라 넣을 수 있습니다.',
  cmdHint: '「/아이템 "이름"」(또는 「/아이템 검색 "이름"」) → 그 물품이 가방·창고·거래소 등록·짐 보따리·받지 않은 서신·별채에 몇 개 있는지 봅니다. 채팅에는 올라가지 않습니다.',
  cmdUsage: '「/아이템 "물품 이름"」처럼 찾을 물품 이름을 따옴표 안에 붙여 주세요.',
  none: '이름이 맞는 물품이 없습니다.',
  worn: '끼고 있음',
  whereTitle: '내 물품 찾기',
  whereNote: '우수품은 따로 셉니다. 짐 보따리는 원정에서 넘친 몫입니다.',
  pickTitle: q => `「${q}」 찾기 · 물품 고르기`,
  paste: '채팅에 붙이기',
};
export const NAMELESS = { mine: '이름을 잃었습니다 — 묵적 봉쇄령의 침식을 낮추면 돌아옵니다', other: '이름이 지워져 읽을 수 없습니다' };
export const domainFxOf = territory => GD.domains?.[territory]?.fx || null;
export const gwWhen = (until, warnH = GW.warn_h) => {
  const t = new Date(until), left = Math.max(0, t - Date.now()), h = Math.floor(left / 3600000), m = Math.floor(left / 60000) % 60;
  const hm = `${String(t.getHours()).padStart(2, '0')}:${String(t.getMinutes()).padStart(2, '0')}`;
  return { text: `${t.getMonth() + 1}월 ${t.getDate()}일 ${hm}에 시듦 · ${h ? `${h}시간 ` : ''}${m}분 남음`,
    short: `${t.getMonth() + 1}/${t.getDate()} ${hm} 시듦 · ${h ? `${h}시간` : `${m}분`} 남음`, soon: left < warnH * 3600000 };
};
export const weakSafe = id => (GD.weakSafe || ['banyo_village']).includes(id);
export const WEAK_NAMES = (GD.weakSafeNames || ['반요촌']).join('·');
export const SYS_CHAT = {
  '구조 알림': { icon: 'heart', cls: '' },
  '세력 소식': { icon: 'pin', cls: 'note' },
  '봉연 소식': { icon: 'flame', cls: 'raidnote' },
  '그림자 소식': { icon: 'flame', cls: 'raidnote' },
  '너울 소식': { icon: 'drop', cls: 'raidnote' },
  '비무 소식': { icon: 'sword', cls: 'note' },
  '연리 소식': { icon: 'knot', cls: 'note' },
  '운영 공지': { icon: 'bell', cls: 'note' },
  '선배 소식': { icon: 'users', cls: 'note' },
  '사업 소식': { icon: 'hammer', cls: 'note' },
  '잔치 소식': { icon: 'bowl', cls: 'note' },
  '교역 소식': { icon: 'ship', cls: 'note' },
  '마을 소식': { icon: 'home', cls: 'note' },
};

const PJ = GD.project || { pay: { day_cap: 16000, faction: { per_merit: 100 }, common: { gil_rate: 0.6 }, help: { gil_rate: 0.6 }, after_mul: 0.5 }, urgent: { n: 2, mul: 1.5 }, hq_mul: 1.5, mul_cap: 2, help_rel: { per_k: 1, person_day: 3, pair_day: 10 }, memento: { pct: 1, faction_merit: 20, common_gil_pct: 0.5 }, lift: {}, perk_text: { faction: [], common: [] }, projects: {}, vault: [], titles: 0 };
export const PROJECT = {
  ...PJ,
  of: k => PJ.projects?.[k] || null,
  gilPer: rate => `몫 1,000마다 ${fmtN(Math.round((rate ?? 0) * 1000))}전`,
  multTip: () => `같은 물품이라도 공동 사업에는 ${PJ.prog_mul?.common ?? 1}배, 세력 사업에는 ${PJ.prog_mul?.faction ?? 1}배 몫으로 쌓입니다(물품 칸의 몫은 이미 곱한 값).`,
  facKey: f => f ? `f:${f}` : null,
  rewardOf: (rw, pts) => { const k = 1; return rw === 'merit' ? `공훈 ${fmtN(Math.floor(pts * k / PJ.pay.faction.per_merit))}` : `${fmtN(Math.floor(pts * k * (PJ.pay[rw]?.gil_rate ?? PJ.pay.common.gil_rate)))}전`; },
  goalTip: kind => `단계 목표는 ${kind === 'faction' ? '모든 세력이 같습니다' : '세 땅 모두 같습니다'}: ${(Object.values(PJ.projects || {}).find(p => p.kind === kind)?.base || []).map(fmtN).join(' · ')}몫.`,
  payTip: rw => `넘긴 물품의 몫(1개 기준 몫 × 수량)만큼 ${rw === 'merit' ? `공훈을 받습니다(몫 ${PJ.pay.faction.per_merit} = 공훈 1).` : `전을 받습니다(${PROJECT.gilPer(PJ.pay[rw]?.gil_rate ?? PJ.pay.common.gil_rate)}).`} 「급히」 품목은 ×${PJ.urgent.mul}, 우수품은 ×${PJ.hq_mul}(겹쳐도 ×${PJ.mul_cap}까지). 한 사람이 하루에 넘길 수 있는 몫은 거점·공동·남의 세력 사업을 모두 합쳐 ${fmtN(PJ.pay.day_cap)}까지(내 세력 사업은 그 가운데 ${fmtN(PJ.pay.own_cap ?? PJ.pay.day_cap)}까지)이고, 넘치는 물품은 돌려받습니다. 다섯 단계를 다 마친 뒤에도 같은 보상으로 넘길 수 있습니다.`,
  lapLine: '마지막 단계 목표만큼 찰 때마다 한 바퀴',
  lapTip: kind => `다섯 단계를 마친 뒤에도 납품 보상은 그대로이고, 하루 상한도 같습니다. 마지막 단계 목표만큼 몫이 찰 때마다 「한 바퀴」로 세어, 그 바퀴에 목표의 ${PJ.memento.pct}% 넘게 낸 조사원에게 낙성 떡을 나눕니다${kind === 'faction' ? `(그 세력 조사원은 공훈 +${PJ.memento.faction_merit}도). 아직 낙성 기념패가 없으면 기념패도 함께 받습니다` : `(목표의 ${PJ.memento.common_gil_pct}%만큼 전도). 아직 낙관 「拓」이 없으면 낙관도 함께 받습니다`}. 늦게 온 조사원도 기념품을 받을 수 있습니다.`,
  ownTip: () => `한 사람이 하루에 넘길 수 있는 ${fmtN(PJ.pay.day_cap)}몫 가운데 내 세력 사업에는 ${fmtN(PJ.pay.own_cap ?? PJ.pay.day_cap)}몫까지만 넣을 수 있습니다. 나머지는 다른 세력 사업 돕기나 공동 사업에 넣습니다.`,
  helpTip: () => `내 세력이 아닌 세력의 거점 사업도 그 거점에서 도울 수 있습니다. ${PROJECT.gilPer(PJ.pay.help.gil_rate)}을 받고, 몫은 그 세력 사업에 쌓입니다. 단계가 찰 때 기여가 ${PJ.memento.pct}% 넘으면 낙성 떡을 받고, 누계는 사업 칭호에 셉니다. 상점·지역 효과·지름길·비고·꾸미기 혜택은 그 세력 조사원만 받습니다. 내 세력이 있으면 몫 1,000마다 두 세력 관계가 +${PJ.help_rel.per_k} 오릅니다(한 사람 하루 +${PJ.help_rel.person_day}, 두 세력 사이 하루 +${PJ.help_rel.pair_day}까지).`,
  mementoTip: () => `한 단계가 차는 순간, 그 단계 목표의 ${PJ.memento.pct}% 넘게 넘긴 사람은 낙성 떡과 ${`공훈 +${PJ.memento.faction_merit}(그 세력 조사원)·단계 목표의 ${PJ.memento.common_gil_pct}%만큼 전(공동)`}을 받습니다. 마지막 단계에 힘을 보태면 기념품이 더 있습니다.`,
};
const fmtN = n => Number(n || 0).toLocaleString('ko-KR');

const RG = GD.regular || { day_n: 9, orders: 3, aff: { give: 10, hq: 15, cap: 420, stages: [0, 60, 150, 270, 420] }, xp: { pct: 25, min: 30, hq_mul: 1.5 }, gil: { tiers: [150, 200, 250, 300, 350, 400, 450, 500, 550], hq_mul: 1.3, rank_tier: [1, 5, 10, 15, 20, 25, 33, 38, 44] }, qty: { gear: 1, item: 3, gather: 10, fish: 3 }, npcs: {} };
const REGULAR_COUNT = '한국 시각 오늘 0시부터 현장에서 이긴 토벌로 셉니다(혼자 싸운 것과 파티 토벌 모두, 원정·비무·우두머리 싸움은 빼고). 한 번의 토벌이 여러 주문에 함께 셉니다.';
const RG_FIGHT = Object.values(RG.npcs || {}).filter(n => n.kind === 'combat').length;
const RG_CRAFT = Object.keys(RG.npcs || {}).length - RG_FIGHT;
export const BOND_EMOTE = {
  emotes: GD.bondEmote?.emotes || [],
  left: n => `오늘 ${n}번 남음`,
  rate: '조금 천천히 해 주세요.',
  gained: n => `인연도가 ${n} 올랐습니다(오늘 첫 상호작용).`,
  icon: k => ({ heart: 'heart', spark: 'star', note: 'note', sweat: 'sick' })[k] || 'heart',
  help: '별채에서 정인의 모습을 누르면 상호작용을 고를 수 있습니다. 하루 10번까지이고, 하루 처음 한 번은 인연도가 오릅니다. 정인에게 알림이 가며, 설정 › 알림 「연리」에서 끌 수 있습니다.',
};

export const GARDEN = {
  help: '별채 뒤뜰 밭입니다. 가진 식재료를 한 칸에 하나씩 심고 물을 주면 자랍니다. 심기·거두기는 안전지대에서, 물 주기는 어디서나 합니다. 심을 식재료·비료는 가방과 창고에서 꺼내 쓰고, 거둔 작물은 가방에 들어갑니다. 물 한 번이 하루 가고, 물이 마른 동안은 자라지 않습니다. 작물 단계가 높을수록 오래 자랍니다. 다 자란 뒤 이틀 안에 거두지 않으면 썩습니다. 비료는 심을 때 함께 골라 빨리 자라게 하거나 더 많이 거두게 합니다. 이따금 까마귀가 내려앉아 작물을 쪼아 먹으니 눌러 쫓아 주세요. 허수아비를 세우면 이레 동안 까마귀가 오지 않습니다. 밭은 별채 주인과 한 지붕 정인이 가꾸고, 손님은 까마귀를 쫓아 줄 수 있습니다.',
  plantTip: '식재료 하나를 가방(모자라면 창고)에서 꺼내 심습니다. 다음 창에서 비료를 함께 고릅니다. 심은 뒤 물을 주어야 자랍니다.',
  growLine: (r, t) => `${r.hours?.[t] ?? '?'}시간 · 비료 ${r.fert_n?.[t] ?? 1}개씩`,
  fertFx: f => f.kind === 'speed' ? `남은 자라는 시간 −${f.pct}%` : `거둘 양 +${f.n}개`,
  fertTip: (t, n) => `${t}단계 작물에는 비료가 ${n}개 듭니다. 비료는 심을 때만 줄 수 있고, 심은 뒤에는 더 줄 수 없습니다.`,
  crowEvery: r => `${r?.crow?.every_h ?? 3}시간`,
};

const TD = GD.trade || { ports: {}, goods: {}, foods: {}, ships: [], parts: {}, part_names: {}, sail: { tokens: 2, board_s: 60, send_mul: 0.8, direct_div: 4 }, bonus: {}, day_cap: 3000, slot_n: 10, lose_pct: 20, send_lose: [10, 20], dur: { voyage: 2, raid: 10, repair_gil: 2 }, name_max: 12, seek: { n: 2, days: 3 }, events: [] };
const tLeft = ms => { const s = Math.max(0, Math.round(ms / 1000)); return s >= 3600 ? `${Math.floor(s / 3600)}시간 ${Math.floor(s % 3600 / 60)}분` : s >= 60 ? `${Math.floor(s / 60)}분 ${s % 60}초` : `${s}초`; };
export const TRADE = {
  ...TD,
  port: k => TD.ports?.[k] || null,
  ship: t => TD.ships?.[Math.max(1, Math.min(5, t || 1)) - 1] || null,
  berth: b => `${b.kind || '배'}${b.name ? ` 「${b.name}」` : ''} · ${b.status === 'docked' ? `${b.port || ''}에 정박` : b.dest ? `${b.dest}(으)로 항해 중` : '항해 중'}`,
  berthTip: '누르면 지도에서 배가 대 있는 항구를 짚어 줍니다',
  isPort: k => !!TD.ports?.[k],
  tags: { origin: '산지', want: '찾는 곳', far: '먼 뭍 물건', seek: '찾는 물건', event: '수요', hot: '많이 팔림' },
  tagTip: { origin: '이 항구에서 나는 물건입니다. 여기서만 사서 실을 수 있고, 파는 값은 싸게 쳐 줍니다.', want: '이 항구가 늘 비싸게 사 주는 물건입니다.', far: '바다 건너에서 온 물건이라 비싸게 쳐 줍니다.',
    seek: `이 항구가 요즘 찾는 물건입니다. ${TD.seek?.days || 3}일마다 바뀝니다.`, event: '오늘 이 항구에 큰일이 있어 모든 교역품을 평소보다 비싸게 삽니다.', hot: '조사원들이 이 항구에 많이 팔아 값이 내려갔습니다. 하루에 걸쳐 돌아옵니다.' },
  help: `항구에서 산지 교역품을 사서 배 짐칸에 싣고, 다른 항구로 가서 팝니다. 같은 물건도 항구마다 값이 다르고, 값은 한국 시각 0시마다 조금씩 흔들립니다. 산지에서는 싸고, 그 물건을 찾는 항구에서는 비쌉니다. 다른 항구의 값은 그 항구에 들렀을 때 본 값이 시세판에 남습니다. 하루에 팔 수 있는 몫은 판 물건의 정가 합 ${(TD.day_cap || 3000).toLocaleString('ko-KR')}전까지이고, 받는 돈은 그날 시세대로입니다. 배는 노정패 ${TD.sail?.tokens ?? 2}개로 띄웁니다. 직접 타고 가면 빠르고 제값을 받으며 그 항구 시세판을 새로 봅니다. 보내 두면 사람은 남고 배와 짐만 가서 그 항구에서 저절로 팔리는데, 받는 돈이 ${Math.round((1 - (TD.sail?.send_mul ?? 0.8)) * 100)}% 적습니다. 「닿으면 팔지 않기」를 고르면 짐을 배에 실어 둔 채 대 두고, 그 항구에 가서 직접 팔면 제값을 받습니다. 뱃길에서는 습격을 받을 수 있습니다. 직접 타고 갔다면 싸워 물리치면 짐을 지키고, 지면 짐 ${TD.lose_pct ?? 20}%를 잃고 배가 상합니다.`,
  modeName: { direct: '직접 타고 가기', send: '보내 두기' },
  keepLabel: '닿으면 팔지 않기',
  keepTip: '짐을 팔지 않고 배에 실어 둔 채 그 항구에 대 둡니다. 그 항구에 가서 직접 팔면 제값을 받습니다. 습격으로 잃는 짐은 그대로입니다.',
  keepBand: '닿으면 짐을 실어 둡니다',
  modeTip: {
    direct: `내가 배를 타고 갑니다. 닿을 때까지 다른 일을 할 수 없고, 닿으면 그 항구에 서 있습니다. 습격을 받으면 싸웁니다. 파티원을 태우면 덤 하나를 고릅니다.`,
    send: `배와 짐만 보냅니다. 나는 이 자리에 남아 다른 일을 할 수 있습니다. 닿으면 짐이 그 항구에서 저절로 팔리고(「닿으면 팔지 않기」를 고르면 실어 둠, 팔면 떠날 때 값의 ${Math.round((TD.sail?.send_mul ?? 0.8) * 100)}%), 습격을 받으면 짐 ${(TD.send_lose || [10, 20]).join('~')}%를 잃습니다. 하루 판매 몫을 넘는 짐은 배에 남습니다.`,
  },
  bonusTip: k => { const b = TD.bonus?.[k] || {}, m = TD.bonus?.max_mates || 3;
    return k === 'time' ? `함께 탄 동료 한 명마다 뱃길 시간 −${b.per}%(${m}명까지)` : k === 'guard' ? `습격에 졌을 때 잃는 짐이 동료 한 명마다 −${b.per}%(${m}명까지)` : `닿은 항구에서 팔 때 값이 동료 한 명마다 +${b.per}%(${m}명까지)`; },
  boardTip: `같은 항구에 있는 파티원에게 함께 타자고 합니다. ${TD.sail?.board_s ?? 60}초 안에 답한 사람만 태우고 떠납니다. 태울 수 있는 사람 수는 내 배 크기를 따릅니다. 함께 탄 동료의 배는 짐칸만 끌배로 따라오는데, 그 동료의 배도 같은 항구에 대 있고 부서지지 않았을 때만입니다. 아니면 동료는 짐 없이 사람만 탑니다.`,
  leftText: ms => ms > 0 ? `${tLeft(ms)} 뒤 닿음` : '닿는 중…',
  inviteText: ms => ms > 0 ? `${tLeft(ms)} 안에 답하세요` : '마감',
  boardText: ms => ms > 0 ? `${tLeft(ms)} 뒤 떠남 · 동료의 답을 기다리는 중` : '떠나는 중…',
  sailTitle: v => `${v.status === 'raid' ? '뱃길 습격' : '항해 중'} → ${v.to_name || ''}`,
  boardTitle: v => `배 띄우기 준비 → ${v.to_name || ''}`,
  sendTitle: v => `보낸 배 → ${v.to_name || ''}`,
  raidText: '배가 습격을 받았습니다. 물리치면 짐을 지킵니다.',
  dayTip: cap => `하루에 팔 수 있는 몫은 판 교역품의 정가 합 ${Number(cap).toLocaleString('ko-KR')}전까지입니다. 받는 돈은 시세대로라 정가보다 비싸게 팔면 더 많이 법니다. 한국 시각 0시에 다시 찹니다. 상점 되팔기 한도와는 따로입니다.`,
  foodTip: '세력 특선 음식은 가방에서 짐칸으로 옮겨 실을 수 있습니다. 시세판에는 없고, 파는 값은 팔 때 그 항구 시세로 정해집니다.',
  repairTip: g => `내구도 1마다 ${g}전입니다. 항해마다 조금씩, 습격을 받으면 크게 닳고, 다 닳으면 고치기 전에는 띄울 수 없습니다. 조선소가 없는 항구에서도 고칠 수 있습니다.`,
  yardTip: '조선소가 있는 항구에서 다음 배에 드는 재료를 갈래마다 넣습니다. 재료는 가방을 먼저 쓰고 모자라면 창고에서 꺼냅니다(빈약한 안전지대에서는 창고를 쓰지 않음). 모든 갈래가 차고 레벨이 되면 전을 내고 배를 올립니다. 재료를 넣을 때마다 목공 경험을 조금 얻습니다.',
  raidPct: (from, to, min) => { const R = TD.raid || { p: 10, p_far: 15, far_min: 180 }, cross = (TD.cross || []).some(([a, b]) => (a === from && b === to) || (a === to && b === from));
    return (min != null && min >= R.far_min) || cross ? R.p_far : R.p; },
  raidLine: pct => `습격 ${pct}%`,
  raidTip: () => { const R = TD.raid || { p: 10, p_far: 15, far_min: 180 };
    return `뱃길마다 습격을 받을 확률은 ${R.p}%이고, 나룻배 기준 ${Math.round(R.far_min / 60)}시간 넘는 먼 뱃길과 바다 건너기는 ${R.p_far}%입니다. 한 번 띄우면 가는 길 가운데쯤 한 번만 굴립니다. 직접 타고 가면 싸워서 막을 수 있고, 보내 두면 저절로 짐 ${(TD.send_lose || [10, 20]).join('~')}%를 잃습니다.`; },
  partyLine: (n, min) => n > 0 ? `지금 함께 탈 수 있는 파티원 ${n}명 · 물길 줄이기면 약 ${min}분` : '지금 이 항구에 함께 탈 수 있는 파티원이 없습니다',
  departText: ms => ms > 0 ? `${tLeft(ms)} 뒤 떠남` : '떠나는 중…',
  boardingTitle: v => `${v.captain_name || ''}의 배 · ${v.to_name || ''}행`,
  boardingText: ms => ms > 0 ? `함께 타기로 함 · ${tLeft(ms)} 뒤 떠남` : '떠나는 중…',
  cmpHead: name => `모든 항구 · ${name}`,
  cmpTip: '시세판에서 물건 이름을 누르면 그 물건의 항구별 값을 견줍니다. 다른 항구 값은 마지막으로 들렀을 때 본 값입니다.',
  seenNone: '들른 적 없음',
  away: '항구에 있지 않습니다. 배를 타고 내린 항구나 항구가 있는 지역으로 가면 교역을 할 수 있습니다.',
};

export const NEAR = {
  tag: h => h === 0 ? '지금 여기' : `가까움 · ${h}구간`,
  tip: '지금 있는 곳에서 가장 가까운 곳입니다. 내 레벨로 지날 수 없거나 아직 열리지 않은 지역은 셈하지 않습니다.',
  head: '가까운 곳 먼저 · 나머지는 낮은 레벨부터',
};

export const REGULAR = {
  ...RG,
  stageAt: n => RG.aff.stages[Math.max(0, Math.min(RG.aff.stages.length, n) - 1)] || 0,
  none: '아직 연담을 맺은 사람이 없습니다. 인물마다 여는 퀘스트를 마치면 그 사람의 주문을 받을 수 있습니다.',
  titleTip: who => `${who}와(과)의 다섯째 이야기를 마치면 받는 칭호`,
  othersLine: '여기서 함께 맺은 연담',
  taskWhere: '오늘 0시부터 센 수',
  isMeat: id => (GD.food?.meat_ids || []).includes(id),
  huntLine: name => `요괴를 토벌해 「${name}」을(를) 가져오세요. 거래소에서 사 온 것도 받습니다.`,
  taskName: o => o.type === 'kill' ? `${o.region_name || ''}에서 ${o.kind_name || o.name} 요괴 물리치기` : o.act === 'win' ? '탐사에서 토벌 이기기' : `탐사 토벌에서 「${o.name}」`,
  taskUnit: o => o.type === 'kill' ? '마리' : '번',
  countRule: REGULAR_COUNT,
  actHelp: {
    analysis: () => `요괴가 수법 낌새를 보인 턴(전투 화면에 요괴의 수법 이름과 낌새가 뜨는 턴)에 공격·방어·직업 기술·물품 가운데 무엇이든 한 번 하면 1번으로 셉니다. ${GD.jobSkills?.analyst?.name ? `암영 검객은 직업 기술 「${GD.jobSkills.analyst.name}」을(를) 쓸 때도 1번입니다. ` : ''}분석 기술 경험이 오르는 기준과 같아서, 이렇게 싸우면 분석 기술도 함께 오릅니다.`,
    guarding: () => '토벌 중 「방어」를 고른 횟수를 셉니다. 막기 기술 경험이 오르는 기준과 같습니다.',
    first_aid: () => `토벌 중 회복품을 쓰거나 ${GD.jobSkills?.medic?.name ? `의무관 「${GD.jobSkills.medic.name}」을(를) 쓴` : '응급 처치를 한'} 횟수를 셉니다. 응급 처치 기술 경험이 오르는 기준과 같습니다.`,
  },
  taskTip: o => `${o.type === 'act' && REGULAR.actHelp?.[o.act] ? REGULAR.actHelp[o.act]() + ' ' : ''}${REGULAR_COUNT} ${o.type === 'kill' ? `${o.region_name || '그 지역'}에서 이긴 토벌의 요괴가 ${o.kind_name || o.name} 갈래면 한 마리로 셉니다. 다른 지역에서 잡은 것은 세지 않습니다.` : o.act === 'win' ? '이긴 토벌 한 번이 한 번입니다.' : `이긴 토벌에서 「${o.name}」을(를) 한 횟수를 셉니다.`} 다 채우면 이 사람이 있는 곳에서 「보고」합니다.`,
  tip: () => `연담은 채집·제작 분야마다 한 사람씩 ${RG_CRAFT}명, 싸움 쪽 기술(분석·막기·응급 처치·지금 직업의 전투 기술)마다 한 사람씩 ${RG_FIGHT}명과 맺습니다. 날마다 사람마다 주문 ${RG.orders}개가 들어오고(내 그 분야 단계에 맞는 물품 — 싸움 쪽 연담은 탐사 행동·처치·물품 주문 하나씩), 한 주문은 하루 한 번 넘깁니다. 모든 연담을 합쳐 하루 ${RG.day_n}번까지 넘길 수 있습니다. 넘기면 그 분야 기술 경험(다음 단계까지 필요한 경험의 ${RG.xp.pct}%, 최소 ${RG.xp.min} — 우수품 ×${RG.xp.hq_mul})·전(주문 등급마다 정해진 값 — 물품 주문은 그 물품의 단계, 싸움 쪽 행동·처치 주문은 그 기술 단계(${RG.gil.rank_tier.join('·')}단계부터 1~${RG.gil.tiers.length}등급)로 1등급 ${fmtN(RG.gil.tiers[0])}전부터 ${RG.gil.tiers.length}등급 ${fmtN(RG.gil.tiers[RG.gil.tiers.length - 1])}전까지, 우수품 ×${RG.gil.hq_mul})·친밀도 +${RG.aff.give}(우수품 +${RG.aff.hq})를 받습니다. 친밀도가 ${RG.aff.stages.slice(1).map(fmtN).join('·')}에 닿을 때마다 그 사람과의 이야기가 하나씩 열리고, 다섯째 이야기를 마치면 칭호와 기념품을 받습니다.`,
};

const KN = GD.kin || { cost: 300, talk_day: 10, gift_day: 1, fx_h: 24, rebond_h: 24, reward: { pct: 50, n: 2 }, faded: '빛바랜 정표', npcs: {} };
export const KIN = {
  dressTitle: n => `${n}에게 옷 입히기`,
  dressSlot: { top: '윗옷', bottom: '아랫옷', acc: '장신구' },
  dressKeep: '원래대로',
  dressNone: '없음',
  dressDesign: '내 도안',
  dressTip: '내 옷장에 있는 옷·장신구와 지어 둔 내 도안 옷을 입힐 수 있습니다. 머리와 얼굴은 바뀌지 않고, 별채에 오는 사람에게도 이 모습으로 보입니다. 백년지기를 끊으면 원래 옷으로 돌아갑니다.',
  dressReset: '원래 옷으로',
  dressSave: '입히기',
  dressBtnTip: '내 옷장의 옷을 입혀 줍니다',
  dressEmpty: '옷장에 이 칸의 옷이 아직 없습니다. 「내 모습」에서 옷장에 넣은 옷이 여기에도 보입니다.',
  ...KN,
  tip: () => `연담 다섯째 이야기를 마친 사람과 백년지기를 맺을 수 있습니다(한 사람에 한 인물). 그 사람이 있는 곳에서 정표 짓는 값 ${fmtN(KN.cost)}전을 내면 백년지기가 내 별채에 머뭅니다. 별채에서 하루 ${KN.talk_day}번 말을 걸 수 있고, 그날 첫 말 걸기부터 ${KN.fx_h}시간 동안 정표를 차고 있으면 회복 +5%·침식 −5%(연리 효과가 켜져 있으면 겹치지 않음). 정표는 연리 정표와 같은 칸이라 한 번에 하나만 찹니다. 선물은 하루 ${KN.gift_day}번 — 그 사람 분야의 물품이나 좋아하는 음식이면 가끔 답례(그 사람이 만든 물품 ${KN.reward.n}개)를 받습니다. 끊으면 정표는 「${KN.faded}」로 남고 친밀도·연담 주문은 그대로이며, ${KN.rebond_h}시간 뒤에 다시 맺을 수 있습니다.`,
  giftTip: (name, line, npc) => { const f = KN.npcs?.[npc]?.food; return `하루 한 번 건넬 수 있습니다. ${line ? `${name}의 분야(${line}) 물품이면 특별히 반기고, 가끔 답례를 받습니다.` : ''}${f ? ` 좋아하는 음식 「${f}」을(를) 건네면 답례를 받을 때가 더 많습니다.` : ''}`; },
  mineTip: `별채에서 말을 걸면 그날부터 ${KN.fx_h}시간 회복 +5%·침식 −5%(정표를 찼을 때).`,
  offer: (name, token, cost, again) => `${name}과(와) ${again ? '다시 ' : ''}백년지기를 맺을 수 있습니다. 정표 「${token}」을(를) 짓는 값 ${fmtN(cost)}전.`,
  makeAsk: (name, token, cost) => `${fmtN(cost)}전을 내고 ${name}과(와) 백년지기를 맺을까요? 정표 「${token}」을(를) 나눠 갖고, ${name}이(가) 내 별채에 머뭅니다.`,
  breakAsk: (name, token) => `${name}과(와)의 백년지기를 끊을까요? ${name}은(는) 별채를 떠나고 정표 「${token}」은(는) 「${KN.faded}」로 남습니다. 친밀도와 연담 주문은 그대로이고, ${KN.rebond_h}시간 뒤에 다시 맺을 수 있습니다.`,
  left: n => `오늘 말 걸기 ${n}번 남음`,
};

const MT = GD.mentor || { gap: 10, near_min: 10, day_cap: 60, pair_cap: 30, xp_day: 50, kinds: {}, skip: [], shop: [], post: { hours: 2, note: 30, wants: {} } };
export const PARTY = {
  help: '파티장(왕관 표시)만 조사원을 초대하고, 동료를 내보내고, 파티장을 넘기고, 파티를 해산합니다. 파티원은 「파티 나가기」로 언제든 떠날 수 있습니다. 다른 파티에 있는 사람도 초대할 수 있고, 받은 사람이 수락하면 그 파티를 떠나 합류합니다. 파티장이 나가면 가장 먼저 들어온 동료가 파티장이 됩니다.',
  memberNote: leader => `초대·내보내기·전리품 분배는 파티장 ${leader}이(가) 합니다. 함께하고 싶은 조사원이 있으면 파티장에게 부탁하세요.`,
  switchAsk: '지금 있는 파티를 떠나야 이 초대를 받을 수 있습니다. 떠나고 새 파티에 합류할까요?\n(지금 파티장이면 가장 먼저 들어온 동료가 파티장이 되고, 혼자면 파티가 해산됩니다.)',
  inPartyNote: '수락하면 지금 파티를 떠나 합류합니다.',
  onlyLeader: '파티장만 초대할 수 있음',
  otherParty: '다른 파티에 있음 — 수락하면 그쪽을 떠나 합류',
  kickAsk: n => `${n}님을 파티에서 내보낼까요?`,
  promoteAsk: n => `${n}님에게 파티장을 넘길까요? 넘기면 초대·내보내기·분배는 ${n}님이 맡습니다.`,
  disbandAsk: '파티를 해산할까요? 모든 동료가 파티에서 나오고, 보낸 초대도 함께 취소됩니다.',
};

export const MENTOR = {
  ...MT,
  role: (me, other) => other - me >= MT.gap ? 'mentor' : me - other >= MT.gap ? 'mentee' : '',
  canSeek: lv => lv <= (GD.level?.cap ?? 45) - MT.gap,
  canOffer: lv => lv >= 1 + MT.gap,
  gift: (g => ({
    ...g,
    packs: g.packs || [],
    name: k => (g.packs || []).find(p => p.key === k)?.name || '꾸러미',
    itemName: id => MT.gift_names?.[id] || id,
    line: p => `${Object.entries(p.items || {}).map(([k, n]) => `${MT.gift_names?.[k] || k} ${n}`).join(' · ')}${p.gil ? ` · ${p.gil.toLocaleString()}전` : ''}`,
    note: `전으로 꾸러미를 사서 이름을 밝히지 않고 새내기에게 보냅니다. 받는 사람은 「익명의 선배」로만 봅니다.`,
    help: `받는 사람은 최근 ${g.active_days ?? 2}일 안에 움직인 Lv.${g.max_lv ?? 40} 이하 조사원 가운데 무작위로 정해집니다(나·운영진·서로 차단한 사이는 빼고). 받을 새내기가 없으면 최근에 움직인 조사원 가운데 전이 가장 적은 ${g.poor_n ?? 3}명 중 한 명이 받습니다. 한 사람이 받는 꾸러미는 하루 ${g.recv_day ?? 2}개·한 주 ${g.recv_week ?? 10}개(잔칫상은 따로 하루 ${g.recv_feast_day ?? 1}개)까지이고, 아무도 받을 수 없으면 기다렸다가 ${g.wait_days ?? 3}일 안에 닿지 않으면 값을 돌려받습니다. 보내는 꾸러미는 하루 ${g.buy_day ?? 3}개·잔칫상 ${g.feast_day ?? 1}번까지, 얻는 챙김은 하루 챙김 상한 ${MT.day_cap} 안에서 셉니다. 가방이 차 있으면 받는 사람의 창고로 들어갑니다.`,
    ask: p => `${p.name}을(를) ${p.price.toLocaleString()}전에 사서 익명으로 보낼까요?${p.feast ? ` 새내기 ${p.n}명에게 저마다 꾸러미가 닿고, 전체 채팅 「선배 소식」에 이름 없이 한 줄 알립니다.` : ''}`,
  }))(MT.gift || {}),
  help: () => `레벨이 ${MT.gap} 이상 차이 나는 파티원과 함께하면 새내기는 경험치 덤을 받고, 선배는 「챙김」을 쌓아 꾸미기·탈것·칭호로 바꿉니다(능력치 효과 없음).
· 셈하는 것: 함께 토벌(파티 현장 토벌 +${MT.kinds.pfight?.pct ?? 25}%) · 곁에서 토벌(새내기 혼자 토벌, 같은 곳의 선배가 ${MT.near_min}분 안에 움직였을 때 +${MT.kinds.win?.pct ?? 15}%) · 파티 원정 완주(+${MT.kinds.exp?.pct ?? 25}%) · 할 일 있는 퀘스트 보고(+${MT.kinds.quest?.pct ?? 25}%, 같은 곳에 선배)
· 셈하지 않는 것: ${(MT.skip || []).join('·')}
· 같은 파티·같은 곳이어야 하고, 쓰러졌거나 이동 중이면 셈하지 않습니다. 다른 경험치 덤과 합쳐 상한이 있습니다.
· 하루 챙김 ${MT.day_cap}(같은 새내기에게서 ${MT.pair_cap})까지, 새내기 덤은 하루 그 레벨 필요 경험치의 ${MT.xp_day}%까지입니다.`,
};
export const CHEER_NAME = { clap: '박수 치기', petal: '꽃잎 뿌리기', cup: '술잔 올리기', bow: '절하기', cake: '떡 돌리기', pet: '동무 나서기' };
export const SCENE_ACTS = {
  claps: { label: CHEER_NAME.clap, fx: 'star' }, petals: { label: CHEER_NAME.petal, fx: 'petal' }, cups: { label: CHEER_NAME.cup, fx: 'note' },
  bows: { label: CHEER_NAME.bow, fx: 'heart' }, cakes: { label: CHEER_NAME.cake, fx: 'star' }, pets: { label: CHEER_NAME.pet, fx: 'pet' },
  wished: { label: '축사', fx: 'note' }, joined: { label: '함께하기', fx: 'star' }, hung: { label: '장식 달기', fx: 'star' }, join: { label: '신청', fx: 'star' },
};
export const DUEL_FX = { miss: { label: '피함' }, stun: { label: '묶임' }, down: { label: '무릎 꿇음' }, end: { label: '이겼다' } };
const WEEKDAY = ['월', '화', '수', '목', '금', '토', '일'];
export const TOURNEY_WEEK = (() => {
  const t = GD.tourney;
  return { signup: `${WEEKDAY[0]}요일 0시부터 ${WEEKDAY[t.signup_end_day - 1]}요일 23시 59분까지`, solo: `${WEEKDAY[t.solo_day]}요일 ${t.start_h}시`, team: `${WEEKDAY[t.team_day]}요일 ${t.start_h}시`, absent: t.absent_min, min: t.min_entries };
})();
export const SURVIVAL = (() => {
  const g = GD.survival.ground, c = GD.survival.cleanse;
  return { ground: `정신 +${g.mn} · 침식 −${g.er}`, groundEvery: g.min, cleanse: `침식 −${c.er} · 정신 +${c.mn}`, cleanseHq: `침식 −${c.hq_er} · 정신 +${c.hq_mn}` };
})();

export const REBOND = (h => h % 24 ? `${h}시간` : h === 24 ? '하루' : `${h / 24}일`)(GD.wedding?.rebond_h ?? 24);

export const ARC_NAME = { '귀허도': '요인록' };
export const storyArcOf = cat => { const [a, b] = String(cat || '').split('·'); return a === '외전' ? (ARC_NAME[b] || b || '') : ''; };
export const storyChapterNo = id => +((/^(?:gq|mkq|mdq|hwq|nrq)_(\d+)$/.exec(id || '') || [])[1] || 0);
export const isStoryMain = q => q?.kind === 'main' || q?.quest_id === 'fq_sealed_lord' || storyChapterNo(q?.quest_id) > 0;
export const STORY_ARCS = ['홍인사', '요인록', '묵적록', '명등기', '도해록', '수결전'];
export const STORY_OTHER = '그 밖';
export const storyTabOf = story => (/^(.+?) \d+장$/.exec(story || '') || [])[1] || STORY_OTHER;

const WRK = GD.weaponRank?.steps || [[1, 1], [5, 5], [10, 10], [15, 15], [20, 20], [32, 25], [42, 33], [47, 38], [53, 44], [55, 50]];
export const weaponRankNeed = lv => { let n = 1; for (const [l, r] of WRK) if (Number(lv || 1) >= l) n = r; return n; };
export const WEAPON_RANK = {
  steps: WRK,
  keep: (line, need, have) => `지금 ${line} ${have}단계라 이 장비의 기준(${need}단계)에 못 미칩니다. 끼고 있는 동안은 그대로 쓰지만, 내려놓으면 ${line} ${need}단계가 되기 전에는 다시 낄 수 없습니다.`,
};
export const SPAR_WATCH = (r => ({
  keepMin: r.keep_min ?? 10, step: r.step_ms ?? 550,
  band: n => `비무 ${n}판 · 관전`, live: '겨루는 중', done: w => w ? `끝남 · ${w} 승` : '끝남',
  tip: '관전 중입니다. 같은 곳에서 벌어진 비무는 끝난 뒤에도 잠시 다시 볼 수 있습니다.',
  listTip: `이 지역에서 ${r.keep_min ?? 10}분 안에 벌어진 비무입니다. 골라서 보세요.`,
  gone: '볼 수 없는 비무입니다. 그 지역을 떠났거나 시간이 지났습니다.',
}))(GD.sparWatch || {});
export const TRAVEL_FAMILIAR = (f => ({
  ...f,
  pct: r => Math.max(0, Math.round((Number(r?.travel_discount) || 0) * 100)),
  tag: n => `익숙한 곳 −${n}%`,
  routeTag: n => `익숙한 길 −${n}%`,
  routeTip: n => `지나는 구간 가운데 익숙한 지역으로 들어가는 구간이 빨라져, 이번 길 전체가 ${n}% 줄었습니다(예상 시간에 이미 들어 있음).`,
  tip: n => `이 지역을 자주 탐색해 길이 익숙합니다. 이 지역으로 들어가는 구간의 이동 시간이 ${n}% 줄어듭니다(최대 ${f.cap}%).`,
  line: `자주 탐색한 지역은 지날 때 이동이 빨라집니다. 그 지역에서 탐색한 시간마다(한 시간에 한 번 셈) 그 지역으로 들어가는 구간이 ${f.per}%씩, 최대 ${f.cap}%까지 줄어듭니다. 지도에서 지역을 고르면 「익숙한 곳 −n%」로 보입니다.`,
}))(GD.travel?.fam || { per: 6, cap: 30 });
const DHB = GD.boss?.dohaesu || {}, DUB = GD.boss?.ttangul || {}, DHb = DHB.board || {}, DUb = DUB.board || {};
const SEA_PH = B => Object.fromEntries((B.phases || []).map((p, i) => [i + 1, p]));
const TN_STREAK = GD.tourney?.streak || { from: 2, pct: 5, max: 3 };
export const TOURNEY_STREAK = {
  rule: `<b>연승 짐</b>: 같은 갈래(1:1·팀전)에서 ${TN_STREAK.from}번 잇달아 우승하면 다음 비무회 겨루기에서 짐을 한 겹 지고, 더 이어 이길 때마다 한 겹씩 늘어 ${TN_STREAK.max}겹까지 쌓입니다. 한 겹마다 주는 피해 −${TN_STREAK.pct}%·받는 피해 +${TN_STREAK.pct}%이고, 우승을 놓치면 바로 풀립니다. 팀전은 짝이 바뀌어도 사람마다 셉니다. 나서지 않은 회차는 셈에서 빠집니다.`,
  chip: n => `연승 짐 ${n}겹`,
  tip: n => `잇단 우승으로 이번 겨루기에서 주는 피해 −${n * TN_STREAK.pct}%·받는 피해 +${n * TN_STREAK.pct}%`,
};
export const TOURNEY_TEAM = '팀전은 혼자 신청하고, 경기 직전에 그날 나서는 사람끼리 무작위로 두 사람씩 짝을 짓습니다(같은 파티끼리 함께 신청하는 길은 없습니다). 사람이 홀수면 남은 한 사람은 그 회차 참가자 평균 능력의 동료 봇과 짝이 됩니다.';

export const RAID_MAP = {
  label: '보스를 둘러싼 네 구역',
  boss: '보스',
  me: '나',
  hint: '이웃한 구역을 누르면 옮겨 섭니다(행동 한 번).',
  move: n => `${n}쪽 구역으로 옮겨 서기`,
  swing: (s, mul) => `휘두르기 ${s}초 · ${mul}배`,
  wave1: s => `첫 물 ${s}초`,
  wave2: s => s == null ? '다음 되밀림' : `되밀림 ${s}초`,
  weight: '무게 · 모이세요',
  brand: s => `낙인 ${s}초 · 방패만 남기`,
  tide1: z => `첫 물 · ${z} 구역 — 비키세요`,
  tide2: z => `되밀린 물 · ${z} 구역 — 물 지난 쪽으로`,
  weightBand: (who, n) => `고임 무게 · ${who} · 같은 구역 ${n}명`,
};
export const HOTBAR = {
  partyKeysNote: '싸움 화면 파티 명단의 n번째 사람(나 맨 위)을 고릅니다. 협동 기술·물품의 대상이 됩니다. 브라우저 단축키보다 먼저 받습니다(F11·F12처럼 브라우저가 넘기지 않는 키는 못 씁니다). 계정에 저장됩니다.',
  notHere: '이 싸움에서는 쓸 수 없는 물품',
  noneLeft: '지금 쓸 수 없습니다(가진 것이 없거나 다 썼음)',
  editTitle: '단축 막대 배치 바꾸기',
  editTip: '칸 둘을 차례로 누르면 자리가 바뀝니다 · 같은 칸을 두 번 누르면 넣을 것을 고릅니다',
  chooseNote: '특수 칸에는 그 판에서만 쓰는 행동(이번만·값·명부 등)이 차례로 들어옵니다. 특수 칸보다 행동이 많으면 남는 빈칸에 이어서 들어옵니다.',
  pickNote: '체력·정신·영력 회복품만 싸움에서 쓸 수 있습니다(귀허류 싸움은 체력 회복품만). 「물품 1~5」 칸은 상태판 단축 칸을 따릅니다.',
  specialName: n => `특수 ${n}`,
  specialTip: '그 판에서만 쓰는 행동이 나오면 여기에 뜹니다',
  keysNote: '칸을 누른 뒤 쓸 키를 누르세요. Shift·Ctrl·Alt와 함께 눌러도 됩니다. Esc는 그만두기, Backspace는 키 지우기. 글자를 치는 칸에 있을 때는 단축키가 듣지 않습니다. Esc·Enter·Tab·F5·F11·F12·Ctrl+W/T/N/R 같은 브라우저 키는 쓸 수 없습니다.',
  pressKey: '키를 누르세요',
  blocked: k => `「${k}」는 브라우저나 게임이 쓰는 키라 지정할 수 없습니다.`,
  swapAsk: (k, a, b) => `「${k}」 키는 이미 ${a}에 쓰고 있습니다.\n${b}과(와) 서로 키를 바꿀까요?`,
  mobileNote: '휴대폰에서 싸울 때 보이는 모양 그대로입니다. 오른쪽 아래가 엄지에 가장 가까운 칸입니다. 칸 둘을 차례로 누르면 서로 바뀌고, 같은 칸을 두 번 누르면 넣을 것(가방 물품 포함)을 고릅니다. 지금 직업 기준으로 계정에 저장되며, 싸움 화면 톱니바퀴에서도 바꿀 수 있습니다.',
  copyLabel: '불러오기',
  copyNone: '배치를 저장해 둔 다른 직업이 없습니다.',
  allLabel: '일괄 적용',
  allTip: '지금 직업의 배치를 모든 직업에 똑같이 적용합니다.',
  allAsk: (job, dev) => `지금 직업(${job})의 ${dev} 배치를 모든 직업에 똑같이 덮어씁니다. 협동 기술 칸은 직업마다 그 직업의 기술로 보입니다. 다른 직업에 따로 저장해 둔 ${dev} 배치는 사라집니다.`,
  allDone: dev => `${dev} 배치를 모든 직업에 적용했습니다.`,
  copyPick: '배치를 저장해 둔 직업입니다. 고르면 그 배치를 지금 직업에 덮어씁니다.',
  copyAsk: (job, dev) => `${job}에 저장해 둔 ${dev} 배치를 지금 직업에 그대로 덮어씁니다. 협동 기술 칸은 지금 직업의 기술로 바뀌어 보입니다. 불러온 뒤 따로 고칠 수 있습니다.`,
  copied: job => `${job} 배치를 불러왔습니다.`,
  slotNote: '아래 이름을 누르면 칸 자리 바꾸기, 같은 이름을 두 번 누르면 넣을 것 고르기(가방 물품 포함)입니다. 물품은 그 물품을 쓸 수 있는 싸움에서만 눌립니다.',
  resetKeysAsk: '모든 단축키를 처음 키(1~8, Q~I)로 돌립니다.',
};
export const FIELD_TILES = [['search', '탐색'], ['exp', '원정'], ['camp', '야영'], ['idle', '자율 휴식']];
export const FIELD_TILES_TIP = '현장 위 행동 칸(탐색·원정·야영·자율 휴식)의 순서입니다. 싸움 화면의 공격 단추 자리에 맞춰 두면 손이 덜 헷갈립니다.';
export const PARTY_ORDER = ['artificer', 'bloodknight', 'medic', 'formation', 'analyst', 'spearman', 'scout', 'tamer', 'exorcist', 'sealmaster'];
export const BOT = (() => {
  const b = GD.bot || {}, roles = b.roles || {}, comp = b.comp || { tank: 1, heal: 1, dps: 2 };
  const roleOf = j => Object.keys(roles).find(r => (roles[r] || []).includes(j));
  return {
    max: b.max || 3, names: b.names || {}, bosses: b.bosses || [], roles, comp, roleNames: b.role_names || {}, roleOf, tag: '동료 봇',
    face: { medic: 'yeonseohui', scout: 'cheongpa', tamer: 'yeoul', analyst: 'wolha', exorcist: 'danbi', spearman: 'hanseol', artificer: 'yeounbi', formation: 'seoharam', sealmaster: 'hisu', bloodknight: 'galmae' },
    nameOf: j => { const n = (b.names || {})[j] || ''; const i = n.lastIndexOf(' '); return i > 0 ? [n.slice(0, i), n.slice(i + 1)] : ['', n]; },
    need: j => { const n = { ...comp }, r = roleOf(j); if (r) n[r] = Math.max(0, n[r] - 1); return n; },
    deep: `이야기판은 혼자서도 서지만, 깊은 판은 같은 곳의 파티원 2~4명이 함께 서거나 혼자라면 동료 봇 ${b.max || 3}명을 데리고 넷이서 섭니다.`,
    lobby: `혼자라면 동료 봇 ${b.max || 3}명을 데리고 넷이서(방패 ${comp.tank}·치유 ${comp.heal}·공격 ${comp.dps}) 섭니다. 봇은 보상과 기여도를 받지 않고, 처치 인정과 보상은 사람끼리 깬 것과 같습니다.`,
    pick: job => `내 직업(${job})을 넣어 방패 ${comp.tank}·치유 ${comp.heal}·공격 ${comp.dps}이 되도록, 남은 자리에 설 동료를 역할마다 고르세요.`,
  };
})();

export const SEA_BOSS = {
  dohaesu: {
    boss: { name: DHB.name || '도해수', arc: `본편 · ${DHB.arc || '도해록'}`, place: DHB.place || '뒤집힌 물목', PHASE: SEA_PH(DHB), last: (DHB.phases || [])[3] || '틈의 숨', mechs: [],
      calm: '도해수가 틈 속에서 낮게 운다. 물이 판 가장자리를 핥는다.', tray: '뒤집힌 물목에서 쓸 물품', win: '도해수를 바다로 돌려보냈습니다', lose: '틈의 물살에 밀려났습니다', open: '뒤집힌 물목 앞에 서기', killed: '돌려보낸 횟수',
      wonTag: '돌려보냄', lostTag: '밀려남', hpName: '도해수', after: { won: '틈에서 빠져나온 도해수가 물살을 타고 제 바다로 돌아갔습니다.', lost: '도해수는 아직 틈에 끼어 버둥대고, 물목은 거꾸로 돕니다.' },
      desc: '쪽빛 바다 네 칸 네 줄, 가운데 네 칸은 갈라진 틈입니다. 틈에 끼어 버둥대는 바다 거인을 떼어 내 제 바다로 돌려보내는 싸움입니다. 이야기판은 혼자서도, 깊은 판은 같은 곳의 파티원 둘에서 넷이 함께 섭니다.', ask: 'dh',
      story: `이야기판 · 누구든 깰 수 있는 쉬운 판입니다. 마감이 없고(여럿이면 1분), 회복품도 마음껏 쓰며 밀려나도 잃는 것이 없습니다. 틈에 빨려 들어도 떨어지지 않고 체력 ${DHB.story?.board?.fall_hp ?? 40}을 잃은 채 모서리로 돌아옵니다.`,
      hard: `${DHB.modes?.hard || '깊은 물목'} · 라운드마다 마감이 있고 수법이 거셉니다(둘에서 넷). 틈에 빨려 들면 그 싸움에서 빠져 다시 돌아올 수 없습니다. 지면 장비가 닳고 침식이 오릅니다.` },
    ask: {
      tail: `싸움은 ${DHB.min ?? 18}분 동안 라운드마다 행동 하나를 고르고, 가로·세로 이웃 칸으로 한 칸씩 옮겨 설 수 있습니다. 해류에 밀려 가운데 틈으로 들어가면 그 싸움에서 빠지고 다시 돌아올 수 없습니다. 지면 장착 장비 내구도가 ${DHB.fail?.dur ?? 10}% 깎이고 침식이 ${DHB.fail?.er ?? 10} 오르지만, 바로 다시 도전할 수 있습니다.`,
      1: ['혼자서는 깊은 물목에 설 수 없습니다', `깊은 물목은 ${DHB.hard_min ?? 2}명 이상이 함께해야 합니다. 혼자라면 동료 봇과 함께 서거나 이야기판에 서세요.`, '돌아가기'],
      2: '둘이서는 열 번에 다섯 번쯤 이기는 싸움입니다. 머리 칸에 누가 설지 미리 정해 두세요.',
      3: '셋이면 한결 수월합니다. 머리 칸에 설 사람과 물보라를 피해 칠 사람을 나누세요.',
      4: '넷이 함께하는 것이 도해수에게 가장 알맞은 인원입니다.',
      call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(60초 안에 합류, 함께 ${n}명).`, ok: '뒤집힌 물목 앞에 서기', name: '도전',
    },
    act: { guide: '길 알려 주기' },
    gim: {
      head: '물목',
      guide: c => `머리 칸(${c}번)에 서서, 도해수가 머리를 드는 라운드(!)에 바다 쪽 길을 알려 줍니다(공격 대신). 제때 알려 주면 크게 휘청이고, 젖은 몸이 마릅니다.`,
      off: c => `머리 칸(${c}번)에 서야 길을 알려 줄 수 있습니다. 머리 칸으로 옮겨 서는 라운드에도 누를 수 있습니다.`,
      breath: '절반 넘게 머리 칸에 모여 「길 알려 주기」를 해야 막힙니다. 막지 못하면 버티지 않은 사람은 가운데로 끌려갑니다.',
    },
    hz: { current: '해류', surge: '뒤집힌 해류', spray: '물보라', tentacle: '촉수', whirl: '소용돌이 기둥', head: '머리', breath: '틈의 숨' },
    cell: { rift: `틈 · 서 있으면 받는 피해 +${DHb.rift_hurt ?? 20}%, 밀려 들어가면 빨려 듦`, head: '머리 칸', sea: '바다' },
    wet: n => `젖은 몸 ${n}/${DHb.wet?.max ?? 3}`,
    wetTip: `물살·물보라에 젖을 때마다 한 겹, ${DHb.wet?.extra_at ?? 3}겹이면 물살에 한 칸 더 밀립니다. 머리 칸에서 길을 알려 주면 마릅니다.`,
    tent: d => `촉수 거리 ${d}칸 · ${(DHb.tentacle?.dist ?? 4) - 1}칸 넘게 떨어지면 끊김`,
    stun: n => `도해수가 휘청임 · ${n}라운드 동안 더 아프게 맞음`,
  },
  ttangul: {
    boss: { name: DUB.name || '땅울이', arc: `본편 · ${DUB.arc || '도해록'}`, place: DUB.place || '고임터', PHASE: SEA_PH(DUB), last: (DUB.phases || [])[3] || '판 깎기', mechs: [],
      calm: '땅울이가 낮게 운다. 돌판 밑으로 흐름이 꿈틀거린다.', tray: '고임터에서 쓸 물품', win: '땅울이를 잠재웠습니다', lose: '고임 구덩이로 밀려났습니다', open: '고임터 돌판에 서기', killed: '잠재운 횟수',
      wonTag: '잠재움', lostTag: '밀려남', hpName: '땅울이', after: { won: '막혔던 흐름이 돌판 밑으로 빠져나가고, 땅울이가 낮게 울다 잠들었습니다.', lost: '땅울이의 울음이 아직 고임터를 뒤덮고 있습니다.' },
      desc: '가운데 땅울이를 둘러싼 육각 돌판 열아홉 칸, 판 밖은 빛이 고인 깊은 구덩이입니다. 끌개를 멈추고 판 위에서 버텨 막힌 흐름을 되돌리는 싸움입니다. 이야기판은 혼자서도, 깊은 판은 같은 곳의 파티원 둘에서 넷이 함께 섭니다.', ask: 'du',
      story: `이야기판 · 누구든 깰 수 있는 쉬운 판입니다. 마감이 없고(여럿이면 1분), 회복품도 마음껏 쓰며 밀려나도 잃는 것이 없습니다. 구덩이로 미끄러져도 떨어지지 않고 체력 ${DUB.story?.board?.fall_hp ?? 40}을 잃은 채 기어 올라옵니다.`,
      hard: `${DUB.modes?.hard || '깊은 고임터'} · 라운드마다 마감이 있고 수법이 거셉니다(둘에서 넷). 구덩이로 떨어지면 그 싸움에서 빠져 다시 돌아올 수 없습니다. 지면 장비가 닳고 침식이 오릅니다.` },
    ask: {
      tail: `싸움은 ${DUB.min ?? 18}분 동안 라운드마다 행동 하나를 고르고, 이웃 칸으로 한 칸씩 옮겨 설 수 있습니다. 판 밖이나 무너진 칸으로 밀리면 고임 구덩이로 떨어져 그 싸움에서 빠지고 다시 돌아올 수 없습니다. 지면 장착 장비 내구도가 ${DUB.fail?.dur ?? 10}% 깎이고 침식이 ${DUB.fail?.er ?? 10} 오르지만, 바로 다시 도전할 수 있습니다.`,
      1: ['혼자서는 깊은 고임터에 설 수 없습니다', `깊은 고임터는 ${DUB.hard_min ?? 2}명 이상이 함께해야 합니다. 혼자라면 동료 봇과 함께 서거나 이야기판에 서세요.`, '돌아가기'],
      2: '둘이서는 열 번에 다섯 번쯤 이기는 싸움입니다. 쐐기돌을 누가 주울지 미리 정해 두세요.',
      3: '셋이면 한결 수월합니다. 끌개를 멈출 사람과 땅울이를 칠 사람을 나누세요.',
      4: '넷이 함께하는 것이 땅울이에게 가장 알맞은 인원입니다.',
      call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(60초 안에 합류, 함께 ${n}명).`, ok: '고임터 돌판에 서기', name: '도전',
    },
    act: { stop: '끌개 멈추기' },
    gim: {
      head: '고임터',
      stop: c => `${c}번 끌개 칸에서, 끌개가 도는 라운드(!)에 쐐기돌을 박아 멈춥니다(공격 대신). 제때 박으면 끌개가 한동안 멈추고 땅울이가 크게 휘청입니다.`,
      noWedge: '쐐기돌을 먼저 주워 드세요. 쐐기돌이 놓인 칸으로 옮겨 서면 저절로 줍습니다(한 사람 하나).',
      noPull: '끌개 칸(바깥 고리의 돌림대)에 서야 합니다. 끌개 칸으로 옮겨 서는 라운드에도 누를 수 있습니다.',
      carry: '쐐기돌을 들고 있음',
      brace: '「버티기」를 고르면 밀림이 한 칸 줄어듭니다.',
      final: n => `마지막 몸부림 · ${n}라운드 남음 — 돌판이 기울 때마다 모두 버텨야 제자리에 남습니다.`,
    },
    hz: { pull: '끌개', slide: '산사태', weight: '땅의 무게', fist: '돌주먹', boulder: '굴러오는 바위', shave: '판 깎기', tilt: '기우는 돌판' },
    cell: { core: '가운데 · 땅울이(설 수 없음)', hole: n => `무너진 자리 · ${n}라운드 뒤 메워짐(디디면 떨어짐)`, pit: '영영 무너진 구덩이(디디면 떨어짐)', cracked: '금 간 칸 · 한 번 더 무너지면 영영 구덩이', wedge: '쐐기돌 · 옮겨 서면 주움', pull: '끌개', inner: '안쪽 고리', outer: '바깥 고리', stopped: n => `끌개 멈춤 · ${n}라운드` },
  },
  common: {
    fell: '떨어짐',
    fellLong: '떨어짐 · 이 싸움에는 돌아올 수 없음',
    fellRes: '이 싸움에서 떨어짐',
    fellStory: n => `이야기판에서는 떨어지지 않고 체력 ${n}을 잃은 채 돌아옵니다.`,
    pushed: '밀림',
    cut: (pct, n) => `체력 ${pct}%까지 ${n}라운드 안에`,
    cutLate: n => `제때 달래지 못함 · 받는 피해 +${n}겹`,
    gimTip: p => `${p}에서 늘 쓰는 행동`,
    step: '테 두른 이웃 칸을 누르면 이번 라운드에 옮겨 섭니다(행동과 따로)',
    stepTo: c => `${c}번 칸으로 옮겨 섭니다 · 내 칸을 누르면 취소`,
    solo: n => `깊은 판은 ${n}명 이상이 함께해야 합니다. 혼자라면 동료 봇과 함께 서거나 이야기판에 서세요.`,
  },
};
const MB_PH = B => { const p = B.phases || []; return p.length > 4 ? { 1: p[0], 2: p[2], 3: p[3], 4: p[p.length - 1] } : SEA_PH(B); };
function mbBoss(k, o) {
  const B = GD.boss?.[k] || {}, b = B.board || {}, fl = Object.values(b.fall || {}).find(x => x.cells) || {};
  return {
    boss: { name: B.name || o.name, arc: `본편 · ${B.arc || '수결전'}`, place: B.place || o.place, PHASE: MB_PH(B), last: (B.phases || [])[(B.phases || []).length - 1] || '', mechs: [], ask: o.ask,
      calm: o.calm, tray: `${B.place || o.place}에서 쓸 물품`, win: o.win, lose: o.lose, open: o.open, killed: o.killed, wonTag: o.wonTag, lostTag: '밀려남', hpName: B.gauge || B.name || o.name, after: o.after, desc: o.desc,
      story: `이야기판 · 누구든 깰 수 있는 쉬운 판입니다. 마감이 없고(여럿이면 1분), 회복품도 마음껏 쓰며 밀려나도 잃는 것이 없습니다. ${o.storyFall(B.story?.board?.fall_hp ?? 40)}`,
      hard: `${B.modes?.hard || '깊은 판'} · 라운드마다 마감이 있고 수법이 거셉니다(둘에서 넷). ${o.hardFall(fl.rounds ?? 3)} 지면 장비가 닳고 침식이 오릅니다.` },
    ask: {
      tail: `싸움은 ${B.min ?? 18}분 동안 라운드마다 행동 하나를 고르고, 가로·세로 이웃 칸으로 한 칸씩 옮겨 설 수 있습니다. ${o.hardFall(fl.rounds ?? 3)} 지면 장착 장비 내구도가 ${B.fail?.dur ?? 10}% 깎이고 침식이 ${B.fail?.er ?? 10} 오르지만, 바로 다시 도전할 수 있습니다.`,
      1: [`혼자서는 ${B.modes?.hard || '깊은 판'}에 설 수 없습니다`, `${B.modes?.hard || '깊은 판'}은 ${B.hard_min ?? 2}명 이상이 함께해야 합니다. 혼자라면 동료 봇과 함께 서거나 이야기판에 서세요.`, '돌아가기'],
      2: o.two, 3: o.three, 4: o.four,
      call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(60초 안에 합류, 함께 ${n}명).`, ok: o.open, name: '도전',
    },
    act: B.btn || {},
    cell: o.cell, subState: o.subState, hz: B.mech_names || {}, gim: o.gim,
  };
}
SEA_BOSS.cheonhyeong = mbBoss('cheonhyeong', {
  name: '천형수', place: '갈무리 터', ask: 'cx', open: '갈무리 터 보관실에 서기', killed: '숨을 돌려준 횟수', wonTag: '숨 돌려줌',
  calm: '천형수의 옆구리가 낮게 오르내린다. 눅눅한 온기가 바닥에 고인다.', win: '천형수의 숨을 돌려주었습니다', lose: '엉킨 발에 밀려났습니다',
  after: { won: '거칠던 숨이 고르게 돌아오고, 엉킨 발들이 차례로 바닥에 내려앉았습니다.', lost: '천형수는 아직 거친 숨을 몰아쉬며 보관실 깊은 곳에 웅크려 있습니다.' },
  desc: '다섯 칸 다섯 줄 보관실, 가운데 세 칸이 천형수의 몸이고 그 위아래 빛나는 칸이 옆구리입니다. 숨을 막지 않게 옆구리를 짚어 틔우며 가라앉히는 싸움입니다. 이야기판은 혼자서도, 깊은 판은 같은 곳의 파티원 둘에서 넷이 함께 섭니다(혼자라면 동료 봇과).',
  storyFall: n => `몸에 엉겨 붙어도 빠지지 않고 체력 ${n}을 잃은 채 옆구리로 돌아옵니다.`,
  hardFall: n => `들숨에 끌려 몸 칸에 들어가면 엉겨 붙습니다 — ${n}라운드 안에 동료가 옆구리 칸에서 이름을 불러 주지 못하면 그 싸움에서 빠집니다.`,
  two: '둘이서는 쉽지 않은 싸움입니다. 옆구리 두 칸을 누가 맡을지 미리 정해 두세요.', three: '셋이면 한결 수월합니다. 옆구리를 지킬 사람과 몸 위아래에서 칠 사람을 나누세요.', four: '넷이 함께하는 것이 천형수에게 가장 알맞은 인원입니다.',
  cell: { block: '벽 모서리', body: '천형수의 몸 · 들어가면 엉겨 붙음', side: '옆구리 · 숨 틔우기·이름 부르기 자리', ring: '바깥 고리 · 들숨에 먹힐 수 있음', floor: '보관실 바닥', gone: '엉긴 살 속으로 잠긴 칸 · 디디면 엉겨 붙음', mark: '이름 지운 표식 · 받는 피해 증가' },
  gim: { wipe: '하나로 불린 날', head: '보관실', press: '옆구리 칸에서, 옆구리가 굳는 라운드(!)에 숨을 틔웁니다(공격 대신). 제때 하면 크게 휘청이고 다음 들숨 하나를 건너뜁니다.', pressOff: '옆구리 칸(빛나는 칸)에 서야 숨을 틔울 수 있습니다. 옆구리로 옮겨 서는 라운드에도 누를 수 있습니다.', call: n => `${n}의 이름을 불러 몸 밖으로 꺼냅니다(공격 대신).`, callOff: '옆구리 칸에 서야 부르는 이름이 몸 안까지 닿습니다.', inside: '몸 안', ob: '한 몸 · 몸 위아래 양쪽에서 함께 쳐야 제 피해가 들어갑니다', stack: n => `엉김 ${n}`, pin: '굳어 못 움직임', mimic: '흉내' },
});
SEA_BOSS.sugyeja = mbBoss('sugyeja', {
  name: '수계자', place: '방벽 안', ask: 'sg', open: '방벽 앞에 서기', killed: '당김을 끊은 횟수', wonTag: '당김 끊음',
  calm: '벽 틈에서 찬 바람이 새어 나온다. 바위손이 숨을 고르며 손등을 벽에 붙인다.', win: '수계자의 당김을 끊었습니다', lose: '당김에 밀려났습니다',
  after: { won: '끊어진 빛줄기가 하나씩 돌 안으로 감겨 들어가고, 바위손이 벽에서 손을 뗐습니다.', lost: '빛줄기는 아직 팽팽하고, 바닥은 벽 쪽으로 쓸립니다.' },
  desc: '여섯 칸 네 줄 방벽 앞 바닥과, 벽 너머 네 칸 두 줄. 오른쪽 끝이 벽, 왼쪽 끝이 마른 턱입니다. 바위손은 치지 않습니다 — 벽이 그 몸을 빌려 당기는 빛줄기를 끊어 당김을 꺾는 싸움입니다. 이야기판은 혼자서도, 깊은 판은 같은 곳의 파티원 둘에서 넷이 함께 섭니다(혼자라면 동료 봇과).',
  storyFall: n => `벽 너머로 넘어가도 빠지지 않고 체력 ${n}을 잃은 채 마른 턱으로 돌아옵니다.`,
  hardFall: n => `벽으로 끌려 들어가면 벽 너머로 넘어갑니다 — ${n}라운드 안에 돌아오는 틈에 서지 못하면 그 싸움에서 빠집니다.`,
  two: '둘이서는 쉽지 않은 싸움입니다(둘이면 닻은 앞면만 끊으면 됩니다). 닻을 끊을 사람과 마른 턱을 지킬 사람을 미리 정해 두세요.', three: '셋이면 한결 수월합니다. 닻을 끊을 사람과 마른 턱을 지킬 사람을 나누세요.', four: '넷이 함께하는 것이 수계자에게 가장 알맞은 인원입니다.',
  subState: { empty: '비어 있음', in: n => `넘어간 이 ${n}`, hz: (name, left) => `${name} 걸림 · ${left}` },
  cell: { block: '바위손 · 설 수 없음', dry: '마른 턱 · 쓸리지 않음(공격은 절반)', wall: '벽 · 들어가면 벽 너머로 넘어감', floor: '방벽 앞 바닥', beyond: '벽 너머', gate: '돌아오는 틈 · 서면 마른 턱으로 돌아감', gone: '무너진 칸 · 디디면 벽 너머로 떨어짐', heave: '들썩이는 돌 · 다시 밟으면 넘어짐', stop: '걸린 널판 · 다음 쓸림 한 번을 막음' },
  gim: { wipe: '손을 떼는 날', head: '방벽', press: '닻 칸에서, 빛줄기가 팽팽한 라운드(!)에 당김을 끊습니다(공격 대신). 깊은 판은(셋 이상이면) 앞면과 벽 너머 뒷면을 같은 라운드에 함께 끊어야 끊어집니다.', pressOff: '빛나는 닻 칸에 서야 끊을 수 있습니다. 닻 칸으로 옮겨 서는 라운드에도 누를 수 있습니다.', hold: '이웃 칸 동료와 손을 잡아 사슬을 잇습니다(공격 대신). 사슬 한쪽 끝이 마른 턱에 닿아 있으면 쓸리지 않고, 벽 앞까지 닿으면 벽 너머에서 손을 잡은 동료가 사슬로 돌아옵니다.', inside: '벽 너머', anch: '손 잡은 사슬', stack: n => `엉김 ${n}`, pin: '넘어져 못 움직임' },
});


export const PET_SKIN = {
  noPet: '바탕 동무가 있어야 고를 수 있음',
  basic: '바탕 동무가 있으면 누구나 고를 수 있음',
  got: '얻음',
  can: '고를 수 있음',
  prog: (n, need) => `${Number(n || 0).toLocaleString()} / ${Number(need || 0).toLocaleString()}`,
  book: '무늬 모음',
  hiddenName: '???',
  hidden: '이야기를 더 나아가면 보입니다',
  bookHelp: '건넛누리 권역 활동으로 무늬를 얻습니다. 얻은 무늬는 기록에 남아, 바탕 동무가 없어도 그 동무를 얻는 대로 바로 고를 수 있습니다. 운에 맡기는 길은 없고, 거래할 수 없습니다.',
  guide: '건넛누리의 무늬는 권역 활동(이야기·답사·보조 퀘스트·교역·등불·잔칫상·습격·원정·도감·우두머리)으로 얻습니다. 얻는 길과 진행은 동무 창의 「무늬 모음」에 보이고, 얻으면 알림이 옵니다. 바탕 동무가 없어도 기록은 남아, 그 동무를 얻으면 바로 고를 수 있습니다.',
};

const RB = GD.realmBond || { stages: [], day: { realm: 120, all: 300 }, gain: {}, realms: {}, order: [], perk_text: {}, requests: { n: 3 } };
const rbNum = n => Number(n || 0).toLocaleString('ko-KR', { maximumFractionDigits: 1 });
export const REALM_BOND = {
  ...RB,
  stageName: n => (RB.stages || []).find(s => s.n === n)?.name || '',
  stageNeed: n => (RB.stages || []).find(s => s.n === n)?.need ?? 0,
  realmOfHub: r => Object.entries(RB.realms || {}).find(([, v]) => (v.hubs || []).includes(r))?.[0] || null,
  realmName: k => RB.realms?.[k]?.name || '',
  num: rbNum,
  unopened: '아직 가 보지 않은 곳',
  dot: { story: '받을 수 있는 권역 이야기가 있습니다 · 이야기 칸', req: '보고할 수 있는 의뢰가 있습니다 · 의뢰판' },
  none: '아직 인연을 맺은 권역이 없습니다. 건넛누리 권역의 안전지대에 처음 닿으면 그 권역과 인연이 시작됩니다.',
  tile: '의뢰판 · 특산 기부 · 비고',
  intro: '건넛누리 권역마다 따로 쌓는 인연입니다. 대세력과 상관없이 누구나 여섯 권역 모두와 맺고, 떠나기가 없어 쌓은 것은 그대로 남습니다.',
  help: () => `인연도는 그 권역 안에서 활동하면 쌓입니다 — 권역 의뢰 하나에 ${RB.gain?.request}, 토벌 승리 ${RB.gain?.win}, 탐색·채집 ${RB.gain?.explore}, 원정 ${RB.gain?.exp_min}분마다 1(한 번에 ${RB.gain?.exp_max}까지), 그 권역 항구에서 교역품 판매 정가 ${rbNum(RB.gain?.trade_gil)}전마다 1, 그 권역 특산 재료 기부 시세 ${RB.gain?.donate_gil}전마다 1. 하루(한국 시각)에 권역마다 ${RB.day?.realm}, 모든 권역 합쳐 ${RB.day?.all}까지 쌓입니다. 쌓은 만큼 그 권역의 「인연 표」도 쌓여 비고에서 씁니다(인연 표를 써도 인연도는 줄지 않습니다). 단계를 올리려면 인연도 문턱에 닿고 그 단계의 권역 이야기 한 편을 마쳐야 합니다. 단계 혜택은 그 권역 안에서만 붙습니다.`,
  ladderTip: () => (RB.stages || []).map(s => `${s.n} ${s.name} ${rbNum(s.need)}`).join(' · '),
  away: name => `의뢰 보고·특산 기부·비고 교환은 ${name} 안전지대에서만 합니다. 진행은 어디서나 볼 수 있습니다.`,
  capFull: '오늘 이 권역에서 쌓을 수 있는 인연도가 찼습니다. 한국 시각 0시에 다시 찹니다.',
  reqNote: () => `매일(한국 시각 0시) 권역마다 의뢰 ${RB.requests?.n || 3}가지가 바뀝니다. 오늘 0시부터 한 일을 세고, 다 되면 그 권역 안전지대에서 보고합니다. 하나에 인연도·인연 표 +${RB.gain?.request}.`,
  donateTrim: room => `오늘 쌓을 수 있는 몫 ${room}까지만 넘기고, 넘치는 것은 가방에 그대로 둡니다`,
  donateNote: () => `그 권역 특산 재료를 넘기면 기준 시세 ${RB.gain?.donate_gil}전마다 인연도·인연 표 1. 오늘 쌓을 수 있는 몫을 넘게 고르면 그 몫까지만 넘기고 남는 것은 가방에 그대로 둡니다. 장착 중·잠금·강화한 것은 넘길 수 없고, 넘긴 물품은 돌려받지 못합니다.`,
  vaultNote: '인연 표로만 받습니다. 옷·칭호·이름 색·탈것·꾸미기는 하나만 받고 가구는 여러 번 받을 수 있습니다(별채가 있으면 곳간으로). 비고 물품은 거래할 수 없습니다.',
  storyNote: '단계마다 권역 이야기 한 편이 있습니다. 받은 이야기는 일지 › 보조 퀘스트에서 이어 갑니다.',
  nextLine: x => x ? `다음 ${x.stage}단계 「${x.name}」 · 인연도 ${rbNum(x.need)} + 권역 이야기 「${x.quest_title || ''}」` : '가장 높은 단계 「한식구」입니다.',
  storyState: x => x.done || x.quest_done ? '마침' : x.active || x.quest_active ? '진행 중 · 일지 › 보조 퀘스트' : (x.why ?? x.quest_why) || `받을 수 있음 · ${x.at || x.quest_at || ''}에서`,
  kinds: { title: '칭호', item: '물품', name_style: '이름 색', mount: '탈것', cosmetic: '꾸미기' },
};

export const CABIN = {
  ...(GD.cabin || {}),
  docked: '이 항구에 대 있는 배',
  dockedTip: '같은 항구에 대 있는 다른 조사원의 배입니다. 객실은 거룻배부터 있고, 선장이 정한 공개 범위에 들면 「객실 구경」으로 들어갑니다. 선장 이름을 누르면 조사원 카드가 열립니다.',
  gates: [['open', '누구나', '같은 항구에 있는 누구나 구경'], ['friends', '벗과 파티원', '친구와 같은 파티원이 구경'], ['party', '파티원만', '같은 파티원만 구경(처음 값)'], ['closed', '닫음', '함께 탄 사람만 들어옴']],
  gateTip: '배가 항구에 대 있을 때 누가 객실을 구경할 수 있는지 고릅니다. 그 배를 함께 타고 가는 동안은 공개 범위와 상관없이 들어옵니다. 차단한 사람은 늘 못 들어옵니다.',
  dockedNone: '지금 이 항구에 대 있는 다른 배가 없습니다.',
  noView: s => s.tier <= 1 ? '나룻배에는 객실이 없습니다.' : s.gate === 'closed' ? '선장이 객실을 닫아 두었습니다.' : s.gate === 'friends' ? '선장의 벗이나 파티원만 구경할 수 있습니다.' : '선장과 같은 파티원만 구경할 수 있습니다.',
  onlyTip: '배 객실 전용 가구입니다. 별채에는 놓을 수 없고, 거룻배부터 생기는 배 객실에만 놓습니다.',
  alsoTip: '별채 가구지만 배 객실에도 놓을 수 있습니다.',
  sizeLine: (size, cap) => `객실 ${size}×${size} · 놓을 수 있는 가구 ${cap}`,
  nextLine: n => n ? `Lv${n.lv} ${n.name}을(를) 지으면 객실이 ${n.size}×${n.size}로 넓어집니다.` : '가장 넓은 객실입니다.',
  editTip: '배가 대 있는 항구에서 꾸밉니다. 놓는 가구는 가방·곳간에서 꺼내고, 거둔 가구는 곳간으로 갑니다. 창문·문·병풍·화로처럼 배에 맞지 않는 것과 큰 깔개·큰 벽 장식은 놓을 수 없습니다.',
  viewTip: '그 배가 대 있는 항구에 함께 있고 선장이 정한 공개 범위에 들면 항구의 「이 항구에 대 있는 배」나 조사원 카드의 「객실 구경」으로 객실을 볼 수 있습니다. 그 배를 함께 타고 가는 동안은 늘 들어갈 수 있고, 배에 탄 사람들이 객실 안에 서 있습니다.',
};
export const MOUNT_REALM = {
  here: snap => snap?.realm || 'main',
  of: m => m?.realm || 'main',
  name: (snap, r) => (snap?.realm_names || {})[r] || '',
  ok: (snap, m) => (m?.realm || 'main') === (snap?.realm || 'main'),
  terr: (snap, t) => (snap?.terr_realm || {})[t] || 'main',
  only: (snap, m) => `${(snap?.realm_names || {})[m?.realm || 'main'] || ''}에서만`,
  tip: '탈것은 제 땅에서만 탑니다(본토 탈것은 본토, 건넛누리 탈것은 건넛누리). 땅을 건너면 저절로 내리고, 그 땅에서 마지막으로 탄 탈것이 있으면 그것으로 다시 태웁니다. 땅 사이 길은 걸어서 건넙니다. 교역선은 탈것과 따로라 어느 땅에서나 탑니다.',
  route: '땅이 다른 구간은 걸어서 갑니다',
};

export const FINDS = { noSpot: '찾은 채집터가 없습니다', noFish: '아직 여기서 낚은 물고기가 없습니다', drops: p => `답사도 70%부터 보임 · 지금 ${p}%` };
export const SRC_SHUT = { line: n => `아직 열리지 않은 곳 ${n}곳`, tip: '이야기를 진행해 그 지역이 열리면 이름이 보입니다.' };
export const SPOT_SRC = { label: '찾은 채집터', count: n => `${n}곳`, more: n => `외 ${n}곳`, cut: (r, n) => `가까운 지역 ${r}곳까지 보입니다 · 더 먼 곳의 채집터 ${n}곳은 줄였습니다` };
export const GEAR_KINDS = [['all', '전체'], ['weapon', '무기'], ['armor', '방어구'], ['acc', '장신구'], ['gather', '채집 도구'], ['craft', '제작 공구'], ['field', '탐사·낚시']];
export const gearKindOf = it => { const c = it?.category; if (c === 'weapon' || c === 'armor') return c; if (c !== 'tool') return 'acc'; const ls = it?.equipment_traits?.life_slot; return ls === 'craft' ? 'craft' : ls === 'explore' || ls === 'fishing' ? 'field' : 'gather'; };
export const GEAR_POCKET = {
  name: '장비함',
  tip: r => `무기·방어구·장신구·생활 도구는 장비함 칸을 먼저 쓰고, 넘치면 일반 칸을 씁니다. 끼고 있는 장비는 칸을 쓰지 않습니다. 장비함은 가방 ${r.bag.base}칸·창고 ${r.storage.base}칸이고, 직업 전투 기술 계열이 ${r.rank}단계에 닿을 때마다(두 번째 계열부터) 가방 +${r.bag.per}·창고 +${r.storage.per}칸씩, 가방 ${r.bag.base + r.bag.per * r.max_lines}·창고 ${r.storage.base + r.storage.per * r.max_lines}칸까지 늘어납니다. 장비 세트에 넣은 장비는 「세트 n」으로 보입니다.`,
  setTag: ns => `세트 ${ns.join('·')}`,
  setTip: ns => `장비 세트 ${ns.join('·')}번에 들어 있습니다`,
};
export const MAT_KINDS = [['all', '전체'], ['fish', '어류'], ['food', '식재료'], ['gather', '채집'], ['loot', '전리품'], ['quest', '퀘스트'], ['etc', '기타']];
const BUFF_LINE_NAMES = GD.food?.lines || {};
export const FOOD_BUFF = {
  again: '같은 기운이 남아 있으면 그 시간에 더해집니다(두 번 몫까지)',
  line: n => `${n} 갈래 음식 기운은 하나만 걸립니다. 같거나 더 높은 단계로는 바뀌고, 더 센 기운이 걸려 있으면 낮은 음식은 기운 없이 회복·탐색력만 받습니다`,
  lineOf: key => (GD.food?.status || []).find(t => t.key === key)?.line || null,
};
export const BUFF_KINDS = [
  ['atk', BUFF_LINE_NAMES.atk || '전투·공격', ['combat_damage_pct', 'crit_pct', 'melee_damage_pct', 'ranged_damage_pct', 'magic_damage_pct']],
  ['def', BUFF_LINE_NAMES.def || '전투·막기', ['incoming_damage_pct', 'evasion_pct', 'defense', 'flee_pct']],
  ['rest', BUFF_LINE_NAMES.rest || '회복·버팀', ['healing_pct', 'mental_loss_pct', 'erosion_pct', 'mental_per_action']],
  ['gather', BUFF_LINE_NAMES.gather || '채집', ['gather_qty_pct', 'rare_loot_pct', 'mz_next']],
  ['fish', BUFF_LINE_NAMES.fish || '낚시', ['fish_bite_pct', 'fish_rare_pct', 'fish_size_pct']],
  ['move', BUFF_LINE_NAMES.move || '이동', ['travel_time_pct']],
  ['craft', BUFF_LINE_NAMES.craft || '제작', ['craft_quality', 'action_quality_pct']],
  ['search', BUFF_LINE_NAMES.search || '탐색', ['clue_bonus_pct', 'encounter_pct']],
  ['train', BUFF_LINE_NAMES.train || '수련', ['training_xp_pct']],
];
export const STATUS_ICON = {
  lines: { atk: 'sword', def: 'shield', rest: 'heart', gather: 'leaf', fish: 'fish', move: 'steps', craft: 'hammer', search: 'search', train: 'book' },
  bad: { poisoned: 'poison', bleeding: 'drop', burned: 'flame', cold: 'snow', disoriented: 'compass', erosion_whisper: 'eye', exhausted: 'battery', fatigue: 'wilt', overtrained: 'arm', shaken: 'spiral', sprain: 'bone', stomach_upset: 'bowl', faded_name: 'scroll' },
  extra: { agility_pct: 'def', evade_pct: 'def', health_per_action: 'rest' },
  ward: 'talisman',
  weight: { health_per_action: 10, mental_per_action: 10 },
};
export function statusLine(st) {
  const l = FOOD_BUFF.lineOf(st?.key); if (l) return l;
  let best = null, w = 0;
  for (const [key, v] of Object.entries(st?.effects || {})) {
    if (typeof v !== 'number') continue;
    const g = BUFF_KINDS.find(x => x[2].includes(key))?.[0] || STATUS_ICON.extra[key]; if (!g) continue;
    const m = Math.abs(v) * (STATUS_ICON.weight[key] || 1);
    if (m > w) { w = m; best = g; }
  }
  return best;
}
export function statusIcon(st) {
  if (st?.polarity !== 'positive' && STATUS_ICON.bad[st?.key]) return STATUS_ICON.bad[st.key];
  const ln = statusLine(st); if (ln) return STATUS_ICON.lines[ln] || 'spark';
  return st?.polarity === 'positive' && !Object.keys(st?.effects || {}).length ? STATUS_ICON.ward : 'spark';
}
export const statusRank = st => (GD.food?.status || []).find(t => t.key === st?.key)?.rank || 0;
export function statusLeftShort(ms) {
  if (ms <= 0) return '끝';
  const m = Math.floor(ms / 60000);
  if (m >= 1440) return `${Math.floor(m / 1440)}일`;
  if (m >= 60) return `${Math.floor(m / 60)}시간`;
  if (m >= 1) return `${m}분`;
  return `${Math.ceil(ms / 1000)}초`;
}

export const FINAL_PACE = { title: '결전의 박자', text: '구중 봉주 결전은 이야기에서 처음 만나는 우두머리 싸움입니다. 서두르지 않고 수법을 하나씩 살피며 익힐 수 있도록, 시간이 아니라 행동 수에 맞춰 수법이 돌아갑니다. 여럿이 함께할 때는 한 사람이 빨리 누르면 수법도 그만큼 빨리 돌아오니, 처음 오신 분과 함께라면 서로 속도를 맞춰 주세요.' };
export const LV_SYNC = {
  line: lv => `레벨 조율 · Lv${lv}`,
  tip: lv => `이 싸움은 Lv${lv}에 맞춰 레벨로 받은 능력치를 낮춥니다. 장비·강화·기술은 그대로라 잘 갖춘 만큼 더 세게 싸웁니다.`,
};
export const BEAST = {
  tip: r => `건넛누리를 천천히 떠도는 큰 짐승입니다. 등 위에 사람들이 머무는 쉼터가 있어, 짐승이 머무는 건넛누리 지역이나 그 지역과 거울로 맞닿은 본토 지역에 서 있으면 올라가 자리를 고르고 다른 조사원과 감정 표현을 나눌 수 있습니다. 짐승은 ${r?.stay_h ?? 72}시간마다 조사원들이 많이 돌본 이웃 지역으로 옮겨 갑니다. 모닥불·온천에 앉아 있으면 함께 앉은 사람 수만큼 조금 더 회복합니다. 온천에 ${r?.soak?.min ?? 30}분 넘게 앉아 있으면 「충분한 휴식」 기운도 받습니다. 하루 한 번 식재료(본토·건넛누리, 고기는 빼고)를 먹이면 쉼터가 차츰 꾸며집니다. 동무 유치원에 동무를 맡기면 ${r?.kinder?.hours ?? 4}시간 뒤 친밀도가 오르고 작은 선물을 물어 옵니다. 가판에 올린 물품은 쉼터에서 바로 사거나 거래소에서 살 수 있고, 쉼터에서 바로 사면 거래세가 적습니다. 짐승이 지금 머무는 곳과 바로 전에 머문 곳 사이는 하루 한 번 지름길로 바로 옮겨 갈 수 있습니다(본토에서 탔으면 두 곳의 본토 짝 지역 사이). 쉼터 그림의 큰 짐승은 생성형 AI로 그린 그림을 바탕으로 했습니다.`,
  tile: '큰 짐승 쉼터',
  mapLine: (b, mirror) => `${mirror ? '큰 짐승의 거울 자리 — 여기서도 쉼터에 오를 수 있음' : '큰 짐승이 머묾'} · ${b?.leave_at ? `떠나기까지 ${BEAST.until(b.leave_at)}` : ''} · 와서 「큰 짐승 쉼터」`,
  tileTip: b => `큰 짐승이 여기 머뭅니다 · 등 위 쉼터에 ${b?.n || 0}명${b?.leave_at ? ` · ${BEAST.left(BEAST.until(b.leave_at))}` : ''}`,
  until: t => { const ms = new Date(t) - Date.now(); if (ms <= 0) return '곧'; const all = Math.ceil(ms / 60000), h = Math.floor(all / 60), m = all % 60; return h ? (m ? `${h}시간 ${m}분` : `${h}시간`) : `${m}분`; },
  closed: '큰 짐승이 아직 보이지 않습니다.',
  whereTitle: '짐승이 머무는 곳',
  where: (r, left) => `지금 ${r || '?'}에 머뭅니다${left ? ` · 떠나기까지 ${left}` : ''}.`,
  far: '그 지역이나 본토 짝 지역에 서 있어야 쉼터에 오를 수 있습니다. 지금은 구경만 합니다.',
  mirrorLine: m => `본토 ${m}에서도 짐승 등에 오를 수 있습니다.`,
  toMap: '지도에서 보기',
  nextLine: list => list.length ? `다음에 갈 만한 곳: ${list.join(' · ')}` : '',
  seatTitle: '자리 고르기',
  quiet: '내 몸짓을 말풍선으로 알리지 않기',
  emoteTitle: '감정 표현',
  target: '누구에게',
  noTarget: '(혼자 하는 것만)',
  toEmote: n => `${n}에게 하기`,
  toTitle: n => `${n}에게`,
  toTip: '상대에게 하는 몸짓은 위에서 이름을 고르거나 쉼터 그림에서 그 사람을 누르면 뜹니다.',
  toNeedSeat: '쉼터에 올라 자리를 잡아야 할 수 있습니다.',
  more: n => `그 밖에 ${n}명이 쉼터에 있습니다.`,
  emoteLine: (e, a, b) => e ? (b ? `${a} → ${b} · ${e}` : `${a} · ${e}`) : '',
  emoteSays: {"bow": ["공손히 절합니다.", "{b}에게 공손히 절합니다."], "bye": ["작별 인사를 합니다.", "{b}에게 작별 인사를 건넵니다."], "hug": ["두 팔을 벌립니다.", "{b}을(를) 꼭 안아 줍니다."], "nod": ["고개를 끄덕입니다.", "{b}에게 고개를 끄덕입니다."], "pat": ["머리를 긁적입니다.", "{b}의 머리를 쓰다듬습니다."], "shy": ["부끄러워합니다.", "{b} 앞에서 부끄러워합니다."], "clap": ["박수를 칩니다.", "{b}에게 박수를 보냅니다."], "five": ["손바닥을 내밉니다.", "{b}와(과) 하이파이브합니다."], "hand": ["손을 내밉니다.", "{b}의 손을 잡습니다."], "sing": ["노래를 흥얼거립니다.", "{b}에게 노래를 불러 줍니다."], "solo": ["춤을 춥니다.", "{b} 앞에서 춤을 춥니다."], "wave": ["손을 흔듭니다.", "{b}에게 손을 흔듭니다."], "yawn": ["하품을 합니다.", "{b} 앞에서 하품을 합니다."], "cheer": ["힘내자고 외칩니다.", "{b}을(를) 응원합니다."], "dance": ["춤을 춥니다.", "{b}와(과) 함께 춤춥니다."], "hello": ["인사를 합니다.", "{b}에게 인사를 건넵니다."], "laugh": ["웃습니다.", "{b}을(를) 보며 웃습니다."], "sorry": ["미안해합니다.", "{b}에게 사과합니다."], "tease": ["장난스럽게 웃습니다.", "{b}에게 장난을 칩니다."], "think": ["생각에 잠깁니다.", "{b}을(를) 보며 생각에 잠깁니다."], "cheers": ["잔을 들어 건배합니다.", "{b}와(과) 건배합니다."], "praise": ["감탄합니다.", "{b}을(를) 칭찬합니다."], "thanks": ["고마워합니다.", "{b}에게 고마워합니다."], "comfort": ["조용히 곁을 지킵니다.", "{b}을(를) 다독이며 위로합니다."], "stretch": ["기지개를 켭니다.", "{b} 옆에서 기지개를 켭니다."], "surprise": ["깜짝 놀랍니다.", "{b}을(를) 보고 깜짝 놀랍니다."]},
  emoteSay(k, e, a, b) { const t = this.emoteSays[k]; return t ? `${a}이(가) ${(b ? t[1] : t[0]).replace('{b}', b || '')}` : this.emoteLine(e, a, b); },

  rate: '조금 뒤에 다시 하세요.',
  careTitle: '짐승 돌보기',
  careLine: (n, st, next, deco) => `모두가 준 먹이 ${Number(n || 0).toLocaleString()}번 · ${st}단계${deco ? ` (${deco})` : ''}${next ? ` · 다음 단계 ${Number(next).toLocaleString()}번` : ' · 마지막 단계'}`,
  fed: '오늘은 먹이를 주었습니다.',
  noFood: '가방에 식재료가 없습니다(고기는 받지 않습니다).',
  feedAsk: n => `${n} 하나를 짐승에게 먹일까요? 하루 한 번입니다.`,
  fedOk: '짐승이 우물우물 먹었습니다.',
  kinderTitle: '동무 유치원',
  seatHere: (name, n, rest) => `${name || '자리'} · 지금 ${n || 0}명 앉아 있음${rest ? ' · 앉아 있으면 함께 앉은 사람 수만큼 조금 더 회복' : ''}`,
  seatMine: '지금 여기 앉아 있습니다.',
  soak: r => `${r?.min ?? 30}분 넘게 앉아 있으면 「충분한 휴식」 기운을 ${Math.round((r?.buff_min ?? 60) / 60)}시간 받고, 계속 앉아 있는 동안 이어집니다(10분마다 셈).`,
  sitHere: name => `${name || '여기'}에 앉기`,
  noSeat: '자리 안 고름',
  noStall: '지금 펼친 다른 사람 가판이 없습니다.',
  myStall: '내 가판:',
  careTip: '하루 한 번 식재료(본토·건넛누리, 고기는 빼고)를 먹이면 모두의 먹이 수가 쌓여 쉼터가 단계마다 꾸며집니다. 둘째·넷째 단계에 오르면 그날까지 먹이를 준 조사원 모두에게 마당 가구(짐승 털 깔개·모닥불 화로)가 한 번씩 갑니다.',
  hotTip: '짐승 등 그림에서 모닥불·온천·평상·식탁·난간·털 빗질 자리·여물통·동무 유치원·가판을 누르면 그 자리 창이 뜹니다.',
  zoomAll: '짐승 전체 보기',
  chatTab: '쉼터',
  chatMore: '대화 내역 펼치기',
  chatLess: '대화 내역 접기',
  storage: '창고', market: '거래소',
  chatHint: '같은 쉼터에 있는 조사원에게만 보입니다 · 쉼터 안에서는 지역 채팅 대신 씁니다',
  enter: '쉼터에 들어가기',
  leave: '쉼터에서 나가기',
  enterTip: '들어가면 채팅의 「지역」 칸이 「쉼터」로 바뀌고, 창고·거래소를 쓸 수 있습니다. 가판에는 창고 물품도 바로 올릴 수 있습니다(가방 먼저).',
  leaveTip: '나가면 채팅이 다시 「지역」으로 돌아가고 창고·거래소도 닫힙니다. 다른 곳으로 이동해도 저절로 나갑니다.',
  zoomBack: '등 위 크게 보기',
  fedShort: '오늘 먹임',
  kinderReady: '데려올 수 있음',
  kinderBusy: '노는 중',
  stallSum: n => `가판 ${n || 0}곳`,
  kinderPut: n => `동무 맡기기 (동무 정표 ${n ?? 1}개)`,
  kinderLeft: n => `오늘 ${Math.max(0, n || 0)}번 더 맡길 수 있음`,
  kinderWait: (p, left) => `${p || '동무'}이(가) 노는 중${left ? ` · ${left}` : ''}`,
  kinderTake: p => `${p || '동무'} 데려오기`,
  kinderNote: k => `맡긴 동무는 ${k?.hours ?? 4}시간 동안 쉼터에서 놀고, 데려올 때 친밀도 +${k?.affinity ?? 5}와 작은 선물을 받습니다. 맡긴 동안은 데리고 다니거나 별채에 둘 수 없습니다. 시간이 끝나면 별채 대문 앞에서 「?」를 띄우고 기다리니(별채가 없으면 쉼터에서), 맞이하면 동무 목록으로 돌아갑니다(원래 자리로 저절로 들어가지 않음).`,
  kinderOk: '동무를 유치원에 맡겼습니다.',
  kinderGot: (p, it) => `${p || '동무'}이(가) 돌아왔습니다${it ? ` · ${it}을(를) 물어 왔습니다` : ''}.`,
  noPet: '맡길 동무가 없습니다.',
  stallTitle: '벼룩시장 가판',
  stallPut: '가판 펼치기',
  stallTake: '가판 거두기',
  stallTakeAsk: '가판을 거두고 물품을 돌려받을까요?',
  stallOk: '가판을 펼쳤습니다. 거래소에도 함께 나옵니다.',
  stallNote: (n, s) => `지금 펼친 가판 ${n || 0}곳 · 한 사람 ${s?.per_person ?? 1}곳 · ${s?.hours ?? 6}시간 · 거래세 쉼터에서 사면 ${Math.round((s?.here_tax ?? .01) * 100)}% · 거래소에서 사면 ${Math.round((s?.tax ?? .03) * 100)}%`,
  buy: '사기',
  bought: '가판에서 샀습니다.',
  buyLine: (who, p, s) => `${who || '?'}의 가판 · 한 개 ${Number(p || 0).toLocaleString()}전 · 판 사람은 거래세 ${Math.round((s?.here_tax ?? .01) * 100)}%를 뗀 값을 받습니다.`,
  rideLine: (here, prev) => `지름길: ${here || '?'} ↔ ${prev || '?'} (하루 한 번, 바로 옮겨 감)`,
  ride: to => `${to || '?'}(으)로 지름길 타기`,
  rideAsk: to => `짐승 등을 타고 ${to || '?'}(으)로 바로 옮겨 갈까요? 하루 한 번입니다.`,
  rideOk: to => `${to || '?'}에 내렸습니다.`,
  rideUsed: '오늘은 지름길을 탔습니다.',
  rideFar: '두 곳 가운데 한 곳에 서 있어야 탈 수 있습니다.',
  qty: '수량', price: '한 개 값(전)',

  now: '곧', left: t => `${t} 남음`,
};

const MS = GD.masil || { per_day: 1, hours: 4, guests: 3, active_days: 2, affinity: 3, pat: 1, feed: 1 };
export const MASIL = {
  title: '동무 마실',
  help: `가진 동무 가운데 하나를 하루 ${MS.per_day}번 마실 보낼 수 있습니다(동무 도감 카드의 「마실」). 갈 곳은 동무가 스스로 골라, 별채를 연 다른 조사원 가운데 한 곳으로 놀러 갑니다. 대문을 닫았거나 벗에게만 열었는데 벗 사이가 아닌 별채, 차단한 사이, 손님 동무가 이미 ${MS.guests}마리인 별채는 빼고, ${MS.active_days}일 안에 움직인 조사원의 별채와 아직 가 보지 않은 별채를 먼저 찾아갑니다. ${MS.hours}시간 뒤 저절로 돌아오며, 누구의 별채에 다녀왔는지와 그곳에서 무엇을 하고 왔는지 한 줄로 남깁니다. 그 집에서 선물을 쥐여 주었다면 대문 앞에 머리 위 노란 「?」를 띄우고 서 있으니, 눌러서 받으세요(가방이 차면 창고로). 다녀온 동무는 친밀도가 ${MS.affinity} 오릅니다. 별채에 둔 동무와 데리고 다니는 동무 모두 보낼 수 있고, 마실을 나가면 그 자리가 비어 다른 동무를 둘 수 있습니다. 돌아온 동무는 별채 대문 앞에서 머리 위 노란 「?」를 띄우고 기다리니, 눌러서 맞이하세요. 맞이하면 다녀온 이야기와 선물을 받고 동무 목록으로 돌아갑니다(데리고 다니기·별채에 저절로 들어가지 않음). 맞이하기 전에는 다른 곳에 둘 수 없습니다. 한 지붕에 살면 정인의 동무도 함께 서 있지만, 맞이하는 것은 그 동무의 주인입니다.`,
  hostTip: `놀러 온 손님 동무는 마당을 열었으면 마당에, 아니면 안채에서 놉니다. 집주인과 정인이 마실마다 한 번 쓰다듬고, 「동무 주먹밥」으로 한 번 먹이를 줄 수 있습니다(그 동무 친밀도가 한 번에 ${MS.pat}씩 오름). 안전지대에서는 손님 동무에게 선물 한 가지를 ${MS.gift?.max || 5}개까지 쥐여 보낼 수 있습니다. 마실이 끝나면 동무 주인이 받습니다.`,
  left: n => `남은 횟수 ${n}/${MS.per_day}회`,
  book: n => `다녀온 별채 ${n}곳`,
  out: (home, until) => `${home}님 별채에 마실 · ${until} 돌아옴`,
  back: home => `${home ? `${home}님 별채에서 ` : ''}돌아와 별채 대문 앞에서 기다림 · 눌러서 맞이하세요`,
  waitMasil: home => `${home ? `${home}님 별채 ` : ''}마실에서 돌아와 기다림`,
  waitKinder: '동무 유치원에서 돌아와 기다림',
  waitTitle: '동무가 돌아왔습니다',
  backList: '동무 목록으로 돌아갔습니다. 데리고 다니거나 별채에 두려면 동무 도감에서 고르세요.',
  mateWho: n => `${n || '정인'}님의 동무`,
  mateTake: n => `${n || '정인'}님이 맞이할 수 있습니다`,
  sendAsk: (name, seat) => `${name}을(를) 마실 보낼까요?\n${seat ? '지금 자리(데리고 다니기·별채)에서 빠지고, ' : ''}별채를 연 다른 조사원 한 곳으로 ${MS.hours}시간 놀러 갑니다. 돌아오면 별채 대문 앞에서 기다립니다.`,
  none: '놀러 온 동무가 없습니다.',
  guest: who => `${who}님의 동무 · 마실 손님`,
  giftMax: MS.gift?.max || 5,
  giftDeny: id => (MS.gift?.deny || ['gwiryeong_cho']).includes(id) || (MS.gift?.deny_like || ['bj_map_%']).some(p => id.startsWith(p.replace('%', ''))),
  giftBtn: '선물',
  giftHas: '선물함',
  giftTitle: name => `${name}에게 쥐여 보낼 선물`,
  giftNote: `한 가지를 ${MS.gift?.max || 5}개까지 고르세요. 고르는 즉시 가방에서 빠지고, 마실이 끝나면 동무 주인이 받습니다. 귀령초·비장도·임무 물품·거래할 수 없는 물품은 맡길 수 없습니다.`,
  giftAsk: (pet, owner, item, n) => `${pet}에게 ${item} ${n}개를 쥐여 보낼까요?\n가방에서 바로 빠지고, 마실이 끝나 돌아가면 ${owner}님이 받습니다. 되돌릴 수 없습니다.`,
  giftBack: (from, item, n) => `${from}님 집에서 ${item} ${n}개를 물고 왔습니다`,
};
const YD = GD.houseRooms?.yard || {};
export const HOUSE_SPLIT = {
  ask: '각자 별채로 돌아갈까요? 정인이 들여온 가구는 정인의 곳간으로 돌아갑니다. 함께 넓힌 집(방·마당)과 뒤뜰 밭은 넓힌 값이 같게 반씩 나눕니다(집주인 별채는 그만큼 줄고, 줄어든 방 밖 가구는 곳간으로, 줄어든 밭 칸의 작물은 심은 식재료로 창고로). 다시 합치려면 제안부터 다시 해야 합니다.',
  note: '각자 별채로 돌아가면 함께 넓힌 집(방·마당)과 뒤뜰 밭은 넓힌 값이 같게 반씩 나눕니다(집주인 별채는 그만큼 줄고, 줄어든 방 밖 가구는 곳간으로, 나누고 남는 차이의 절반은 적게 받은 쪽에 전으로).',
  guide: '함께 넓힌 집(안채 넓이·옆방·2층·마당)과 뒤뜰 밭은 넓힌 값(전과 재료 기준가)이 같게 반씩 나눕니다. 방마다 넓힌 단계를 두 사람이 똑같이 반씩 받고, 홀수라 남는 단계는 두 사람 값 차가 가장 작게 가고, 그래도 남는 차이의 절반은 적게 받은 쪽에 전으로 줍니다. 들어온 정인의 별채는 받은 만큼 넓어지고(이미 더 넓으면 그대로), 집주인 별채는 남긴 만큼으로 줄어듭니다. 옆방·마당을 받으면 안채가 9×9여야 하므로 그 사람의 안채는 9×9로 맞춥니다. 줄어든 방 밖으로 나간 가구는 집주인 곳간으로, 줄어든 밭 칸의 작물은 심은 식재료로 집주인 창고로 갑니다. 연리가 끝나 저절로 갈라설 때도 같습니다.',
};
export const HOUSE_MOVE = {
  title: '별채 이사',
  help: (cd, ask) => `별채를 본부 객사나 세력 거점의 안전지대로 옮길 수 있습니다. 옮겨 갈 곳에 서서 「여기로 옮기기」를 누르면, 가구·곳간·방·마당·동무·뒤뜰 밭이 그대로 따라갑니다. 옮긴 뒤로 마당과 방 창밖의 먼 풍경과 날씨가 그 고장을 따릅니다(시간대는 어디나 같음). 효과는 꾸미기뿐이고 능력치·회복 덤은 없습니다. 처음 한 번은 값을 받지 않고, 그 뒤로는 별채 크기만큼 전과 재료가 듭니다. 한 번 옮기면 ${cd}시간 뒤에 다시 옮길 수 있습니다. 한 지붕에 살면 한 사람이 옮기자고 하고 다른 사람이 ${ask}시간 안에 그곳에서 받아야 옮겨 가며, 전은 둘이 반씩 냅니다(재료는 받는 사람이 냅니다).`,
  costLine: c => c?.free ? '처음 한 번은 값 없음' : [`${Number(c?.gil || 0).toLocaleString()}전`, ...Object.entries(c?.items || {}).map(([k, n]) => `${(GD.houseMove?.item_names || {})[k] || k} ×${n}`)].join(' · '),
  ask: n => `정인이 ${n}(으)로 옮기자고 합니다. ${n}에 서서 「받아 옮기기」를 누르면 옮겨 갑니다.`,
  waiting: n => `${n}(으)로 옮기자고 정인에게 전했습니다. 정인이 그곳에서 받기를 기다립니다.`,
  notHere: '옮겨 갈 곳(본부 객사·세력 거점 안전지대)에 서 있어야 옮길 수 있습니다.',
};
export const ROOM_LIGHT_TEXT = {
  name: '방 밝기',
  tip: '밤이 되면 방이 어두워지고 조명 가구에 불이 켜집니다. 방에 놓인 조명 가구를 누르면 이 방 불의 밝기를 정할 수 있습니다. 끝까지 올리면 밤에도 낮만큼 밝고, 내리면 어둑하게 지냅니다. 낮에는 창으로 햇살이 들어옵니다. 손님도 집주인이 정한 밝기로 봅니다. 조명 가구가 없는 방은 밤에 어둑한 정도까지만 밝습니다.',
  pop: '밤에 이 방에 켜 둘 불의 밝기입니다. 끝까지 올리면 밤에도 낮만큼 밝고, 내리면 어둑하게 지냅니다. 손님도 이 밝기로 봅니다.',
  pct: v => v >= 95 ? '낮처럼' : v >= 60 ? '환하게' : v >= 30 ? '은은하게' : v > 0 ? '어둑하게' : '불 끔',
  yardName: '마당 불빛',
  yardTip: '마당에 놓은 등롱·석등 같은 조명 가구를 누르면 밤에 마당을 비출 불빛의 세기를 정할 수 있습니다. 올릴수록 마당 전체도 밝아집니다. 끄면 등불이 꺼진 채로 지냅니다. 손님도 집주인이 정한 세기로 봅니다.',
  yardPop: '밤에 마당 조명 가구가 비출 불빛의 세기입니다. 올리면 불빛이 더 넓고 환하게 퍼지고 마당 전체도 함께 밝아지며, 끄면 등불이 꺼지고 마당이 조금 더 어두워집니다. 손님도 이 세기로 봅니다.',
  yardPct: v => v >= 95 ? '아주 환하게' : v >= 60 ? '환하게' : v >= 30 ? '은은하게' : v > 0 ? '희미하게' : '불 끔',
};
export const STORE_KINDS = [['all', '전체'], ['both', '공용', '별채·마당·배 객실 가운데 두 곳 넘게 놓을 수 있는 가구'], ['in', '실내', '별채 방 안에만 놓는 가구'], ['cabin', '객실', '배 객실에만 놓는 가구'], ['yard', '마당', '마당에만 놓는 가구']];
export const storeKindOf = t => t?.ship_only ? 'cabin' : t?.yard === 'only' ? 'yard' : (t?.cabin || t?.yard) ? 'both' : 'in';
export const FURN_KINDS = [['all', '전체'], ['seat', '좌석'], ['bed', '침구'], ['store', '수납'], ['light', '조명'], ['screen', '가림'], ['home', '살림'], ['deco', '꾸밈'], ['pet', '동무'], ['draw', '직접 그림'], ['rug', '깔개'], ['wall', '벽걸이'], ['paper', '벽지'], ['ground', '바닥재'], ['yard', '마당']];
const FURN_CAT = { '좌석·탁자': 'seat', '침구': 'bed', '함께 쓰는 자리': 'bed', '수납': 'store', '조명': 'light', '화로': 'light', '병풍': 'screen', '칸막이': 'screen', '부엌': 'home', '빨래·청소': 'home', '동무 가구': 'pet', '어항': 'pet', '직접 그림': 'draw' };
export const furnKindOf = t => t?.cat === '직접 그림' ? 'draw' : t?.yard === 'only' ? 'yard' : t?.kind === 'rug' || t?.kind === 'wall' || t?.kind === 'paper' || t?.kind === 'ground' ? t.kind : FURN_CAT[t?.cat] || (t?.pet ? 'pet' : 'deco');
export const YARD = {
  name: '마당',
  help: '마당은 지붕 없는 바깥 칸입니다. 벽 장식은 걸 수 없고, 담장과 마당 땅을 고르고 마당 가구·동무 가구·밖에 둘 수 있는 일부 가구를 놓습니다. 하늘과 빛깔은 별채가 자리한 곳의 시간대와 날씨를 따릅니다.',
  noWall: '마당에는 벽 장식을 걸 수 없습니다.',
  onlyTip: '별채 마당에만 놓을 수 있습니다. 방 안에는 놓지 못합니다.',
  alsoTip: '방 안에도, 별채 마당에도 놓을 수 있습니다.',
  fence: '담장', ground: '마당 땅',
  onlyYard: name => `${name}은(는) 마당에만 놓을 수 있습니다.`,
  notYard: name => `${name}은(는) 마당에 놓을 수 없습니다.`,
  room: YD.room ?? 3,
};
const VG = GD.village || { villages: [], kinds: {}, natures: {}, jobs: {}, slots: [], groups: {}, group_of: {}, act_names: {}, aff: { stages: [0, 50, 150, 300], talk: 8, gift: 10, liked: 18, ask: 12 }, day_div: 10, share_min: 0.01 };
export const VILLAGE = {
  ...VG,
  title: '마을 되살리기',
  tile: '주민의 집',
  stageNames: ['빈 마을', '굴뚝 연기', '처마 등', '오가는 사람', '물·깃발'],
  stageName: n => VILLAGE.stageNames[n] || `${n}단계`,
  affNames: ['처음 본 사이', '낯이 익은 사이', '가까운 이웃', '오랜 벗'],
  affName: s => VILLAGE.affNames[s] || '',
  village: k => (VG.villages || []).find(v => v.key === k),
  kindName: k => VG.kinds?.[k]?.name || k,
  natureName: k => VG.natures?.[k] || k,
  jobName: k => VG.jobs?.[k]?.name || k,
  actName: s => VG.act_names?.[s] || s,
  groupName: g => VG.groups?.[VG.group_of?.[g] || g] || '',
  tip: () => `건넛누리의 빈 마을 넷에 주민의 집을 한 채씩 함께 짓습니다. 한 번에 한 채만 지으며, 집 재료·살림·손 보태기·뱃짐 칸이 모두 차면 주민이 이사 옵니다. 칸마다 한 사람이 하루에 보탤 수 있는 몫은 그 칸 목표의 1/${VG.day_div || 10}입니다. 목표의 ${Math.round((VG.share_min || 0.01) * 100)}% 넘게 보탠 사람에게는 주민이 이사 편지를 보냅니다(마을 편지는 하루에 한 통 「○○ 마을 소식」으로 묶여 옵니다). 마을이 아직 열리지 않았으면 본부 정청에서 뱃짐 칸만 보탤 수 있습니다.`,
  folkTip: () => `이사 온 주민과 하루에 한 사람씩 이야기하고(친밀도 +${VG.aff?.talk}), 선물하고(+${VG.aff?.gift}, 주민 일솜씨로 만든 물건이면 +${VG.aff?.liked}), 부탁을 들어줄 수 있습니다(+${VG.aff?.ask}). 친밀도 ${(VG.aff?.stages || []).slice(1).join('·')}마다 사이가 가까워지고, 오랜 벗이 되면 편지가 옵니다. 마을이 가득 차면 가장 오래 산 주민이 떠나며, 오랜 벗에게는 작별 편지를 남깁니다.`,
  handTip: '손 보태기 칸은 이 집 짓기가 시작된 뒤 그 지역에서 한 탐색·토벌·채집·낚시를 셉니다. 「알리기」를 누르면 그동안 한 만큼(하루 몫까지) 칸에 더합니다.',
  shipTip: '뱃짐은 본부 정청에서도 보탤 수 있습니다.',
  share: p => `내 몫 ${p}%`,
  givers: n => `보탠 조사원 ${n}명`,
  todayLine: (t, c) => `오늘 ${t}/${c}`,
  dayUsed: n => `오늘은 ${n}과(와) 이미 어울렸습니다. 주민과는 하루에 한 사람씩 어울립니다.`,
  farFolk: '이 마을에 와 있어야 주민과 어울릴 수 있습니다.',
  closed: '아직 열리지 않은 마을입니다.',
  askLine: a => `부탁 · ${a.name} ${a.n}개`,
  likeTag: '좋아함',
  likeHead: (f, k) => `좋아하는 것: ${f ? `${f}(으)로 만든 물건` : '—'} · 좋아하는 물건이면 친밀도 +${VG.aff?.liked}, 그 밖은 +${VG.aff?.gift}${k ? ` · 가방에 ${k}가지` : ''}`,
  mapLine: (stage, max, cur) => `마을 ${stage}/${max}단계${cur ? ` · 지금 ${cur}의 집을 짓는 중` : ''}`,
  fieldTip: b => b?.hq ? `지금 ${b.cur?.name || '주민'}의 집을 짓는 중 · 정청에서는 뱃짐만 보탭니다` : `${b?.name} ${b?.stage}/${b?.stages}단계 · 주민 ${b?.n || 0}명${b?.cur ? ` · ${b.cur.name}의 집 ${b.cur.pct}%` : ''}`,
};

export const BAD_TIP = {
  fade: (n, cap) => `바램 ${n}/${cap} — 흰 가루를 맞을 때마다 한 겹씩 쌓이고, ${cap}겹이면 한 라운드 꼼짝 못 합니다.`,
  stun: '꼼짝 못 함 — 이번 라운드에는 움직이지도 행동하지도 못합니다.',
  bound: '먹에 묶임 — 발이 묶여 이번 라운드에는 칸을 옮길 수 없습니다.',
  nameless: '이름 잃음 — 동료가 이름을 불러 줘야 돌아옵니다.',
  blur: '이름 흐림 — 공격이 절반만 들어갑니다. 누구든 이름을 불러 주면 풀립니다.',
  chain: '사슬에 감김 — 누구든 「사슬 끊기」로 풀어 줘야 합니다.'
};
export const ROTATE = { tip: '화면 가로·세로 바꾸기', fail: '이 기기에서는 게임이 화면을 돌릴 수 없습니다. 화면 회전 잠금을 풀고 폰을 돌려 주세요.' };
export const LOG_JUMP = '최신 기록으로';
export const COL_TIP = '끌어서 칸 너비 바꾸기';
export const SWAP_TIP = '파티 칸과 피해 기록판 자리 바꾸기';
export const EDGE_TIP = '끌어서 위·아래 여백 바꾸기 (두 번 누르면 처음대로)';

export const MEM_ORDER = { title: '파티원 정렬', note: '나는 늘 맨 위입니다. 위·아래로 옮기면 싸움 화면 명단과 파티원 고르기 키(F1~F8) 차례가 그대로 바뀝니다. 이 기기에 저장됩니다.', meFixed: '나 · 늘 맨 위', reset: '직업 순서대로', noParty: '함께 있는 파티원이 없습니다. 파티를 맺은 뒤 정할 수 있습니다.', lobby: '파티원 정렬' };
export const LOOK_TXT = {
  accPos: '장신구 위치',
  accPosTip: `직접 그린 얼굴·머리에 맞춰 장신구를 위아래·좌우로 ${GD.accMove?.move ?? 3}칸까지 옮깁니다. 방향 단추나 키보드 방향키를 쓰거나, 큰 그림을 눌러 끌어도 됩니다. 「제자리」는 처음 자리로 되돌립니다. 크기는 그대로이고, 장신구를 바꾸면 제자리로 돌아갑니다. 「이 모습으로」를 눌러야 남습니다.`,
};

const PT = GD.accMove?.trade || { from: 'hair_pattern', n: 5, to: 'furn_pattern' };
export const EXG_USE = { on: '활성', off: '비활성', aria: '원정에서 쓸지 정하기', tip: '활성이면 2시간 이상 원정을 끝까지 다녀왔을 때 가방에 든 원정 장신구를 저절로 씁니다. 비활성으로 두면 이 갈래(노리개·호신부·탈)는 원정에서 쓰지 않고 남겨 둡니다. 원정 중에 바꿔도 돌아올 때의 설정을 따릅니다.', done: (n, on) => on ? `${n}: 활성 — 원정에서 씁니다.` : `${n}: 비활성 — 원정에서 쓰지 않고 남겨 둡니다.` };
export const PATTERN_TRADE = { ...PT, label: '가구 도안으로 바꾸기', tip: `빈 도안 조각 ${PT.n}장을 가구 그리기 도안 한 장으로 바꿉니다`, here: '도안 바꾸기' };
export const PET_CLIMB = ['bird', 'sky', 'shadow', 'mirror', 'swarm', 'ghost'];

export const FIGHT_WIN = {
  names: { map: '맵', time: '남은 시간', hp: '보스 체력', band: '라운드·수법 예고', party: '파티', meter: '피해 기록', vit: '내 체력·기력', bar: '단축바', chat: '채팅·전투 기록', myfx: '내 효과', bossfx: '보스 효과', out: '자리 비움 알림', turn: '차례 · 순서', tools: '우물 도구' },
  sizes: { s: '작게', m: '보통', l: '크게' }, cols: { h: '가로', v: '세로' }, cells: n => `${n}칸`, one: '이 조각만 처음 자리로',
  bg: '바탕', center: '가운데로', prevHelp: '조각을 끌어 옮기고, 눌러서 고른 조각의 크기·바탕을 위 단추로 바꾸세요. 바로 저장됩니다. 마지막으로 싸운 화면의 실제 자리를 보여 주며(한 번도 싸우지 않았으면 어림), 싸움 중에도 머리줄 「배치」로 고칠 수 있습니다(폭 1100px 이상 PC).', ex: { gw: '깊은 판 · 맵 보스', shadow: '그림자', neol: '너울' }, exGuess: '이 싸움 화면을 아직 열지 않아 어림으로 보여 줍니다.', ghost: '예시', ghostBody: { time: '<span class="fw-gt">남은 시간 · 14분 53초</span><small>그림자·너울</small>', out: '<b>토벌 자리를 비웠습니다</b><small>자리를 비웠을 때만 · 그림자·너울</small>', myfx: '<span class="fw-gchips"><i></i><i></i><i></i></span><small>내게 걸린 효과</small>', bossfx: '<span class="fw-gchips"><i></i><i></i></span><small>보스에게 걸린 효과</small>', turn: '<span class="fw-gt">내 차례입니다 · 20초</span><small>차례와 순서 · 파티 토벌·우물·비장고</small>', tools: '<span class="fw-gtools">' + '<i>도구</i>'.repeat(8) + '</span><small>우물 도구(최대 8) · 깊은 우물에서만</small>' }, setHelp: '예시 화면에서 조각과 맵을 끌어 놓으면 모든 싸움 화면에 같은 배치가 쓰입니다. 싸움 중에도 머리줄 「배치」로 고칠 수 있습니다.', setOpen: '싸움 화면 배치하기', setPc: '폭 1100px 이상 PC 화면에서 쓸 수 있습니다.', resetDone: '싸움 화면 배치를 처음으로 되돌렸습니다.', editing: '배치 중', grip: '잡아 끌면 이 칸을 옮깁니다.', pick: '조각 고르기', prevKind: '미리보기', rows: n => n === 1 ? '한 줄' : n === 2 ? '두 줄' : '세 줄', prevPick: '조각을 눌러 고르면 여기에 크기·바탕 단추가 나옵니다.', onMap: '판 위에', mapTip: '맵 바로 위에 맵 너비로 붙입니다.', map: '판 크기',
  edit: '배치', tip: '싸움 화면 조각을 끌어 옮기고 크기를 고릅니다(이 설정은 계정에 저장됩니다).',
  hint: '조각이나 맵을 잡아 끌어 옮기세요. 이 안내 칸도 잡아 옮길 수 있습니다. 배치하는 동안에는 눌러도 싸움 행동이 나가지 않습니다. 가장자리·맵·다른 조각에 가까이 가면 붙습니다.',
  done: '다 됐어요 · 고정', reset: '처음 배치로',
};
