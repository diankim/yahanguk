import { rarTag, openModal, closeModal, ask, db, store, on, act, rpc, emit, loadCharacter, friendlyError, nameOf, esc, icon, guard, $, $$, fmt, empty, toast, bagLimit, bagUsed, bagPocket, isPocketGear, equippedIds, bar, registerNames, brief, MARKET_ONLY, stackOf, kindChip, userScrolledSince } from '../core.js';
import { hit } from '../changes.js';
import { load, loadPrices, chip, loading, errorBox, foldOpen, rarRow, loadEnh, enhTag, seed } from './common.js';
import { openItemInfo, loadLocks, isLocked, lockFree, lockTag } from './item.js';
import { helpQ, helpLine } from '../tips.js';
import { MARKET_SOLD, MARKET_EXPIRED, SHOP_CAP, WEAK_NAMES, MOUNT_REALM, TOKEN_CAP, MAT_KINDS, GEAR_KINDS, gearKindOf, GEAR_POCKET } from '../rules.js';
import { ownSlot, ownKind, fillOwned } from '../owned.js';
import { GAMEDATA as GD } from '../gamedata.js';
import { hqCount } from '../hq.js';
const MK_OPEN = GD.market?.open_max || 20;
import { pickCat, pickRows, pickerHtml, bindPicker, openItemPick, bundleChips, listRowAttrs, listFilterHtml, bindListFilter, qtyHtml, bindQty, qtyOf, actBox } from './itempick.js';

const localNames = new Map();
export const localAct = name => (localNames.get(name) || 0) > 0;
const actHere = async (name, args) => { localNames.set(name, (localNames.get(name) || 0) + 1); try { return await act(name, args); } finally { localNames.set(name, localNames.get(name) - 1); } };
const infoName = (id, label, cat) => `${kindChip(id, cat)}<button class="linkish item-name" data-info="${esc(id)}">${esc(label || nameOf(id))}</button>`;
const bindInfo = box => $$('[data-info]', box).forEach(b => b.onclick = e => { e.preventDefault(); openItemInfo(b.dataset.info); });

let shopMode = 'buy';
const shopFilt = { cat: 'all', q: '' }, buyFilt = { cat: 'all', q: '' }, storeFilt = { cat: 'all', q: '' };
const carts = { shop: { buy: {}, sell: {} }, smithy: { buy: {}, sell: {} } };
export async function renderShop(box) {
  box.innerHTML = loading();
  try {
    const [s, prices, inv] = await Promise.all([load('world_shop_snapshot', undefined, { maxAge: 120000 }), loadPrices().catch(() => []),
      load('world_inventory_snapshot', undefined, { maxAge: 30000 }).catch(() => null), loadLocks()]);
    if (!s?.available) { box.innerHTML = empty('이곳에는 상점이 없습니다. 안전지대에서 이용하세요.', 'shop'); return; }
    tradePane(box, s, { kind: 'shop', sell: true, prices, equipment: inv?.equipment || {}, catalog: inv?.catalog || [] });
  } catch (e) { box.innerHTML = errorBox(e.message); }
}

function tradePane(box, s, { kind, sell, prices = [], equipment = {}, catalog = [] }) {
  const descOf = new Map((catalog || []).map(i => [i.id, i.description]));
  const rarOf = new Map((catalog || []).map(i => [i.id, i.rarity || 'common']));
  const rc = id => `class="r-${esc(rarOf.get(id) || 'common')}"`;
  const cart = carts[kind], c = store.character, have = c?.inventory || {};
  const mode = sell ? shopMode : 'buy';
  const ref = new Map((prices || []).map(p => [p.item_id, p]));
  const equipped = new Set(Object.values(equipment || {}));
  const sellMax = k => Math.min(Math.max(0, (Number(have[k]) || 0) - (equipped.has(k) ? 1 : 0)), lockFree(k, have[k]));
  const sellable = sell ? Object.entries(have).filter(([k, n]) => n > 0 && ref.get(k)?.npc_sell_price > 0 && ref.get(k)?.category !== 'quest' && sellMax(k) > 0) : [];
  const list = (s.stock || []).filter(i => i.stock !== 0);
  const stock = new Map(list.map(i => [i.item_id, i]));
  const sellPrice = k => Math.max(1, Math.round(Number(ref.get(k)?.npc_sell_price) || 1));
  for (const k of Object.keys(cart.buy)) if (!stock.has(k)) delete cart.buy[k];
  for (const k of Object.keys(cart.sell)) if (!sellMax(k)) delete cart.sell[k];
  const space = bagLimit(c) - bagUsed(c);
  const sold = s.sell;
  const catSet = new Set([...list.map(i => pickCat(i.category)), ...sellable.map(([k]) => pickCat(ref.get(k)?.category))]);
  const filt = catSet.size > 1 || list.length + sellable.length > 8 ? listFilterHtml(shopFilt, { have: catSet, cls: 'shop-filter' }) : '';
  const capLeft = i => i.daily_cap == null ? 99 : Math.max(0, Math.min(99, i.daily_cap - (i.bought || 0)));
  const capLine = i => i.daily_cap == null ? '' : ` · <span class="${capLeft(i) > 0 ? '' : 'bad'}">${esc(SHOP_CAP(i.daily_cap, i.bought || 0))}</span>`;
  const stepper = (m, id, max) => qtyHtml({ key: `${m}:${id}`, max, value: cart[m][id] || 0, all: m === 'sell' });
  box.innerHTML = `
    <div class="shop-head"><div><small>품목과 값은 하루 세 번(07·15·23시) 바뀝니다 · 다음 바뀜 ${s.next_refresh ? fmt.time(s.next_refresh) : '-'}</small></div>
      <span class="chip accent">${icon('coin', 14)} ${fmt.jeon(c?.gil ?? s.gil)}</span></div>
    ${sell ? `<div class="seg-mini" role="tablist"><button class="${mode === 'buy' ? 'on' : ''}" data-mode="buy">사기</button><button class="${mode === 'sell' ? 'on' : ''}" data-mode="sell">팔기</button></div>` : ''}
    ${filt}
    <section data-list="buy" ${mode === 'buy' ? '' : 'hidden'}>
      <p class="muted small">가방 여유 ${Math.max(0, space)}칸 · 같은 물품은 한 칸에 묶음으로 쌓입니다. 가방이 가득 차면 살 수 없습니다.</p>
      <ul class="item-list shop-list">${list.map(i => `<li ${rc(i.item_id)} ${listRowAttrs(pickCat(i.category), i.item_name || nameOf(i.item_id))}>
        <div class="item-main"><b>${infoName(i.item_id, i.item_name, i.category)}</b><span class="qty">${fmt.jeon(i.unit_price)}</span>
          <small>${i.tier}단계${have[i.item_id] && !ownKind(i.item_id) ? ` · 가진 것 ${fmt.num(have[i.item_id])}` : ''}${capLine(i)}</small>${ownSlot(i.item_id)}${i.description ? `<small class="brief">${esc(brief(i.description))}</small>` : ''}</div>
        ${capLeft(i) > 0 ? stepper('buy', i.item_id, capLeft(i)) : qtyHtml({ key: `buy:${i.item_id}`, max: 0, off: true })}</li>`).join('') || `<li>${empty('지금은 파는 물품이 없습니다.')}</li>`}</ul>
    </section>
    ${sell ? `<section data-list="sell" ${mode === 'sell' ? '' : 'hidden'}>
      ${sold ? `<div class="sell-cap ${sold.left <= 0 ? 'full' : ''}"><span>오늘 판매 수익 <b>${fmt.jeon(sold.sold)}</b> / ${fmt.jeon(sold.cap)}</span>${bar(sold.sold, sold.cap, sold.left <= 0 ? 'enemy' : 'xp')}
        <small>${sold.left > 0 ? `앞으로 ${fmt.jeon(sold.left)}까지 더 받을 수 있습니다` : '오늘 한도를 다 채웠습니다'}${sold.resets_at ? ` · ${fmt.time(sold.resets_at)}부터 차례로 풀립니다` : ''} · 한도는 24시간에 2,000전</small></div>`
        : '<p class="muted small">상점 판매 수익은 하루 한도가 있고 세금 5%가 붙습니다.</p>'}
      <p class="muted small">장비도 팔 수 있습니다. 잠근 물품·임무 물품·장착 중인 마지막 하나는 나오지 않습니다.</p>
      <ul class="item-list shop-list">${sellable.map(([k, n]) => `<li ${rc(k)} ${listRowAttrs(pickCat(ref.get(k)?.category), nameOf(k))}>
        <div class="item-main"><b>${infoName(k)}</b><span class="qty">×${fmt.num(n)}</span><small>개당 약 ${fmt.jeon(sellPrice(k))}에 매입${equipped.has(k) ? ' · 장착 중 하나는 남김' : ''}</small>${descOf.get(k) ? `<small class="brief">${esc(brief(descOf.get(k)))}</small>` : ''}</div>
        ${stepper('sell', k, sellMax(k))}</li>`).join('') || `<li>${empty('상점에 팔 수 있는 물품이 없습니다.', 'coin')}</li>`}</ul>
    </section>` : ''}
    <div class="shop-foot"><span id="shop-sum"></span><button class="btn primary" id="shop-go" data-here="상점 거래"></button></div>`;
  const cur = () => sell ? shopMode : 'buy';
  const total = m => Object.entries(cart[m]).reduce((t, [k, n]) => t + n * (m === 'buy' ? Number(stock.get(k)?.unit_price || 0) : sellPrice(k)), 0);
  const foot = () => {
    const m = cur(), n = Object.values(cart[m]).filter(x => x > 0).length, sum = total(m), gil = c?.gil ?? s.gil;
    const net = Math.round(sum * 0.95);
    $('#shop-sum', box).innerHTML = n ? `${n}가지 · ${m === 'buy' ? '합계' : '받을 돈 약'} <b>${fmt.jeon(m === 'sell' ? net : sum)}</b>` : '<span class="muted">수량을 고르세요</span>';
    const go = $('#shop-go', box); go.textContent = m === 'buy' ? '구매하기' : '판매하기';
    go.disabled = !n || (m === 'buy' && sum > gil);
    if (m === 'buy' && sum > gil) $('#shop-sum', box).innerHTML += ' <span class="bad">· 전이 모자랍니다</span>';
    if (m === 'sell' && sold && n && net > sold.left) $('#shop-sum', box).innerHTML += ` <span class="bad">· 오늘 남은 한도 ${fmt.jeon(sold.left)}을 넘는 몫은 값을 받지 못하고 버려집니다</span>`;
  };
  bindListFilter(box, shopFilt, () => $$('li[data-mk-cat]', box));
  fillOwned(box);
  $$('.seg-mini button[data-mode]', box).forEach(b => b.onclick = () => {
    shopMode = b.dataset.mode;
    $$('.seg-mini button[data-mode]', box).forEach(x => x.classList.toggle('on', x === b));
    $$('[data-list]', box).forEach(l => l.hidden = l.dataset.list !== b.dataset.mode);
    foot();
  });
  bindQty(box, (key, v, st) => {
    const i = key.indexOf(':'), m = key.slice(0, i), id = key.slice(i + 1);
    if (v) cart[m][id] = v; else delete cart[m][id];
    st.closest('li').classList.toggle('picked', v > 0); foot();
  });
  $$('[data-qty]', box).forEach(st => { const k = st.dataset.qty, i = k.indexOf(':'); if (cart[k.slice(0, i)]?.[k.slice(i + 1)]) st.closest('li').classList.add('picked'); });
  $('#shop-go', box).onclick = async e => {
    const btn = e.currentTarget, m = cur(), items = Object.entries(cart[m]).filter(([, n]) => n > 0);
    if (!items.length || btn.dataset.busy === '1') return;
    const label = m === 'buy' ? '구매' : '판매', sum = total(m);
    let room = m === 'sell' && sold ? Number(sold.left) : Infinity;
    const plan = new Map(items.map(([k, n]) => {
      if (m !== 'sell' || room === Infinity) return [k, { n, cut: 0 }];
      const u = Math.max(1, Math.round(sellPrice(k) * 0.95));
      if (room <= 0) return [k, { n, cut: n, all: true }];
      if (u * n <= room) { room -= u * n; return [k, { n, cut: 0 }]; }
      const keep = Math.floor(room / u); room = 0; return [k, { n, cut: n - keep }];
    }));
    const over = [...plan.values()].some(p => p.cut > 0);
    const lineOf = (k, n) => { const nm = m === 'buy' ? stock.get(k)?.item_name || nameOf(k) : nameOf(k), p = plan.get(k);
      return p.all ? `${nm} ×${n} — 오늘 한도가 차서 값을 받지 못하고 모두 버려집니다` : p.cut ? `${nm} ×${n} — 한도를 넘는 ${p.cut}개쯤은 값을 받지 못하고 버려집니다` : `${nm} ×${n}`; };
    const ok = await ask(`${items.map(([k, n]) => lineOf(k, n)).join('\n')}\n${m === 'buy' ? `합계 ${fmt.jeon(sum)}` : over ? (Number(sold.left) > 0 ? `받을 돈은 오늘 남은 한도 ${fmt.jeon(sold.left)}까지입니다` : '오늘 판매 한도가 다 차서 받을 돈은 없습니다') : `받을 돈 약 ${fmt.jeon(Math.round(sum * 0.95))}(세금 5% 뺌)`}`,
      { title: over ? '판매 한도를 넘습니다. 판매할까요?' : `${label}할까요?`, ok: `${label}하기`, alarm: over });
    if (!ok) return;
    btn.dataset.busy = '1'; btn.disabled = true;
    const fail = [];
    let last = null, done = 0, dropped = 0;
    for (const [k, n] of items) {
      try {
        last = await rpc(m === 'buy' ? 'world_shop_buy' : 'world_shop_sell', m === 'buy' ? { p_item_id: k, p_qty: n } : { p_item_id: k, p_qty: n, p_overflow: over });
        delete cart[m][k]; done++; dropped += Number(last?.dropped || 0);
      } catch (err) { fail.push(`${nameOf(k)}: ${friendlyError(err)}`); }
    }
    if (done) toast(`${label} 완료 ${done}가지${dropped ? ` · 한도를 넘은 ${dropped}개는 버려짐` : ''}${fail.length ? ` · 실패 ${fail.length}가지` : ''}${m === 'sell' && last?.cap ? ` · 오늘 판매 ${fmt.jeon(last.sold)} / ${fmt.jeon(last.cap)}` : ''}`, fail.length ? 'warn' : 'ok');
    if (fail.length) toast(fail.join(' / '), 'error');
    window.dispatchEvent(new CustomEvent('yh-sfx', { detail: 'trade' }));
    btn.dataset.busy = '';
    await loadCharacter().catch(() => {});
    emit('changed', { name: m === 'buy' ? 'world_shop_buy' : 'world_shop_sell', args: { p_items: Object.fromEntries(items) } });
  };
  foot();
  bindInfo(box);
}

let smithyTab = 'buy';
const SMITHY_TABS = [['buy', '재료 사기'], ['enhance', '무기 강화'], ['repair', '수리'], ['dismantle', '분해']];
const GEAR_CATS = new Set(['weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask', 'tool']);
export async function renderSmithy(box) {
  box.innerHTML = `<div class="seg-mini smithy-tabs" role="tablist">${SMITHY_TABS.map(([k, n]) => `<button class="${smithyTab === k ? 'on' : ''}" data-st="${k}">${n}</button>`).join('')}</div><div class="sm-body">${loading()}</div>`;
  $$('[data-st]', box).forEach(b => b.onclick = () => { smithyTab = b.dataset.st; renderSmithy(box); });
  const body = $('.sm-body', box);
  try {
    if (smithyTab === 'buy') {
      const [s, inv] = await Promise.all([load('world_smithy_snapshot', undefined, { maxAge: 120000 }), load('world_inventory_snapshot', undefined, { maxAge: 30000 }).catch(() => null)]);
      if (!s?.available) { body.innerHTML = empty(s?.content || '대장간은 안전지대에만 있습니다.', 'shop'); return; }
      return tradePane(body, s, { kind: 'smithy', sell: false, catalog: inv?.catalog || [] });
    }
    if (smithyTab === 'enhance') return enhancePane(body);
    if (smithyTab === 'repair') return repairPane(body);
    return dismantlePane(body);
  } catch (e) { body.innerHTML = errorBox(e.message); }
}

const MOVE_BOX = `<div class="enh-card enh-move"><div class="enh-head"><b>강화 옮기기</b><span class="muted small">한 사람 한 번</span></div>
  ${helpLine(`강화한 무기의 강화 단계를 가방에 든 다른 무기로 옮깁니다. 받을 무기는 단계가 같거나 낮아야 하고, 옮긴 무기는 +0이 됩니다. 전·재료는 들지 않으며 한 사람에 한 번만 할 수 있습니다. 직업을 바꿔 쓸 수 없게 된 강화 무기를 새 직업 무기로 옮길 때 쓰세요.`, '강화 옮기기 안내')}
  <div class="btn-row"><button class="btn" id="enh-move" data-here="강화 옮기기">${icon('refresh', 16)}<span>강화 옮기기</span></button></div></div>`;
function bindMove(body, after) {
  const b = $('#enh-move', body);
  if (b) b.onclick = () => guard(b, async () => { await openMove(); after(); });
}
async function openMove() {
  const info = await rpc('world_enhance_move_info');
  if (info?.used) { const m = info.moved || {}; toast(`이미 강화 옮기기를 썼습니다(${nameOf(m.from)} → ${nameOf(m.to)} +${m.level}).`, 'warn'); return; }
  const ws = info?.weapons || [];
  registerNames(ws.map(w => [w.id, w.name]));
  const froms = ws.filter(w => w.level > 0 && !w.locked);
  if (!froms.length) { toast(ws.some(w => w.level > 0) ? '강화한 무기가 잠겨 있습니다. 물품 정보에서 잠금을 풀고 다시 오세요.' : '가방에 강화한 무기가 없습니다. 옮길 무기를 가방에 넣고 오세요.', 'warn'); return; }
  const job = store.character?.job_key;
  const opt = w => `<option value="${esc(w.id)}">${esc(w.name)} · ${w.tier}단계${w.level ? ` · +${w.level}` : ''}${Array.isArray(w.jobs) && job && !w.jobs.includes(job) ? ' (지금 직업은 못 씀)' : ''}</option>`;
  const m = openModal({ title: '강화 옮기기', body: `
    <p class="muted small">한 사람에 한 번만 할 수 있습니다. 받을 무기는 단계가 같거나 낮아야 하고, 옮긴 무기는 +0이 됩니다.</p>
    <label class="field"><span>옮길 무기(강화한 것)</span><select id="mv-from">${froms.map(opt).join('')}</select></label>
    <label class="field"><span>받을 무기</span><select id="mv-to"></select></label>
    <p class="hint" id="mv-why" hidden></p>
    <div class="modal-actions"><button class="btn primary" id="mv-go">옮기기</button></div>` });
  const fromSel = $('#mv-from', m), toSel = $('#mv-to', m), why = $('#mv-why', m), go = $('#mv-go', m);
  const fill = () => {
    const f = ws.find(w => w.id === fromSel.value);
    const tos = ws.filter(w => w.id !== f.id && !w.locked && w.tier <= f.tier && w.level < f.level)
      .sort((a, b) => (Array.isArray(b.jobs) && b.jobs.includes(job)) - (Array.isArray(a.jobs) && a.jobs.includes(job)) || b.tier - a.tier);
    toSel.innerHTML = tos.map(opt).join('');
    why.hidden = !!tos.length; why.textContent = tos.length ? '' : ws.some(w => w.id !== f.id && w.locked && w.tier <= f.tier && w.level < f.level) ? '받을 무기가 잠겨 있습니다. 물품 정보에서 잠금을 풀고 다시 오세요.' : `가방에 ${f.tier}단계거나 그 밑 단계이고 강화가 +${f.level}보다 낮은 다른 무기가 없습니다.`;
    go.disabled = !tos.length;
  };
  fromSel.onchange = fill; fill();
  go.onclick = async () => {
    const f = fromSel.value, t = toSel.value;
    const lv = ws.find(w => w.id === f)?.level;
    if (!await ask(`${nameOf(f)}의 강화 +${lv}을(를) ${nameOf(t)}(으)로 옮깁니다. ${nameOf(f)}은(는) +0이 되고, 강화 옮기기는 다시 할 수 없습니다.`, { title: '강화를 옮길까요?', ok: '옮기기' })) return;
    await guard(go, async () => { const r = await act('world_enhance_move', { p_from: f, p_to: t }); closeModal(); return r; });
  };
}

let enhPick = null;
async function enhancePane(body) {
  const q = await load('world_enhance_quote', enhPick ? { p_item: enhPick } : undefined, { maxAge: 60000 });
  if (!q?.weapon) { body.innerHTML = empty('강화할 무기가 없습니다. 무기를 장착하거나 가방에 넣고 오세요.', 'sword') + MOVE_BOX; bindMove(body, () => enhancePane(body)); return; }
  enhPick = q.weapon;
  const list = q.list || [];
  registerNames(list.map(w => [w.id, w.name]));
  const pickHtml = list.length > 1 ? `<label class="field"><span>강화할 무기</span><select id="enh-pick">${list.map(w => `<option value="${esc(w.id)}" ${w.id === q.weapon ? 'selected' : ''}>${esc(w.name)} +${w.level} · ${w.tier}단계${w.eq ? ' · 장착 중' : ''}</option>`).join('')}</select></label>` : '';
  registerNames(Object.entries(q.names || {}));
  const have = q.have || {}, stored = q.stored || {}, items = Object.entries(q.items || {});
  const short = items.filter(([k, n]) => (have[k] || 0) < n);
  const maxed = q.level >= q.max;
  body.innerHTML = `
    <div class="enh-card">
      ${pickHtml}
      <div class="enh-head"><b>${infoName(q.weapon, q.name)}</b><span class="enh-lv">+${q.level}</span></div>
      <dl class="kv tight">
        <div><dt>위력</dt><dd>${q.power}${maxed ? '' : ` → <b>${q.next_power}</b>`}</dd></div>
        ${maxed ? '' : `<div><dt>성공 확률</dt><dd>${q.chance}%</dd></div><div><dt>비용</dt><dd>${fmt.jeon(q.gil)}${q.have_gil < q.gil ? ' <span class="bad">(모자람)</span>' : ''}</dd></div>`}
      </dl>
      ${maxed ? `<p class="hint ok">+${q.max}까지 강화했습니다.</p>` : `<ul class="enh-mats">${items.map(([k, n]) => `<li class="${(have[k] || 0) < n ? 'bad' : 'ok'}">${infoName(k)} <span>${fmt.num(have[k] || 0)} / ${n}${stored[k] ? ` <small class="muted">(창고 ${fmt.num(stored[k])})</small>` : ''}</span></li>`).join('')}</ul>
      <div class="btn-row"><button class="btn primary" id="enh-go" data-here="강화" ${short.length || q.have_gil < q.gil ? 'disabled' : ''}>${icon('sword', 16)}<span>+${q.level + 1} 강화하기</span></button></div>
      ${short.length ? `<p class="muted small">모자란 재료는 「재료 사기」에서 살 수 있습니다(강철 주괴·응축 영핵은 회차에 따라 나옵니다).</p>` : ''}`}
    </div>
    ${helpLine(`장착한 무기나 가방에 든 무기를 골라 +${q.max}까지 강화합니다. 단계가 오를수록 위력이 오르고 성공 확률은 낮아집니다. 실패하면 재료와 전만 들고 단계는 내려가지 않습니다. 가방에 모자란 재료는 개인 창고에서 꺼내 씁니다(${WEAK_NAMES} 제외). 강화는 그 무기에 붙고, 그 무기를 모두 팔거나 내주면 사라집니다.`, '강화 안내')}${MOVE_BOX}`;
  bindInfo(body);
  bindMove(body, () => enhancePane(body));
  const pk = $('#enh-pick', body);
  if (pk) pk.onchange = () => { enhPick = pk.value; enhancePane(body); };
  const go = $('#enh-go', body);
  if (go) go.onclick = async () => {
    if (!await ask(`${q.name} +${q.level + 1} 강화\n성공 확률 ${q.chance}% · ${fmt.jeon(q.gil)}\n${items.map(([k, n]) => `${nameOf(k)} ×${n}`).join(', ')}`, { title: '강화할까요?', ok: '강화하기' })) return;
    await guard(go, async () => {
      const r = await rpc('world_weapon_enhance', { p_item: q.weapon });
      window.dispatchEvent(new CustomEvent('yh-sfx', { detail: r.success ? 'craft' : 'error' }));
      toast(r.content, r.success ? 'ok' : 'warn');
      await loadCharacter().catch(() => {});
      emit('changed', { name: 'world_weapon_enhance' });
    });
    enhancePane(body);
  };
}

async function repairPane(body) {
  const q = await load('world_repair_quote', undefined, { maxAge: 60000 });
  const items = [...(q?.items || [])];
  const gil = () => store.character?.gil ?? 0;
  const total = () => items.reduce((a, i) => a + (Number(i.cost) || 0), 0);
  const durText = i => `내구도 ${fmt.num(i.durability)} / ${fmt.num(i.max)}${i.equipped ? ' · 장착 중' : ''}`;
  const repRow = i => `<li class="${rarRow(i.item_id)}" data-rep-row="${esc(i.item_id)}"><div class="item-main"><b>${infoName(i.item_id, i.name)}</b><span class="qty">${fmt.jeon(i.cost)}</span>
      <small>${durText(i)}</small></div>
      <div class="item-act"><button class="btn small" data-here="수리" data-rep-one="${esc(i.item_id)}" ${gil() < i.cost ? 'disabled' : ''}>고치기</button></div></li>`;
  const footHtml = () => `<span>${items.length}개 · 합계 <b>${fmt.jeon(total())}</b>${gil() < total() ? ' <span class="bad">· 전이 모자랍니다</span>' : ''}</span>
      <button class="btn primary" id="rep-all" data-here="수리" ${gil() < total() ? 'disabled' : ''}>모두 고치기</button>`;
  const none = () => { body.innerHTML = empty('고칠 장비가 없습니다. 모두 멀쩡합니다.', 'shield'); };
  if (!items.length) return none();
  body.innerHTML = `
    <ul class="item-list">${items.map(repRow).join('')}</ul>
    <div class="shop-foot">${footHtml()}</div>
    <p class="muted small">하나씩 고치거나 한 번에 모두 새것처럼 고칩니다. 값은 어느 쪽이든 같습니다.</p>${kitAllHtml(q, store.character?.inventory)}`;
  const bindAll = () => {
    const go = $('#rep-all', body);
    if (go) go.onclick = async () => {
      if (!await ask(`장비 ${items.length}개를 ${fmt.jeon(total())}에 모두 고칠까요?`, { title: '일괄 수리', ok: '모두 고치기' })) return;
      if (await guard(go, () => actHere('world_equipment_repair_all'))) { items.length = 0; none(); }
    };
  };
  $$('[data-rep-one]', body).forEach(b => b.onclick = async () => {
    const id = b.dataset.repOne, out = await guard(b, () => actHere('world_equipment_repair', { p_item_id: id, p_method: 'gil' }));
    if (!out) return;
    const li = $(`[data-rep-row="${CSS.escape(id)}"]`, body), at = items.findIndex(i => i.item_id === id);
    if (at >= 0 && Number(out.durability) < Number(out.max)) {
      Object.assign(items[at], { durability: out.durability, max: out.max });
      const sm = li?.querySelector('small'); if (sm) sm.textContent = durText(items[at]);
    } else { if (at >= 0) items.splice(at, 1); li?.remove(); }
    if (!items.length) return none();
    $$('[data-rep-one]', body).forEach(x => { const it = items.find(i => i.item_id === x.dataset.repOne); if (it && x.dataset.busy !== '1') x.disabled = gil() < it.cost; });
    $('.shop-foot', body).innerHTML = footHtml(); bindAll();
    const ka = $('.kit-all', body); if (ka) { ka.outerHTML = kitAllHtml({ items }, store.character?.inventory); bindKitAll(body, () => repairPane(body)); }
  });
  bindInfo(body); bindKitAll(body, () => repairPane(body)); bindAll();
}

async function dismantlePane(body) {
  const [inv, di] = await Promise.all([load('world_inventory_snapshot', undefined, { maxAge: 30000 }), load('world_dismantle_info', undefined, { maxAge: 600000 }).catch(() => ({})), loadLocks()]);
  const cat = new Map((inv.catalog || []).map(i => [i.id, i])), equipped = new Set(Object.values(inv.equipment || {}));
  const rowOf = (k, n, d = di?.[k] || {}) => ({ k, n, it: cat.get(k), free: Math.min(n - (equipped.has(k) ? 1 : 0), lockFree(k, n)), d });
  const rows = Object.entries(inv.inventory || {}).filter(([k, n]) => n > 0 && GEAR_CATS.has(cat.get(k)?.category))
    .map(([k, n]) => rowOf(k, n))
    .sort((a, b) => (a.it.tier || 0) - (b.it.tier || 0) || nameOf(a.k).localeCompare(nameOf(b.k), 'ko'));
  const yieldText = y => Object.entries(y || {}).map(([k, v]) => `${nameOf(k)} ×${v}`).join(' · ');
  const isLow = d => !!(d.line && d.rank < d.need);
  const disRow = ({ k, n, it, free, d }) => {
    const why = free < 1 ? (lockFree(k, n) < 1 ? '잠가 지키는 몫' : '장착 중인 마지막 하나') : '';
    const low = isLow(d);
    const what = !d.line ? '' : low ? `<span class="bad">재료 없음 · ${esc(d.line_name)} 경험 +12만(${esc(d.line_name)} ${d.need}단계부터 재료)</span>`
      : `돌려받는 재료: ${esc(yieldText(d.yield) || '—')} · ${esc(d.line_name)} 경험 +12`;
    return `<li class="${rarRow(k)}" data-dis-row="${esc(k)}"><div class="item-main"><b>${infoName(k)}</b><span class="qty">×${fmt.num(n)}</span><small>${it.tier || 1}단계${why ? ` · <span class="bad">${esc(why)}</span>` : ''}</small>${what ? `<small>${what}</small>` : ''}</div>
        ${actBox({ key: `dis:${k}`, max: Math.max(0, free), value: 1, off: !!why, btns: [`<button class="btn small" data-here="분해" data-dis="${esc(k)}" data-low="${low ? 1 : ''}" ${why ? 'disabled' : ''}>분해</button>`] })}</li>`;
  };
  body.innerHTML = rows.length ? `<ul class="item-list">${rows.map(disRow).join('')}</ul>` : empty('분해할 장비가 없습니다.', 'bag');
  body.innerHTML += `${helpLine(`장비를 부수면 그 장비를 맡는 제작 계열(단조·목공·법구 공예·봉인 공예·직조·가죽 공예) 경험 12를 얻습니다. 그 계열 단계가 장비 단계 조건(1단계 1 · 2단계 3 · 3단계 6 · 4단계 9 · 5단계 12 · 6단계 15)에 닿았으면 제작법 재료의 절반도 돌려받고, 모자라면 재료 없이 경험만 얻습니다.`, '분해 안내')}`;
  const swap = (k, html) => {
    const li = $(`[data-dis-row="${CSS.escape(k)}"]`, body); if (!li) return;
    const v = qtyOf(li, `dis:${k}`);
    if (!html) {
      const ul = li.parentElement; li.replaceWith();
      if (ul && !ul.querySelector('li')) ul.outerHTML = empty('분해할 장비가 없습니다.', 'bag');
      return;
    }
    const t = document.createElement('template'); t.innerHTML = html;
    const nu = t.content.firstElementChild, inp = $('[data-qty] input', nu);
    if (inp && v > 0) inp.value = Math.min(v, Number(inp.max) || 0) || inp.value;
    li.replaceWith(nu); bindRow(nu);
  };
  const bindRow = root => {
    bindInfo(root); bindQty(root);
    $$('[data-dis]', root).forEach(b => b.onclick = async () => {
      const k = b.dataset.dis, d = di?.[k] || {}, row = rows.find(r => r.k === k);
      const n = Math.max(1, Math.min(row?.free || 1, qtyOf(body, `dis:${k}`) || 1)), what = n > 1 ? `${n}개` : '하나';
      const ok = b.dataset.low
        ? await ask(`${d.line_name} 기술이 ${d.need}단계가 되지 않아(지금 ${d.rank}단계) 재료를 돌려받지 못합니다. 분해하면 ${d.line_name} 경험 ${12 * n}만 얻고 「${nameOf(k)}」 ${what}는 사라집니다.`, { title: '경험만 얻는 분해', ok: '경험만 받고 분해', cancel: '그만두기' })
        : await ask(`${nameOf(k)} ${what}를 분해할까요? 되돌릴 수 없습니다.${n > 1 ? '\n장착 중인 것과 잠가 지키는 몫은 분해하지 않습니다.' : ''}`, { title: n > 1 ? '한꺼번에 분해' : '분해', ok: '분해하기' });
      if (!ok) return;
      const out = await guard(b, () => n > 1 ? actHere('world_dismantle_batch', { p_item_id: k, p_times: n }) : actHere('world_dismantle_item', { p_item_id: k }));
      if (!out) return;
      const have = store.character?.inventory || {}, line = out.line || d.line, rk = Number(store.character?.skill_progress?.[line]?.rank) || 0;
      const lows = new Map(rows.map(r => [r.k, isLow(r.d)]));
      if (line && rk) for (const r of rows) if (r.d.line === line && r.d.rank < rk) r.d.rank = rk;
      for (let i = rows.length - 1; i >= 0; i--) {
        const r = rows[i], cnt = Number(have[r.k]) || 0;
        if (cnt <= 0) { rows.splice(i, 1); swap(r.k, ''); continue; }
        if (r.k === k || cnt !== r.n) { Object.assign(r, rowOf(r.k, cnt, r.d)); swap(r.k, disRow(r)); }
        else if (lows.get(r.k) !== isLow(r.d)) swap(r.k, disRow(r));
      }
    });
  };
  bindRow(body);
}

function noEnterSubmit(form) {
  form.addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.matches('input') && !e.isComposing) { e.preventDefault(); e.target.blur(); } });
}
export { untradeNote };

const eqCount = () => equippedIds().reduce((m, id) => m.set(id, (m.get(id) || 0) + 1), new Map());
export function giveable(have, ref, direct = false) {
  const eq = eqCount();
  return Object.entries(have || {}).map(([k, n]) => [k, Math.min(Number(n) - (eq.get(k) || 0), lockFree(k, n))])
    .filter(([k, n]) => n > 0 && ref.get(k)?.tradeable !== false && !(direct && MARKET_ONLY.has(k)))
    .sort(([a], [b]) => nameOf(a).localeCompare(nameOf(b), 'ko'));
}

function untradeNote(have, ref, direct = false) {
  const own = Object.entries(have || {}).filter(([, n]) => Number(n) > 0).map(([k]) => k);
  const eq = eqCount(), ko = l => l.map(nameOf).sort((a, b) => a.localeCompare(b, 'ko'));
  const market = direct ? ko(own.filter(k => MARKET_ONLY.has(k) && ref.get(k)?.tradeable !== false)) : [];
  const bound = ko(own.filter(k => ref.get(k)?.tradeable === false));
  const lockOut = k => isLocked(k) && lockFree(k, have[k]) < 1;
  const locked = ko(own.filter(k => ref.get(k)?.tradeable !== false && lockOut(k)));
  const worn = ko(own.filter(k => ref.get(k)?.tradeable !== false && !lockOut(k) && Number(have[k]) <= (eq.get(k) || 0)));
  const part = (t, l) => l.length ? `<b>${t}</b> ${esc(l.slice(0, 8).join(' · '))}${l.length > 8 ? ` 외 ${l.length - 8}가지` : ''}` : '';
  const txt = [part('장착 중', worn), part('잠금', locked), part('거래 불가', bound), part('거래소 전용', market)].filter(Boolean).join(' / ');
  return txt ? `<p class="muted small untrade">${icon('help', 13)} 목록에 없는 물품 — ${txt}. 장착 중인 장비는 끼고 있는 한 벌을 빼고 세고, 잠근 물품은 지킬 수를 넘게 가진 몫만 올라옵니다(가방에서 지킬 수를 줄이거나 잠금을 풀 수 있습니다). 거래 불가 물품(희귀 성장 재료·귀속품 등)은 내줄 수 없습니다.</p>` : '';
}

function soldHtml(sold) {
  const list = sold || [], sum = list.reduce((a, x) => a + (Number(x.currency_delta) || 0), 0);
  return `<details class="fold f-fold mk-sold" data-fold="mk-sold" ${foldOpen('mk-sold', false) ? 'open' : ''}><summary>판매 내역 <small class="muted">최근 ${MARKET_SOLD.days}일 ${list.length}건${list.length ? ` · 받은 돈 ${fmt.jeon(sum)}` : ''}</small></summary>
    ${list.length ? `<ul class="item-list mk-sold-list">${list.map(x => `<li class="${rarRow(x.details?.item)}"><div class="item-main"><b>${infoName(x.details?.item)}</b><span class="qty">×${Number(x.details?.qty) || 0}</span>
      <small class="mk-price">받은 돈 <b>${fmt.jeon(x.currency_delta)}</b> · ${esc(fmt.when(x.created_at))}</small></div></li>`).join('')}</ul>
      <p class="muted small">거래세를 뗀 금액입니다. 산 사람은 보이지 않습니다.</p>` : `<p class="muted small">최근 ${MARKET_SOLD.days}일 동안 팔린 물품이 없습니다.</p>`}</details>`;
}

let marketMode = 'board', boardTab = 'buy';
let lastSell = null, mkBox = null, mkSoldT = null;
window.addEventListener('yh-market-sold', () => {
  clearTimeout(mkSoldT);
  mkSoldT = setTimeout(() => { mkSoldT = null; const b = mkBox; if (b?.isConnected && !document.hidden && marketMode !== 'direct' && boardTab === 'sell' && !b.contains(document.activeElement?.closest('input,select,textarea'))) keepScroll(b, () => renderMarket(b)); }, 600);
});
export async function renderMarket(box) {
  mkBox = box;
  const mm = marketMode === 'direct' ? 'direct' : boardTab;
  box.innerHTML = `<div class="seg-mini mk-tabs" role="tablist"><button class="${mm === 'buy' ? 'on' : ''}" data-mm="buy">사기</button><button class="${mm === 'sell' ? 'on' : ''}" data-mm="sell">팔기</button><button class="${mm === 'direct' ? 'on' : ''}" data-mm="direct">직접 거래</button></div><div class="mk-body">${loading()}</div>`;
  $$('[data-mm]', box).forEach(b => b.onclick = () => { if (b.dataset.mm === 'direct') marketMode = 'direct'; else { marketMode = 'board'; boardTab = b.dataset.mm; } renderMarket(box); });
  const body = $('.mk-body', box);
  if (marketMode === 'direct') return renderDirect(body);
  try {
    const OCOLS = 'offer_id,seller_id,item_id,quantity,unit_price,status,created_at,expires_at';
    const soldSince = new Date(Date.now() - MARKET_SOLD.days * 864e5).toISOString();
    const [{ data: openAll, error }, { data: myOpen, error: e2 }, prices, , inv, sold] = await Promise.all([
      db.from('world_trade_offers').select(OCOLS).eq('status', 'open').gt('expires_at', new Date().toISOString()).order('created_at', { ascending: false }).limit(300),
      db.from('world_trade_offers').select(OCOLS).eq('status', 'open').eq('seller_id', store.character.owner_id).order('created_at', { ascending: false }),
      loadPrices().catch(() => []), loadLocks(), load('world_inventory_snapshot', undefined, { maxAge: 30000 }).catch(() => null),
      boardTab === 'sell' ? db.from('world_economy_ledger').select('currency_delta,details,created_at').eq('owner_id', store.character.owner_id).eq('action', 'trade_sale').gte('created_at', soldSince).order('created_at', { ascending: false }).limit(MARKET_SOLD.max).then(r => r.data || [], () => []) : [],
    ]);
    const catMap = new Map((inv?.catalog || []).map(i => [i.id, pickCat(i.category)]));
    const rarMap = new Map((inv?.catalog || []).map(i => [i.id, i.rarity || 'common']));
    const mkDesc = new Map((inv?.catalog || []).map(i => [i.id, i.description || '']));
    const rarOf = id => rarMap.get(id) || 'common', rTag = id => rarTag(rarOf(id));
    if (error || e2) throw new Error((error || e2).message);
    const offers = [...(myOpen || []), ...(openAll || []).filter(o => !(myOpen || []).some(m => m.offer_id === o.offer_id))];
    const c = store.character, me = c.owner_id, have = c.inventory || {};
    const ref = new Map((prices || []).map(p => [p.item_id, p]));
    const tradeable = giveable(have, ref);
    const sellRowsOf = list => pickRows(list.map(([k, n]) => ({ id: k, have: n, sub: ref.get(k)?.reference_price ? `기준 시세 ${fmt.jeon(ref.get(k).reference_price)}` : '' })), inv?.catalog);
    const sellRows = sellRowsOf(tradeable);
    const hiddenNote = untradeNote(have, ref);
    const mine = (offers || []).filter(o => o.seller_id === me), others = (offers || []).filter(o => o.seller_id !== me);
    const row = (o, own) => `<li class="r-${esc(rarOf(o.item_id))}" data-offer="${esc(o.offer_id)}" ${listRowAttrs(catMap.get(o.item_id), nameOf(o.item_id))}><div class="item-main"><b>${infoName(o.item_id)}</b>${rTag(o.item_id)}<span class="qty">×${o.quantity}</span>
        <small class="mk-price">개당 <b>${fmt.jeon(o.unit_price)}</b> · 합계 <b>${fmt.jeon(o.unit_price * o.quantity)}</b>${ref.get(o.item_id) ? ` · 기준가 ${fmt.jeon(ref.get(o.item_id).reference_price)}` : ''}</small>${own ? (new Date(o.expires_at) <= Date.now() ? `<small class="mk-expired">${esc(MARKET_EXPIRED)}</small>` : '') : ownSlot(o.item_id)}${mkDesc.get(o.item_id) ? `<small class="brief">${esc(brief(mkDesc.get(o.item_id)))}</small>` : ''}</div>
        ${own ? actBox({ qty: false, btns: [`<button class="btn small" data-cancel="${o.offer_id}">등록 취소</button>`] }) : actBox({ key: `take:${o.offer_id}`, max: o.quantity, value: o.quantity, btns: [`<button class="btn small primary" data-here="거래소 구매" data-take="${o.offer_id}">사기</button>`] })}</li>`;
    const rules = `<details class="mk-rules"><summary>${icon('help', 14)} 거래 규칙</summary>
      <p class="muted small"><b>희귀 재료</b>(비취 파편·귀경 파편·뇌철 광석·성진사·요핵·잔화 결정·천공 깃털·각인판·강화 요수 가죽)는 거래소에서만 사고팝니다: 기준 시세 70% 이상 · 한 사람 24시간 20개까지 · 거래세 10%.</p>
      <p class="muted small">여러 개를 묶어 올린 물품도 필요한 개수만 골라 살 수 있습니다. 한 사람이 동시에 <b>${MK_OPEN}건</b>까지 올려 둘 수 있습니다. 0전 등록은 불가하고 가격은 기준 시세의 10배까지입니다. 희귀 성장 물품·잠근 물품·장착 중인 마지막 한 개는 올릴 수 없습니다. 등록한 물품은 팔리거나 직접 내릴 때까지 가방에서 빠지고, 기한 없이 올라 있습니다.</p></details>`;
    body.innerHTML = (boardTab === 'buy' ? `<p class="muted small mk-count">판매 중 ${others.length}건</p>
      ${listFilterHtml(buyFilt, { label: '판매 물품 찾기' })}
      ${others.length ? `<ul class="item-list mk-list">${others.map(o => row(o, false)).join('')}</ul><p class="muted small mk-none" hidden>맞는 물품이 없습니다.</p>` : empty('다른 조사원이 등록한 물품이 없습니다.', 'shop')}
      ${rules}` : `
      ${tradeable.length ? `<form class="trade-form" id="trade-form">
          <div class="field tf-item"><span>올릴 물품</span>${pickerHtml('item', '가방에서 고르기')}</div>
          <label class="field"><span>수량</span><input name="qty" type="number" min="1" value="1" inputmode="numeric"></label>
          <label class="field"><span>개당 가격(전)</span><input name="price" type="number" min="1" value="${ref.get(tradeable[0][0])?.reference_price || 10}" inputmode="numeric"></label>
          <p class="muted small tf-hint" id="trade-hint"></p>
          <button class="btn primary tf-go" type="submit" data-here="거래소 등록" ${mine.length >= MK_OPEN ? 'disabled' : ''}>${icon('plus', 16)}<span>판매 등록 (${mine.length}/${MK_OPEN}건)</span></button></form>` : empty('거래할 수 있는 물품이 없습니다.', 'coin')}
      ${hiddenNote}
      <h3 class="sub-h" data-mine-n>내 등록 ${mine.length}</h3>
      ${mine.length ? `<ul class="item-list mk-mine">${mine.map(o => row(o, true)).join('')}</ul>` : `<p class="muted small">등록한 물품이 없습니다.</p>`}
      ${soldHtml(sold)}
      ${rules}`);
    const list = $('.mk-list', body);
    const refilter = list ? bindListFilter(body, buyFilt, () => $$('li', list), n => { const nn = $('.mk-none', body); if (nn) nn.hidden = n > 0; }) : null;
    fillOwned(body);
    const form = $('#trade-form', body);
    if (form) {
      const bounds = () => { const p = Number(ref.get(form.item.value)?.reference_price) || 0; return { p, min: MARKET_ONLY.has(form.item.value) && p ? Math.ceil(p * 0.7) : 1, max: p ? p * 10 : Infinity }; };
      const hint = () => { const { p, min, max } = bounds(); $('#trade-hint', body).textContent = p ? `기준 시세 ${fmt.jeon(p)}${min > 1 ? ` · 최소 ${fmt.jeon(min)}` : ''} · 최대 ${fmt.jeon(max)}` : ''; };
      const fixPrice = () => {
        const { min, max } = bounds(), v = Math.floor(Number(form.price.value));
        if (v >= min && v <= max) return false;
        const to = !(v >= min) ? min : max;
        form.price.value = to;
        toast(MARKET_ONLY.has(form.item.value) && !(v >= min) ? `희귀 재료는 기준 시세의 70%(${fmt.jeon(min)}) 아래로 등록할 수 없어 ${fmt.jeon(to)}으로 고쳤습니다.`
          : !(v >= min) ? `가격은 1전 이상이어야 해서 ${fmt.jeon(to)}으로 고쳤습니다.` : `가격은 기준 시세의 10배(${fmt.jeon(max)})까지라 ${fmt.jeon(to)}으로 고쳤습니다.`, 'error');
        return true;
      };
      form.item.onchange = () => { const p = ref.get(form.item.value)?.reference_price; if (p) form.price.value = p; hint(); };
      form.price.addEventListener('change', fixPrice);
      const pk = bindPicker(form, 'item', sellRows, () => form.item.onchange(), { title: '거래소에 올릴 물품', placeholder: '가방에서 고르기', note: hiddenNote });
      if (lastSell && have[lastSell.item] > 0 && sellRows.some(o => o.id === lastSell.item)) {
        pk.set(lastSell.item);
        form.qty.value = Math.min(lastSell.qty, have[lastSell.item]);
        form.price.value = lastSell.price;
      } else lastSell = null;
      hint();
      noEnterSubmit(form);
      form.onsubmit = e => {
        e.preventDefault();
        if (fixPrice()) return;
        const qty = Math.floor(Number(form.qty.value)), price = Math.floor(Number(form.price.value));
        if (!(qty >= 1) || !(price >= 1)) return toast('수량과 가격은 1 이상이어야 합니다.', 'error');
        if (mine.length >= MK_OPEN) return toast(`거래소에는 동시에 ${MK_OPEN}건까지 올려 둘 수 있습니다. 팔리거나 취소된 뒤 다시 등록하세요.`, 'error');
        if (!form.item.value) return toast('올릴 물품을 고르세요.', 'error');
        lastSell = { item: form.item.value, qty, price };
        guard(form.querySelector('[type=submit]'), () => act('world_trade_offer_create', { p_item_id: form.item.value, p_qty: qty, p_unit_price: price }));
      };
    }
    const liOf = id => $(`li[data-offer="${CSS.escape(id)}"]`, body);
    const bindTake = root => $$('[data-take]', root).forEach(b => b.onclick = async () => {
      const o = others.find(x => x.offer_id === b.dataset.take); if (!o) return;
      const q = o.quantity > 1 ? Math.min(o.quantity, Math.max(1, qtyOf(body, `take:${o.offer_id}`))) : 1;
      if (!await ask(`${nameOf(o.item_id)} ×${q}을(를) ${fmt.jeon(o.unit_price * q)}에 살까요?`, { title: '거래소 구매', ok: '사기' })) return;
      const out = await guard(b, () => actHere('world_trade_offer_buy', { p_offer_id: o.offer_id, p_qty: q }));
      if (!out) return;
      const left = Math.max(0, Number(out.left ?? o.quantity - q) || 0), li = liOf(o.offer_id);
      if (left > 0) {
        const v = li ? qtyOf(li, `take:${o.offer_id}`) : 0;
        o.quantity = left;
        if (out.offer_id) o.offer_id = out.offer_id;
        const t = document.createElement('template'); t.innerHTML = row(o, false);
        const nu = t.content.firstElementChild, inp = $('[data-qty] input', nu);
        if (inp && v > 0) inp.value = Math.min(v, left);
        nu.hidden = !!li?.hidden;
        li?.replaceWith(nu); bindQty(nu); bindInfo(nu); bindTake(nu); fillOwned(nu);
      } else {
        others.splice(others.indexOf(o), 1); li?.replaceWith();
        const cnt = $('.mk-count', body); if (cnt) cnt.textContent = `판매 중 ${others.length}건`;
        if (!others.length) { $('.mk-none', body)?.replaceWith(); $('.mk-list', body)?.replaceWith(document.createRange().createContextualFragment(empty('다른 조사원이 등록한 물품이 없습니다.', 'shop'))); }
        else refilter?.();
      }
    });
    const bindCancel = root => $$('[data-cancel]', root).forEach(b => b.onclick = async () => {
      const id = b.dataset.cancel;
      if (!await guard(b, () => actHere('world_trade_offer_cancel', { p_offer_id: id }))) return;
      const at = mine.findIndex(o => o.offer_id === id); if (at >= 0) mine.splice(at, 1);
      liOf(id)?.replaceWith();
      const h = $('[data-mine-n]', body); if (h) h.textContent = `내 등록 ${mine.length}`;
      if (!mine.length) $('.mk-mine', body)?.replaceWith(document.createRange().createContextualFragment('<p class="muted small">등록한 물품이 없습니다.</p>'));
      const go = $('.tf-go', body); if (go) { go.disabled = mine.length >= MK_OPEN; const sp = go.querySelector('span'); if (sp) sp.textContent = `판매 등록 (${mine.length}/${MK_OPEN}건)`; }
      const list = giveable(store.character?.inventory || {}, ref);
      if (!form && list.length) return keepScroll(box, () => renderMarket(box));
      sellRows.splice(0, sellRows.length, ...sellRowsOf(list));
      const pb = form?.querySelector('.pick-btn'); if (pb) pb.disabled = !sellRows.length;
    });
    bindQty(body); bindTake(body); bindCancel(body);
    bindInfo(body);
  } catch (e) { body.innerHTML = errorBox(e.message); }
}

const DIRECT_TIP = '상대와 같은 곳에만 있으면 안전지대 밖에서도 거래할 수 있습니다. 상대가 수락하면 서버가 양쪽 가방과 전을 한 번에 맞바꿉니다. 전을 받는 쪽은 거래세 5%를 냅니다(수향연맹은 등급에 따라 덜 냄). 제안은 30분 동안 유효하고, 응답 대기는 3건까지입니다. 잠근 물품·장착 중인 마지막 한 개·거래 불가 물품은 줄 수 없습니다.';
let dt = { to: '', give: {}, giveGil: 0, want: {}, wantGil: 0 };
const bundle = (items, gil) => [...Object.entries(items || {}).map(([k, n]) => `${nameOf(k)} ×${n}`), gil > 0 ? fmt.jeon(gil) : ''].filter(Boolean).join(', ') || '없음';
async function renderDirect(body) {
  try {
    const [roster, prices, pending, , inv] = await Promise.all([load('world_region_roster', undefined, { maxAge: 10000 }).catch(() => []),
      loadPrices().catch(() => []), load('world_trade_direct_snapshot').catch(() => []), loadLocks(),
      load('world_inventory_snapshot', undefined, { maxAge: 30000 }).catch(() => null)]);
    const catMap = new Map((inv?.catalog || []).map(i => [i.id, pickCat(i.category)]));
    const c = store.character, have = c.inventory || {};
    const ref = new Map((prices || []).map(p => [p.item_id, p]));
    const people = (roster || []).filter(p => !p.is_dead);
    const mineTradeable = giveable(have, ref, true);
    const anyTradeable = (prices || []).filter(p => p.tradeable !== false && !MARKET_ONLY.has(p.item_id)).sort((a, b) => (a.item_name || '').localeCompare(b.item_name || '', 'ko'));
    const hiddenNote = untradeNote(have, ref, true);
    const giveRows = pickRows(mineTradeable.map(([k, n]) => ({ id: k, have: n, max: Math.min(999, n) })), inv?.catalog);
    const wantRows = pickRows(anyTradeable.map(p => ({ id: p.item_id, name: p.item_name, max: 999, sub: p.reference_price ? `기준 시세 ${fmt.jeon(p.reference_price)}` : '' })), inv?.catalog);
    if (!people.some(p => p.owner_id === dt.to)) dt.to = people[0]?.owner_id || '';
    const chipList = (items, side) => bundleChips(items, `data-rm-${side}`);
    const inc = (pending || []).filter(t => t.incoming), out = (pending || []).filter(t => !t.incoming);
    body.innerHTML = `
      ${inc.length ? `<h3 class="sub-h">받은 제안 ${inc.length}</h3>${incHtml(inc)}` : ''}
      ${people.length ? `<form class="dt-form" id="dt-form">
        <label class="field"><span>거래할 조사원 (같은 곳에 있는 사람)${helpQ(DIRECT_TIP, '직접 거래 안내')}</span><select name="to">${people.map(p => `<option value="${esc(p.owner_id)}" ${p.owner_id === dt.to ? 'selected' : ''}>${esc(p.character_name)} · Lv.${p.level}</option>`).join('')}</select></label>
        <div class="dt-cols">
        <fieldset class="dt-side"><legend>내가 줄 것</legend>
          <div class="chips">${chipList(dt.give, 'give')}</div>
          <button class="btn small dt-pick" type="button" data-pick-side="give" ${giveRows.length ? '' : 'disabled'}>${icon('bag', 15)}<span>가방에서 담기</span></button>
          <label class="field dt-gil"><span>줄 전 <small class="muted">(가진 ${fmt.jeon(c.gil)})</small></span><input name="giveGil" type="number" min="0" value="${dt.giveGil}" inputmode="numeric"></label></fieldset>
        <fieldset class="dt-side"><legend>받을 것</legend>
          <div class="chips">${chipList(dt.want, 'want')}</div>
          <button class="btn small dt-pick" type="button" data-pick-side="want">${icon('search', 15)}<span>받을 물품 담기</span></button>
          <label class="field dt-gil"><span>받을 전</span><input name="wantGil" type="number" min="0" value="${dt.wantGil}" inputmode="numeric"></label></fieldset>
        </div>
        ${hiddenNote}
        <button class="btn primary block" type="submit" data-here="직접 거래">${icon('coin', 16)}<span>거래 제안 보내기</span></button>
      </form>` : empty('같은 곳에 거래할 조사원이 없습니다. 상대와 같은 곳에 있어야 합니다(안전지대가 아니어도 됩니다).', 'users')}
      ${out.length ? `<h3 class="sub-h">보낸 제안 ${out.length}</h3><ul class="spot-list">${out.map(t => `<li><div><b>${esc(t.other_name)}님에게</b><small>줄 것: ${esc(bundle(t.give_items, t.give_gil))}</small><small>받을 것: ${esc(bundle(t.want_items, t.want_gil))}</small></div>
        <button class="btn small" data-dt-cancel="${esc(t.trade_id)}">거두기</button></li>`).join('')}</ul>` : ''}`;
    const f = $('#dt-form', body);
    if (f) {
      f.to.onchange = () => { dt.to = f.to.value; };
      f.giveGil.oninput = () => { dt.giveGil = Math.max(0, Math.floor(Number(f.giveGil.value) || 0)); };
      f.wantGil.oninput = () => { dt.wantGil = Math.max(0, Math.floor(Number(f.wantGil.value) || 0)); };
      $$('[data-pick-side]', f).forEach(b => b.onclick = () => {
        const side = b.dataset.pickSide;
        openItemPick({ title: side === 'give' ? '내가 줄 물품' : '받을 물품', rows: side === 'give' ? giveRows : wantRows, many: true, picked: dt[side], kinds: 8,
          okText: '이대로 담기', note: side === 'give' ? hiddenNote : '', onDone: picked => { dt[side] = picked; renderDirect(body); } });
      });
      noEnterSubmit(f);
      f.onsubmit = async e => {
        e.preventDefault();
        if (!dt.to) return toast('거래할 조사원을 고르세요.', 'error');
        if (!Object.keys(dt.give).length && !dt.giveGil && !Object.keys(dt.want).length && !dt.wantGil) return toast('주거나 받을 것을 하나 이상 담으세요.', 'error');
        if (dt.giveGil > c.gil) return toast('가진 전보다 많이 줄 수 없습니다.', 'error');
        const who = people.find(p => p.owner_id === dt.to)?.character_name || '상대';
        if (!(await ask(`${who}님에게 제안할까요?
줄 것: ${bundle(dt.give, dt.giveGil)}
받을 것: ${bundle(dt.want, dt.wantGil)}`, { title: '직접 거래 제안', ok: '제안하기' }))) return;
        guard(f.querySelector('[type=submit]'), async () => {
          const r = await act('world_trade_direct_offer', { p_to: dt.to, p_give: dt.give, p_give_gil: dt.giveGil, p_want: dt.want, p_want_gil: dt.wantGil });
          dt = { to: dt.to, give: {}, giveGil: 0, want: {}, wantGil: 0 };
          return r;
        });
      };
    }
    ['give', 'want'].forEach(side => $$(`[data-rm-${side}]`, body).forEach(b => b.onclick = e => { e.preventDefault(); delete dt[side][b.getAttribute(`data-rm-${side}`)]; renderDirect(body); }));
    bindInc(body);
    $$('[data-dt-cancel]', body).forEach(b => b.onclick = () => guard(b, () => act('world_trade_direct_cancel', { p_trade_id: b.dataset.dtCancel })));
  } catch (e) { body.innerHTML = errorBox(e.message); }
}

const incHtml = inc => `<ul class="spot-list">${inc.map(t => `<li><div><b>${esc(t.other_name)}님의 제안</b>
    <small>받을 것: ${esc(bundle(t.give_items, t.give_gil))}</small><small>줄 것: ${esc(bundle(t.want_items, t.want_gil))}</small><small class="muted">${fmt.remain(new Date(t.expires_at) - Date.now())} 뒤 사라짐 · 보낸 사람과 같은 곳에서 받을 수 있습니다</small></div>
  <div class="btn-row"><button class="btn small primary" data-here="직접 거래" data-dt-acc="${esc(t.trade_id)}">수락</button><button class="btn small" data-dt-dec="${esc(t.trade_id)}">거절</button></div></li>`).join('')}</ul>`;
const bindInc = (body, after) => {
  $$('[data-dt-acc]', body).forEach(b => b.onclick = async () => { if (await ask('이 거래를 받아들일까요? 바로 맞바꿉니다.', { title: '거래 수락', ok: '받아들이기' })) { await guard(b, () => act('world_trade_direct_respond', { p_trade_id: b.dataset.dtAcc, p_accept: true })); after?.(); } });
  $$('[data-dt-dec]', body).forEach(b => b.onclick = async () => { await guard(b, () => act('world_trade_direct_respond', { p_trade_id: b.dataset.dtDec, p_accept: false })); after?.(); });
};
export function openDirectInbox() {
  const m = openModal({ title: '받은 거래 제안', body: '<div class="fac-body"></div>' });
  const box = $('.fac-body', m);
  const draw = async () => {
    if (!box.isConnected) return;
    box.innerHTML = loading();
    try {
      const inc = ((await rpc('world_trade_direct_snapshot')) || []).filter(t => t.incoming);
      box.innerHTML = inc.length ? incHtml(inc) : empty('기다리는 거래 제안이 없습니다. 시간이 지났거나 이미 답한 제안입니다.', 'coin');
      bindInc(box, draw);
    } catch (e) { box.innerHTML = errorBox(e.message); }
  };
  draw();
}

export function openDirectTrade(to) {
  marketMode = 'direct'; dt = { to, give: {}, giveGil: 0, want: {}, wantGil: 0 };
  const m = openModal({ title: '거래소', wide: true, body: '<div class="fac-body"></div>' });
  const box = $('.fac-body', m);
  renderMarket(box);
  const offc = on('changed', ({ name } = {}) => { if (!box.isConnected) return offc(); if (!hit('invQuiet', name) && !localAct(name)) keepScroll(box, () => renderMarket(box)); });
}

let storeMode = 'put';
const ST = GD.storage, STORE_PRICES = ST.prices;
const storeSplit = () => { try { return localStorage.getItem('yh-bag-split') !== '0'; } catch { return true; } };
const ST_CATS = [['all', '전체'], ...GEAR_KINDS.slice(1).map(([k, n]) => [`g:${k}`, n]), ['consumable', '소모품'], ...MAT_KINDS.slice(1).map(([k, n]) => [`m:${k}`, k === 'etc' ? '그 밖 재료' : n]), ['etc', '기타']];
export async function renderStorage(box) {
  box.innerHTML = loading();
  try {
    const [s, , , inv] = await Promise.all([load('world_storage_snapshot', undefined, { maxAge: 300000 }), loadLocks(), loadEnh(), load('world_inventory_snapshot', undefined, { maxAge: 30000 }).catch(() => null)]);
    const catMap = new Map((inv?.catalog || []).map(i => [i.id, pickCat(i.category) === 'material' ? `m:${i.sg || 'etc'}` : pickCat(i.category) === 'gear' ? `g:${gearKindOf(i)}` : pickCat(i.category)]));
    const sets = await import('./bag.js').then(m => m.gearSetMap()).catch(() => new Map());
    const PK = Number(s.pocket?.cap) || 0;
    let gearIn = Number(s.pocket?.gear) || 0;
    const rarMap = new Map((inv?.catalog || []).map(i => [i.id, i.rarity || 'common']));
    const c = store.character, have = () => store.character?.inventory || {};
    const src = s.sources || {}, steps = Number(src.bought_steps || 0);
    const ro = !s.can_move, mode = ro && storeMode === 'put' ? 'take' : storeMode;
    const equippedSet = new Set(equippedIds());
    const canGive = k => Math.max(0, (Number(have()[k]) || 0) - (equippedSet.has(k) ? 1 : 0));
    const stored = new Map((s.items || []).map(i => [i.item_id, Number(i.qty) || 0]));
    const labels = new Map((s.items || []).map(i => [i.item_id, i.name]));
    const srvRoom = new Map((s.items || []).map(i => [i.item_id, Number(i.room) || 0]));
    let used = Number(s.used) || 0, fresh = true;
    let genUsed = used - Math.max(0, gearIn - PK);
    const cellsIn = (k, q) => Math.ceil(Math.max(0, q) / stackOf(k));
    const free = () => Math.max(0, s.capacity - used);
    const roomOf = k => { if (isPocketGear(k)) return Math.max(0, PK - gearIn) + free(); const st = stackOf(k), q = stored.get(k) || 0; return free() * st + (q % st ? st - q % st : 0); };
    const putMax = k => Math.min(canGive(k), roomOf(k));
    const bagSpace = () => bagLimit(store.character) - bagUsed(store.character);
    const bagRoom = k => { if (fresh) return srvRoom.get(k) || 0; if (isPocketGear(k)) { const p = bagPocket(store.character); return Math.max(0, p.cap - p.used) + Math.max(0, bagSpace()); } const st = stackOf(k), q = Number(have()[k]) || 0; return Math.max(0, bagSpace()) * st + (q % st ? st - q % st : 0); };
    const cellsOf = (id, n, m) => { const st = stackOf(id), k = Math.ceil(Math.max(0, n - (m === 'put' && equippedSet.has(id) ? 1 : 0)) / st), sn = sets.get(id); return `${m === 'put' ? '가방' : '창고'} ${k}칸${st > 1 ? ` · 묶음 ${st}개` : ''}${m === 'put' && stored.get(id) ? ` · 창고 ${fmt.num(stored.get(id))}` : ''}${sn ? ` · <b class="set-note" title="${esc(GEAR_POCKET.setTip(sn))}">${esc(GEAR_POCKET.setTag(sn))}</b>` : ''}`; };
    const row = (id, label, n, max, m, note, part) => `<li class="r-${esc(rarMap.get(id) || 'common')}" data-st-id="${esc(id)}" ${listRowAttrs(catMap.get(id), label || nameOf(id))}>
        <div class="item-main"><b>${infoName(id, label)}</b>${enhTag(id)}<span class="qty">×${fmt.num(n)}</span><small class="muted">${part ? `${part}번째 칸 · 묶음 ${stackOf(id)}개 · 창고에 모두 ${fmt.num(stored.get(id) || n)}` : cellsOf(id, n, m)}</small>${note ? `<small>${note}</small>` : ''}</div>
        ${ro && m === 'put' ? '' : actBox({ key: `${m}:${id}${part ? `:${part}` : ''}`, max: m === 'take' ? n : max, value: max || n, off: m === 'put' && !max, btns: m === 'take'
          ? [`<button class="btn small act-dc" data-here="창고 정리" data-toss="${esc(id)}" data-toss-name="${esc(label || nameOf(id))}" ${lockFree(id, have()[id], stored.get(id)) < 1 ? 'disabled title="잠가 지키는 몫이라 버릴 수 없습니다"' : ''}>버리기</button>`, ro ? '' : `<button class="btn small primary" data-here="창고 이용" data-take="${esc(id)}" ${max ? '' : 'disabled'}>꺼내기</button>`]
          : [`<button class="btn small primary" data-here="창고 이용" data-put="${esc(id)}" ${max ? '' : 'disabled'}>맡기기</button>`] })}</li>`;
    const putRow = k => row(k, null, Number(have()[k]) || 0, putMax(k), 'put', putMax(k) <= 0 ? '<span class="bad">창고에 자리가 없습니다</span>' : equippedSet.has(k) ? '장착 중 하나는 남김' : lockTag(k) ? `<b class="lk-note">${esc(lockTag(k))}</b>` : '');
    const takeRows = id => {
      const st = stackOf(id), n = stored.get(id) || 0, room = bagRoom(id), label = labels.get(id), full = !ro && room <= 0 ? '<span class="bad">가방에 자리가 없습니다</span>' : '';
      const note = [full, lockTag(id) ? `<b class="lk-note">${esc(lockTag(id))}</b>` : ''].filter(Boolean).join(' · ');
      if (!storeSplit() || st <= 1 || n <= st) return [row(id, label, n, Math.min(n, room), 'take', note)];
      return Array.from({ length: Math.ceil(n / st) }, (_, k) => { const q = Math.min(st, n - k * st); return row(id, label, q, Math.min(q, room), 'take', note, k + 1); });
    };
    const putSig = k => `${have()[k] || 0}|${putMax(k)}|${stored.get(k) || 0}`;
    const takeSig = id => `${stored.get(id) || 0}|${Math.min(stored.get(id) || 0, bagRoom(id))}|${bagRoom(id) > 0}|${have()[id] || 0}`;
    const putList = Object.entries(have()).filter(([k, n]) => n > 0 && canGive(k) > 0);
    const parts = [['기본', src.base], ['전으로 넓힘', src.bought], ['홍인사', src.story], ['요인록~도해록', src.arc], ['세력 평판', src.faction], ['지역 답사', src.survey], ['직업 숙련', src.jobs], ['연담', src.regular]]
      .filter(([, v]) => Number(v) > 0).map(([n, v]) => `${n} ${v}`).join(' · ');
    const usedChip = () => `<span class="stg-chips" data-st-used><span class="chip ${used >= s.capacity ? 'warn' : 'accent'}">${icon('chest', 14)} ${used} / ${s.capacity}칸</span><span class="chip ${gearIn >= PK ? 'warn' : ''}" title="${esc(GEAR_POCKET.tip(GD.gearPocket))}">${GEAR_POCKET.name} ${Math.min(gearIn, PK)} / ${PK}칸</span></span>`;
    const freeText = () => `창고 여유 ${free()}칸 · 칸은 가방과 같이 묶음으로 셉니다. 장착 중인 마지막 하나·임무 물품은 맡길 수 없습니다. 강화한 장비는 맡겨도 강화 단계가 그대로 남습니다.`;
    const bagText = () => `가방 여유 ${Math.max(0, bagSpace())}칸 · 가방에 들어가는 만큼만 꺼냅니다.`;
    box.innerHTML = `
      <div class="shop-head"><div><b>개인 창고</b><small>어느 안전지대에서 열어도 같은 창고입니다 · ${esc(parts)}</small></div>
        ${usedChip()}</div>
      ${bar(used, s.capacity, used >= s.capacity ? 'enemy' : 'xp')}
      ${ro ? `<p class="notice-line">${icon('chest', 14)} 보기만 할 수 있습니다 · ${esc(s.reason || '넣고 꺼내기는 안전지대에서만 됩니다.')}</p>` : ''}
      <div class="seg-mini" role="tablist">${ro ? '' : `<button class="${mode === 'put' ? 'on' : ''}" data-mode="put">맡기기</button>`}<button class="${mode === 'take' ? 'on' : ''}" data-mode="take">${ro ? '보관 물품' : '꺼내기'}</button><button class="${mode === 'grow' ? 'on' : ''}" data-mode="grow">넓히기</button></div>
      ${listFilterHtml(storeFilt, { label: '창고 물품 찾기', cls: 'st-filter', hidden: mode === 'grow', cats: ST_CATS, have: new Set([...stored.keys(), ...putList.map(([k]) => k)].map(k => catMap.get(k) || 'etc')) })}
      <section data-list="put" ${mode === 'put' ? '' : 'hidden'}>
        <p class="muted small" data-st-free>${freeText()}</p>
        <ul class="item-list shop-list">${putList.map(([k]) => putRow(k)).join('') || `<li data-st-none>${empty('맡길 물품이 없습니다.', 'bag')}</li>`}</ul>
      </section>
      <section data-list="take" ${mode === 'take' ? '' : 'hidden'}>
        ${ro ? '' : `<p class="muted small" data-bag-free>${bagText()}</p>`}
        <label class="check st-split" title="같은 물품을 묶음 크기만큼 한 칸씩 나눠 보입니다"><input type="checkbox" id="st-split" ${storeSplit() ? 'checked' : ''}><span>칸대로 나눠 보기</span></label>
        <ul class="item-list shop-list">${(s.items || []).flatMap(i => takeRows(i.item_id)).join('') || `<li data-st-none>${empty('창고가 비어 있습니다.', 'chest')}</li>`}</ul>
      </section>
      <section data-list="grow" ${mode === 'grow' ? '' : 'hidden'}>
        <ul class="spot-list">
          <li><div><b>전으로 넓히기</b><small>${STORE_PRICES.length}번까지 +${ST.step}칸씩 · ${STORE_PRICES.map((p, i) => `<span class="${i < steps ? 'ok' : ''}">${fmt.num(p)}전</span>`).join(' → ')} · 넓힌 횟수 ${steps}/${STORE_PRICES.length}</small></div>
            ${steps >= STORE_PRICES.length ? chip('다 넓힘', 'ok') : `<button class="btn small primary" id="st-grow" ${ro || (c?.gil ?? s.gil) < src.next_price ? 'disabled' : ''}>+${ST.step}칸 · ${fmt.jeon(src.next_price)}</button>`}</li>
          <li><div><b>「홍인사」 6~10장</b><small>장을 해결할 때마다 +2칸 (최대 +10)</small></div>${chip(`+${src.story || 0}`, src.story ? 'ok' : '')}</li>
          <li><div><b>「요인록」~「도해록」</b><small>요인록·묵적록 장마다 +2칸, 명등기·도해록 3·6·9·12·15장 +3칸 (최대 +${GD.storage.arc_n})</small></div>${chip(`+${src.arc || 0}`, src.arc ? 'ok' : '')}</li>
          <li><div><b>대세력 평판</b><small>평판 ${ST.faction.steps.map(v => fmt.num(v)).join('·')}에서 +${ST.faction.cells}칸씩 (최대 +${ST.faction.cells * ST.faction.steps.length}) · 한 번 닿은 칸은 세력을 떠나거나 옮겨도 남습니다</small></div>${chip(`+${src.faction || 0}`, src.faction ? 'ok' : '')}</li>
          <li><div><b>지역 완전 답사</b><small>${ST.survey.per}곳마다 +${ST.survey.cells}칸 (${ST.survey.per * ST.survey.max}곳까지, 최대 +${ST.survey.cells * ST.survey.max}) · 지금 ${src.surveyed || 0}곳</small></div>${chip(`+${src.survey || 0}`, src.survey ? 'ok' : '')}</li>
          <li><div><b>직업 숙련</b><small>직업 전투 기술 계열이 ${ST.jobs.rank}단계에 닿을 때마다, 두 번째 계열부터 +${ST.jobs.cells}칸 (최대 +${ST.jobs.cells * ST.jobs.max}) · 지금 ${src.job_lines || 0}계열</small></div>${chip(`+${src.jobs || 0}`, src.jobs ? 'ok' : '')}</li>
          <li><div><b>연담</b><small>인물 이야기 다섯 편을 모두 마칠 때마다 +${ST.regular.cells}칸 (최대 +${ST.regular.cells * ST.regular.n}) · 지금 ${src.regular_done || 0}명</small></div>${chip(`+${src.regular || 0}`, src.regular ? 'ok' : '')}</li>
        </ul>
        <p class="muted small">${GEAR_POCKET.name} ${PK}칸 · ${esc(GEAR_POCKET.tip(GD.gearPocket))}</p>
        <p class="muted small">용량이 줄어 창고가 넘쳐도 물품은 그대로 남고, 새로 맡기기만 막힙니다.</p>
      </section>`;
    $$('.seg-mini button[data-mode]', box).forEach(b => b.onclick = () => {
      storeMode = b.dataset.mode;
      $$('.seg-mini button[data-mode]', box).forEach(x => x.classList.toggle('on', x === b));
      $$('[data-list]', box).forEach(l => l.hidden = l.dataset.list !== storeMode);
      $('.st-filter', box).hidden = storeMode === 'grow';
    });
    const refilter = bindListFilter(box, storeFilt, () => $$('[data-list="put"] li[data-mk-cat], [data-list="take"] li[data-mk-cat]', box));
    const listOf = m => $(`[data-list="${m}"] ul`, box);
    const rowsOf = (m, id) => $$(`li[data-st-id="${CSS.escape(id)}"]`, listOf(m));
    const sigs = { put: new Map(putList.map(([k]) => [k, putSig(k)])), take: new Map([...stored.keys()].map(k => [k, takeSig(k)])) };
    const bindRows = root => {
      bindQty(root); bindInfo(root);
      $$('[data-put]', root).forEach(b => b.onclick = () => move(b, 'world_storage_put', b.dataset.put));
      $$('[data-take]', root).forEach(b => b.onclick = () => move(b, 'world_storage_take', b.dataset.take));
      $$('[data-toss]', root).forEach(b => b.onclick = async () => {
        const q = Math.floor(Number(b.closest('li').querySelector('input')?.value) || 0);
        if (q <= 0) return;
        if (!await ask(`${b.dataset.tossName} ×${fmt.num(q)}을(를) 창고에서 버릴까요? 되돌릴 수 없습니다.`, { title: '창고에서 버리기', ok: '버리기', danger: true })) return;
        const out = await guard(b, () => actHere('world_storage_discard', { p_item: b.dataset.toss, p_qty: q }));
        if (out) patch(b.dataset.toss, -(Number(out.discarded) || q));
      });
    };
    const swap = (m, id, html) => {
      const ul = listOf(m); if (!ul) return;
      const old = rowsOf(m, id), keep = new Map(old.flatMap(li => $$('[data-qty]', li).map(st => [st.dataset.qty, Number(st.querySelector('input').value) || 0])));
      const t = document.createElement('template'); t.innerHTML = html;
      const nu = [...t.content.children];
      nu.forEach(li => $$('[data-qty]', li).forEach(st => { const inp = st.querySelector('input'), v = keep.get(st.dataset.qty); if (v > 0) inp.value = Math.min(v, Number(inp.max) || 0) || inp.value; }));
      if (old.length) { old[0].before(...nu); old.forEach(li => li.remove()); } else if (nu.length) { $('li[data-st-none]', ul)?.remove(); ul.append(...nu); }
      nu.forEach(bindRows);
      if (!ul.querySelector('li')) ul.innerHTML = `<li data-st-none>${m === 'put' ? empty('맡길 물품이 없습니다.', 'bag') : empty('창고가 비어 있습니다.', 'chest')}</li>`;
    };
    const sync = (m, id, force) => {
      const has = m === 'put' ? (Number(have()[id]) || 0) > 0 && canGive(id) > 0 : (stored.get(id) || 0) > 0;
      const sig = has ? (m === 'put' ? putSig(id) : takeSig(id)) : '';
      if (!force && (sigs[m].get(id) ?? '') === sig) return;
      if (has) sigs[m].set(id, sig); else sigs[m].delete(id);
      swap(m, id, has ? (m === 'put' ? putRow(id) : takeRows(id).join('')) : '');
    };
    const patch = (id, delta) => {
      const before = stored.get(id) || 0, after = Math.max(0, before + delta);
      if (isPocketGear(id)) gearIn += after - before; else genUsed += cellsIn(id, after) - cellsIn(id, before);
      used = genUsed + Math.max(0, gearIn - PK);
      if (after) stored.set(id, after); else stored.delete(id);
      if (!labels.has(id)) labels.set(id, nameOf(id));
      fresh = false;
      sync('put', id, true); sync('take', id, true);
      const ids = new Set([...sigs.put.keys(), ...Object.keys(have())].filter(k => k !== id));
      ids.forEach(k => sync('put', k)); [...stored.keys()].filter(k => k !== id).forEach(k => sync('take', k));
      $('[data-st-used]', box).outerHTML = usedChip();
      const b = $(':scope > .bar', box); if (b) b.outerHTML = bar(used, s.capacity, used >= s.capacity ? 'enemy' : 'xp');
      const fp = $('[data-st-free]', box); if (fp) fp.textContent = freeText();
      const bp = $('[data-bag-free]', box); if (bp) bp.textContent = bagText();
      refilter();
    };
    const move = async (b, fn, id) => {
      const q = Math.floor(Number(b.closest('li').querySelector('input')?.value) || 0);
      const out = await guard(b, () => actHere(fn, { p_item: id, p_qty: q > 0 ? q : null }));
      if (out) patch(id, (fn === 'world_storage_put' ? 1 : -1) * (Number(out.moved) || 0));
    };
    bindRows(box);
    const sp = $('#st-split', box);
    if (sp) sp.onchange = () => { try { localStorage.setItem('yh-bag-split', sp.checked ? '1' : '0'); } catch {} keepScroll(box, () => renderStorage(box)); };
    const g = $('#st-grow', box);
    if (g) g.onclick = async () => { if (await ask(`${fmt.jeon(src.next_price)}을 내고 창고를 4칸 넓힐까요?`, { title: '창고 넓히기', ok: '넓히기' })) guard(g, () => act('world_storage_expand')); };
  } catch (e) { box.innerHTML = errorBox(e.message); }
}

function scrollerOf(el) {
  for (let p = el.parentElement; p; p = p.parentElement) { const o = getComputedStyle(p).overflowY; if ((o === 'auto' || o === 'scroll') && p.scrollHeight > p.clientHeight) return p; }
  return document.scrollingElement;
}
export async function keepScroll(box, fn) {
  const sc = scrollerOf(box), top = sc?.scrollTop || 0, t0 = Date.now();
  box.style.minHeight = `${box.offsetHeight}px`;
  try { await fn(); } finally { box.style.minHeight = ''; if (sc && !userScrolledSince(t0)) sc.scrollTop = top; }
}
export function openStorage() {
  const m = openModal({ title: '창고', wide: true, body: '<div class="fac-body"></div>' });
  const box = $('.fac-body', m);
  renderStorage(box);
  const offc = on('changed', ({ name } = {}) => { if (!box.isConnected) return offc(); if (!hit('invQuiet', name) && !localAct(name)) keepScroll(box, () => renderStorage(box)); });
}

export function openMarket() {
  const m = openModal({ title: '거래소', wide: true, body: '<div class="fac-body"></div>' });
  const box = $('.fac-body', m);
  renderMarket(box);
  const offc = on('changed', ({ name } = {}) => { if (!box.isConnected) return offc(); if (!hit('invQuiet', name) && !localAct(name)) keepScroll(box, () => renderMarket(box)); });
}

export async function renderStable(box) {
  box.innerHTML = loading();
  try {
    const [m, looks] = await Promise.all([load('world_mount_snapshot', undefined, { maxAge: 600000 }), loadMountLooks()]);
    const here = (m.mounts || []).filter(x => x.at_stable && x.acquire_method !== 'faction');
    const c = store.character;
    const mine = (m.mounts || []).filter(x => x.owned);
    let tokens = Number(store.character?.mount_tokens ?? m.mount_tokens ?? 0);
    const trainLi = x => { const lv = Number(x.training || 0), cost = 20 * (lv + 1);
      return `<li data-mt="${esc(x.mount_id)}" ${x.equipped ? '' : mountRow(x)}><div><b>${mountFavBtn(m, x)}${esc(x.mount_name)}${x.equipped ? ' · 타는 중' : ''}</b><small>${esc(MOUNT_REALM.name(m, MOUNT_REALM.of(x)))} · 단련 ${lv}/5 · 이동 속도 +${lv * 4}%</small></div>
          <span class="btn-row">${mountLookBtn(looks, x)}${lv >= 5 ? chip('단련 완료', 'ok') : `<button class="btn small" data-here="탈것 단련" data-train="${esc(x.mount_id)}" ${tokens < cost ? 'disabled' : ''}>노정패 ${cost}개로 단련</button>`}</span></li>`; };
    const now = mine.find(x => x.equipped), spare = mountFavFirst(m, mine.filter(x => !x.equipped)), mrBar = mountRealmBar(m);
    const tipOf = () => `가진 노정패 ${fmt.num(tokens)} / ${fmt.num(TOKEN_CAP)}개 · 단계마다 이동 속도 +4% (최고 5단계)`;
    box.innerHTML = `<div class="mt-bar"><p class="muted small" data-mt-tip>${esc(tipOf())}</p>${mrBar.html}</div>`
      + mountFold('st-now', '지금 탈것', now ? now.mount_name : '걸어서', now ? `<ul class="spot-list train-list">${trainLi(now)}</ul>` : empty('지금은 걸어 다닙니다.', 'route'), { first: true })
      + (spare.length ? mountFold('st-own', '가진 탈것 단련', mountRealmSum(m, spare), `<ul class="spot-list train-list">${spare.map(trainLi).join('')}</ul>`) : '')
      + mountFold('st-buy', '들일 수 있는 탈것', here.length ? `${here.length}` : '', here.length ? `<div class="mount-grid">${here.map(x => `<article ${mountRow(x)} class="mount ${x.owned ? 'on' : ''}">
        <header><b>${esc(x.mount_name)}</b><span class="btn-row">${chip(MOUNT_REALM.name(m, MOUNT_REALM.of(x)))}${chip(x.tier)}</span></header><p>${esc(x.description || '')}</p>
        <dl class="kv tight"><div><dt>속도</dt><dd>×${x.speed_multiplier}</dd></div><div><dt>정원</dt><dd>${x.passenger_capacity}명</dd></div><div><dt>운임</dt><dd>${x.fare_free ? '없음' : `구간당 노정패 ${x.fare_tokens}`}</dd></div></dl>
        <small class="muted">${esc(conditions(x, c))}</small>
        ${x.owned ? chip('보유 중', 'ok') : `<button class="btn small primary" data-here="탈것 들이기" data-buy="${esc(x.mount_id)}">${fmt.jeon(x.price)}에 들이기</button>`}</article>`).join('')}</div>`
      : empty('이 마구간에서 들일 수 있는 탈것이 없습니다.', 'route'), { ico: 'shop' });
    bindMountRealm(box, m, mrBar.st); bindMountFav(box, m); bindMountLook(box, looks);
    const bindTrain = root => $$('[data-train]', root).forEach(b => b.onclick = async () => {
      const id = b.dataset.train, out = await guard(b, () => actHere('world_mount_train', { p_mount_id: id }));
      if (!out) return;
      const x = mine.find(y => y.mount_id === id); if (!x) return;
      const lv = Number(x.training || 0); tokens = Math.max(0, tokens - 20 * (lv + 1)); x.training = Number(out.training ?? lv + 1);
      const li = $(`li[data-mt="${CSS.escape(id)}"]`, box);
      if (li) { const t = document.createElement('template'); t.innerHTML = trainLi(x); const nu = t.content.firstElementChild; nu.hidden = li.hidden; li.replaceWith(nu); bindMountFav(nu, m); bindMountLook(nu, looks); bindTrain(nu); }
      const tip = $('[data-mt-tip]', box); if (tip) tip.textContent = tipOf();
      $$('[data-train]', box).forEach(y => { const z = mine.find(w => w.mount_id === y.dataset.train); if (z && y.dataset.busy !== '1') y.disabled = tokens < 20 * (Number(z.training || 0) + 1); });
    });
    bindTrain(box);
    $$('[data-buy]', box).forEach(b => b.onclick = async () => { if (await ask('이 탈것을 들일까요?', { title: '탈것 들이기', ok: '들이기' })) guard(b, () => act('world_mount_acquire', { p_mount_id: b.dataset.buy })); });
  } catch (e) { box.innerHTML = errorBox(e.message); }
}
export function conditions(m, c) {
  const p = [];
  if (m.unlock_level > 1) p.push(`Lv.${m.unlock_level}${c && c.level < m.unlock_level ? ' (부족)' : ''}`);
  if (m.unlock_faction) p.push(`${nameOf(m.unlock_faction)} 소속`);
  if (m.unlock_reputation) p.push(`평판 ${m.unlock_reputation}`);
  if (m.unlock_item) p.push(`${nameOf(m.unlock_item)} 공물`);
  if (m.mats) p.push(Object.entries(m.mats).map(([k, n]) => `${nameOf(k)} ${n}`).join(' · ') + ' (가방·창고)');
  return p.length ? '조건: ' + p.join(' · ') : '누구나 들일 수 있습니다.';
}
const mrPhone = () => { try { return matchMedia('(max-width: 640px)').matches; } catch { return false; } };
const mrKey = snap => 'yh-mount-realm:' + MOUNT_REALM.here(snap);
export function mountRealmBar(snap) {
  let cat = MOUNT_REALM.here(snap);
  try { const v = localStorage.getItem(mrKey(snap)); if (v && (snap?.realm_names || {})[v]) cat = v; } catch {}
  const st = { cat, q: '' };
  return { st, html: listFilterHtml(st, { cats: Object.entries(snap?.realm_names || {}), cls: 'mr-filter', label: '탈것 찾기' }) };
}
export function bindMountRealm(root, snap, st) {
  bindListFilter(root, st, () => $$('[data-mk-cat]', root));
  $$('[data-lfc]', root).forEach(b => b.addEventListener('click', () => { try { localStorage.setItem(mrKey(snap), b.dataset.lfc); } catch {} }));
}
export const kitAllHtml = (rq, have) => { const n = (rq?.items || []).length; if (!n) return '';
  const kits = hqCount(have || {}, 'repair_kit');
  return `<div class="kit-all"><span class="muted small">닳은 장비 ${n}개 · 수리 도구 ${kits}개${helpQ('장착 중인 것부터, 많이 닳은 것부터 장비 하나에 수리 도구 하나씩 씁니다. 도구가 모자라면 있는 만큼만 손봅니다. 어디서나 쓸 수 있고, 한 번에 내구도 절반(우수품 도구는 60%)을 되살립니다.', '수리 도구로 모두 고치기')}</span>
    <button class="btn small" data-here="수리" data-kit-all data-kits="${kits}" ${kits ? '' : 'disabled'}>${icon('wrench', 14)}<span>수리 도구로 모두 고치기</span></button></div>`; };
export const bindKitAll = (root, after) => $$('[data-kit-all]', root).forEach(b => b.onclick = async () => {
  const kits = Number(b.dataset.kits) || 0;
  if (!await ask(`수리 도구로 닳은 장비를 모두 손볼까요? 장비 하나에 도구 하나씩, 가진 도구(${kits}개)만큼 씁니다.`, { title: '수리 도구로 모두 고치기', ok: '고치기' })) return;
  if (await guard(b, () => actHere('world_equipment_repair_kit_all'))) after?.();
});
export const mountRow = m => listRowAttrs(MOUNT_REALM.of(m), m.mount_name);
const MSTAR = '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path d="M12 2.8l2.85 5.95 6.55.8-4.8 4.55 1.2 6.5L12 17.4l-5.8 3.2 1.2-6.5-4.8-4.55 6.55-.8z" stroke-linejoin="round"/></svg>';
const mFavs = snap => new Set(snap?.favs || []);
export const mountFavFirst = (snap, list) => { const f = [...(snap?.favs || [])]; const at = m => { const i = f.indexOf(m.mount_id); return i < 0 ? 1e9 : i; }; return list.map((m, i) => [m, i]).sort((a, b) => at(a[0]) - at(b[0]) || a[1] - b[1]).map(([m]) => m); };
export const mountFavBtn = (snap, m) => { if (!m.owned) return ''; const on = mFavs(snap).has(m.mount_id), t = on ? '즐겨찾기에서 빼기' : '즐겨찾기에 넣기 · 목록 위에 먼저 보입니다';
  return `<button type="button" class="fav-star ${on ? 'on' : ''}" data-mfav="${esc(m.mount_id)}" aria-pressed="${on}" aria-label="${t}" title="${t}">${MSTAR}</button>`; };
export const bindMountFav = (root, snap) => $$('[data-mfav]', root).forEach(b => b.onclick = async e => {
  e.stopPropagation();
  const out = await guard(b, () => actHere('world_mount_fav_toggle', { p_mount: b.dataset.mfav }));
  if (!out || !b.isConnected) return;
  if (snap && Array.isArray(out.favs)) snap.favs = out.favs;
  const on = !!out.on, t = on ? '즐겨찾기에서 빼기' : '즐겨찾기에 넣기 · 목록 위에 먼저 보입니다';
  b.classList.toggle('on', on); b.setAttribute('aria-pressed', String(on)); b.setAttribute('aria-label', t); b.title = t;
});
export const loadMountLooks = () => load('world_mount_looks', undefined, { maxAge: Infinity }).catch(() => ({}));
export const mountLookBtn = (looks, m) => { if (!m.owned) return ''; const on = (looks || {})[MOUNT_REALM.of(m)] === m.mount_id;
  return `<button type="button" class="btn small ${on ? 'primary' : ''}" data-mlook="${esc(m.mount_id)}" data-mrealm="${esc(MOUNT_REALM.of(m))}" aria-pressed="${on}" title="${on ? '외형 지정 풀기 · 지금 탄 탈것 모습으로 돌아갑니다' : '이동할 때 이 탈것 모습으로 보이기 · 속도·정원은 지금 탄 탈것 그대로'}">${on ? '외형 중' : '외형'}</button>`; };
export const bindMountLook = (root, looks) => $$('[data-mlook]', root).forEach(b => b.onclick = async e => {
  e.stopPropagation();
  const on = b.getAttribute('aria-pressed') === 'true', realm = b.dataset.mrealm;
  const out = await guard(b, () => rpc('world_mount_look_set', { p_realm: realm, p_mount: on ? null : b.dataset.mlook }));
  if (!out?.looks) return;
  for (const k of Object.keys(looks)) delete looks[k]; Object.assign(looks, out.looks);
  seed('world_mount_looks', { ...out.looks });
  $$('[data-mlook]', root).forEach(x => { const me = out.looks[x.dataset.mrealm] === x.dataset.mlook; x.classList.toggle('primary', me); x.setAttribute('aria-pressed', String(me)); x.textContent = me ? '외형 중' : '외형'; x.title = me ? '외형 지정 풀기 · 지금 탄 탈것 모습으로 돌아갑니다' : '이동할 때 이 탈것 모습으로 보이기 · 속도·정원은 지금 탄 탈것 그대로'; });
  window.dispatchEvent(new CustomEvent('yh-mount-look'));
});
export const mountFold = (key, title, sum, body, { ico = 'route', first = false } = {}) => `<details class="panel fold mt-fold" data-fold="${key}" ${foldOpen(key, first || !mrPhone()) ? 'open' : ''}>
  <summary class="panel-head"><h2>${icon(ico, 16)}${esc(title)}${sum ? ` <small class="muted">${esc(sum)}</small>` : ''}</h2></summary><div class="panel-body">${body}</div></details>`;
export const mountRealmSum = (snap, list) => Object.entries(snap?.realm_names || {}).map(([k, n]) => [n, list.filter(m => MOUNT_REALM.of(m) === k).length]).filter(([, c]) => c).map(([n, c]) => `${n} ${c}`).join(' · ');
