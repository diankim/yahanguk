import { CHEER_NAME, REBOND } from './rules.js';
import { openLiveEvent, eventLogHtml } from './liveevent.js';
import { store, rpc, act, ask, esc, icon, guard, $, $$, fmt, openModal, closeModal, openLayer, closeLayers, nameOf } from './core.js';
import { cardName } from './views/card.js';
import { load } from './views/common.js';
import { GAMEDATA } from './gamedata.js';
import { untradeNote, giveable } from './views/services.js';
import { pickRows, openItemPick, bundleChips } from './views/itempick.js';
import { loadLocks } from './views/item.js';
import { kinTokenSvg } from './kintoken.js';
import { helpLine } from './tips.js';

export const TOKENS = {
  knot: ['연리 매듭', '두 가닥을 엮어 풀리지 않게 맺은 매듭', 'M7 9a3 3 0 106 0 3 3 0 10-6 0M11 9a3 3 0 106 0 3 3 0 10-6 0M12 12v8M10 20h4'],
  jade: ['반쪽 옥패', '둘로 쪼개 하나씩 나눠 가진 옥패', 'M12 3a9 9 0 000 18zM12 8a4 4 0 000 8M12 3v18'],
  heart: ['동심결', '한마음으로 맺은 매듭', 'M12 20s-7-4.5-7-10a4 4 0 017-2.5A4 4 0 0119 10c0 5.5-7 10-7 10zM9 11h6'],
  ring: ['쌍가락지', '한 쌍으로 지은 은가락지', 'M9 14a4 4 0 100-8 4 4 0 000 8zM15 18a4 4 0 100-8 4 4 0 000 8z'],
  duck: ['원앙 노리개', '늘 짝지어 다니는 원앙을 새긴 노리개', 'M5 15c0-3 2-5 5-5 1-2 3-3 5-2-1 1-1 2-1 3 2 1 3 3 3 4H5zM12 19v3'],
  mirror: ['달 거울 조각', '한 거울을 둘로 나눈 달빛 조각', 'M12 3a8 8 0 108 8 6 6 0 01-8-8zM12 19v3'],
};
export const tokenSvg = (k, size = 22) => `<svg class="ico token-ico" viewBox="0 0 24 24" width="${size}" height="${size}" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="${TOKENS[k]?.[2] || TOKENS.knot[2]}"/></svg>`;

let snap = null, loading = null, snapAt = 0;
export const bond = () => snap?.bond || null;
export const bondSnap = () => snap;
window.addEventListener('yh-note', e => { if (/bond|kin|wedding|housing_merge/.test(e.detail?.kind || '')) snapAt = 0; });
export async function loadBond(force) {
  if (force === 'stale') force = Date.now() - snapAt > 300000;
  if (snap && !force) return snap;
  if (loading) return loading;
  loading = rpc('world_bond_snapshot').then(s => { snap = s || {}; snapAt = Date.now(); window.dispatchEvent(new CustomEvent('yh-bond', { detail: snap })); return snap; })
    .catch(() => snap || {}).finally(() => { loading = null; });
  return loading;
}
const refresh = () => loadBond(true);
const WED = GAMEDATA.wedding;
const delayName = m => m < 60 ? `${m}분 뒤` : `${m / 60}시간 뒤`;
function cheerRow(caps, me, wait, pet) {
  return `<div class="btn-row wed-cheers">${Object.entries(caps).filter(([k]) => k !== 'pet' || pet).map(([k, n]) => {
    const used = me[k] || 0;
    return `<button class="btn small" data-cheer="${k}" data-cap="${used >= n ? 1 : ''}" ${used >= n || wait ? 'disabled' : ''}>${CHEER_NAME[k] || k}${k === 'pet' ? ` · ${esc(pet)}` : ''} ${used}/${n}</button>`;
  }).join('')}</div>`;
}
export function openWedding(wedId) {
  return openLiveEvent({
    title: '혼례', every: 4000, scene: () => 'wedding',
    read: () => rpc('world_wedding_view', { p_wed: wedId }), over: v => !v || ['done', 'cancelled'].includes(v.status), topic: v => v.wed_id ? `wed:${v.wed_id}` : '',
    draw: (ctx, v) => {
      const box = ctx.box;
      if (!v) return;
      const live = ['ready', 'ceremony'].includes(v.status), me = v.me || {};
      const startIn = new Date(v.starts_at) - ctx.now();
      const desc = `<p class="desc">${esc(`${v.a}과(와) ${v.b}의 혼례`)} · ${esc(v.place)}${v.status === 'done' ? ' · 끝남' : startIn > 0 ? ` · ${fmt.remain(startIn)} 뒤 시작` : ''} · 하객 ${fmt.num(v.guests)}명</p>`;
      const logHtml = eventLogHtml(v, '<li class="muted">곧 혼례가 시작됩니다.</li>');
      const wish = $('#wed-wish', box);
      if (wish && document.activeElement === wish) {
        const d = $('.desc', box); if (d) d.outerHTML = desc;
        const lg = $('.wed-log', box); if (lg) { lg.innerHTML = logHtml; lg.scrollTop = lg.scrollHeight; }
        return;
      }
      const kept = wish?.value || '';
      const ru = v.rules || WED, max = ru.wish_max, open = live && startIn <= 0;
      const lastAt = me.last_at ? new Date(me.last_at).getTime() : 0, readyAt = lastAt ? lastAt + ru.gap_s * 1000 : 0;
      const wait = readyAt > ctx.now();
      const acts = !open ? '' : v.couple
        ? (v.here ? `${cheerRow(ru.couple, me, wait, v.my_pet)}<p class="muted small wed-gap">단추 사이 ${ru.gap_s}초<span data-wed-wait></span></p>` : `<p class="hint">${icon('pin', 14)} ${esc(v.place)}에 있어야 하객에게 절하고 떡을 돌릴 수 있습니다.</p>`)
        : (v.here ? `${cheerRow(ru.guest, me, wait, v.my_pet)}
          ${me.wished ? '' : `<div class="wed-wish"><textarea id="wed-wish" rows="2" maxlength="${max}" placeholder="두 사람에게 건넬 축사 한마디 (한 번만 보낼 수 있습니다)"></textarea><div class="wed-wish-foot"><small class="muted" id="wed-wish-n">0 / ${max}자</small><button class="btn small primary" data-cheer="wish" ${wait ? 'disabled' : ''}>축사 보내기</button></div></div>`}
          <p class="muted small wed-gap">단추 사이 ${ru.gap_s}초<span data-wed-wait></span> · 끝날 때 그곳에 있으면 혼례 떡을 받습니다.</p>` : `<p class="hint">${icon('pin', 14)} ${esc(v.place)}에 가면 하객으로 축하할 수 있습니다.</p>`);
      box.innerHTML = `${desc}
      <ol class="raid-log wed-log">${logHtml}</ol>
      ${acts}`;
      const log = $('.wed-log', box); if (log) log.scrollTop = log.scrollHeight;
      const w2 = $('#wed-wish', box);
      if (w2) { const cnt = () => { const n = $('#wed-wish-n', box); if (n) n.textContent = `${w2.value.length} / ${max}자`; }; if (kept) w2.value = kept; cnt(); w2.addEventListener('input', cnt); }
      ctx.wait(readyAt, '[data-wed-wait]', '[data-cheer]');
      $$('[data-cheer]', box).forEach(b => b.onclick = () => guard(b, async () => {
        ctx.set(await rpc('world_wedding_cheer', { p_wed: wedId, p_kind: b.dataset.cheer, p_text: b.dataset.cheer === 'wish' ? $('#wed-wish', box)?.value : null })); return null;
      }));
    },
  });
}
const run = (b, fn, args, after) => guard(b, async () => { const r = await act(fn, args); await refresh(); after?.(); return r; });

export function bondPanelHtml(s) {
  const b = s?.bond, br = s?.broken, inc = s?.incoming || [], out = s?.outgoing;
  if (b) {
    const nextAt = b.next_at, pct = nextAt ? Math.min(100, Math.round(b.affinity / nextAt * 100)) : 100;
    return `
      <div class="bond-card">
        <div class="bond-token ${b.my_wear ? 'on' : ''}">${tokenSvg(b.token_key, 34)}</div>
        <div class="bond-main">
          <b>정인 · ${cardName(b.partner_id, b.partner_name)}</b>
          <small>${esc(b.token_name)} · 연리를 맺은 지 ${fmt.num(b.days + 1)}일째 · Lv.${b.partner_level || 1} · ${esc(b.partner_location || '')}</small>
          <div class="bond-stage"><span>인연 · ${esc(b.stage_name)}</span><span class="muted small">${fmt.num(b.affinity)}${nextAt ? ` / ${fmt.num(nextAt)}` : ''} · 오늘 +${b.gain_today}/100</span></div>
          <div class="bar xp"><span style="width:${pct}%"></span></div>
          <p class="small ${b.together ? 'ok' : 'muted'}">${b.together ? '연리의 기운: 회복량 +5% · 침식 -5%' : '연리의 기운은 둘 다 정표를 착용하고 같은 곳·같은 파티일 때 생깁니다.'}</p>
        </div>
      </div>
      <div class="bond-acts">
        <button class="btn small" data-bond="wear">${b.my_wear ? '정표 벗기' : '정표 착용'}</button>
        <button class="btn small" data-bond="hide">${b.my_hide ? '연리 보이기' : '연리 숨기기'}</button>
        <button class="btn small primary" data-bond="gift" ${b.gifted_today ? 'disabled' : ''}>${icon('plus', 14)}<span>${b.gifted_today ? '오늘 선물함' : '선물 보내기'}</span></button>
        ${b.married ? '<span class="chip ok">백년가약</span>' : `<button class="btn small" data-bond="wed" data-here="혼례 청하기">${icon('knot', 14)}<span>혼례 올리기</span></button>`}
        <button class="btn small ghost danger-text" data-bond="break">정표 파기</button>
      </div>
      ${helpLine(`인연은 정인과 같은 곳·같은 파티로 함께 토벌(+2)·탐색·채집(+1), 하루 한 번 안부 귓속말(+5${b.greeted_today ? ', 오늘 함' : ''})·선물(+10), 함께 원정 완주(+20)·구조(+20)로 하루 100까지 오릅니다. 인연 300·둘 다 Lv.20·주 이야기 6장을 마치면 혼례를 올릴 수 있습니다. 마음이 이어짐(100)·연리(300)·백년해로(700)에 이르면 둘 다 꾸미기를 받습니다. 정인을 구조하면 체력 50으로 일어납니다.${b.partner_hide || b.my_hide ? ' 지금은 다른 조사원에게 연리가 보이지 않습니다.' : ''}`, '인연 안내')}`;
  }
  return `
    ${br ? `<div class="bond-card broken"><div class="bond-token">${tokenSvg(br.token_key, 34)}</div><div class="bond-main"><b>깨진 정표 · ${esc(br.token_name)}</b>
      <small>${esc(br.partner_name || '정인')}님이 정표를 파기해 연리가 끝났습니다 (${fmt.time(br.ended_at)}, 함께한 날 ${fmt.num(br.days + 1)}일).</small></div>
      <button class="btn small" data-bond="clear">정리하기</button></div>` : ''}
    ${inc.length ? `<h3 class="sub-h">받은 마음 ${inc.length}</h3><ul class="spot-list">${inc.map(r => `<li><div class="bond-req">${tokenSvg(r.token_key, 26)}<div><b>${cardName(r.from_id, r.from_name)}님이 ${esc(`「${r.token_name}」을(를)`)} 건넸습니다</b>
      <small>${r.message ? `“${esc(r.message)}” · ` : ''}${fmt.remain(new Date(r.expires_at) - Date.now())} 남음</small></div></div>
      <div class="btn-row"><button class="btn small primary" data-bond-acc="${esc(r.request_id)}">받기</button><button class="btn small" data-bond-dec="${esc(r.request_id)}">돌려보내기</button></div></li>`).join('')}</ul>` : ''}
    ${out ? `<p class="hint">${tokenSvg(out.token_key, 18)} ${esc(out.to_name || '상대')}님에게 ${esc(`「${out.token_name}」을(를)`)} 건네고 답을 기다립니다 · ${fmt.remain(new Date(out.expires_at) - Date.now())} 남음 <button class="btn small ghost" data-bond="cancel">거두기</button></p>` : ''}
    ${!inc.length && !out ? `<p class="muted small">아직 정인이 없습니다. 친구의 조사원 카드에서 [연리 맺기]로 정표를 건네 마음을 전할 수 있습니다(둘 다 Lv.5 이상, 정표 짓는 값 300전 · 거절되거나 24시간이 지나면 돌려받음).</p>` : ''}
    ${s?.cooldown_until && new Date(s.cooldown_until) > new Date() ? `<p class="muted small">연리가 끝난 지 ${REBOND}가 지나지 않아 ${fmt.remain(new Date(s.cooldown_until) - Date.now())} 뒤부터 새로 맺을 수 있습니다.</p>` : ''}`;
}
export function bindBondPanel(root, redraw) {
  const after = () => redraw?.();
  $$('[data-bond-acc],[data-bond-dec]', root).forEach(b => b.onclick = () => run(b, 'world_bond_respond', { p_request: b.dataset.bondAcc || b.dataset.bondDec, p_accept: !!b.dataset.bondAcc }, after));
  $$('[data-bond]', root).forEach(b => b.onclick = async () => {
    const k = b.dataset.bond, cur = bond();
    if (k === 'wear') return run(b, 'world_bond_set', { p_wear: !cur?.my_wear, p_hide: null }, after);
    if (k === 'hide') return run(b, 'world_bond_set', { p_wear: null, p_hide: !cur?.my_hide }, after);
    if (k === 'cancel') return run(b, 'world_bond_cancel', {}, after);
    if (k === 'clear') return run(b, 'world_bond_clear', {}, after);
    if (k === 'gift') return openGift(after);
    if (k === 'wed') return openWedAsk(cur, after);
    if (k === 'break') {
      if (!(await ask(`「${cur?.token_name || '정표'}」을(를) 파기할까요?\n연리가 끝나고, ${cur?.partner_name || '정인'}님에게는 정표가 파기되었다고 알려집니다. ${REBOND} 동안은 새 연리를 맺을 수 없습니다.`, { title: '정표 파기', ok: '파기하기', danger: true }))) return;
      return run(b, 'world_bond_break', { p_reason: 'break' }, after);
    }
  });
}

export async function openPropose(targetId, targetName) {
  await loadBond();
  let pick = 'knot';
  const l = openLayer({ title: `${targetName}님에게 마음 전하기`, body: `<div class="bond-propose">
    <p class="desc">정표를 하나 골라 건네며 연리를 청합니다. 받아 주면 둘 다 같은 정표를 정표 칸에 지니게 되고, 서로를 「정인」이라 부릅니다.</p>
    <div class="token-grid" role="radiogroup" aria-label="정표">${Object.entries(TOKENS).map(([k, [n, d]]) => `<button class="token-pick ${k === pick ? 'on' : ''}" data-token="${k}" role="radio" aria-checked="${k === pick}">${tokenSvg(k, 30)}<b>${esc(n)}</b><small>${esc(d)}</small></button>`).join('')}</div>
    <label class="field"><span>전할 말 (100자까지, 없어도 됩니다)</span><input name="msg" maxlength="100" placeholder="예: 앞으로도 같은 길을 걸어요"></label>
    <p class="muted small">정표 짓는 값 300전이 듭니다. 거절되거나 24시간 안에 답이 없으면 돌려받습니다. 한 번에 한 사람에게만 마음을 전할 수 있습니다.</p>
    <button class="btn primary block" id="bond-send">${tokenSvg('heart', 16)}<span>정표를 건네며 마음 전하기</span></button></div>` });
  $$('[data-token]', l).forEach(b => b.onclick = () => { pick = b.dataset.token; $$('[data-token]', l).forEach(x => { x.classList.toggle('on', x === b); x.setAttribute('aria-checked', x === b); }); });
  $('#bond-send', l).onclick = e => guard(e.currentTarget, async () => {
    const r = await act('world_bond_propose', { p_target: targetId, p_token: pick, p_message: $('[name=msg]', l).value.trim() });
    closeLayers(); await refresh(); return r;
  });
}

async function openGift(after) {
  const b = bond(); if (!b) return;
  const [inv] = await Promise.all([load('world_inventory_snapshot', undefined, { maxAge: 10000 }).catch(() => null), loadLocks()]);
  const have = inv?.inventory || store.character?.inventory || {};
  const ref = new Map((inv?.catalog || []).map(i => [i.id, i]));
  const rows = pickRows(giveable(have, ref, true).map(([k, n]) => ({ id: k, have: n, max: Math.min(999, n) })), inv?.catalog);
  const note = untradeNote(have, ref, true);
  let sel = {};
  const m = openModal({ title: `${b.partner_name}님에게 선물`, body: `<form class="bond-gift">
    <p class="desc">하루에 한 번, 물품이나 전 가운데 하나를 보냅니다.</p>
    <div class="segmented" style="--n:2"><button type="button" data-gk="item" class="on">물품</button><button type="button" data-gk="gil">전</button></div>
    <fieldset class="dt-side" data-g="item"><legend>보낼 물품 (한 가지)</legend>
      <div class="chips" data-gift-chips></div>
      <button class="btn small dt-pick" type="button" data-gift-add ${rows.length ? '' : 'disabled'}>${icon('bag', 15)}<span>가방에서 고르기</span></button>
      ${note}</fieldset>
    <div data-g="gil" hidden><label class="field"><span>보낼 전 (가진 전 ${fmt.jeon(store.character?.gil || 0)})</span><input name="gil" type="number" min="1" value="10"></label></div>
    <button class="btn primary block" type="submit">${icon('plus', 16)}<span>보내기</span></button></form>` });
  const f = $('.bond-gift', m); let kind = 'item';
  const drawChips = () => {
    const box = $('[data-gift-chips]', f); box.innerHTML = bundleChips(sel);
    $$('[data-rm]', box).forEach(x => x.onclick = () => { sel = {}; drawChips(); });
  };
  drawChips();
  $('[data-gift-add]', f).onclick = () => openItemPick({ title: '선물할 물품', rows, many: true, picked: sel, kinds: 1, okText: '이대로 고르기', note, onDone: picked => { sel = picked; drawChips(); } });
  $$('[data-gk]', f).forEach(x => x.onclick = () => { kind = x.dataset.gk; $$('[data-gk]', f).forEach(y => y.classList.toggle('on', y === x)); $$('[data-g]', f).forEach(y => y.hidden = y.dataset.g !== kind); });
  f.addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.tagName === 'INPUT') e.preventDefault(); });
  f.onsubmit = e => {
    e.preventDefault();
    const [id, n] = Object.entries(sel)[0] || [];
    if (kind === 'item' && !id) return;
    const args = kind === 'item' ? { p_item: id, p_qty: Math.max(1, Number(n || 1)), p_gil: 0 } : { p_item: null, p_qty: 1, p_gil: Math.max(0, Number(f.gil.value || 0)) };
    guard(f.querySelector('button[type=submit]'), async () => { const r = await act('world_bond_gift', args); closeModal(); await refresh(); after?.(); return r; });
  };
}

function openWedAsk(cur, after) {
  const ds = WED.delays || [10];
  const m = openModal({ title: '혼례 청하기', body: `<form class="wed-ask">
    <p class="desc">${esc(cur?.partner_name || '정인')}님에게 혼례를 청합니다. 본부 정청이나 두 사람 가운데 한 사람의 세력 거점에 둘이 함께 있어야 하고, 비용은 둘이 1,500전씩입니다.</p>
    <p><b>정인이 받은 뒤 언제 시작할까요?</b></p>
    <div class="chips wed-delays">${ds.map((d, i) => `<button type="button" class="chip${i === 0 ? ' accent' : ''}" data-delay="${d}">${delayName(d)}</button>`).join('')}</div>
    <p class="muted small">정해지면 두 사람의 친구·모임원에게 초대 알림이 가고 전체 채팅에 「연리 소식」이 올라갑니다. 1시간 이상 뒤로 정하면 시작 ${WED.remind_min || 10}분 전에 한 번 더 알립니다. 혼례는 ${WED.run_min || 10}분 동안 이어집니다.</p>
    <button class="btn primary block" type="submit">${icon('knot', 16)}<span>혼례 청하기</span></button></form>` });
  const f = $('.wed-ask', m); let delay = ds[0];
  $$('[data-delay]', f).forEach(x => x.onclick = () => { delay = Number(x.dataset.delay); $$('[data-delay]', f).forEach(y => y.classList.toggle('accent', y === x)); });
  f.onsubmit = e => { e.preventDefault(); guard(f.querySelector('button[type=submit]'), async () => { const r = await act('world_wedding_ask', { p_delay: delay }); closeModal(); after?.(); return r; }); };
}

export function tokenRowHtml() {
  const b = bond(), k = snap?.kin;
  const kr = k ? `<li class="token-row">${kinTokenSvg(k.npc, 18)}<div><b>정표 · ${esc(k.token)}</b><small>${esc(k.name + '과(와)')} 백년지기${k.wear ? (k.on ? ' · 백년지기의 기운(회복량 +5% · 침식 -5%)' : ' · 별채에서 말을 걸면 하루 동안 회복량 +5% · 침식 -5%') : ''}</small></div>
    <button class="btn small ghost eq-off" data-kin-wear>${k.wear ? '벗기' : '착용'}</button></li>` : '';
  if (!b && kr) return kr;
  if (!b) return `<li class="empty-slot">${tokenSvg('knot', 18)}<div><b>정표</b><small>비어 있음 · 정인과 연리를 맺으면 정표를 지닙니다</small></div></li>`;
  return `<li class="token-row">${tokenSvg(b.token_key, 18)}<div><b>정표 · ${esc(b.token_name)}</b><small>${esc(b.partner_name)}님과의 연리 · ${esc(b.stage_name)}${b.together ? ' · 연리의 기운(회복량 +5% · 침식 -5%)' : ''}</small></div>
    <button class="btn small ghost eq-off" data-bond-wear>${b.my_wear ? '벗기' : '착용'}</button></li>${kr}`;
}
export function bindTokenRow(root) {
  $$('[data-bond-wear]', root).forEach(b => b.onclick = () => run(b, 'world_bond_set', { p_wear: !bond()?.my_wear, p_hide: null }));
  $$('[data-kin-wear]', root).forEach(b => b.onclick = () => run(b, 'world_kin_wear', { p_wear: !snap?.kin?.wear }));
}
