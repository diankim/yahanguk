import { store, rpc, act, ask, esc, icon, guard, $, $$, fmt, openModal, closeModal } from './core.js';
import { load } from './views/common.js';
import { untradeNote, giveable } from './views/services.js';
import { pickRows, openItemPick, bundleChips } from './views/itempick.js';
import { loadLocks } from './views/item.js';
import { playDialogue } from './factionquest.js';
import { NPC_LOOKS, NPC_DESIGNS } from './housing/npcs.js';
import { avatarImage, registerDesigns, AV, accOf, ACCS } from './housing/avatarsprite.js';
import { KIN } from './rules.js';
import { helpQ } from './tips.js';
import { kinTokenSvg } from './kintoken.js';

let ready = false;
export function kinLook(npc) {
  if (!ready) { registerDesigns(NPC_DESIGNS); ready = true; }
  return NPC_LOOKS[npc] || null;
}
const bondAgain = () => import('./bond.js').then(m => m.loadBond(true)).catch(() => {});

const DRESS = ['top', 'bottom', 'acc', 'acc2', 'acc3'];
export function kinLookOf(k) {
  const base = kinLook(k?.npc); if (!base) return null;
  const d = k?.dress?.look; if (!d) return base;
  if (k.dress.designs) registerDesigns(k.dress.designs);
  const l = { ...base };
  for (const s of ['top', 'bottom']) if (d[s]) { l[s] = d[s]; if (d[s + '_d']) l[s + '_d'] = d[s + '_d']; else delete l[s + '_d']; }
  for (const s of ACCS) if (s in d) { if (d[s]) l[s] = d[s]; else delete l[s]; }
  return l;
}
export const kinFaceOf = (k, scale = 2) => { const l = kinLookOf(k); return l ? avatarImage(l, { scale, crop: [2, 0, 26, 26] }) : ''; };
const KD_CROP = { top: [4, 22, 22, 12], bottom: [5, 27, 20, 9], acc: null };
export async function openKinDress(k, after) {
  const snap = await load('world_avatar_get', undefined, { maxAge: 600000 });
  registerDesigns(snap.designs || {});
  const owned = snap.owned || [];
  let d = { ...(k.dress?.look || {}) }, tab = 'top', accK = 'acc';
  const nm = (s, v) => (s === 'acc' ? accOf(v) : AV[s]?.[v])?.name || '';
  const keysOf = s => owned.filter(x => x.startsWith(s + ':') && !x.includes('@')).map(x => x.slice(s.length + 1)).filter(v => s === 'acc' ? accOf(v) : AV[s]?.[v]);
  const woven = s => owned.filter(x => x.startsWith(s + ':@')).map(x => x.split('@')[1]).filter(id => snap.designs?.[id]?.base);
  const look = dd => kinLookOf({ npc: k.npc, dress: { look: dd } });
  const img = (dd, crop, scale = 3) => { const l = look(dd); return l ? avatarImage(l, { scale, crop }) : ''; };
  const withSlot = (s, v, id) => { const n = { ...d }; if (v === null) { delete n[s]; if (s !== 'acc' && !s.startsWith('acc')) delete n[s + '_d']; return n; }
    n[s] = v; if (s === 'top' || s === 'bottom') { if (id) n[s + '_d'] = Number(id); else delete n[s + '_d']; } return n; };
  const tile = (on, attrs, src, title, mark = '') => `<button type="button" class="lk-opt${on ? ' on' : ''}" ${attrs} title="${esc(title)}" aria-label="${esc(title)}">${mark}<img src="${src}" alt=""></button>`;
  const m = openModal({ title: KIN.dressTitle(k.name), wide: true, body: '<div class="kin-dress"></div>' });
  const box = $('.kin-dress', m);
  const draw = () => {
    const s = tab === 'acc' ? accK : tab, crop = KD_CROP[tab];
    const curV = d[s], curD = d[s + '_d'];
    let grid = tile(!(s in d), `data-kdv="__keep"`, img(withSlot(s, null), crop), KIN.dressKeep, `<em class="lk-accn kd-keep">${esc(KIN.dressKeep)}</em>`);
    if (tab === 'acc') grid += tile(s in d && !curV, `data-kdv=""`, img(withSlot(s, ''), crop), KIN.dressNone, `<em class="lk-accn kd-keep">${esc(KIN.dressNone)}</em>`);
    grid += keysOf(tab).map(v => tile(curV === v && !curD, `data-kdv="${esc(v)}"`, img(withSlot(s, v), crop), nm(tab, v))).join('');
    const ws = tab === 'acc' ? [] : woven(tab);
    const accBar = tab === 'acc' ? `<div class="lk-accs">${ACCS.map((a, i) => `<button type="button" class="lk-acck${a === accK ? ' on' : ''}" data-kdacc="${a}"><b>${i + 1}</b><span>${esc(!(a in d) ? KIN.dressKeep : nm('acc', d[a]) || '비어 있음')}</span></button>`).join('')}</div>` : '';
    box.innerHTML = `<div class="lk-wrap">
      <div class="panel lk-stage"><img class="lk-big" src="${img(d, null, 6)}" alt="">
        <div class="lk-side"><div class="lk-frames">${['stand', 'blink', 'walk'].map(f => { const l = look(d); return l ? `<img src="${avatarImage(l, { frame: f, scale: 2 })}" alt="">` : ''; }).join('')}</div>
          <p class="muted small">${esc(KIN.dressTip)}</p>
          <div class="lk-act"><button type="button" class="btn ghost sm" data-kd-reset>${esc(KIN.dressReset)}</button><button type="button" class="btn primary sm" data-kd-save>${icon('palette', 16)} ${esc(KIN.dressSave)}</button></div></div></div>
      <div class="panel lk-pick">
        <div class="lk-tabs" role="tablist">${['top', 'bottom', 'acc'].map(t => `<button type="button" role="tab" class="lk-tab${t === tab ? ' on' : ''}" data-kdtab="${t}" title="${esc(KIN.dressSlot[t])}"><img src="${img(d, KD_CROP[t] || [0, 0, 30, 34], 2)}" alt=""><span>${esc(KIN.dressSlot[t])}</span></button>`).join('')}</div>
        ${accBar}<div class="lk-grid">${grid}</div>
        ${ws.length ? `<p class="lk-cur">지은 도안</p><div class="lk-grid">${ws.map(id => { const ds = snap.designs[id]; return tile(String(curD) === id, `data-kdd="${esc(id)}" data-base="${esc(ds.base)}"`, img(withSlot(s, ds.base, id), crop), `도안 · ${ds.title || nm(tab, ds.base)}`); }).join('')}</div>` : ''}
        ${keysOf(tab).length || ws.length ? '' : `<p class="muted small">${esc(KIN.dressEmpty)}</p>`}
      </div></div>`;
  };
  box.addEventListener('click', e => {
    const t = e.target.closest('[data-kdtab]'), a = e.target.closest('[data-kdacc]'), v = e.target.closest('[data-kdv]'), w = e.target.closest('[data-kdd]');
    const s = tab === 'acc' ? accK : tab;
    if (t) { tab = t.dataset.kdtab; draw(); }
    else if (a) { accK = a.dataset.kdacc; draw(); }
    else if (v) { const val = v.dataset.kdv; d = val === '__keep' ? withSlot(s, null) : withSlot(s, val); if (tab === 'acc' && val && val !== '__keep') for (const x of ACCS) if (x !== s && d[x] === val) d[x] = ''; draw(); }
    else if (w) { d = withSlot(s, w.dataset.base, w.dataset.kdd); draw(); }
  });
  const save = (b, dd) => guard(b, async () => {
    const r = await rpc('world_kin_dress', { p_dress: dd });
    k.dress = r.dress ? { look: r.dress, designs: Object.fromEntries(Object.entries(snap.designs || {}).filter(([id]) => [r.dress.top_d, r.dress.bottom_d].map(String).includes(id))) } : null;
    closeModal(); after?.(); return r;
  });
  box.addEventListener('click', e => {
    const sv = e.target.closest('[data-kd-save]'), rs = e.target.closest('[data-kd-reset]');
    if (sv) save(sv, d); else if (rs) save(rs, {});
  });
  draw();
}
export const kinFace = (npc, scale = 2) => { const l = kinLook(npc); return l ? avatarImage(l, { scale, crop: [2, 0, 26, 26] }) : ''; };

export function playKin(name, ...talks) {
  const lines = [];
  for (const t of talks) for (const [s, x] of t?.lines || []) lines.push({ s: s || null, t: x });
  if (!lines.length) return;
  const cast = Object.fromEntries(lines.filter(l => l.s).map(l => [l.s, { name: l.s }]));
  playDialogue({ title: name || '백년지기', lines, cast });
}

export async function kinTalk(k, after) {
  const r = await act('world_kin_talk');
  if (!r) return;
  playKin(k.name, r.talk);
  bondAgain();
  after?.(r);
  return r;
}

export async function kinGreet(k) {
  const r = await rpc('world_kin_greet', { p_owner: k.owner });
  playKin(k.name, r.talk);
}

export async function kinWear(k, wear, after) {
  const r = await act('world_kin_wear', { p_wear: wear });
  bondAgain();
  after?.(r);
  return r;
}

export async function kinRoom(room, after) {
  const r = await act('world_kin_room_set', { p_room: room });
  after?.(r);
  return r;
}

export async function kinGift(k, after) {
  const [inv] = await Promise.all([load('world_inventory_snapshot', undefined, { maxAge: 10000 }).catch(() => null), loadLocks()]);
  const have = inv?.inventory || store.character?.inventory || {};
  const ref = new Map((inv?.catalog || []).map(i => [i.id, i]));
  const rows = pickRows(giveable(have, ref, false).map(([id, n]) => ({ id, have: n, max: 1 })), inv?.catalog);
  const note = untradeNote(have, ref, false);
  let sel = {};
  const m = openModal({ title: `${k.name}에게 선물`, body: `<form class="kin-gift">
    <p class="desc">${esc(KIN.giftTip(k.name, k.line_name, k.npc))}</p>
    <div class="chips" data-gift-chips></div>
    <button class="btn small dt-pick" type="button" data-gift-add ${rows.length ? '' : 'disabled'}>${icon('bag', 15)}<span>가방에서 고르기</span></button>
    ${note}
    <button class="btn primary block" type="submit">${icon('heart', 16)}<span>건네기</span></button></form>` });
  const f = $('.kin-gift', m);
  const draw = () => { const box = $('[data-gift-chips]', f); box.innerHTML = bundleChips(sel); $$('[data-rm]', box).forEach(x => x.onclick = () => { sel = {}; draw(); }); };
  draw();
  $('[data-gift-add]', f).onclick = () => openItemPick({ title: '건넬 물품', rows, many: true, picked: sel, kinds: 1, okText: '이대로 고르기', note, onDone: p => { sel = Object.fromEntries(Object.keys(p).slice(0, 1).map(id => [id, 1])); draw(); } });
  f.onsubmit = e => {
    e.preventDefault();
    const [id] = Object.keys(sel); if (!id) return;
    guard(f.querySelector('button[type=submit]'), async () => {
      const r = await act('world_kin_gift', { p_item: id });
      closeModal();
      playKin(k.name, r.talk, r.reward_talk);
      after?.(r);
      return r;
    });
  };
}

export function kinSectionHtml(v) {
  if (!v) return '';
  const tok = `${kinTokenSvg(v.npc, 16)}「${esc(v.token)}」`;
  let body;
  if (v.mine) {
    body = `<p>${esc(v.name + '이(가)')} 내 백년지기입니다 · 정표 ${tok}${v.wear ? ' <span class="chip ok">차는 중</span>' : ' <span class="chip">벗어 둠</span>'}</p>
      <p class="muted small">${esc(KIN.mineTip)}</p>
      <div class="btn-row"><button type="button" class="btn small" data-kin-break data-here="백년지기 끊기">끊기</button></div>`;
  } else if (v.can_make) {
    body = `<p>${esc(KIN.offer(v.name, v.token, v.cost, v.again))}</p>
      <div class="btn-row"><button type="button" class="btn small primary" data-kin-make data-here="백년지기 맺기">${icon('knot', 14)} 백년지기 맺기 · ${fmt.jeon(v.cost)}</button></div>`;
  } else {
    body = `<p class="muted small">${esc(v.why || '')}${v.rebond_until ? ` · ${esc(fmt.when(v.rebond_until))}부터` : ''}</p>`;
  }
  return `<section class="kin-sec"><h3>${icon('knot', 15)} 백년지기 ${helpQ(KIN.tip(), '백년지기 안내')}</h3>${body}</section>`;
}

export function bindKinSection(box, v, redraw) {
  $('[data-kin-make]', box)?.addEventListener('click', e => guard(e.currentTarget, async () => {
    if (!(await ask(KIN.makeAsk(v.name, v.token, v.cost), { title: '백년지기 맺기', ok: '맺기' }))) return;
    const r = await act('world_kin_make', { p_npc: v.npc });
    playKin(v.name, r.talk);
    bondAgain();
    redraw?.(r.view);
    return r;
  }));
  $('[data-kin-break]', box)?.addEventListener('click', e => guard(e.currentTarget, async () => {
    if (!(await ask(KIN.breakAsk(v.name, v.token), { title: '백년지기 끊기', ok: '끊기', danger: true }))) return;
    const r = await act('world_kin_break');
    playKin(v.name, r.talk);
    bondAgain();
    redraw?.(r.view);
    return r;
  }));
}
