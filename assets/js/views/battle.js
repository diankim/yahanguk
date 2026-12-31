import { store, rpc, emit, nameOf, esc, icon, bar, $, $$, fmt, toast, friendlyError, openModal, spOf, JOBS, xpPct, xpGot, xpNote } from '../core.js';
import { hitSfx } from '../sound.js';
import { chip } from './common.js';
import { fxBadge } from '../fxbadge.js';
import { USABLE } from './item.js';
import { baseOf, hqOf } from '../hq.js';
import { GAMEDATA } from '../gamedata.js';
import { spearRing, spearInner, spearTitle, itemTray, itemSectionsHtml, fightCol, logBox, logRow, fitFight, unfitFight, hudClear, memberLi, vitHtml } from './fightui.js';
import { mountHotbar, unmountHotbar } from '../hotbar.js';
import { mountMeter } from './meter.js';
import { inkFx, fixedOver } from '../inkfx.js';
import { monsterPic } from './wellroom.js';
import { sceneBg } from '../scenery.js';

export const STYLE = { melee: '근접', ranged: '원거리', magic: '술법' };
export const JOB = Object.fromEntries(Object.entries(JOBS).map(([k, v]) => [k, v.name]));
export const INTENT = {
  strike: ['공격', '평범한 공격입니다.', 0], heavy: ['강타 준비', '큰 피해가 옵니다. 방어하면 4분의 1로 줄이고, 근접 무기면 받아칩니다.', 2],
  soar: ['날아오름', '하늘로 솟구칩니다. 다음 턴에 급강하합니다.', 1], dive: ['급강하', '높은 곳에서 내리꽂습니다. 방어하세요.', 2],
  harden: ['껍질 굳히기', '다음 무기 공격의 방어가 세 배가 됩니다. 술법이나 기술로 노리세요.', 1],
  wail: ['곡성', '정신을 깎고 심신을 흔듭니다.', 1], venom: ['독 분사', '중독될 수 있습니다.', 1],
  swarm: ['무리 부르기', '체력을 조금 회복하고 다음 공격이 강해집니다.', 1], mirror: ['거울막', '다음 술법 피해의 일부를 되돌립니다.', 1],
  tide: ['물살', '한기가 스며들 수 있습니다.', 1], lurk: ['숨어듦', '다음 턴에 크게 덮칩니다. 방어를 준비하세요.', 1],
  pounce: ['덮치기', '두 배 피해. 방어하세요.', 2], barrier: ['결계', '피해를 삼키는 결계를 칩니다.', 1],
  charge: ['기 모으기', '다음 턴에 폭발합니다. 방어하거나 봉인술로 끊으세요.', 1], unleash: ['기 폭발', '매우 큰 피해. 반드시 방어하세요.', 3],
  breach: ['봉인 깨기', '침식이 오릅니다.', 1], rest: ['숨 고르기', '조금 회복합니다. 몰아칠 기회입니다.', 0],
};
export const SKILL = Object.fromEntries(Object.entries(GAMEDATA.jobSkills || {}).map(([k, v]) => [k, [v.name, v.desc]]));
const FX = { airborne: '공중', harden: '껍질', barrier: '결계', mirror: '거울막', marked: '표식', stunned: '봉인됨', swarm: '무리', evade: '허상', thorns: '가시', broken: '방어 무너짐', pierce: '꿰뚫림', dazed: '무방비', weak: '공격 약화' };
const FX_IC = { airborne: ['wind', 0, '공중에 떠 있어 근접 공격이 잘 닿지 않습니다'], harden: ['shield', 0, '껍질을 굳혀 받는 피해가 줄었습니다'], barrier: ['bubble', 0, '결계로 받는 피해를 막습니다'], mirror: ['spiral', 0, '다음 행동 한 번의 피해 일부를 되돌립니다'], swarm: ['oni', 0, '무리를 지어 덤빕니다'], evade: ['fog', 0, '허상으로 공격을 피하기 쉽습니다'], thorns: ['leaf', 0, '근접 공격하면 피해 일부가 되돌아옵니다'],
  marked: ['crosshair', 1, '표식이 붙어 더 큰 피해를 받습니다'], stunned: ['chain', 1, '봉인되어 움직이지 못합니다'], broken: ['spark', 1, '방어가 무너져 더 큰 피해를 받습니다'], pierce: ['bolt', 1, '꿰뚫려 방어가 약해졌습니다'], dazed: ['hourglass', 1, '무방비 상태입니다'], weak: ['down', 1, '공격이 약해졌습니다'] };
const fxIc = (ic, good, name, tip, n) => fxBadge(good ? 'good' : 'bad', icon(ic, 13), n || null, `${name} — ${tip}`);
const RANK = { elite: ['정예', 'warn'], guardian: ['우두머리', 'bad'] };
const ITEM_IDS = ['tonic', 'herbal_extract', 'herb', 'ward_talisman', 'rejuv_pill', 'grand_pill', 'spirit_tea', 'clear_spirit_pill', 'spirit_qi_pill', 'moonlight_essence', 'heavenly_dew'];
export function trayList(inv, always = 0) {
  return ITEM_IDS.flatMap((k, i) => { const d = USABLE[k] || ''; return [[k, d, i < always], [hqOf(k), `${d} · 우수품 +15%`, false]]; })
    .filter(([k, , show]) => show || Number(inv[k]) > 0);
}

export function intentHtml(it, tgt = '', note = '') {
  const tip = [it[1], tgt ? `노리는 사람: ${tgt}${note ? ` ${note}` : ''}` : ''].filter(Boolean).join('\n');
  return `<div class="intent lvl-${it[2]}" data-tip="${esc(tip)}">${icon(it[2] >= 2 ? 'flame' : 'eye', 18)}<div><b>다음 · ${esc(it[0])}${tgt ? ` <span class="it-tgt">→ ${esc(tgt)}</span>` : ''}</b>${it[2] > 0 ? `<span>${esc(it[1])}</span>` : ''}</div></div>`;
}
export const kindJobs = eff => eff?.jobs || (eff?.job ? [eff.job] : []);
const KIND_KEY = Object.fromEntries(Object.entries(GAMEDATA.kinds || {}).map(([k, n]) => [n, k]));
export function kindJudge(name, type, job) {
  const k = KIND_KEY[name], mul = Number((GAMEDATA.kindMul?.[k] || [])[['melee', 'ranged', 'magic'].indexOf(type || 'melee')] ?? 1), jb = (GAMEDATA.kindJobs?.[k] || []).includes(job);
  const v = mul * (jb ? 1.2 : 1), cls = v >= 1.15 ? 'kg-good' : v <= 0.9 ? 'kg-bad' : '';
  return { cls, mark: cls === 'kg-good' ? '▲' : cls ? '▼' : '', tip: `${STYLE[type] || '근접'} ×${mul}${jb ? ' · 내 직업 +20%' : ''}` };
}
export function foeTitle({ name, level, rank, kindName, type, job, infoId = '' }) {
  const kc = kindName ? (kj => `<${infoId ? 'button' : 'span'} class="chip mech ${kj.cls}" ${infoId ? `id="${infoId}"` : ''} title="${esc(kj.tip)}">${esc(kindName)}${kj.mark}${infoId ? ` ${icon('help', 12)}` : ''}</${infoId ? 'button' : 'span'}>`)(kindJudge(kindName, type, job)) : '';
  return `${level != null ? `<small class="foe-lv">Lv.${level}</small> ` : ''}${esc(name || '요괴')} ${RANK[rank] ? chip(RANK[rank][0], RANK[rank][1]) : ''}${kc}`;
}
export function kindTag(name, type, job) {
  const j = kindJudge(name, type, job);
  return j.cls ? `<b class="${j.cls}" title="${esc(j.tip)}">${esc(name)}${j.mark}</b>` : `<span title="${esc(j.tip)}">${esc(name)}</span>`;
}
export const petPow = p => Math.round(Number(p?.pow || 0) * 100);

let host = null, data = null, onEnd = null, cdTimer = null, nextAt = 0;

let callOpt = null, acc = null, pcOn = false;
const PCW = () => window.matchMedia('(min-width: 900px)').matches;
const accKey = b => `${b?.name || ''}|${b?.level || ''}|${b?.max_hp || ''}`;
function pcOff() { if (!pcOn) return; pcOn = false; if (host) unmountHotbar(host); unfitFight(); hudClear(); document.body.classList.toggle('fight-wide', false); document.body.classList.toggle('hud-peek', false); }
export function renderBattle(box, snap, done, opts) {
  host = box; data = snap; onEnd = done; callOpt = opts?.call ? opts : null;
  if (!acc || acc.k !== accKey(snap.battle)) acc = { k: accKey(snap.battle), dmg: 0, taken: 0, heal: 0 };
  nextAt = Number(snap.battle?.turn || 0) === 0 ? 0 : Math.min(new Date(snap.battle?.next_action_at || 0).getTime(), Date.now() + GAP);
  draw();
}
export function stopBattle() { clearInterval(cdTimer); tray.close(); pcOff(); host = null; acc = null; }
const tray = itemTray({ title: '싸움에서 쓸 물품', bodyId: 'bt-items-body', fill: fillItems });
function fillItems(box) {
  const inv = store.character?.inventory || {};
  box.innerHTML = `<p class="muted small">물품을 고르면 이번 턴의 행동이 됩니다.</p>
    ${itemSectionsHtml(trayList({}, Infinity).map(([k]) => k), inv, '체력·정신 회복·치료')}`;
  $$('[data-use]', box).forEach(x => x.onclick = () => { tray.close(); send('item', x.dataset.use); });
}
window.addEventListener('yh-battle-item', e => {
  if (!host?.isConnected || !data?.battle) return;
  e.detail.handled = true;
  const id = e.detail.id, base = baseOf(id);
  if (!ITEM_IDS.includes(base)) { toast('싸우는 동안에는 이 물품을 쓸 수 없습니다. 회복약·정화 부적·영력약만 전투의 「물품」으로 씁니다.', 'warn'); return; }
  if (busy || Date.now() < nextAt) { toast('아직 다음 행동을 할 수 없습니다.', 'warn'); return; }
  send('item', id);
});

function draw(fresh = []) {
  if (!host || !data?.battle) return;
  if (PCW()) return drawPC(fresh);
  pcOff();
  const b = data.battle, c = store.character, w = data.weapon || { type: 'melee', name: '맨손' };
  const intent = b.gimmick ? [b.gimmick.name, b.gimmick.burst ? '모은 기운이 터지려 한다.' : b.gimmick.tell, b.gimmick.burst ? 3 : 2] : (INTENT[b.intent] || INTENT.strike);
  const skill = SKILL[c.job_key] || ['기술', ''];
  if (c.job_key === 'tamer' && !b.pet) weakNote('pet');
  const ready = Number(b.pfx?.skill_ready || 0), turnNow = Number(b.turn || 0) + 1;
  const skillWait = Math.max(0, ready - turnNow);
  const medUsed = c.job_key === 'medic' && !!b.pfx?.med_used, skillCost = GAMEDATA.jobSkillCost?.[c.job_key] ?? 12;
  const pf = b.pfx || {}, myChips = [pf.pshield > 0 ? fxIc('bubble', 1, '보호막', `받는 피해를 ${pf.pshield}만큼 막아 줍니다`, pf.pshield) : '', pf.zin > 0 ? fxIc('knot', 1, '산가지 진', `받는 피해가 줄어듭니다(${pf.zin}턴 남음)`, pf.zin) : '', pf.bound ? fxIc('chain', 0, '붙잡힘', '요괴에게 붙잡혀 있습니다') : ''].join('');
  const foeFx = Object.entries(b.fx || {}).filter(([k, v]) => v && FX[k]).map(([k]) => { const [ic, good, tip] = FX_IC[k] || ['spark', 0, '']; return fxIc(ic, good, FX[k], tip); }).join('');
  const log =(b.log || []).slice(-8);
  host.innerHTML = `
    <section class="battle">
      <div class="foe has-bg ${b.rank !== 'normal' ? 'rank-' + esc(b.rank) : ''}" id="foe">${sceneBg()}
        <div class="pf-bosspic bt-pic" id="bt-pic"><div class="raid-hp"><div class="bar boss"><span style="width:${Math.max(0, Math.min(100, (Number(b.hp) || 0) / (b.max_hp || 1) * 100))}%"></span><i class="bar-name">${fmt.num(b.hp)} / ${fmt.num(b.max_hp)}</i><div class="bt-fx">${foeFx}</div></div><b class="foe-hp">${fmt.num(b.hp)} / ${fmt.num(b.max_hp)}</b></div><b class="foe-name">${foeTitle({ name: b.name, level: b.level, rank: b.rank, kindName: b.kind_name, type: w.type, job: c.job_key, infoId: 'mech-info' })}</b>${monsterPic(KIND_KEY[b.kind_name])}</div>
        ${intentHtml(intent)}
        <div class="float-layer" id="foe-float"></div>
      </div>
      <div class="me" id="me">
        <div class="me-bars">
          <div class="vital"><span>체력</span><b>${c.health}</b>${bar(c.health, 100, 'hp')}</div>
          <div class="vital"><span>정신</span><b>${c.mental}</b>${bar(c.mental, 100, 'mp')}</div>
          <div class="vital"><span>${spOf()[0]}</span><b>${c.spiritual_power}</b>${bar(c.spiritual_power, 100, spOf()[1])}</div>
        </div>
        <p class="bt-state">${myChips}${(data.gear_warn || []).filter(g => g.slot === 'weapon' || g.slot === 'armor').map(g => fxIc('wrench', 0, `${g.slot === 'weapon' ? '무기' : '방어구'} ${g.dur > 0 ? '닳음' : '부서짐'}`, g.dur > 0 ? '내구도가 적어 성능이 떨어집니다' : '부서져 효과가 없습니다')).join('')}</p>
        ${c.job_key === 'tamer' ? `<p class="weapon-line pet-line">${icon('heart', 14)} ${b.pet ? `${esc(b.pet.name)} · ${esc(b.pet.grp_name || '')} · 힘 ${petPow(b.pet)}% <small class="muted">공격하는 차례마다 한 번 덧붙어 싸웁니다</small>` : '<span class="bad-text">데리고 다니는 동무가 없습니다</span> <small class="muted">별채 › 동무 도감에서 「데리고 다니기」</small>'}</p>` : ''}
        <div class="float-layer" id="me-float"></div>
      </div>
      <div class="actions ${callOpt ? 'has-call' : ''}" id="actions">
        ${c.job_key === 'spearman' ? `<button class="act primary sp-atk" data-a="attack" title="${esc(`${w.name} · ${spearTitle(pf.chain)}`)}">${spearRing(pf.chain, spearInner(`${STYLE[w.type] || '근접'} 공격`, pf.chain, true))}<i class="cd"></i></button>`
          : `<button class="act primary" data-a="attack">${icon('sword', 20)}<b>${STYLE[w.type] || '근접'} 공격</b><small>${esc(w.name)}</small><i class="cd"></i></button>`}
        <button class="act" data-a="skill" ${medUsed || skillWait ? 'data-wait="' + (medUsed ? 99 : skillWait) + '"' : ''}>${icon('spark', 20)}<b>${esc(skill[0])}</b><small>${medUsed ? '이번 전투에 씀' : skillWait ? `${skillWait}턴 뒤` : `${c.job_key === 'bloodknight' ? '체력 15 · ' : ''}${spOf()[0]} ${skillCost}`}</small><i class="cd"></i></button>
        <button class="act" data-a="guard">${icon('shield', 20)}<b>방어</b><small>피해 크게 감소 · ${spOf()[0]} +4</small><i class="cd"></i></button>
        <button class="act" data-a="item">${icon('plus', 20)}<b>물품</b><small>회복·정화·영력·기력</small><i class="cd"></i></button>
        <button class="act ghost" data-a="flee">${icon('back', 20)}<b>도주</b><small>민첩이 높을수록</small><i class="cd"></i></button>
        ${b.sneak != null ? `<button class="act sneak" data-sneak title="성공 ${b.sneak}% · 실패하면 요괴가 먼저 덤벼듭니다. 탐색력은 돌아오지 않습니다. 첫 차례에만 쓸 수 있습니다.">${icon('eye', 20)}<b>기척 숨기기</b><small>성공 ${b.sneak}% · 첫 차례만</small><i class="cd"></i></button>` : ''}
        ${callOpt ? `<button class="act call" id="act-call" title="같은 곳의 파티원에게 합류 알림(60초) · 합류한 사람마다 요괴 체력이 늘고, 이기면 경험치를 한 사람마다 10% 더 받습니다">${icon('users', 20)}<b>동료 부르기</b><small>같은 곳 ${callOpt.call}명 · 차례대로 함께</small></button>` : ''}
      </div>
      <ol class="battle-log">${log.map((l, i) => `<li class="${i >= log.length - fresh.length ? 'new' : ''}">${esc(l)}</li>`).join('')}</ol>
      <p class="muted small">${esc(skill[0])}: ${esc(skill[1])}</p>
    </section>`;
  $('#mech-info', host)?.addEventListener('click', () => openModal({ title: `갈래 · ${b.kind_name}`, body: `<p>${esc(b.kind_desc || '')}</p>
    ${b.eff ? `<p class="small">상성: 근접 ×${b.eff.melee} · 원거리 ×${b.eff.ranged} · 술법 ×${b.eff.magic}${kindJobs(b.eff).length ? ` · ${esc(kindJobs(b.eff).map(j => JOB[j] || '').join('·'))} +20%` : ''}</p>` : '<p class="muted small">이 요괴를 한 번 쓰러뜨리면 일지 › 도감에 상성과 수법 대처법이 적힙니다.</p>'}` }));
  $$('[data-a]', host).forEach(btn => btn.onclick = async () => {
    const a = btn.dataset.a;
    if (a === 'item') { tray.open(); return; }
    send(a);
  });
  const cb = $('#act-call', host); if (cb && callOpt?.onCall) cb.onclick = () => callOpt.onCall(cb);
  $('[data-sneak]', host)?.addEventListener('click', () => send('sneak'));
  clearInterval(cdTimer); cdTimer = setInterval(tickCooldown, 50); tickCooldown();
}

const GAP = 1000;
function tickCooldown() {
  if (!host?.isConnected) return clearInterval(cdTimer);
  const left = nextAt - Date.now();
  $$('.act', host).forEach(btn => {
    const cd = $('.cd', btn), wait = Number(btn.dataset.wait || 0);
    const blocked = left > 0 || busy || wait > 0;
    btn.disabled = blocked;
    btn.classList.toggle('cooling', left > 0 && !busy && !(wait > 0));
    if (cd) { cd.textContent = left > 0 ? (left / 1000).toFixed(1) : ''; cd.style.setProperty('--p', left > 0 ? Math.min(1, left / GAP) : 0); }
  });
}

let busy = false;
const WEAK = { pet: '데리고 다니는 동무가 없어 혼자 싸웁니다 · 별채 › 동무 도감에서 「데리고 다니기」를 고르세요', ammo: '탄약이 없습니다 · 피해가 절반으로 줄었습니다(영력 회복약·쉬기로 채움)', sp: '기력이 없습니다 · 피해가 절반으로 줄었습니다', mp: '영력이 없습니다 · 술법 피해가 절반으로 줄었습니다' };
const weakAt = {};
export function weakNote(code) {
  const msg = WEAK[code];
  if (msg && Date.now() - (weakAt[code] || 0) > 5000) { weakAt[code] = Date.now(); toast(msg, 'warn'); }
}
async function send(action, item) {
  if (busy || Date.now() < nextAt) return;
  busy = true; tickCooldown();
  try {
    const c0 = store.character || {}, before = { hp: c0.health, mp: c0.mental, sp: c0.spiritual_power, er: c0.erosion };
    const r = await rpc('world_battle_action', item ? { p_action: action, p_item: item } : { p_action: action });
    nextAt = Date.now() + GAP;
    if (acc) { acc.dmg += Number(r.damage) || 0; acc.taken += Number(r.taken) || 0; const hp = (r.me?.health ?? r.health) - before.hp; acc.heal += hp > 0 ? hp : Number(r.heal) || 0; }
    const c = store.character;
    if (c) c.health = r.health ?? c.health;
    sfx(r);
    weakNote(r.weak);
    const foe = data.battle?.name || r.result?.monster || '요괴';
    if (r.ended) {
      data.battle = null; pcOff();
      const fresh = refreshCharacter().then(() => emit('changed', { name: 'world_battle_action', data: r }));
      hitFx(r, action, true, before);
      setTimeout(() => { if (action === 'sneak') toast(`기척을 숨겨 ${foe}의 눈을 피했습니다.`, 'ok'); else showEnd(r, foe); }, 650);
      Promise.all([fresh, new Promise(ok => setTimeout(ok, 650))]).then(() => onEnd?.(r));
    } else {
      if (action === 'flee') setTimeout(() => showFleeFail(r, foe), 400);
      data.battle = r.battle;
      draw(r.lines || []);
      hitFx(r, action, false, before);
      applyMe(r).then(() => { emit('changed', { name: 'world_battle_action', data: r }); if (data.battle && host?.isConnected) refreshVitals(); });
    }
  } catch (e) {
    toast(friendlyError(e), 'error');
    if (e?.hint === 'no_battle') onEnd?.(null);
    if (e?.hint === 'pfight') { const f = store.hud?.fight; if (f?.kind === 'pfight' && f.id) window.yahangGo('pfight', f.id); else rpc('world_pfight_mine').then(id => { if (id) window.yahangGo('pfight', id); }).catch(() => {}); }
  } finally { busy = false; tickCooldown(); }
}
function refreshVitals() {
  if (pcOn) { const c = store.character, box = $('.raid-act .raid-me .pc-vits', host); if (c && box) box.innerHTML = vitsPC(c); mountHotbar(host, hbOpts); tray.redraw(); return; }
  const c = store.character, box = $('.me-bars', host); if (!c || !box) return;
  box.innerHTML = `<div class="vital"><span>체력</span><b>${c.health}</b>${bar(c.health, 100, 'hp')}</div>
    <div class="vital"><span>정신</span><b>${c.mental}</b>${bar(c.mental, 100, 'mp')}</div>
    <div class="vital"><span>${spOf()[0]}</span><b>${c.spiritual_power}</b>${bar(c.spiritual_power, 100, spOf()[1])}</div>`;
  tray.redraw();
}
async function refreshCharacter() {
  const { loadCharacter } = await import('../core.js');
  await loadCharacter({ hud: true, field: true }).catch(() => {});
}
function applyMe(r) {
  const c = store.character;
  if (!r?.me || !c) return import('../core.js').then(m => m.loadCharacter()).catch(() => {});
  Object.assign(c, r.me); store.charAt = Date.now(); emit('character', c);
  return Promise.resolve();
}

function floats(r, foe, me) {
  const put = (layer, text, cls, color) => { if (!layer) return; const s = document.createElement('span'); s.className = `float ${cls}`; s.textContent = text; if (color) s.style.color = color; layer.append(s); setTimeout(() => s.remove(), 1100); };
  if (r.damage) put(foe, `-${r.damage}`, r.crit ? 'crit' : 'dmg');
  if (r.taken) put(me, `-${r.taken}`, 'hurt');
  return put;
}
function pulse(sel, cls, ms) { const n = sel instanceof Element ? sel : $(sel, host); if (!n) return; n.classList.remove(cls); void n.offsetWidth; n.classList.add(cls); setTimeout(() => n.classList.remove(cls), ms); }
function hitFx(r, action, ended, before = {}) {
  const kind = (data.weapon?.type || 'melee'), sec = $('.battle, .bt-wrap', host);
  const foe = ended ? fixedOver($('#foe', host)) : $('#foe-float', host), mel = ended ? fixedOver($('#me', host)) : $('#me-float', host);
  const put = floats(r, foe, mel);
  if (r.damage) {
    inkFx(foe, kind === 'ranged' ? 'arrow' : kind === 'magic' ? 'burst' : 'slash', { tone: action === 'skill' ? 'gold' : '' });
    pulse('#foe', 'hit-flash', 260);
    pulse('#foe', r.crit ? 'shake-big' : 'shake', r.crit ? 520 : 360);
    pulse('#bt-pic', r.crit ? 'mon-hit-big' : 'mon-hit', r.crit ? 520 : 380);
    if (r.crit) { pulse(sec, 'crit-flash', 420); inkFx(foe, 'crit'); }
  }
  if (action === 'guard') inkFx(mel, 'guard', { tone: 'gold' });
  if (r.taken) {
    const hard = r.taken >= 15;
    setTimeout(() => inkFx(mel, 'claw', { tone: 'bad' }), action === 'guard' ? 160 : 0);
    pulse('#me', 'hurt-flash', 380);
    pulse('#me', hard ? 'shake-big' : 'shake', hard ? 520 : 360);
    if (hard) pulse(sec, 'shake-screen', 420);
  }
  const now = r.me || { health: r.health };
  const gains = [['hp', now.health - before.hp, 'var(--ok)'], ['mp', now.mental - before.mp, 'var(--mp)'], ['sp', now.spiritual_power - before.sp, `var(--${spOf()[1]})`], ['er', before.er - now.erosion, 'var(--er)']]
    .filter(([, d]) => Number.isFinite(d) && d > 0);
  if (!gains.length && r.heal) gains.push(['hp', r.heal, 'var(--ok)']);
  gains.forEach(([k, d, col], i) => setTimeout(() => { inkFx(mel, 'rise', { color: col }); put(mel, `${k === 'er' ? '침식 −' : '+'}${d}`, 'heal', col); }, i * 180));
  if (ended && r.ended === 'victory') pulse('#foe', 'foe-down', 900);
}
function sfx(r) {
  const say = k => window.dispatchEvent(new CustomEvent('yh-sfx', { detail: k }));
  const hit = r.crit || r.damage ? hitSfx(store.character?.job_key, !!r.crit) : null;
  if (r.ended === 'victory') { if (hit) { say(hit); setTimeout(() => say('victory'), 280); } else say('victory'); return; }
  say(r.ended === 'defeat' ? 'defeat' : hit || (r.heal ? 'heal' : r.taken ? 'hurt' : 'guard'));
}

function fleeCard(ok, r, foe) {
  const c = store.character || {};
  const hp = Math.max(0, Math.round(r.health ?? c.health ?? 0));
  const lines = (r.lines || []).slice(-3);
  openModal({ title: ok ? '도주 성공' : '도주 실패', body: `<div class="end-card ${ok ? 'fled' : 'lose'}">
    <p class="lead">${ok ? esc(`${foe}에게서 무사히 달아났습니다.`) : esc(`${foe}에게서 달아나지 못했습니다.`)}</p>
    <div class="stat-tiles"><div><span>받은 피해</span><b>${r.taken ? `-${fmt.num(r.taken)}` : '없음'}</b></div><div><span>남은 체력</span><b>${hp} / 100</b></div></div>
    ${bar(hp, 100, 'hp')}
    ${lines.length ? `<ul class="end-lines">${lines.map(l => `<li>${esc(l)}</li>`).join('')}</ul>` : ''}
    <p class="muted small">${ok ? '전리품은 없습니다. 이 지역에서 계속 탐색할 수 있습니다.' : '요괴가 다음 행동을 이어 갑니다. 다시 도망치거나 맞서 싸우세요.'}</p>
    <button class="btn primary block" data-close>${ok ? '계속 탐색' : '전투로 돌아가기'}</button></div>` });
}
function showFleeFail(r, foe) { fleeCard(false, r, foe); }

function showEnd(r, foe) {
  const x = r.result || {};
  if (r.ended === 'victory') {
    const loot = Object.entries(x.loot || {});
    openModal({ title: '토벌 성공', body: `<div class="end-card win">
      <p class="lead">${esc(`${x.monster || '요괴'}을(를)`)}${x.rank === 'guardian' ? ' (우두머리)' : x.rank === 'elite' ? ' (정예)' : ''} 쓰러뜨렸습니다.</p>
      <div class="stat-tiles"><div title="${esc(xpNote())}"><span>경험치</span><b>+${fmt.num(xpGot(x.xp))}</b>${xpPct() !== 100 ? `<small class="muted">${xpPct() > 100 ? '덤' : '조절'} ${xpPct()}%</small>` : ''}${x.mentor_xp > 0 ? `<small class="mt-got">선배 덤 · ${esc(x.mentor)}</small>` : ''}</div><div><span>전</span><b>+${fmt.num(x.gil)}</b></div></div>
      <h3 class="sub-h">전리품</h3><ul class="loot">${loot.map(([k, n]) => `<li>${esc(nameOf(k))} <b>×${n}</b></li>`).join('') || '<li>없음</li>'}</ul>
      <p class="muted small">${x.borrowed ? '이야기를 따라 흘러든 요괴라 거둘 것이 남지 않았습니다. 할 일에는 셉니다.' : '가방이 가득 차면 넘치는 전리품은 두고 옵니다.'}</p>
      <button class="btn primary block" data-close>계속 탐색</button></div>` });
  } else if (r.ended === 'defeat') {
    openModal({ title: '쓰러졌습니다', body: `<div class="end-card lose"><p class="lead">${esc(x.monster)}에게 쓰러졌습니다.</p>
      <p>전투불능 상태입니다. 같은 지역의 조사원이 구조하거나, 회생 부적을 쓰거나, 본부 구조대를 부를 수 있습니다. ${GAMEDATA.rescue.death_h}시간 안에 일어나지 못하면 목숨을 잃습니다.</p>
      <button class="btn primary block" data-close>확인</button></div>` });
  } else if (r.ended === 'fled') {
    fleeCard(true, r, x.monster || foe || '요괴');
  }
}

const vitsPC = c => `${vitHtml('체력', c.health, 'hp', c.health < 35)}${vitHtml(spOf()[0], c.spiritual_power, spOf()[1])}${vitHtml('정신', c.mental, 'mp')}`;
const hbOpts = {
  get job() { return store.character?.job_key; },
  inv: () => store.character?.inventory || {},
  items: () => trayList({}, Infinity).map(([k]) => k),
  useItem: id => send('item', id),
};
function drawPC(fresh = []) {
  const b = data.battle, c = store.character, w = data.weapon || { type: 'melee', name: '맨손' };
  const intent = b.gimmick ? [b.gimmick.name, b.gimmick.burst ? '모은 기운이 터지려 한다.' : b.gimmick.tell, b.gimmick.burst ? 3 : 2] : (INTENT[b.intent] || INTENT.strike);
  const skill = SKILL[c.job_key] || ['기술', ''];
  if (c.job_key === 'tamer' && !b.pet) weakNote('pet');
  const ready = Number(b.pfx?.skill_ready || 0), skillWait = Math.max(0, ready - (Number(b.turn || 0) + 1));
  const medUsed = c.job_key === 'medic' && !!b.pfx?.med_used, skillCost = GAMEDATA.jobSkillCost?.[c.job_key] ?? 12;
  const pf = b.pfx || {};
  const myFx = [pf.pshield > 0 ? fxIc('bubble', 1, '보호막', `받는 피해를 ${pf.pshield}만큼 막아 줍니다`, pf.pshield) : '', pf.zin > 0 ? fxIc('knot', 1, '산가지 진', `받는 피해가 줄어듭니다(${pf.zin}턴 남음)`, pf.zin) : '', pf.bound ? fxIc('chain', 0, '붙잡힘', '요괴에게 붙잡혀 있습니다') : '',
    ...(data.gear_warn || []).filter(g => g.slot === 'weapon' || g.slot === 'armor').map(g => fxIc('wrench', 0, `${g.slot === 'weapon' ? '무기' : '방어구'} ${g.dur > 0 ? '닳음' : '부서짐'}`, g.dur > 0 ? '내구도가 적어 성능이 떨어집니다' : '부서져 효과가 없습니다'))].join('');
  const foeFx = Object.entries(b.fx || {}).filter(([k, v]) => v && FX[k]).map(([k]) => { const [ic, good, tip] = FX_IC[k] || ['spark', 0, '']; return fxIc(ic, good, FX[k], tip); }).join('');
  const pct = Math.max(0, Math.min(100, (Number(b.hp) || 0) / (b.max_hp || 1) * 100));
  const log = (b.log || []).slice(-30);
  const atk = c.job_key === 'spearman' ? `<button class="btn primary act sp-atk" data-a="attack" data-pf="attack" title="${esc(`${w.name} · ${spearTitle(pf.chain)}`)}">${spearRing(pf.chain, spearInner(`${STYLE[w.type] || '근접'} 공격`, pf.chain))}<i class="cd"></i></button>`
    : `<button class="btn primary act" data-a="attack" data-pf="attack" title="${esc(w.name)}">${icon('sword', 16)}<span>${STYLE[w.type] || '근접'} 공격</span><i class="cd"></i></button>`;
  const me = { id: c.owner_id, name: c.character_name, job: c.job_key, level: c.level, hp: c.health };
  pcOn = true; document.body.classList.toggle('fight-wide', true);
  host.innerHTML = `<div class="raid-wrap pf-wrap bt-wrap playing">
    ${fightCol('l', `<section class="panel raid-boss has-wellbg">${sceneBg()}<div class="panel-body">
      <div class="pf-stage" id="foe"><div class="pf-turnbox pf-ttop"></div>
        <div class="pf-bosspic ${b.rank === 'guardian' ? 'big' : ''}" id="bt-pic"><div class="raid-hp pf-hp"><div class="bar boss"><span style="width:${pct}%"></span><i class="bar-name">${fmt.num(b.hp)} / ${fmt.num(b.max_hp)}</i><div class="bt-fx">${foeFx}</div></div><b>${fmt.num(b.hp)} / ${fmt.num(b.max_hp)}</b></div><b class="foe-name">${foeTitle({ name: b.name, level: b.level, rank: b.rank, kindName: b.kind_name, type: w.type, job: c.job_key, infoId: 'mech-info' })}</b>${monsterPic(KIND_KEY[b.kind_name])}</div>
        <div class="pf-turnbox pf-tbot"><div class="pf-turn mine">${icon('sword', 15)}<b>내 차례입니다</b><span>행동을 고르면 바로 풀립니다</span></div></div>
        <div class="float-layer" id="foe-float"></div></div>
      <div class="foe-moves">${intentHtml(intent)}</div>
    </div></section>
    <section class="panel raid-act my-turn"><div class="panel-body">
      <div class="raid-me" id="me"><span class="pc-vits">${vitsPC(c)}</span><div class="raid-mine"><span class="rm-fx">${myFx}</span></div><div class="float-layer" id="me-float"></div></div>
      ${c.job_key === 'tamer' ? `<p class="weapon-line pet-line small">${icon('heart', 14)} ${b.pet ? `${esc(b.pet.name)} · 힘 ${petPow(b.pet)}%` : '<span class="bad-text">데리고 다니는 동무가 없습니다</span>'}</p>` : ''}
      <div class="raid-buttons pf-btns">${atk}
        <button class="btn act" data-a="skill" data-pf="skill" ${medUsed || skillWait ? 'data-wait="' + (medUsed ? 99 : skillWait) + '"' : ''} title="${esc(`${skill[0]}: ${skill[1]}`)}">${icon('spark', 16)}<span>${esc(skill[0])}${medUsed ? ' (씀)' : skillWait ? ` (${skillWait}턴 뒤)` : ''}</span><i class="cd"></i></button>
        <button class="btn act" data-a="guard" data-pf="guard">${icon('shield', 16)}<span>방어</span><i class="cd"></i></button>
        <button class="btn act" data-a="item" id="pf-items" type="button">${icon('heart', 16)}<span>물품</span><i class="cd"></i></button>
      </div>
      <div class="raid-buttons pf-btns wl-sp">
        <button class="btn act" data-a="flee" type="button" title="민첩이 높을수록 잘 달아납니다">${icon('back', 16)}<span>도주</span><i class="cd"></i></button>
        ${b.sneak != null ? `<button class="btn act" data-sneak type="button" title="성공 ${b.sneak}% · 실패하면 요괴가 먼저 덤벼듭니다. 첫 차례에만 쓸 수 있습니다.">${icon('eye', 16)}<span>기척 숨기기 · ${b.sneak}%</span><i class="cd"></i></button>` : ''}
        ${callOpt ? `<button class="btn" id="act-call" type="button" title="같은 곳의 파티원에게 합류 알림(60초) · 합류한 사람마다 요괴 체력이 늘고, 이기면 경험치를 한 사람마다 10% 더 받습니다">${icon('users', 16)}<span>동료 부르기 · ${callOpt.call}명</span></button>` : ''}
      </div>
      <p class="muted small pf-skdesc">${esc(skill[0])}: ${esc(skill[1])}${skillCost && !medUsed ? ` · ${c.job_key === 'bloodknight' ? '체력 15 · ' : ''}${spOf()[0]} ${skillCost}` : ''}</p>
    </div></section>
    ${logBox(`<h2>${icon('scroll', 16)} 전투 기록</h2>`, `<ol class="raid-log">${log.slice().reverse().map((l, i) => logRow(`no-time ${i < fresh.length ? 'new' : ''}`, esc(l))).join('') || '<li class="muted">아직 기록이 없습니다.</li>'}</ol>`)}`)}
    ${fightCol('r', `<section class="panel raid-members"><header class="panel-head"><h2>${icon('users', 16)} 함께 선 이 1명</h2></header><div class="panel-body">
      <ul class="raid-mem pf-mem">${memberLi(me, { me: true, turn: true, sub: esc(JOB[c.job_key] || '') })}</ul>
      <div class="dm-host" id="bt-meter"></div></div></section>`)}
  </div>`;
  mountMeter($('#bt-meter', host), [{ ...me, me: true, dmg: acc?.dmg || 0, taken: acc?.taken || 0, heal: acc?.heal || 0, share: 100 }], 0);
  $('#mech-info', host)?.addEventListener('click', () => openModal({ title: `갈래 · ${b.kind_name}`, body: `<p>${esc(b.kind_desc || '')}</p>
    ${b.eff ? `<p class="small">상성: 근접 ×${b.eff.melee} · 원거리 ×${b.eff.ranged} · 술법 ×${b.eff.magic}${kindJobs(b.eff).length ? ` · ${esc(kindJobs(b.eff).map(j => JOB[j] || '').join('·'))} +20%` : ''}</p>` : '<p class="muted small">이 요괴를 한 번 쓰러뜨리면 일지 › 도감에 상성과 수법 대처법이 적힙니다.</p>'}` }));
  $$('[data-a]', host).forEach(btn => btn.onclick = () => { const a = btn.dataset.a; if (a === 'item') { tray.open(); return; } send(a); });
  const cb = $('#act-call', host); if (cb && callOpt?.onCall) cb.onclick = () => callOpt.onCall(cb);
  $('[data-sneak]', host)?.addEventListener('click', () => send('sneak'));
  mountHotbar(host, hbOpts);
  fitFight(host);
  clearInterval(cdTimer); cdTimer = setInterval(tickCooldown, 50); tickCooldown();
}
