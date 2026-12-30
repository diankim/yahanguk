import { fightWin, unFightWin, fightWinLate, mapRoom, mapZoom, mapFloor } from './fightwin.js';
import { JOB_PATHS } from '../jobicon.js';
import { setFightLog } from '../chat.js';
import { esc, icon, fmt, nameOf, JOBS, brief, $, $$, emit, loadCharacter, openLayer, spOf, scrollAfterModal, ask, store, userScrolledSince } from '../core.js';
import { itemDesc, catItem, catalogList, load } from './common.js';
import { USABLE, fxHtml } from './item.js';
import { baseOf, isHq, haveOf } from '../hq.js';
import { GAMEDATA as GD } from '../gamedata.js';
import { weakNote } from './battle.js';
import { SEA_BOSS, BOT, LV_SYNC, NEOL, ROTATE, LOG_JUMP, COL_TIP, SWAP_TIP, EDGE_TIP, MEM_ORDER } from '../rules.js';
import { partyOrder, memberOrder, setMemberOrder } from '../partyorder.js';
const SURE = GD.coopRules?.sure_crit || 2;
const SP_MAX = GD.spear?.max ?? 5, SP_NAME = GD.spear?.name || '창끝 기세';
export const isSpear = () => store.character?.job_key === 'spearman';
const spK = n => Math.max(0, Math.min(SP_MAX, Math.floor(Number(n) || 0)));
const spSegs = k => Array.from({ length: SP_MAX }, (_, i) => `<circle class="${i < k ? 'on' : ''}" cx="22" cy="22" r="19.6" pathLength="${SP_MAX * 10}" stroke-dasharray="8 ${SP_MAX * 10 - 8}" stroke-dashoffset="${-i * 10 - 1}"/>`).join('');
export const spearTitle = n => `${SP_NAME} ${spK(n)}/${SP_MAX} · 연달아 공격할수록 쌓이고, 방어·버티기·물품을 고르면 한 겹씩 줄어듭니다`;
export const spearRing = (n, inner) => `<span class="sp-ring" data-sp="${spK(n)}"><svg viewBox="0 0 44 44" aria-hidden="true"><g transform="rotate(-90 22 22)">${spSegs(spK(n))}</g></svg><span class="sp-in">${inner}</span></span>`;
export const spearInner = (label, n, big = false) => `${big ? icon('sword', 13) : ''}<b>${esc(label)}</b><small class="sp-n">${big ? '기세 ' : ''}${spK(n)}/${SP_MAX}</small>`;
export function spearSet(btn, n) {
  if (!btn) return;
  const k = spK(n), r = btn.querySelector('.sp-ring'); if (!r || r.dataset.sp === String(k)) return;
  r.dataset.sp = String(k); btn.title = spearTitle(k);
  r.querySelectorAll('circle').forEach((c, i) => c.classList.toggle('on', i < k));
  const t = r.querySelector('.sp-n'); if (t) t.textContent = t.textContent.replace(/\d+\/\d+/, `${k}/${SP_MAX}`);
}

const DEV = GD.jobDevice || {};
export const devJob = j => j === 'monk' || j === 'gunner';
export const devMax = j => Number(DEV[j]?.max ?? 3);
export const devCount = (j, f) => Math.max(0, Math.min(devMax(j), Math.floor(Number(j === 'monk' ? f?.gale?.n : j === 'gunner' ? f?.load : 0) || 0)));
const devSegs = (k, mx) => Array.from({ length: mx }, (_, i) => `<circle class="${i < k ? 'on' : ''}" cx="22" cy="22" r="19.6" pathLength="${mx * 10}" stroke-dasharray="${mx * 10 / mx - 2} ${mx * 10 - (mx * 10 / mx - 2)}" stroke-dashoffset="${-i * 10 - 1}"/>`).join('');
export const devTitle = (j, n) => j === 'monk' ? `${DEV.monk?.name || '질풍걸음'} ${n}/${devMax(j)} · 공격할 때마다 한 겹, 겹마다 다음 행동이 ${DEV.monk?.per ?? 10}% 빨라집니다(세 겹이면 ${Math.round((DEV.monk?.gap_min ?? 0.7) * 1000) / 1000}초). 공격 말고 다른 행동을 ${DEV.monk?.drop_after ?? 2}번 잇달아 고르면 겹이 모두 사라집니다(한 번은 그대로, 칸 옮기기는 세지 않음)`
  : `${DEV.gunner?.name || '장전'} ${n}/${devMax(j)} · 공격이 아닌 행동마다 한 발, 다음 공격이 한 발마다 ×${DEV.gunner?.per_x ?? 0.5} 더 · 기운 끊는 힘 +${DEV.gunner?.brk ?? 30}%`;
export const devRing = (j, n, inner) => { const mx = devMax(j), k = Math.min(mx, n); return `<span class="sp-ring dv-ring jb-${j}" data-sp="${k}" data-full="${k >= mx ? 1 : 0}"><svg viewBox="0 0 44 44" aria-hidden="true"><g transform="rotate(-90 22 22)">${devSegs(k, mx)}</g></svg><span class="sp-in">${inner}</span></span>`; };
export const devInner = (j, label, n, big = false) => `${big ? icon(j === 'monk' ? 'wind' : 'crosshair', 13) : ''}<b>${esc(label)}</b><small class="sp-n">${big ? (j === 'monk' ? '질풍 ' : '장전 ') : ''}${n}/${devMax(j)}</small>`;
export function devSet(btn, j, f) {
  if (!btn || !devJob(j)) return;
  const k = devCount(j, f), r = btn.querySelector('.dv-ring'); if (!r || r.dataset.sp === String(k)) return;
  r.dataset.sp = String(k); r.dataset.full = k >= devMax(j) ? '1' : '0'; btn.title = devTitle(j, k);
  r.querySelectorAll('circle').forEach((c, i) => c.classList.toggle('on', i < k));
  const t = r.querySelector('.sp-n'); if (t) t.textContent = t.textContent.replace(/\d+\/\d+/, `${k}/${devMax(j)}`);
}
export const inkOf = (fx, uid) => Number(fx?.ink?.[uid]?.n || 0);
export const yogiReady = sp => Number(sp) >= Number(DEV.banyo?.hit_need ?? 30);

export const FX_NAME = { stifle: '숨 막힘', ward: '결계', might: '기세', crit: '약점', crit_next: '급소', critnext: '급소', evade: '피할 길', shield: '보호막', cover: '보호받음', gward: '진언', taunt: '철벽', guard: '방어', bound: '사슬',
  expose: '약점 드러남', stagger: '휘청임', smoke: '연막', break: '퇴마 결계', block: '손길 묶임', brand: '검은 낙인', grip: '그림자 손아귀', ink: '묵흔', pet_fetch: '물어 와', pet_x2: '한 몸 사냥', nw: '고임 무게', dry: '마름', stiff: '굳음', nopen: '물길 트임', weight: '고임 무게', ebb: '되밀린 물' , gale: '질풍', load: '장전', rgn: '지속 회복', yogi: '요기 막이', yogi_w: '요기 토해 내기', dv_block: '점괘 막이' };
export const FX_ICON = { stifle: 'chain', ward: 'ward', might: 'bolt', crit: 'crosshair', crit_next: 'vital', critnext: 'vital', evade: 'dodge', shield: 'bubble', cover: 'hand', gward: 'talisman', taunt: 'star', guard: 'shield', bound: 'chain',
  expose: 'crosshair', stagger: 'spiral', smoke: 'fog', break: 'ward', block: 'hand', brand: 'target', grip: 'hand', ink: 'drop', pet_fetch: 'heart', pet_x2: 'heart', nw: 'target', dry: 'flame', stiff: 'chain', nopen: 'spiral', weight: 'target', ebb: 'wind', gale: 'wind', load: 'crosshair', rgn: 'heart', yogi: 'shield', yogi_w: 'shield', dv_block: 'ward' };
export const FX_TIP = { stifle: '천형수에게 뱉어져 숨이 막혔다 — 주는 피해가 줄어든다(2라운드).', ward: '받는 피해가 줄어든다(정해진 횟수 동안).', might: '주는 피해가 늘어난다(정해진 횟수 동안).', crit: '치명타가 더 잘 터진다.', crit_next: `다음 공격이 반드시 치명타로 들어가고, 치명타 피해가 ${SURE}배가 된다.`, critnext: `다음 공격이 반드시 치명타로 들어가고, 치명타 피해가 ${SURE}배가 된다.`,
  evade: '요괴의 공격을 피할 확률이 오른다.', shield: '받는 피해를 먼저 막아 주는 보호막.', cover: '잠깐 동안 동료가 대신 맞아 준다.', gward: '다음에 받는 공격 한 번의 피해를 절반으로 줄이고 정신을 지킨다.',
  taunt: '요괴의 눈길을 끌어 대신 맞고, 받는 피해가 줄어든다.', guard: '방어 태세 — 다음 공격의 피해가 줄어든다.', bound: '사슬에 묶여 다음 공격의 피해가 절반이 된다.',
  expose: '요괴가 받는 피해가 늘어난다.', stagger: '요괴가 휘청여 반격하지 못한다.', smoke: '연막 속에서 요괴의 공격이 빗나갈 수 있다.', break: '다음 광역·기운 터뜨림의 피해가 줄어든다.', block: '손길이 묶여 반격하지 못한다.', brand: '곧 검은 낙인이 내리꽂힌다. 그때 이목이 가장 높은 이가 받는다 — 방패는 방어하고, 나머지는 끌어오지 말 것.', grip: '그림자 손아귀에 잡혀 2초마다 체력이 깎이고 공격이 절반이 된다. 대신 막기·철벽 수호·꺾이지 않는 몸·해독 침으로 떼어 낸다.', ink: '묵흔이 번져 2초마다 체력이 조금 깎인다. 회복을 받으면 바로 지워진다.', pet_fetch: '이번 공격에 동무가 함께 달려들어 동무 공격이 두 배가 된다.', pet_x2: '동무 공격이 두 배가 된다(정해진 횟수 동안).', spch: '연달아 공격할수록 주는 피해가 겹마다 늘어난다. 방어·버티기·물품·움직이기를 하면 끊긴다.', nw: '곧 고인 물이 이 사람에게 떨어진다. 곁의 동료가 방어를 고르면 함께 나눠 진다 — 혼자 받으면 크게 다친다.', dry: '몸이 마르는 중 — 체력을 거의 가득 채워야 풀린다. 못 풀면 굳어 주는 피해가 줄어든다.', stiff: NEOL.stiffTip, nopen: '고임 심이 트여 잠깐 동안 너울이 받는 피해가 늘었다.' , gale: '질풍걸음 — 겹마다 다음 행동이 빨라진다. 공격 말고 다른 행동을 고르면 사라진다.', load: '장전 — 다음 공격이 장전한 발을 모두 몰아 쏜다.', rgn: '지속 회복 — 차례마다 체력이 조금씩 찬다.', yogi: '요기 실은 한 방 뒤 — 처음 받는 한 대의 피해가 줄어든다.', yogi_w: '요기를 토해 낸 뒤 — 받는 피해가 줄어든다.', dv_block: '점괘 막이 — 새 흉한 상태 한 번을 막는다.' };
export const SKILL_ICON = { art_mend: 'vital', art_supply: 'crosshair', art_shield: 'dodge', art_array: 'bolt', an_share: 'eye', an_point: 'vital', an_break: 'hourglass', an_command: 'bolt',
  exo_cover: 'hand', exo_mantra: 'talisman', exo_barrier: 'ward', exo_guardian: 'star', med_aid: 'heart', med_needle: 'needle', med_revive: 'refresh', med_pulse: 'heart',
  sc_mark: 'crosshair', sc_path: 'dodge', sc_smoke: 'fog', sc_signal: 'flag', seal_ward: 'ward', seal_might: 'bolt', seal_chain: 'chain', seal_bagua: 'shield',
  tm_fetch: 'heart', tm_guard: 'hand', tm_herd: 'spiral', tm_pack: 'bolt' };

const BAD = new Set(['bound', 'brand', 'grip', 'ink', 'nw', 'dry', 'stiff']);
const FX_KIND = { ward: 'gd', guard: 'gd', gward: 'gd', taunt: 'gd', cover: 'gd', break: 'gd', evade: 'gd', smoke: 'gd', block: 'gd',
  shield: 'hl', pet_fetch: 'hl',
  might: 'at', crit: 'at', crit_next: 'at', critnext: 'at', expose: 'at', pet_x2: 'at', nopen: 'at', stagger: 'at',
  brand: 'db', grip: 'db', ink: 'db', dry: 'db', nw: 'db', weight: 'db', ebb: 'db', bound: 'cs', stiff: 'cs' };
const kindOf = k => `fxk-${FX_KIND[k] || 'nt'}`;
const tipOf = k => `${FX_NAME[k]} — ${FX_TIP[k] || ''}`;
export const fxKeys = keys => (keys || []).filter(k => FX_NAME[k]);
export const fxIcons = keys => fxKeys(keys).map(k => fxTile(k, 'sm')).join('');
export const fxTile = (k, sz = '') => `<i class="fx-tile ${sz} ${kindOf(k)} ${BAD.has(k) ? 'bad' : 'gd'}" data-tip="${esc(tipOf(k))}" aria-label="${esc(FX_NAME[k])}">${icon(FX_ICON[k] || 'spark', sz ? 11 : 14)}</i>`;
export const fxChip = (k, kind = 'ok') => `<span class="chip fx-chip ${kindOf(k)} ${BAD.has(k) ? 'bad' : kind}" data-tip="${esc(tipOf(k))}">${icon(FX_ICON[k] || 'spark', 12)}<span class="fx-nm">${esc(FX_NAME[k])}</span></span>`;
export const fxChips = keys => fxKeys(keys).sort((a, b) => BAD.has(b) - BAD.has(a)).map(k => fxTile(k)).join('');

export { bindTips, hideTip } from '../tips.js';

export const jobName = j => JOBS[j]?.name || nameOf(j);
const hpBar = (hp, label = hp, big = false) => { const p = Math.max(0, Math.min(100, Number(hp) || 0)); return `<span class="bar mem-hp ${big ? 'big' : ''} ${hp < 35 ? 'low' : ''}" style="--p:${p}%"><span style="width:${p}%"></span><em>${label}</em></span>`; };
let pressing = false;
const later = new Set();
const release = () => {
  if (!pressing) return;
  pressing = false;
  const fs = [...later]; later.clear();
  if (fs.length) setTimeout(() => fs.forEach(f => f()), 0);
};
document.addEventListener('pointerdown', e => { if (e.button === 0 && e.target.closest?.('.raid-wrap, .fx-press')) pressing = true; }, true);
document.addEventListener('pointerup', release, true);
document.addEventListener('pointercancel', release, true);
export function drawLater(fn) {
  if (!pressing) return false;
  later.add(fn);
  return true;
}
const MEM_MARK = { brand: '낙인', grip: '손아귀', nw: '무게', dry: '마름' };
export const byRole = (list, meId) => { const o = partyOrder(), mo = memberOrder(), r = m => { const k = mo.indexOf(m.id); if (k >= 0) return k; const i = o.indexOf(m.job); return 1000 + (i < 0 ? o.length : i); }, mine = m => (m.me || (meId && m.id === meId)) ? 0 : 1;
  return (list || []).map((m, i) => [m, i]).sort(([a, i], [b, k]) => mine(a) - mine(b) || r(a) - r(b) || i - k).map(([m]) => m); };
function memOrderPop(list, meId, onDone) {
  const me = list.find(m => m.me || (meId && m.id === meId)), rest = byRole(list, meId).filter(m => m !== me);
  const rows = () => `${me ? `<li class="mo-row me jb-${esc(me.job || '')}"><span class="mo-n"><b>1</b>${esc(me.name)}<small class="muted">${esc(MEM_ORDER.meFixed)}</small></span></li>` : ''}${rest.map((m, i) => `<li class="mo-row jb-${esc(m.job || '')}"><span class="mo-n"><b>${i + (me ? 2 : 1)}</b>${esc(m.name)}<small class="muted">${esc(jobName(m.job))}</small></span><span class="mo-btns"><button type="button" class="btn small ghost" data-mo-up="${i}" ${i ? '' : 'disabled'} aria-label="위로">${icon('up', 14)}</button><button type="button" class="btn small ghost" data-mo-dn="${i}" ${i < rest.length - 1 ? '' : 'disabled'} aria-label="아래로">${icon('down', 14)}</button></span></li>`).join('')}`;
  const layer = openLayer({ title: MEM_ORDER.title, body: `<p class="muted small">${esc(MEM_ORDER.note)}</p><ol class="mo-list">${rows()}</ol><div class="row-btns"><button type="button" class="btn small ghost" data-mo-reset>${esc(MEM_ORDER.reset)}</button></div>` });
  const redraw = () => { const ol = layer.querySelector('.mo-list'); if (ol) ol.innerHTML = rows(); onDone?.(); };
  layer.addEventListener('click', e => {
    const u = e.target.closest('[data-mo-up]'), d = e.target.closest('[data-mo-dn]'), z = e.target.closest('[data-mo-reset]');
    if (u) { const i = +u.dataset.moUp; [rest[i - 1], rest[i]] = [rest[i], rest[i - 1]]; setMemberOrder(rest.map(m => m.id)); redraw(); }
    else if (d) { const i = +d.dataset.moDn; [rest[i + 1], rest[i]] = [rest[i], rest[i + 1]]; setMemberOrder(rest.map(m => m.id)); redraw(); }
    else if (z) { setMemberOrder([], rest.map(m => m.id)); const o = partyOrder(), jr = m => { const k = o.indexOf(m.job); return k < 0 ? o.length : k; }; rest.sort((a, b) => jr(a) - jr(b)); redraw(); }
  });
  return layer;
}
const memName = b => { const nm = b?.querySelector('.mem-top b'); if (!nm) return ''; const t = [...nm.childNodes].filter(n => n.nodeType === 3).map(n => n.textContent).join('').trim(); return t || nm.textContent.trim(); };
const domMembers = root => $$('.raid-mem > li', root).map(li => { const b = li.querySelector('.mem-pick'); return b && { id: b.dataset.pick, name: memName(b), job: ([...li.classList].find(c => c.startsWith('jb-')) || '').slice(3), me: li.classList.contains('me'), li }; }).filter(Boolean);
function reorderDom(root) {
  const ul = root.querySelector('.raid-mem'); if (!ul) return;
  byRole(domMembers(root)).forEach(m => ul.append(m.li));
}
function orderGear(root) {
  const ul = root?.querySelector('.raid-members > .panel-body > .raid-mem'); if (!ul || ul.nextElementSibling?.classList.contains('mo-anchor')) return;
  ul.insertAdjacentHTML('afterend', `<div class="mo-anchor"><button type="button" class="mo-gear" title="${esc(MEM_ORDER.title)}" aria-label="${esc(MEM_ORDER.title)}">${icon('gear', 15)}</button></div>`);
  ul.nextElementSibling.querySelector('.mo-gear').onclick = () => openFightOrder(root);
}
export function openFightOrder(root) { const list = domMembers(root); if (list.length) memOrderPop(list, null, () => reorderDom(root)); return list.length > 0; }
export async function openMemberOrder() {
  const p = await load('world_party_overview', undefined, { maxAge: 30000 }).catch(() => null), me = store.character?.owner_id;
  const list = (p?.members || []).map(m => ({ id: m.owner_id, name: m.character_name, job: m.job_key || m.job || '', me: m.owner_id === me }));
  if (list.length < 2) return false;
  memOrderPop(list, me); return true;
}
const ST_ICON = { 이김: ['crown', 'ok'], 끝: ['check', 'ok'], 쓰러짐: ['close', 'bad'], 달아남: ['dright', ''], 빠짐: ['logout', ''] };
const stateMark = st => !st ? '<span class="mem-st"></span>' : /^(골랐음|행동함|내 차례 끝)$/.test(st) ? `<span class="mem-st ok" title="${esc(st)}">${icon('check', 13)}</span>` : /^(고르는 중|기다림|차례 기다림)$/.test(st) ? `<span class="mem-st wait" title="${esc(st)}">${icon('hourglass', 12)}</span>` : /^(차례|내 차례)$/.test(st) ? `<span class="mem-st now" title="${esc(st)}">${icon('turn', 13)}</span>` : ST_ICON[st] ? `<span class="mem-st ${ST_ICON[st][1]}" title="${esc(st)}">${icon(ST_ICON[st][0], 13)}</span>` : `<span class="mem-st txt" title="${esc(st)}">${esc(st)}</span>`;
const BAD_SVG = {
  weak: '<path class="wk-g" d="M10 4.2c2.6 0 4.4 1.9 4.4 4.3v5.2l-1.5-1-1.4 1.1-1.5-1.1-1.5 1.1-1.4-1.1-1.5 1V8.5c0-2.4 1.8-4.3 4.4-4.3z"/><path class="wk-e" d="M7.6 9.2l1.4.6M12.4 9.2l-1.4.6"/><path class="wk-d" d="M3.5 15.5l13-11"/>',
  strong: '<path class="wk-g" d="M10 3.2c2.8 0 4.7 2 4.7 4.6v6.6l-1.6-1.2-1.5 1.3-1.6-1.3-1.6 1.3-1.5-1.3-1.6 1.2V7.8c0-2.6 1.9-4.6 4.7-4.6z"/><circle class="wk-x" cx="8.2" cy="8.4" r="1.1"/><circle class="wk-x" cx="11.8" cy="8.4" r="1.1"/><path class="wk-e" d="M8.6 11.4h2.8"/>',
  fade: '<circle class="wk-g" cx="10" cy="7" r="3"/><path class="wk-g" d="M4.5 16c.4-3.2 2.6-5 5.5-5s5.1 1.8 5.5 5"/><path class="wk-d" d="M3 3.5l14 13" stroke-dasharray="2 2"/>',
  stun: '<circle class="wk-g" cx="10" cy="12" r="3.6"/><path class="wk-e" d="M4.5 6.2l1.2-1.2M7 4.2l.4-1.5M10 3.6V2M13 4.2l-.4-1.5M15.5 6.2l-1.2-1.2"/><path class="wk-e" d="M8.2 11.2l1.2 1.2M11.8 11.2l-1.2 1.2"/>',
  bound: '<path class="wk-g" d="M10 3c2.3 3 3.8 5.2 3.8 7.2A3.8 3.8 0 0 1 6.2 10.2C6.2 8.2 7.7 6 10 3z"/><path class="wk-d" d="M3 13.5h14M3 16h14"/>',
  nameless: '<rect class="wk-g" x="3.5" y="6" width="13" height="8" rx="1.5"/><path class="wk-e" d="M6 10h8"/><path class="wk-d" d="M3.5 16.5l13-13"/>',
  chain: '<rect class="wk-g" x="3" y="7.5" width="7" height="5" rx="2.5"/><rect class="wk-g" x="10" y="7.5" width="7" height="5" rx="2.5"/>',
  blur: '<rect class="wk-g" x="3.5" y="6" width="13" height="8" rx="1.5" stroke-dasharray="2 1.5"/><path class="wk-e" d="M6 10h8" stroke-dasharray="1.5 1.5"/>'
};
export function badIcon(k, n, tip, hot = false) {
  if (!BAD_SVG[k]) return '';
  return `<i class="wk-ico wk-${k} ${hot ? 'hot' : ''}" data-tip="${esc(tip)}"><svg viewBox="0 0 20 20" aria-hidden="true"><rect class="wk-f" x="1" y="1" width="18" height="18" rx="3"/>${BAD_SVG[k]}</svg>${n ? `<b>${esc(String(n))}</b>` : ''}</i>`;
}
export function weakIcon(x, tip) {
  if (!x?.n) return '';
  return badIcon(x.strong ? 'strong' : 'weak', x.n > 1 ? x.n : '', tip, !!x.strong);
}
const ROT_SVG = '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="3" width="8" height="14" rx="1.6"/><path d="M11 14.5h2"/><path d="M3.5 13a8.5 8.5 0 0 0 7 8"/><path d="M8.6 21.6l2-.6-.7-2"/><path d="M20.5 11a8.5 8.5 0 0 0-3-6.2"/></svg>';
function rotBtn() {
  const h = document.querySelector('.view-host > .view-head h1'); if (!h || h.querySelector('.rot-btn')) return;
  if (!window.matchMedia('(hover: none)').matches) return;
  h.insertAdjacentHTML('afterbegin', `<button type="button" class="rot-btn" data-rot title="${ROTATE.tip}" aria-label="${ROTATE.tip}">${ROT_SVG}</button>`);
}
let rotBound = false;
function bindRot() {
  if (rotBound) return; rotBound = true;
  document.addEventListener('click', async e => {
    if (!e.target.closest('[data-rot]')) return;
    e.preventDefault();
    const o = screen.orientation, land = window.matchMedia('(orientation: landscape)').matches;
    try {
      if (!o?.lock) throw new Error('no');
      if (!document.fullscreenElement) await document.documentElement.requestFullscreen({ navigationUI: 'hide' });
      await o.lock(land ? 'portrait' : 'landscape');
    } catch {
      try { if (document.fullscreenElement) await document.exitFullscreen(); } catch { }
      const t = document.createElement('div'); t.className = 'rot-toast'; t.textContent = ROTATE.fail; document.body.appendChild(t); setTimeout(() => t.remove(), 3500);
    }
  });
}
export function memberLi(m, o = {}) {
  const mk = Object.keys(MEM_MARK).filter(k => (o.fx || []).includes(k));
  return `<li class="jb-${esc(m.job || '')} ${o.cls || ''} ${o.me ? 'me' : ''} ${o.tgt ? 'tgt' : ''} ${o.sel ? 'sel' : ''} ${o.out ? 'out' : ''} ${o.turn ? 'turn' : ''} ${mk.map(k => `mk-${k}`).join(' ')}">
    <button type="button" class="mem-pick" data-pick="${esc(m.id)}" title="${esc(o.title || `${m.name} · ${m.level ? `Lv${m.level} ` : ''}${jobName(m.job)}`)}">
      <span class="mem-top"><b>${o.pre || ''}${esc(m.name)}<span class="fx-icons">${o.tag || ''}${fxIcons((o.fx || []).filter(k => !MEM_MARK[k]))}</span></b></span>
      ${hpBar(o.hp ?? m.hp)}${stateMark(o.state)}<span class="fx-buffs">${fxIcons((o.fx || []).filter(k => !MEM_MARK[k] && !BAD.has(k)))}</span>
      <small class="mem-sub">${m.bot ? `${BOT.tag} · ` : ''}${o.sub ?? esc(jobName(m.job))}</small>${mk.length ? `<span class="mem-mark">${mk.map(k => `<em class="mm-${k}" title="${esc(FX_NAME[k])}">${MEM_MARK[k]}</em>`).join('')}</span>` : ''}</button></li>`;
}
export function memDetailHtml(m, o = {}) {
  const fx = fxKeys(o.fx);
  return `<div class="md-head"><b>${esc(m.name)}</b><span>${m.level ? `Lv${m.level} ` : ''}${esc(jobName(m.job))}</span><small>${esc(o.state || '')}</small>
      <button type="button" class="md-x" data-md-close aria-label="닫기">${icon('close', 14)}</button></div>
    ${hpBar(o.hp ?? m.hp, `체력 ${o.hp ?? m.hp} / 100`, true)}
    <div class="md-nums">${(o.nums || []).map(([k, v]) => `<span>${esc(k)} <b>${v}</b></span>`).join('')}</div>
    <div class="md-fx">${fx.length ? fx.map(k => fxChip(k)).join('') : '<small class="muted">걸린 효과 없음</small>'}</div>${o.extra || ''}`;
}
export function showMemDetail(box, m, o, onClose) {
  if (!box) return;
  if (!m) { box.hidden = true; box.innerHTML = ''; return; }
  box.hidden = false; box.className = `mem-detail jb-${m.job || ''}`;
  box.innerHTML = memDetailHtml(m, o);
  const x = box.querySelector('[data-md-close]'); if (x) x.onclick = onClose;
}
let popId = null, tapId = null, tapAt = 0, popEl = null, popBorn = 0;
function memPopClose() { popId = null; popEl?.remove(); popEl = null; }
if (typeof document !== 'undefined' && !window.__yhMemPop) {
  window.__yhMemPop = 1;
  document.addEventListener('pointerdown', () => { if (popEl && performance.now() - popBorn > 60) memPopClose(); }, true);
  document.addEventListener('click', e => {
    const b = e.target.closest('.raid-mem [data-pick]'); if (!b) return;
    const id = b.dataset.pick, t = performance.now();
    if (tapId === id && t - tapAt < 400) { popId = id; tapId = null; popBorn = t; } else { tapId = id; tapAt = t; }
  }, true);
  window.addEventListener('hashchange', memPopClose);
}
function memPop(list, opts) {
  const m = popId && (list || []).find(x => x.id === popId);
  if (!m) { if (popEl) memPopClose(); return; }
  if (!popEl) { popEl = document.createElement('div'); document.body.appendChild(popEl); }
  popEl.className = `mem-detail mem-pop jb-${m.job || ''}`;
  popEl.innerHTML = memDetailHtml(m, opts(m));
}
export function showSelected(box, list, sel, opts, onClose) {
  if (box) { box.hidden = true; box.innerHTML = ''; }
  memPop(list, opts);
  return null;
}
export const fightNums = m => [['준 피해', fmt.num(m.dmg || 0)], ['받은 피해', fmt.num(m.taken || 0)], ['회복', fmt.num(m.heal || 0)]];

export const ammoHtml = a => a ? `<div class="raid-ammo ${Number(a.n) > 0 ? (Number(a.n) <= 10 ? 'low' : '') : 'out'}" title="남은 ${esc(nameOf(a.id))} · 다 떨어지면 공격 피해가 절반으로 줄어듭니다"><span>${esc(nameOf(a.id))}</span><b>${fmt.num(a.n ?? 0)}</b></div>` : '';
export const ammoWarn = a => { if (a && !(Number(a.n) > 0)) weakNote('ammo'); };
export const vitHtml = (label, v, kind, low = false) => `<div class="raid-vit ${kind} ${low ? 'low' : ''}"><span>${esc(label)}</span><i class="bar"><i style="width:${Math.max(0, Math.min(100, Number(v) || 0))}%"></i><b>${fmt.num(v ?? 0)}</b></i></div>`;

const coopDur = k => Number(k.cdDur) || (Number(GD.coop?.find(x => x.id === k.id)?.cd) || 0) * 1000;
export const coopBtn = (k, data = '') => `<button type="button" class="coop-btn ${!k.unlocked ? 'locked' : ''} ${k.on ? 'on' : ''}" ${data} ${k.why ? 'data-lock="1" disabled' : ''} ${k.cdEnd > Date.now() && coopDur(k) > 0 ? `data-cd-end="${Math.round(k.cdEnd)}" data-cd-dur="${coopDur(k)}"` : ''} title="${esc(k.desc || '')}">
  <b>${icon(SKILL_ICON[k.id] || 'spark', 13)}<span class="cb-n">${esc(k.name)}</span></b><small>${esc(k.why || `${spOf()[0]} ${k.cost}`)}${k.target === 'ally' ? ' · 동료' : k.target === 'all' ? ' · 모두' : k.target === 'boss' ? ' · 요괴' : ''}</small></button>`;

export const isSpItem = k => { const f = catItem(baseOf(k))?.fx; return !!f && f.sp > 0 && !(f.hp > 0) && !(f.mn > 0); };
export const battleItems = () => (catalogList() || []).filter(i => !isHq(i.id) && i.fx && (i.fx.hp > 0 || i.fx.mn > 0 || i.fx.sp > 0)).map(i => i.id);
export const fxOf = k => fxHtml(String(USABLE[baseOf(k)] || '').split(' · ').filter(x => /^(체력|정신|영력|침식)|치료|풀기/.test(x.trim())).join(' · ') || brief(itemDesc(k)) || '');
export const itemListHtml = (ids, inv, on = '') => ids.length ? `<ul class="raid-item-list">${ids.map(k => `<li><button type="button" class="raid-item ${on === k ? 'on' : ''}" data-use="${esc(k)}" title="${esc(brief(itemDesc(k)) || '')}"><b>${esc(nameOf(k))}</b><span>×${fmt.num(inv[k] || 0)}</span><small>${fxOf(k)}</small></button></li>`).join('')}</ul>` : '<p class="muted small">가방에 없습니다.</p>';
export function itemGroups(list, inv) {
  const have = l => haveOf(l, inv);
  return [have(list.filter(k => !isSpItem(k))), have(list.filter(k => isSpItem(k)))];
}
export function itemSectionsHtml(list, inv, hpTitle = '체력·정신 회복') {
  const [hp, sp] = itemGroups(list, inv);
  return `<h3 class="raid-item-h">${esc(hpTitle)}</h3>${itemListHtml(hp, inv)}<h3 class="raid-item-h">${esc(spOf()[0])} 회복</h3>${itemListHtml(sp, inv)}`;
}
export function itemTray({ title, bodyId, fill }) {
  let layer = null;
  const refill = () => { const box = layer && $(`#${CSS.escape(bodyId)}`, layer); if (box) fill(box); };
  return {
    open() {
      if (layer?.isConnected) return;
      layer = openLayer({ title: typeof title === 'function' ? title() : title, body: `<div id="${bodyId}"></div>` });
      refill();
      if (!itemDesc('tonic')) load('world_inventory_snapshot').then(refill).catch(() => {});
    },
    refill,
    redraw() { if (layer?.isConnected) refill(); },
    close() { layer?.close?.(); layer = null; },
  };
}

export const resultBox = (ok, title, body = '', sub = '') => `<div class="raid-result ${ok ? 'ok' : 'bad'}"><b>${title}</b>${sub ? `<p class="rr-sub">${sub}</p>` : ''}
    ${body}</div>`;
export function showResult(root) {
  const box = root && $('.raid-result', root); if (!box || userScrolledSince(Date.now() - 1500)) return;
  const head = Math.max(56, ...[...document.querySelectorAll('header, aside.hud, .app-header')].filter(x => /sticky|fixed/.test(getComputedStyle(x).position) && x.getBoundingClientRect().top < 160 && x.getBoundingClientRect().bottom < innerHeight / 2).map(x => x.getBoundingClientRect().bottom));
  scrollAfterModal(Math.max(0, Math.round(window.scrollY + box.getBoundingClientRect().top - head - 8)), true);
}
export function soloAidHtml(dmg, guard, falls) {
  const pct = v => `${v > 0 ? '+' : '−'}${Math.abs(v)}%`, parts = [];
  if (Number(dmg)) parts.push(`주는 피해 ${pct(Number(dmg))}`);
  if (Number(guard)) parts.push(`받는 피해 ${pct(-Number(guard))}`);
  if (Number(falls)) parts.push(`쓰러짐 ${Number(falls) > 0 ? '+' : '−'}${Math.abs(Number(falls))}`);
  return parts.length ? `<span class="chip solo-aid hd-chip" data-tip="${esc(`혼자 도전할 때만 붙는 직업 보정 · ${parts.join(' · ')}`)}">혼자 보정</span>` : '';
}
export const syncHtml = lv => lv ? `<span class="chip solo-aid hd-chip" data-tip="${esc(LV_SYNC.tip(lv))}">${esc(LV_SYNC.line(lv))}</span>` : '';
export async function reloadCharacter() { try { await loadCharacter(); } catch {} }
export async function settleFight(name, before) { await reloadCharacter(); before?.(); emit('changed', { name }); }

export const untilText = (t, now = Date.now(), sec = false) => { const ms = new Date(t) - now; return ms > 0 ? (sec ? `${Math.ceil(ms / 1000)}초` : fmt.remain(ms)) : '곧'; };
let sweepRaf = 0, gapRoot = null, gapSel = '', gapUntil = 0, gapDur = 1;
const sweepP = (b, now) => { const own = b.dataset.cdEnd ? (Number(b.dataset.cdEnd) - now) / Number(b.dataset.cdDur || 1) : 0; return Math.max(0, Math.min(1, own > 0 ? own : gapSel && gapUntil > now && b.matches(gapSel) ? (gapUntil - now) / gapDur : 0)); };
const sweepSet = (b, p) => { b.classList.toggle('cd-sweep', p > 0); if (p > 0) b.style.setProperty('--p', p.toFixed(3)); };
function sweepStep() {
  sweepRaf = 0;
  const now = Date.now(); let more = false;
  const roots = new Set([...$$('.raid-wrap'), gapRoot].filter(r => r?.isConnected));
  for (const r of roots) {
    for (const b of $$(`[data-cd-end], .cd-sweep${gapSel ? `, ${gapSel}` : ''}`, r)) {
      if (b.classList.contains('hb-cell')) continue;
      const p = sweepP(b, now); sweepSet(b, p); if (p > 0) more = true;
    }
    for (const c of $$('.hb-cell', r)) { const p = c._real?.isConnected ? sweepP(c._real, now) : 0; sweepSet(c, p); if (p > 0) more = true; }
  }
  if (more) sweepRaf = requestAnimationFrame(sweepStep);
}
export function cdSweep(root, sel, until, dur) {
  if (sel) { gapRoot = root; gapSel = sel; gapUntil = until; gapDur = dur || 1; }
  if (!sweepRaf) sweepRaf = requestAnimationFrame(sweepStep);
}
export function tickUntil(root, now = Date.now(), sec = false) { $$('[data-until]', root).forEach(x => { x.textContent = untilText(x.dataset.until, now, sec || !!x.dataset.sec); }); }
export function serverClock() {
  let skew = 0;
  return { now: () => Date.now() + skew, sync(o) { if (o?.now) skew = new Date(o.now).getTime() - Date.now(); } };
}

export const mobileLog = () => window.matchMedia('(max-width: 640px)').matches;
export const forfeitVoteHtml = v => v ? `<p class="hint warn">${icon('flag', 14)}<span><b>${esc(v.by)}</b>의 포기 제안 · 동의 <b>${v.yes}/${v.need}</b> · <span data-until="${esc(v.until)}">${untilText(v.until)}</span> 남음${v.mine ? ' · 나는 동의함' : ''}</span></p>` : '';
export function askForfeit(what, solo, v) {
  return ask(solo ? `${what}을(를) 포기하면 지금 바로 실패로 끝납니다.\n보상은 없고, 실패한 것과 똑같이 셉니다.`
    : v ? `${v.by}의 포기 제안에 동의합니다.\n모두 동의하면 다 함께 물러나고 실패로 끝납니다(보상 없음).`
    : '함께 싸우는 동료들에게 포기를 제안합니다.\n60초 안에 모두 동의하면 다 함께 물러나고 실패로 끝납니다(보상 없음).\n한 사람이라도 반대하면 이어 갑니다.',
    { title: solo ? `${what}을(를) 포기합니까?` : '동료에게 포기를 제안합니까?', ok: solo ? '포기하고 나오기' : v ? '동의하기' : '포기 제안하기', cancel: '계속 싸우기', danger: true });
}
export const askForfeitVote = (what, v) => ask(`${v.by}이(가) ${what}을(를) 포기하자고 합니다.\n모두 동의하면 다 함께 물러나고 실패로 끝납니다(보상 없음).\n한 사람이라도 반대하면 이어 갑니다.\n지금 동의 ${v.yes}/${v.need} · ${untilText(v.until)} 안에 답해 주세요.`,
  { title: '포기 제안', ok: '동의하고 물러나기', cancel: '반대하고 계속 싸우기', danger: true });
export const newestFirst = (list, top) => top ? [...list].reverse() : list;
export const atLogEdge = (log, top) => top ? log.scrollTop < 24 : log.scrollHeight - log.scrollTop - log.clientHeight < 24;
export function keepLogScroll(root, top) {
  const find = () => $('.raid-log', root) || $('#chat-col .raid-log'), old = find(), edge = !old || atLogEdge(old, top), y = old?.scrollTop || 0;
  return () => { const log = find(); if (log) log.scrollTop = edge ? (top ? 0 : log.scrollHeight) : y; };
}
export const logRow = (cls, body, pre = '') => `<li class="${cls}">${pre}<span>${body}</span></li>`;
export function fitLog(log) {
  if (!log) return;
  if (!mobileLog()) { log.style.height = ''; return; }
  const vis = q => { const e = document.querySelector(q); return e && !e.hidden && getComputedStyle(e).display !== 'none' && e.getClientRects().length ? e.getBoundingClientRect().top : window.innerHeight; };
  const stop = Math.min(vis('.tabbar'), vis('#chat-fab'));
  const top = log.getBoundingClientRect().top, pad = 14;
  log.style.height = Math.max(92, Math.floor(stop - top - pad)) + 'px';
  const over = document.documentElement.scrollHeight - window.innerHeight;
  if (over > 0 && window.scrollY < 4) log.style.height = Math.max(92, log.offsetHeight - over) + 'px';
}

function hudFitMap(wrap) {
  const body = wrap.querySelector('.raid-boss > .panel-body'), duo = body?.querySelector('.mk-duo'); if (!duo) return;
  const map = duo.querySelector('.gg-map, .by-map, .hx-map, .sea-map, .mk-board'); const mr = map?.getBoundingClientRect(); if (!mr?.width) return;
  const ratio = mr.height / mr.width || 1, cs = getComputedStyle(body);
  const box = body.parentElement.clientHeight - parseFloat(cs.paddingTop) - parseFloat(cs.paddingBottom);
  const ds = getComputedStyle(duo), side = ds.display === 'flex' && ds.flexDirection === 'row', gap = parseFloat(side ? ds.columnGap : ds.rowGap) || 0;
  const peers = [...duo.children].filter(x => !x.contains(map) && getComputedStyle(x).position !== 'absolute');
  const others = [...body.children].filter(x => x !== duo && !x.contains(duo)).reduce((a, x) => a + x.getBoundingClientRect().height, 0)
    + (side ? 0 : peers.reduce((a, x) => a + x.getBoundingClientRect().height + gap, 0));
  const across = side ? peers.reduce((a, x) => a + x.getBoundingClientRect().width + gap, 0) : 0;
  const rest = map.parentElement === duo ? 0 : [...map.parentElement.children].filter(x => x !== map).reduce((a, x) => a + x.getBoundingClientRect().height, 0);
  const free = document.body.classList.contains('fight-free');
  const avail = free ? (mapFloor() || innerHeight) - duo.getBoundingClientRect().top - 24 : 0;
  const w = free ? Math.floor(Math.max(200, Math.min(innerWidth * 0.45, avail / ratio, 980)) * Math.min(1, mapZoom() / 1.15))
    : Math.floor(Math.max(180, Math.min(duo.clientWidth - across - 4, (box - others - rest - 12) / ratio, 980) * mapZoom()));
  duo.style.setProperty('--hudw', w + 'px');
}
export function hudClear() { document.body.classList.remove('fight-full'); setFightLog(null); document.querySelectorAll('#chat-col .raid-log-box').forEach(x => x.remove()); document.getElementById('chat-col')?.classList.remove('has-flog'); }
export function hudMeter(root, on) {
  const wrap = root?.querySelector?.('.raid-wrap'); if (!wrap) return;
  const host = wrap.querySelector('.dm-host'), mq = q => window.matchMedia(q).matches;
  const wide = !!on && !!host && mq('(min-width: 1100px)'), right = false;
  document.body.classList.toggle('fight-full', wide);
  const chatCol = document.getElementById('chat-col'), inChat = wide && !!chatCol && getComputedStyle(chatCol).display !== 'none' && !document.body.classList.contains('chat-out');
  let log = wrap.querySelector('.raid-log-box');
  const stray = [...document.querySelectorAll('#chat-col .raid-log-box')];
  if (!log && stray.length) log = stray.pop();
  stray.forEach(x => { if (x !== log) x.remove(); });
  let sec = wrap.querySelector('.hud-meter'), rcol = wrap.querySelector(':scope > .hud-right');
  if (wide) {
    if (!sec) { sec = document.createElement('section'); sec.className = 'panel hud-meter'; sec.innerHTML = `<header class="panel-head"><h2>${icon('scroll', 16)} 피해 기록판</h2></header><div class="panel-body"></div>`; }
    const b = sec.querySelector('.panel-body'); if (host.parentElement !== b) b.append(host);
    if (right) {
      if (!rcol) { rcol = document.createElement('div'); rcol.className = 'hud-right'; wrap.append(rcol); }
      if (sec.parentElement !== rcol) rcol.prepend(sec);
      if (log && !(inChat && setFightLog(log))) { setFightLog(null); if (log.parentElement !== rcol) rcol.append(log); }
    } else {
      if (sec.parentElement !== wrap) wrap.append(sec);
      rcol?.remove();
      const home = wrap.querySelector('.fight-col-l');
      if (log && !(inChat && setFightLog(log))) { setFightLog(null); if (home && log.parentElement !== home) home.append(log); }
    }
  } else {
    const back = wrap.querySelector('.raid-members > .panel-body'); if (back && host && host.parentElement !== back) back.append(host);
    sec?.remove(); rcol?.remove();
    setFightLog(null); const home = wrap.querySelector('.fight-col-l'); if (log && home && log.parentElement !== home) home.append(log);
  }
  chatCol?.classList.toggle('has-flog', !!chatCol?.querySelector('.raid-log-box'));
  wrap.classList.toggle('hud', wide);
  wrap.classList.toggle('hud-r', right);
  wrap.classList.toggle('hud-c', wide && !right && inChat);
}
export const fightCol = (side, html) => `<div class="fight-col fight-col-${side}">${html}</div>`;
const LOG_KEY = 'yh-fold-fight-log', LOG_MIN = 110;
let logAuto = false;
const logPref = () => { try { return localStorage.getItem(LOG_KEY); } catch { return null; } };
const logShut = () => { const v = logPref(); return v == null ? logAuto : v === '0'; };
export const logBox = (head, body) => `<section class="panel raid-log-box ${logShut() ? 'shut' : ''}"><header class="panel-head" data-log-fold>${head}<i class="lg-chev" aria-hidden="true">${icon('chevron', 14)}</i></header><div class="panel-body">${body}</div></section>`;
document.addEventListener('click', e => {
  const h = e.target.closest?.('[data-log-fold]');
  if (!h || !window.matchMedia('(min-width: 900px)').matches || !(h.closest('.raid-wrap.playing') || h.closest('#chat-col'))) return;
  const sec = h.closest('.raid-log-box'), shut = !sec.classList.contains('shut');
  sec.classList.toggle('shut', shut);
  try { localStorage.setItem(LOG_KEY, shut ? '0' : '1'); } catch { }
  fitSoon();
});
let fitRoot = null, fitRO = null, fitT = null;
const COL_KEY = 'yh-fight-cols';
function colLoad() { try { const v = JSON.parse(localStorage.getItem(COL_KEY) || '{}'); for (const k of ['pc', 'rc', 'ph', 'pt', 'pb']) if (v[k]) document.body.style.setProperty(`--${k}`, v[k] + 'px'); document.body.classList.toggle('cols-swap', !!v.swap); } catch { } }
function colSave(k, px) { try { const v = JSON.parse(localStorage.getItem(COL_KEY) || '{}'); v[k] = px; localStorage.setItem(COL_KEY, JSON.stringify(v)); } catch { } }
let colLoaded = false;
function colDrag(wrap) {
  if (!colLoaded) { colLoaded = true; colLoad(); }
  const on = document.body.classList.contains('fight-full') && window.matchMedia('(min-width: 1100px) and (hover: hover)').matches;
  const mid = wrap.querySelector('.raid-boss');
  for (const k of ['pc', 'rc']) {
    let h = document.querySelector(`.col-drag[data-col="${k}"]`);
    if (!on || !mid) { h?.remove(); continue; }
    if (!h) {
      h = document.createElement('div'); h.className = 'col-drag'; h.dataset.col = k; h.title = COL_TIP;
      h.addEventListener('pointerdown', e => {
        e.preventDefault(); h.setPointerCapture(e.pointerId);
        const x0 = e.clientX, m = mid.getBoundingClientRect(), w = wrap.getBoundingClientRect(), start = k === 'pc' ? m.left - w.left - 12 : w.right - m.right - 12;
        const move = ev => { const px = Math.max(180, Math.min(560, Math.round(k === 'pc' ? start + (ev.clientX - x0) : start - (ev.clientX - x0)))); document.body.style.setProperty(`--${k}`, px + 'px'); h.dataset.w = px; };
        const up = () => { h.removeEventListener('pointermove', move); h.removeEventListener('pointerup', up); if (h.dataset.w) colSave(k, +h.dataset.w); fitFight(fitRoot); };
        h.addEventListener('pointermove', move); h.addEventListener('pointerup', up);
      });
      document.body.appendChild(h);
    }
    const r = mid.getBoundingClientRect(), wr = wrap.getBoundingClientRect();
    h.style.left = Math.round(k === 'pc' ? r.left - 7 : r.right + 1) + 'px';
    h.style.top = Math.round(wr.top) + 'px'; h.style.height = Math.round(wr.height) + 'px';
  }
  const party = wrap.querySelector('.raid-members'), meter = wrap.querySelector('.hud-meter');
  let v = document.querySelector('.row-drag');
  if (!on || !party || !meter) { v?.remove(); document.querySelectorAll('.edge-drag').forEach(x => x.remove()); return; }
  const topEl = () => { const a = wrap.querySelector('.raid-members'), b = wrap.querySelector('.hud-meter'); return document.body.classList.contains('cols-swap') ? [b, a] : [a, b]; };
  if (!v) {
    v = document.createElement('div'); v.className = 'row-drag'; v.title = COL_TIP;
    v.innerHTML = `<button type="button" class="row-swap" title="${SWAP_TIP}" aria-label="${SWAP_TIP}">${icon('updown', 14)}</button>`;
    v.querySelector('.row-swap').addEventListener('pointerdown', e => e.stopPropagation());
    v.querySelector('.row-swap').addEventListener('click', () => { const on2 = !document.body.classList.contains('cols-swap'); document.body.classList.toggle('cols-swap', on2); colSave('swap', on2 ? 1 : 0); fitFight(fitRoot); });
    v.addEventListener('pointerdown', e => {
      e.preventDefault(); v.setPointerCapture(e.pointerId);
      const y0 = e.clientY, [t] = topEl(), start = t ? t.getBoundingClientRect().height : 200;
      const move = ev => { const px = Math.max(90, Math.min(window.innerHeight - 220, Math.round(start + (ev.clientY - y0)))); document.body.style.setProperty('--ph', px + 'px'); v.dataset.h = px; const [q] = topEl(); if (q) v.style.top = Math.round(q.getBoundingClientRect().bottom + 2) + 'px'; };
      const up = () => { v.removeEventListener('pointermove', move); v.removeEventListener('pointerup', up); if (v.dataset.h) colSave('ph', +v.dataset.h); fitFight(fitRoot); };
      v.addEventListener('pointermove', move); v.addEventListener('pointerup', up);
    });
    document.body.appendChild(v);
  }
  const [t, bt] = topEl(), pr = t.getBoundingClientRect(), mr = bt.getBoundingClientRect();
  v.style.left = Math.round(pr.left) + 'px'; v.style.width = Math.round(pr.width) + 'px'; v.style.top = Math.round((pr.bottom + mr.top) / 2 - 3) + 'px';
  for (const [k, top] of [['pt', true], ['pb', false]]) {
    let e = document.querySelector(`.edge-drag[data-k="${k}"]`);
    if (!e) {
      e = document.createElement('div'); e.className = 'edge-drag'; e.dataset.k = k; e.title = EDGE_TIP;
      e.addEventListener('dblclick', () => { document.body.style.removeProperty(`--${k}`); colSave(k, 0); fitFight(fitRoot); });
      e.addEventListener('pointerdown', ev => {
        ev.preventDefault(); e.setPointerCapture(ev.pointerId);
        const y0 = ev.clientY, start = parseFloat(getComputedStyle(document.body).getPropertyValue(`--${k}`)) || 0;
        const room = () => { const [a, b] = topEl(); return Math.max(0, start + b.getBoundingClientRect().height - 140); };
        const lim = room();
        const move = m => { const d = Math.round(top ? m.clientY - y0 : y0 - m.clientY), px = Math.max(0, Math.min(lim, start + d)); document.body.style.setProperty(`--${k}`, px + 'px'); e.dataset.h = px; place(); };
        const up = () => { e.removeEventListener('pointermove', move); e.removeEventListener('pointerup', up); if (e.dataset.h) colSave(k, +e.dataset.h); fitFight(fitRoot); };
        e.addEventListener('pointermove', move); e.addEventListener('pointerup', up);
      });
      document.body.appendChild(e);
    }
  }
  place();
  function place() {
    const [a, b] = topEl(), ar = a.getBoundingClientRect(), br = b.getBoundingClientRect();
    const et = document.querySelector('.edge-drag[data-k="pt"]'), eb = document.querySelector('.edge-drag[data-k="pb"]');
    if (et) { et.style.left = Math.round(ar.left) + 'px'; et.style.width = Math.round(ar.width) + 'px'; et.style.top = Math.round(ar.top - 7) + 'px'; }
    if (eb) { eb.style.left = Math.round(br.left) + 'px'; eb.style.width = Math.round(br.width) + 'px'; eb.style.top = Math.round(br.bottom + 1) + 'px'; }
    v.style.top = Math.round((ar.bottom + br.top) / 2 - 3) + 'px';
  }
}
const barP = sp => { const b = sp.parentElement; if (b && sp.style.width) b.style.setProperty('--p', sp.style.width); };
let barRoot = null, barMO = null;
function barInk(root) {
  if (!root) return;
  root.querySelectorAll('.bar > span[style*="width"]').forEach(barP);
  if (barRoot === root) return;
  barMO?.disconnect(); barRoot = root;
  barMO = new MutationObserver(ms => { for (const m of ms) { if (m.type === 'attributes') { if (m.target.matches?.('.bar > span')) barP(m.target); } else m.target.querySelectorAll?.('.bar > span[style*="width"]').forEach(barP); } });
  barMO.observe(root, { subtree: true, childList: true, attributes: true, attributeFilter: ['style'] });
}
let logUp = false;
export function logStick(root) {
  if (mobileLog()) return;
  const logs = [...(root || document).querySelectorAll('.raid-log'), ...document.querySelectorAll('#chat-col .raid-log')];
  for (const log of logs) {
    if (log.dataset.stick) continue;
    log.dataset.stick = '1';
    const box = log.parentElement; if (!box) continue;
    box.classList.add('log-stick-box');
    const btn = document.createElement('button');
    btn.type = 'button'; btn.className = 'log-jump'; btn.hidden = true;
    btn.innerHTML = `${icon('down', 14)}<span>${LOG_JUMP}</span>`;
    box.appendChild(btn);
    let stuck = !logUp;
    const show = () => { btn.hidden = stuck; };
    btn.addEventListener('click', () => { log.scrollTop = log.scrollHeight; stuck = true; logUp = false; show(); });
    log.addEventListener('scroll', () => { stuck = atLogEdge(log, false); logUp = !stuck; show(); }, { passive: true });
    new MutationObserver(() => { if (stuck) log.scrollTop = log.scrollHeight; else btn.hidden = false; }).observe(log, { childList: true, subtree: true });
    if (stuck) requestAnimationFrame(() => { log.scrollTop = log.scrollHeight; });
    show();
  }
}
function fitNow() {
  fitLay();
  if (fitRoot?.isConnected && fitRoot.querySelector('.raid-wrap.playing')) tokFit(fitRoot);
}
function fitLay() {
  if (fitRoot?.isConnected) orderGear(fitRoot);
  const wrap = fitRoot?.isConnected && fitRoot.querySelector('.raid-wrap.playing');
  if (!wrap) { document.querySelectorAll('.col-drag, .row-drag, .edge-drag').forEach(x => x.remove()); unFightWin(); return; }
  hudMeter(fitRoot, true);
  placeHandles(); rotBtn(); bindRot();
  if (fightWin(fitSoon)) document.querySelectorAll('.col-drag, .row-drag, .edge-drag').forEach(x => x.remove()); else colDrag(wrap);
  bandFit(fitRoot); logStick(fitRoot); barInk(fitRoot);
  if (!window.matchMedia('(min-width: 900px)').matches && window.matchMedia('(orientation: portrait)').matches && wrap.querySelector('.raid-ring')) {
    const top = wrap.getBoundingClientRect().top + window.scrollY, lg = wrap.querySelector('.raid-log-box');
    const lh = lg && getComputedStyle(lg).position !== 'fixed' ? lg.getBoundingClientRect().height + 6 : 0;
    const mh = Math.max(480, Math.floor(window.innerHeight - top - 6 + lh)) + 'px';
    if (wrap.style.getPropertyValue('--mob-h') !== mh) wrap.style.setProperty('--mob-h', mh);
  } else wrap.style.removeProperty('--mob-h');
  if (mobileLog() || !window.matchMedia('(min-width: 900px)').matches) { wrap.style.removeProperty('--fit-h'); return; }
  document.body.style.setProperty('--ft', Math.max(0, Math.round(wrap.getBoundingClientRect().top)) + 'px');
  const top = wrap.getBoundingClientRect().top + window.scrollY, fit = Math.max(360, Math.floor(window.innerHeight - top - 12));
  const floor = mapFloor();
  wrap.style.setProperty('--fit-h', (floor ? Math.max(300, Math.min(fit, Math.floor(floor - wrap.getBoundingClientRect().top))) : fit) + 'px');
  const bp = wrap.querySelector('.raid-boss > .panel-body');
  if (bp) { const room = mapRoom(); if (room) bp.style.paddingTop = room + 'px'; else bp.style.paddingTop = ''; }
  if (wrap.classList.contains('hud')) { hudFitMap(wrap); fightWinLate(); const lg = wrap.querySelector('.raid-log-box') || document.querySelector('#chat-col .raid-log-box'); if (lg && logPref() == null) lg.classList.remove('shut'); return; }
  const col = wrap.querySelector(':scope > .fight-col-l'), log = col?.querySelector(':scope > .raid-log-box');
  if (!log) return;
  if (getComputedStyle(log).position === 'fixed') { if (logPref() == null) log.classList.remove('shut'); return; }
  const gap = parseFloat(getComputedStyle(col).rowGap) || 0;
  const used = [...col.children].filter(x => x !== log).reduce((a, x) => a + x.getBoundingClientRect().height + gap, 0);
  logAuto = fit - used < LOG_MIN;
  if (logPref() == null) log.classList.toggle('shut', logAuto);
}
const fitSoon = () => { clearTimeout(fitT); fitT = setTimeout(fitNow, 120); };
window.addEventListener('resize', fitSoon);
const TOK_SEL = '.by-tok, .gg-tok, .hx-tok, .rr-tok, .gw-tok';
export const TOP_BAND = '(min-width: 900px) and (min-height: 860px)';
export function tellFit(root) {
  for (const bd of (root || document).querySelectorAll('.gw-band')) {
    const t = bd.querySelector('.gw-tell'); if (!t) continue;
    t.style.fontSize = '';
    const box = [bd, bd.closest('.gw-side'), bd.closest('.panel-body')].find(x => x && x.clientHeight && x.scrollHeight > x.clientHeight + 1);
    if (!box) continue;
    let fs = parseFloat(getComputedStyle(t).fontSize) || 14;
    while (box.scrollHeight > box.clientHeight + 1 && fs > 10) { fs -= 1; t.style.fontSize = fs + 'px'; t.style.lineHeight = '1.35'; }
  }
}
export function bandFit(root) {
  const r = root || document;
  tellFit(r);
  for (const d of r.querySelectorAll('.mk-duo.top')) {
    const b = d.querySelector(':scope > .gw-side'), bh = () => { if (b?.isConnected) { const v = (b.offsetHeight + 8) + 'px'; if (d.style.getPropertyValue('--bh') !== v) d.style.setProperty('--bh', v); } };
    bh(); if (b) requestAnimationFrame(bh);
    if (window.matchMedia('(max-width: 899px)').matches) {
      const act = r.querySelector('.raid-act'), top = d.getBoundingClientRect().top + (b ? b.offsetHeight + 8 : 0) + window.scrollY;
      const left = window.innerHeight - (top - window.scrollY) - (act ? act.offsetHeight : 0) - 22;
      d.style.setProperty('--mapw', Math.max(200, Math.min(d.clientWidth, Math.round(left * 0.94))) + 'px');
      const mm = d.querySelector('.mb-split > svg.mb-main:not(.small)'), vb = mm?.viewBox?.baseVal;
      if (vb?.height) { const sub = d.querySelector('.mb-subcol'); d.style.setProperty('--mbw', Math.max(240, Math.min(d.clientWidth, Math.round((left - (sub ? sub.offsetHeight + 4 : 0)) * vb.width / vb.height))) + 'px'); }
    }
  }
  const top = window.matchMedia(TOP_BAND).matches;
  for (const pb of r.querySelectorAll('.raid-wrap.hud.playing:not(.gw-wrap) .raid-boss > .panel-body')) {
    const ring = pb.querySelector(':scope > .raid-ring'); if (!ring) continue;
    pb.classList.toggle('top', top);
    if (top) pb.style.setProperty('--bh', Math.max(0, ring.getBoundingClientRect().top - pb.getBoundingClientRect().top + 8) + 'px');
  }
}
export function tokFit(root) {
  const pc = window.matchMedia('(min-width: 900px)').matches;
  for (const b of (root || document).querySelectorAll('.mk-board')) { const w = b.getBoundingClientRect().width; ((root && root !== document && root.contains(b)) ? root : b).style.setProperty('--mkw', (pc ? Math.max(26, Math.min(64, Math.round(w / 14))) : Math.max(20, Math.min(30, Math.round(w / 13)))) + 'px'); }
  for (const svg of (root || document).querySelectorAll('svg.by-map, svg.gg-map, svg.hx-map, svg.sea-map, svg.rr-svg, svg.gw-map')) {
    const c = svg.querySelector(`:is(${TOK_SEL}) circle`); if (!c) continue;
    const bw = Math.min(svg.getBoundingClientRect().width, svg.getBoundingClientRect().height * 1.2), want = pc ? Math.max(26, Math.min(64, Math.round(bw / 14))) : Math.max(20, Math.min(30, Math.round(bw / 13)));
    const host = svg.closest('.mb-split') ? svg : root && root !== document && root.contains(svg) ? root : svg.parentElement;
    const k = svg.getScreenCTM()?.a, w = 2 * Number(c.getAttribute('r') || 0) * (k || 0); if (!w) continue;
    if (host !== svg) svg.style.removeProperty('--tks');
    host.style.setProperty('--tks', (want / w).toFixed(3));
  }
}
function placeHandles() {
  const h = document.querySelector('.view-host > .view-head h1'); if (!h) return;
  const r = document.createRange(); r.selectNodeContents(h);
  const hr = h.getBoundingClientRect(), mid = window.matchMedia('(min-width: 900px), (orientation: landscape) and (max-height: 500px)').matches && !!h.querySelector(':scope > .bn');
  const lead = mid ? Math.max(hr.left, ...[...h.children].filter(c => !c.classList.contains('bn')).map(c => c.getBoundingClientRect()).filter(b => b.width).map(b => b.right)) : 0;
  const gap = h.querySelector(':scope > .rot-btn') ? 22 : 8;
  let x = mid ? lead + gap : Math.min(r.getBoundingClientRect().right, hr.right) + 8;
  const ha = document.querySelector('.view-host > .view-head .head-actions'), lim = ha && ha.getBoundingClientRect().width ? ha.getBoundingClientRect().left - 98 : Infinity;
  if (!mid && x > lim && !document.body.classList.contains('hd-tight')) { document.body.classList.add('hd-tight'); r.selectNodeContents(h); x = Math.min(r.getBoundingClientRect().right, h.getBoundingClientRect().right) + 8; }
  document.body.style.setProperty('--hdx', Math.round(x) + 'px');
  document.body.style.setProperty('--hdy', Math.round(hr.top + hr.height / 2) + 'px');
}
export function fitFight(root) {
  fitRoot = root; fitNow();
  fitRO?.disconnect(); fitRO = null;
  if (!root || !window.ResizeObserver) return;
  fitRO = new ResizeObserver(fitSoon);
  for (const e of root.querySelectorAll('.raid-wrap.playing > .fight-col > section:not(.raid-log-box), :scope > .view-head')) fitRO.observe(e);
}
export function unfitFight() { unFightWin(); barMO?.disconnect(); barMO = null; barRoot = null; document.querySelectorAll('.col-drag, .row-drag, .edge-drag').forEach(x => x.remove()); document.body.style.removeProperty('--hdx'); document.body.classList.remove('hd-tight'); document.body.style.removeProperty('--ft'); fitRO?.disconnect(); fitRO = null; fitRoot = null; clearTimeout(fitT); }

const BOSS_ASK = {
  dh: SEA_BOSS.dohaesu.ask,
  du: SEA_BOSS.ttangul.ask,
  cx: SEA_BOSS.cheonhyeong.ask,
  sg: SEA_BOSS.sugyeja.ask,
  final: {
    tail: '결전은 20분 동안 이어지고, 체력이 다하면 30초씩 물러납니다. 모두 물러나 있는 동안 구중 봉주가 기운을 되찾습니다.\n싸우는 동안에는 이동·탐색을 할 수 없고, 결전 화면의 「포기하고 나오기」로만 먼저 나올 수 있습니다.',
    1: ['혼자서 결전을 엽니까?', '혼자서는 거의 이길 수 없습니다.\n구중 봉주는 넷이 함께 맞서도록 만든 최종 보스입니다.', '그래도 혼자 시작'],
    2: '둘이서는 어렵지만 해볼 만한 싸움입니다. 회복품을 넉넉히 챙기고, 한 사람이 막는 동안 다른 사람이 몰아치세요.',
    3: '셋이면 해볼 만한 싸움입니다. 막는 사람·치는 사람·돌보는 사람으로 나누면 한결 수월합니다.',
    4: '넷이 함께하는 것이 이 결전에 가장 알맞은 인원입니다.',
    call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(90초 안에 합류, 함께 ${n}명).`, ok: '결전 시작', name: '결전',
  },
  mk: {
    tail: '싸움은 18분 동안 라운드마다 행동 하나를 고르고, 이웃 칸으로 한 칸씩 옮겨 설 수 있습니다. 가운데 칸의 이름 획이 다 지워지면 집니다. 지면 장착 장비 내구도가 10% 깎이고 침식이 10 오르지만, 바로 다시 도전할 수 있습니다.',
    1: ['혼자서 아홉 칸 명부 앞에 섭니까?', '혼자서는 열 번에 두세 번 이기는 싸움입니다.\n직업에 맞춘 「혼자 도전 보정」이 붙고 쓰러져도 열 번까지 다시 일어나지만, 가운데 칸을 지키며 기억을 되찾는 일을 혼자 다 해야 합니다.', '그래도 혼자 서기'],
    2: '둘이서는 열 번에 다섯 번쯤 이기는 싸움입니다. 한 사람이 가운데 칸을 지키는 동안 다른 사람이 칸을 밟아 기억을 되찾으세요.',
    3: '셋이면 한결 수월합니다. 가운데를 지키는 사람·치는 사람·되찾는 사람으로 나누세요.',
    4: '넷이 함께하는 것이 먹그림자에게 가장 알맞은 인원입니다.',
    call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(60초 안에 합류, 함께 ${n}명).`, ok: '아홉 칸 명부 앞에 서기', name: '도전',
  },
  ug: {
    tail: '무용담은 둘에서 넷까지만 들어갑니다. 낌새를 미리 보여 주지 않고, 막마다 정해진 라운드 안에 쓰러뜨리지 못하면 모두 쓰러집니다. 져도 잃는 것은 없고, 전멸하면 처음부터 다시 합니다.\n역할을 나눠 둘 이상이 함께 가야 깰 수 있습니다 — 몰아칠 사람(공격)에 더해, 노림을 받아 버티거나 돕는 사람(방패·보조) 또는 돌볼 사람(치유)을 함께 꾸리세요.',
    1: ['혼자서는 들어갈 수 없습니다', '무용담은 둘 이상이 함께해야 합니다.', '돌아가기'],
    2: '둘이서라면 방패·보조나 치유를 맡을 사람과 공격을 맡을 사람으로 나누세요.',
    3: '셋이면 한결 낫습니다. 노림을 받을 사람과 돌볼 사람을 정해 두세요.',
    4: '넷이 함께하는 것이 가장 알맞습니다.',
    call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(60초 안에 합류, 함께 ${n}명).`, ok: '무용담에 서기', name: '도전',
  },
  by: {
    tail: '싸움은 18분 동안 라운드마다 행동 하나를 고르고, 이웃 자리로 한 칸씩 옮겨 설 수 있습니다. 지면 장착 장비 내구도가 10% 깎이고 침식이 10 오르지만, 바로 다시 도전할 수 있습니다.',
    1: ['혼자서 맹약 마당에 섭니까?', '혼자서는 열 번에 두세 번 이기는 싸움입니다.\n직업에 맞춘 「혼자 도전 보정」이 붙고 쓰러져도 열 번까지 다시 일어나지만, 제 이름을 스스로 외며 등을 혼자 켜야 합니다.', '그래도 혼자 서기'],
    2: '둘이서는 열 번에 다섯 번쯤 이기는 싸움입니다. 서로의 이름을 번갈아 불러 붉은 줄을 막으세요.',
    3: '셋이면 한결 수월합니다. 부르는 차례를 정해 아무도 오래 불리지 않은 채 두지 마세요.',
    4: '넷이 함께하는 것이 백야에게 가장 알맞은 인원입니다.',
    call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(60초 안에 합류, 함께 ${n}명).`, ok: '맹약 마당에 서기', name: '도전',
  },
  gg: {
    tail: '싸움은 15분 동안 라운드마다 행동 하나를 고르고, 행동마다 머리 위의 값(섬)이 바뀝니다. 지면 장착 장비 내구도가 10% 깎이고 침식이 10 오르지만, 바로 다시 도전할 수 있습니다.',
    1: ['혼자서 값귀 앞에 섭니까?', '혼자서는 열 번에 두세 번 이기는 싸움입니다.\n직업에 맞춘 「혼자 도전 보정」이 붙고 쓰러져도 열 번까지 다시 일어나지만, 판결과 장부 맞추기를 혼자 다 셈해야 합니다.', '그래도 혼자 서기'],
    2: '둘이서는 열 번에 다섯 번쯤 이기는 싸움입니다. 판결 전에 서로 값을 맞바꿔 거두는 값을 피하세요.',
    3: '셋이면 한결 수월합니다. 치는 사람·값을 맞추는 사람·버티는 사람으로 나누세요.',
    4: '넷이 함께하는 것이 값귀에게 가장 알맞은 인원입니다.',
    call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(60초 안에 합류, 함께 ${n}명).`, ok: '값귀 앞에 서기', name: '도전',
  },
  gw: {
    tail: '싸움은 15분 동안 라운드마다 행동 하나를 고릅니다. 지면 장착 장비 내구도가 10% 깎이고 침식이 10 오르지만, 바로 다시 도전할 수 있습니다.',
    1: ['혼자서 귀허의 주인 앞에 섭니까?', '혼자서는 열 번에 두세 번 이기는 싸움입니다.\n직업에 맞춘 「혼자 도전 보정」이 붙고 쓰러져도 열 번까지 다시 일어나지만, 정석대로 싸워도 쉽지 않습니다.', '그래도 혼자 서기'],
    2: '둘이서는 열 번에 다섯 번쯤 이기는 싸움입니다. 한 사람이 버티는 동안 다른 사람이 수법을 끊어 주세요.',
    3: '셋이면 한결 수월합니다. 버티는 사람·치는 사람·돌보는 사람으로 나누세요.',
    4: '넷이 함께하는 것이 귀허의 주인에게 가장 알맞은 인원입니다.',
    call: n => `같은 곳의 파티원 ${n - 1}명에게 합류 알림이 갑니다(60초 안에 합류, 함께 ${n}명).`, ok: '귀허의 주인 앞에 서기', name: '도전',
  },
};
export async function partyHere() {
  const p = await load('world_party_overview', undefined, { maxAge: 30000 }).catch(() => null);
  const here = store.character?.location, me = store.user?.id;
  return 1 + Math.min(3, (p?.party ? p.members || [] : []).filter(m => m.owner_id !== me && m.location === here && !m.downed && !m.expedition).length);
}
export function askPartySize(kind, n, begin = false) {
  const b = BOSS_ASK[kind]; n = Math.max(1, Math.min(4, n));
  if (n === 1) { const [title, head, ok] = b[1]; return ask(`${head}\n${b.tail}\n파티원을 모아 함께 오기를 강하게 권합니다.`, { title, ok, cancel: '돌아가기', alarm: true }); }
  return ask(`${begin ? `지금 모인 ${n}명으로 시작합니다. 아직 오지 않은 파티원은 함께하지 못합니다.` : b.call(n)}\n${b[n]}\n${b.tail}`, { title: `${n}명이 함께 ${b.name}을 시작합니까?`, ok: b.ok, cancel: '돌아가기' });
}

export const memShort = m => m?.bot ? String(m.name || '').split(' ').pop() : String(m?.name || '');
export const memTok = (m, cx, cy, s = 14) => { const h = s / 2, x = (+cx - h).toFixed(1), y = (+cy - h).toFixed(1);
  return `<g class="tok-ico" transform="translate(${x} ${y}) scale(${(s / 24).toFixed(4)})" fill="none" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="${JOB_PATHS[m.job] || JOB_PATHS.artificer}"/></g>`; };
