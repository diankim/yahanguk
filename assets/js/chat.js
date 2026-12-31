import { cardName } from './views/card.js';
import { brokenName, NAMELESS, DICE } from './rules.js';
import { isGM, db, store, on, rpc, act, esc, fmt, icon, $, $$, h, toast, friendlyError, loadCharacter } from './core.js';
import { onWhisper, openWhisperWindow, whisperFeed, whisperOut } from './whisper.js';
import { loadCircles, circles } from './circles.js';
import { growInput, keepKeyboard } from './grow.js';
import { playAlarm } from './sound.js';
import { face } from './people.js';
import { helpQ } from './tips.js';
import { bgroup, bclear, bsend } from './rtb.js';
import { load as loadSnap, invalidate as dropSnap } from './views/common.js';
import { hit } from './changes.js';
import { SYS_CHAT, BEAST, ITEM_LINK, READY } from './rules.js';
import { linkItems, bindItemLinks, linkQuery, searchItems, suggestHtml, insertLink, itemCommand } from './itemlink.js';
import { RB_NAME_STYLES } from './realm_cosmetics.js';
import { DH_NAME_STYLES } from './boss40_cosmetics.js';

let beastIn = null;
let fightEl = null, fightPrev = null;
const baseTabs = () => [['global', '전체'], ['region', beastIn ? BEAST.chatTab : '지역'], ['faction', '세력'], ['party', '파티']];
const tabsNow = () => [...(fightEl ? [['fight', '전투']] : []), ...baseTabs(), ...(circles().length ? [['circle', '모임']] : [])];
const tabType = () => tab === 'region' && beastIn ? 'beast' : tab;
const hintOf = t => t === 'region' && beastIn ? BEAST.chatHint : HINT[t];
const HINT = {
  global: '모든 조사원에게 보입니다',
  region: '같은 지역에 있는 조사원에게만 보입니다',
  faction: '같은 대세력 소속에게만 보입니다',
  party: '파티원에게만 보입니다',
  circle: '고른 모임의 모임원에게만 보입니다 · 색은 동료 › 모임 › 관리에서 바꿉니다',
  fight: '',
};
let panel, col, fab, tab = 'global', msgs = [], partyMsgs = [], partyPoll, unread = 0;
let live = false, lastFull = 0, blocked = new Set(), downTypes = [];
const TOPIC_TYPE = t => t === 'chat:global' ? 'global' : t.startsWith('chat:region:') ? 'region' : t.startsWith('chat:faction:') ? 'faction' : t.startsWith('whisper:') ? 'whisper' : null;
let stick = true, forceEnd = true;
let circleId = null, circleMsgs = {}, circleUnread = {}, circleLive = false, readTimer = null;
try { circleId = sessionStorage.getItem('yh-chat-circle') || null; } catch {}

export const canPop = () => matchMedia('(pointer: fine)').matches && !document.body.classList.contains('pop-win');
export function mountChat(colEl, fabEl) {
  col = colEl; fab = fabEl;
  panel = h(`<section class="chat" aria-label="채팅">
    <div class="chat-grip" role="separator" aria-orientation="horizontal" aria-label="채팅창 크기 조절 (위아래로 끌기)" tabindex="0"><i></i></div>
    <header class="chat-head"><h2>${icon('chat', 15)} 통신망</h2>${canPop() ? `<button class="icon-btn chat-pop" aria-label="새 창으로 열기" title="새 창으로 열기">${icon('popout', 16)}</button>` : ''}${document.body.classList.contains('pop-win') ? `<button class="btn small chat-home" type="button" title="이 창을 닫고 게임 창의 채팅 칸으로 되돌립니다">${icon('back', 14)}<span>게임 창으로 되돌리기</span></button>` : ''}<button class="btn small chat-bsmore" type="button" aria-expanded="false">${icon('chevron', 14)}<span>${BEAST.chatMore}</span></button><button class="icon-btn chat-close" aria-label="채팅 닫기">${icon('close')}</button></header>
    <div class="segmented chat-tabs"></div>
    <div class="chat-circles" id="chat-circles" hidden></div>
    <p class="chat-hint" id="chat-hint"></p>
    <div class="chat-list-wrap"><ol class="chat-list" id="chat-list" aria-live="polite"></ol>
      <button class="chat-jump" id="chat-jump" type="button" hidden>${icon('chevron', 14)}<span>새 메시지 · 맨 아래로</span></button></div>
    <form class="chat-form" id="chat-form">
      <p class="chat-cmd" id="chat-cmd" hidden></p>
      <p class="chat-cmd chat-il" id="chat-il" hidden></p>
      <div class="chat-row"><textarea name="text" rows="1" maxlength="500" placeholder="메시지 입력" aria-label="메시지"></textarea>
      <button class="chat-send" type="submit" aria-label="전송">${icon('chevron', 16)}</button></div>
    </form>
  </section>`);
  placePanel();
  matchMedia('(min-width: 1280px)').addEventListener('change', placePanel);
  fab.onclick = () => toggleSheet(true);
  $('.chat-close', panel).onclick = () => toggleSheet(false);
  $('.chat-bsmore', panel).onclick = () => bsFull(!document.body.classList.contains('chat-bs-full'));
  $('.chat-pop', panel)?.addEventListener('click', () => { toggleSheet(false); window.yahangPop?.('chat'); });
  const closeOnNav = () => { if (document.body.classList.contains('chat-open')) toggleSheet(false); };
  window.addEventListener('hashchange', closeOnNav);
  panel.addEventListener('click', e => { if (e.target.closest('a[href^="#/"]')) closeOnNav(); });
  window.addEventListener('yh-nav', closeOnNav);
  panel.querySelector('.chat-tabs').onclick = e => { const b = e.target.closest('[data-tab]'); if (b) switchTab(b.dataset.tab); };
  $('#chat-circles', panel).onclick = e => { const b = e.target.closest('[data-circle]'); if (b) pickCircle(b.dataset.circle); };
  renderTabs();
  const list = $('#chat-list', panel);
  list.addEventListener('scroll', () => { stick = list.scrollHeight - list.scrollTop - list.clientHeight < 40; if (stick) $('#chat-jump', panel).hidden = true; if (list.scrollTop < 80) loadOlder(); }, { passive: true });
  if ('ResizeObserver' in window) { let lh = 0; new ResizeObserver(() => { const h = list.clientHeight; if (h === lh) return; lh = h; if (stick && !holdScroll) list.scrollTop = list.scrollHeight; }).observe(list); }
  $('#chat-jump', panel).onclick = () => { forceEnd = true; scrollEnd(); };
  bindGrip();
  window.addEventListener('yh-circles', () => { syncCircles(); });
  loadCircles().then(syncCircles);
  const form = $('#chat-form', panel);
  form._fit = growInput(form);
  form.text.addEventListener('keydown', e => { if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) { e.preventDefault(); form.requestSubmit(); } });
  form.onsubmit = send;
  keepKeyboard(form);
  try { form.text.value = sessionStorage.getItem('yh-chat-draft') || ''; } catch {}
  form._fit?.();
  form.text.addEventListener('input', () => { try { sessionStorage.setItem('yh-chat-draft', form.text.value); } catch {} });
  form.text.addEventListener('input', () => { cmdHint(form); ilSuggest(form); });
  form.text.addEventListener('click', () => ilSuggest(form));
  $('#chat-cmd', panel)?.addEventListener('pointerdown', e => e.preventDefault());
  $('#chat-il', panel)?.addEventListener('pointerdown', e => e.preventDefault());
  $('#chat-il', panel)?.addEventListener('click', e => { const b = e.target.closest('[data-ilpick]'); if (!b) return; insertLink(form.text, b.dataset.ilpick); $('#chat-il', panel).hidden = true; form.text.focus({ preventScroll: true }); });
  bindItemLinks();
  window.addEventListener('yh-ready', e => onReady(e.detail?.id));
  panel.addEventListener('click', async e => { const b = e.target.closest('[data-readyans]'); if (!b || b.disabled) return; b.disabled = true; try { const r = await rpc('world_ready_answer', { p_ok: b.dataset.readyans === '1' }); onReady(r?.id); } catch (err) { toast(friendlyError(err), 'error'); b.disabled = false; } });
  switchTab(tab);
  subscribe();
  loadBlocks();
  on('changed', ({ name }) => { if (away) return; if (hit('chatParty', name)) { partyLoaded = false; setTimeout(syncPartySub, 300); } if (hit('chatRooms', name) || (store.character?.location || '') !== roomAt) load(); if (hit('chatBlocks', name)) loadBlocks().then(draw); });
  subscribeCircles();
  syncPartySub();
  setInterval(partyBgTick, 20000);
  on('character', () => { if (!away) subscribe(); });
  on('beastIn', r => setBeastIn(r));
  if (store.hud?.beast_in) setBeastIn(store.hud.beast_in);
  window.addEventListener('yahang:arrived', () => { if (!away) load(); });
  popLink();
  let hiddenAt = 0;
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) { hiddenAt = Date.now(); return; }
    if (away) return;
    const gone = Date.now() - hiddenAt > 30000, at = store.character?.travel_arrives_at, due = at && new Date(at).getTime() <= Date.now();
    if ((!live || gone) && !due) loadNew();
    if (gone) {
      [...circleLoaded].forEach(x => { if (x !== circleId) circleLoaded.delete(x); });
      if (tab === 'circle') loadCircleNew(); else if (tab === 'party') loadParty(); else partyLoaded = false;
    }
  });
  setInterval(() => {
    if (away || document.hidden || tab === 'party') return;
    if (tab === 'circle') { if (!circleLive) loadCircleMsgs(); return; }
    if (Date.now() - lastFull > 300000) loadNew();
    else if (!live && Date.now() - quietAt >= 10000 * 2 ** quiet - 500) loadNew(false, downTypes);
  }, 10000);
}

export function openWhisper(name, id) { openWhisperWindow({ name, id }); }

function placePanel() {
  const wide = matchMedia('(min-width: 1280px)').matches;
  if (wide) { col.append(panel); document.body.classList.remove('chat-open'); lockSheetPage(false); fitSheetToKeyboard(); }
  else if (!document.body.classList.contains('chat-open')) col.append(panel);
}
let sheetLockY = null;
function lockSheetPage(on) {
  const b = document.body.style;
  if (on && sheetLockY == null) {
    sheetLockY = window.scrollY;
    Object.assign(b, { position: 'fixed', top: `-${sheetLockY}px`, left: '0', right: '0', width: '100%' });
  } else if (!on && sheetLockY != null) {
    const y = sheetLockY; sheetLockY = null;
    Object.assign(b, { position: '', top: '', left: '', right: '', width: '' });
    window.scrollTo(0, y);
  }
}
function fitSheetToKeyboard() {
  const vv = window.visualViewport;
  if (!vv || !document.body.classList.contains('chat-open') || !matchMedia('(max-width: 1099px)').matches) { col.style.removeProperty('--kb'); col.style.removeProperty('--vvh'); return; }
  const put = pan => {
    const v = window.visualViewport; if (!v || !document.body.classList.contains('chat-open')) return;
    const kb = Math.max(0, Math.round(innerHeight - v.height - (pan ? v.offsetTop : 0)));
    if (kb > 40) { col.style.setProperty('--kb', `${kb}px`); col.style.setProperty('--vvh', `${Math.round(v.height)}px`); }
    else { col.style.removeProperty('--kb'); col.style.removeProperty('--vvh'); }
  };
  const reset = vv.offsetTop > 0 && sheetLockY != null;
  put(!reset);
  if (!reset) return;
  window.scrollTo(0, 0);
  requestAnimationFrame(() => { if (window.visualViewport?.offsetTop > 0) window.scrollTo(0, 0); put(true); });
  clearTimeout(fitSheetToKeyboard.t); fitSheetToKeyboard.t = setTimeout(() => put(true), 300);
}
function toggleSheet(open) {
  document.body.classList.toggle('chat-open', open);
  if (!open) bsFull(false);
  if (matchMedia('(max-width: 1099px)').matches) lockSheetPage(open);
  if (!open) fitSheetToKeyboard();
  if (open) { unread = 0; badge(); forceEnd = true; applyHeight(); requestAnimationFrame(() => $('#chat-form', panel)?._fit?.()); loadNew(); if (matchMedia('(pointer: fine)').matches) setTimeout(() => $('#chat-form textarea', panel)?.focus({ preventScroll: true }), 50); scrollEnd(); }
}
function badge() { fab.dataset.count = unread ? String(Math.min(unread, 99)) : ''; }
function renderTabs() {
  const t = tabsNow(), box = $('.chat-tabs', panel);
  if (!t.some(x => x[0] === tab)) { tab = 'global'; panel.classList.remove('fight-on'); }
  box.style.setProperty('--n', t.length);
  box.innerHTML = t.map(([k, l]) => `<button data-tab="${k}" class="${k === tab ? 'on' : ''}">${l}</button>`).join('');
  paintCircleDots(); paintPartyDot(); paintChanDots();
}
const chanNew = { global: false, region: false, faction: false };
function paintChanDots() { for (const k of Object.keys(chanNew)) $(`.chat-tabs [data-tab="${k}"]`, panel)?.classList.toggle('has-dot', chanNew[k] && tab !== k); }

export function setFightLog(el) {
  if (!panel) return false;
  if (el) {
    if (fightEl === el && el.parentElement === panel) return true;
    fightEl = el; el.classList.add('chat-fight');
    panel.querySelector('.chat-tabs').after(el);
    if (tab !== 'fight') fightPrev = tab;
    renderTabs(); if (tab !== 'party') switchTab('fight'); return true;
  }
  if (!fightEl) return false;
  fightEl.classList.remove('chat-fight'); if (fightEl.parentElement === panel) fightEl.remove();
  const was = tab === 'fight'; if (was) tab = fightPrev || 'global';
  fightEl = null; renderTabs();
  if (was) switchTab(tab);
  fightPrev = null; return false;
}
const bsMode = () => { document.body.classList.toggle('chat-bs', tabType() === 'beast'); if (tabType() !== 'beast') bsFull(false); };
function bsFull(on) {
  document.body.classList.toggle('chat-bs-full', !!on);
  const b = panel && $('.chat-bsmore', panel); if (!b) return;
  b.setAttribute('aria-expanded', on ? 'true' : 'false'); b.lastElementChild.textContent = on ? BEAST.chatLess : BEAST.chatMore;
  if (on) { stick = true; requestAnimationFrame(() => { const l = $('#chat-list', panel); if (l) l.scrollTop = l.scrollHeight; }); }
}
function switchTab(t) {
  tab = t; forceEnd = true; bsMode();
  panel.classList.toggle('fight-on', t === 'fight');
  if (t === 'fight') { $$('.chat-tabs button', panel).forEach(b => b.classList.toggle('on', b.dataset.tab === t)); $('#chat-circles', panel).hidden = true; clearInterval(partyPoll); return; }
  if (t in chanNew) { chanNew[t] = false; paintChanDots(); }
  $$('.chat-tabs button', panel).forEach(b => b.classList.toggle('on', b.dataset.tab === t));
  $('#chat-hint', panel).textContent = hintOf(t);
  $('#chat-circles', panel).hidden = t !== 'circle';
  clearInterval(partyPoll);
  if (t === 'party') {
    if (!partyLoaded || partyNew || !partyLive) loadParty(); else draw();
    partyNew = false; paintPartyDot();
    partyPoll = setInterval(() => { if (!document.hidden && !partyLive) loadParty(); }, 20000);
  }
  else if (t === 'circle') { drawCircleChips(); showCircle(); }
  else if (msgs.length && live) draw();
  else load();
}

function syncCircles() {
  const list = circles();
  subscribeCircles();
  for (const c of list) if (circleUnread[c.circle_id] == null || c.unread > circleUnread[c.circle_id]) circleUnread[c.circle_id] = c.unread || 0;
  if (circleId && !list.some(c => c.circle_id === circleId)) circleId = null;
  if (!circleId && list[0]) circleId = list[0].circle_id;
  const had = tab;
  renderTabs();
  if (had === 'circle' && tab !== 'circle') switchTab(tab);
  else if (tab === 'circle') { drawCircleChips(); showCircle(); }
}
function drawCircleChips() {
  const box = $('#chat-circles', panel); if (!box) return;
  box.innerHTML = circles().map(c => `<button data-circle="${esc(c.circle_id)}" class="${c.circle_id === circleId ? 'on' : ''}" style="--cc:${esc(c.color)}" aria-pressed="${c.circle_id === circleId}">
    <span class="cc-dot"></span><span class="cc-name">${esc(c.name)}</span>${circleUnread[c.circle_id] > 0 && c.circle_id !== circleId ? `<i class="cc-count">${Math.min(99, circleUnread[c.circle_id])}</i>` : ''}</button>`).join('');
}
function paintCircleDots() {
  const any = Object.entries(circleUnread).some(([id, n]) => n > 0 && !(tab === 'circle' && id === circleId));
  $('.chat-tabs [data-tab="circle"]', panel)?.classList.toggle('has-dot', any);
}
function pickCircle(id) {
  forceEnd = true;
  circleId = id; try { sessionStorage.setItem('yh-chat-circle', id); } catch {}
  drawCircleChips(); showCircle();
}
const circleLoaded = new Set();
const byTime = a => a.sort((x, y) => (x.created_at < y.created_at ? -1 : x.created_at > y.created_at ? 1 : (x.id > y.id ? 1 : -1)));
function showCircle() {
  const id = circleId;
  if (!id || !circleLoaded.has(id) || !circleLive) return loadCircleMsgs();
  draw(); if ((circleUnread[id] || 0) > 0) markCircleRead(id);
}
async function loadCircleNew() {
  const id = circleId, arr = circleMsgs[id] || [];
  if (!id || !circleLoaded.has(id) || !arr.length) return loadCircleMsgs();
  try {
    const { data, error } = await db.from('world_circle_messages').select('id,circle_id,sender_id,sender_name,sender_title,sender_color,sender_mark,kind,content,created_at').eq('circle_id', id).gt('created_at', arr[arr.length - 1].created_at).order('created_at', { ascending: true }).limit(60);
    if (!error) (data || []).forEach(onCircleMsg);
  } catch {}
}
async function loadCircleMsgs() {
  const id = circleId; if (!id) return draw();
  try {
    const { data, error } = await db.from('world_circle_messages').select('id,circle_id,sender_id,sender_name,sender_title,sender_color,sender_mark,kind,content,created_at').eq('circle_id', id).order('created_at', { ascending: false }).limit(80);
    if (error) throw error;
    const got = (data || []).reverse(), seen = new Set(got.map(m => m.id));
    circleMsgs[id] = byTime(got.concat((circleMsgs[id] || []).filter(m => !seen.has(m.id)))).slice(-KEEP);
    circleLoaded.add(id); delete olderDone['c:' + id];
    if (tab === 'circle' && circleId === id) { draw(); if ((circleUnread[id] || 0) > 0) markCircleRead(id); }
  } catch (e) { if (tab === 'circle') drawError(friendlyError(e)); }
}
let readPending = null;
function markCircleRead(id) {
  circleUnread[id] = 0; drawCircleChips(); paintCircleDots();
  if (readPending && readPending !== id) flushCircleRead();
  readPending = id;
  if (!readTimer) readTimer = setTimeout(flushCircleRead, 20000);
}
function flushCircleRead() {
  clearTimeout(readTimer); readTimer = null;
  if (!readPending) return;
  if (document.hidden) { readTimer = setTimeout(flushCircleRead, 20000); return; }
  const id = readPending; readPending = null;
  rpc('world_circle_mark_read', { p_circle: id }).catch(() => {});
}
document.addEventListener('visibilitychange', () => { if (!document.hidden && readPending) flushCircleRead(); });
window.addEventListener('pagehide', () => { if (readPending) { const id = readPending; readPending = null; rpc('world_circle_mark_read', { p_circle: id }).catch(() => {}); } });
function onCircleMsg(m) {
  if (!m?.circle_id || blocked.has(m.sender_id)) return;
  const arr = circleMsgs[m.circle_id] || (circleMsgs[m.circle_id] = []);
  if (arr.some(x => x.id === m.id)) return;
  mentionAlarm(m, 'c');
  arr.push(m); if (arr.length > 1 && arr[arr.length - 2].created_at > m.created_at) byTime(arr);
  if (arr.length > KEEP) arr.shift();
  if (m.kind === 'notice') loadCircles(true);
  const viewing = tab === 'circle' && circleId === m.circle_id;
  if (viewing) { draw(); if (m.sender_id !== store.user?.id) markCircleRead(m.circle_id); }
  else if (m.kind === 'chat' && m.sender_id !== store.user?.id) { circleUnread[m.circle_id] = (circleUnread[m.circle_id] || 0) + 1; drawCircleChips(); paintCircleDots(); }
  const sheetClosed = !matchMedia('(min-width: 1280px)').matches && !document.body.classList.contains('chat-open');
  if (sheetClosed && m.kind === 'chat' && m.sender_id !== store.user?.id) { unread++; badge(); }
}
let partyNew = false, partyLive = false, partyLoaded = false, partySubId;
async function syncPartySub() {
  if (away) return;
  let pid = null;
  try { const p = await loadSnap('world_party_overview', undefined, { maxAge: 60000 }); pid = p?.party?.party_id || null; } catch { return; }
  if (pid === partySubId) return;
  partySubId = pid;
  subscribeParty();
}
const partySeen = new Set();
const partyOnce = m => { if (!m?.message_id || partySeen.has(m.message_id)) return; partySeen.add(m.message_id); if (partySeen.size > 300) partySeen.clear(); onPartyMsg(m); };
function partyDenied() {
  partySubId = null; partyLive = false;
  dropSnap('world_party_overview');
  setTimeout(() => { if (!away) syncPartySub(); }, 60500);
  return true;
}
function subscribeParty() {
  bgroup('party', partySubId && !away ? [`party:${partySubId}`] : [], '*', (p, ev) => {
    if (ev === 'msg') partyOnce(p.new);
    else if (ev === 'ready') onReady(p?.id);
    else if (ev === 'move' && p?.who !== store.user?.id) partyMoved(p);
    else if (ev === 'vit' && p?.u && p.u !== store.user?.id) window.dispatchEvent(new CustomEvent('yh-party-vit', { detail: p }));
  }, l => { partyLive = l; if (!l) partyLoaded = false; else { vitKey = ''; sendVit(); } }, partyDenied);
}
const VIT_GAP = 1000;
let vitKey = '', vitAt = 0, vitT = null;
function vitOf(c) {
  const n = v => Math.max(0, Math.round(Number(v) || 0)), down = !!(c.downed_at || c.health <= 0);
  return { u: c.owner_id, hp: down ? 0 : n(c.health), mn: n(c.mental), sp: n(c.spiritual_power), er: n(c.erosion), down };
}
function sendVit() {
  const c = store.character;
  if (!c || !partySubId || !partyLive || away) return;
  const v = vitOf(c), key = `${partySubId}|${v.hp}|${v.mn}|${v.sp}|${v.er}|${v.down}`;
  if (key === vitKey) return;
  const wait = vitAt + VIT_GAP - Date.now();
  if (wait > 0) { if (!vitT) vitT = setTimeout(() => { vitT = null; sendVit(); }, wait); return; }
  if (bsend(`party:${partySubId}`, 'vit', v)) { vitKey = key; vitAt = Date.now(); }
}
on('character', () => sendVit());
window.addEventListener('yh-note', e => { if (/^(party_(invite|join|kick|leader|disband|leave)|rescue_request|friend_down|rescued)$/.test(e.detail?.kind || '')) partyMoved({ k: e.detail.kind }); });
export function partyMoved(p) {
  dropSnap('world_party_overview'); dropSnap('world_region_roster');
  window.dispatchEvent(new CustomEvent('yh-party-move', { detail: p || {} }));
}
function onPartyMsg(m) {
  if (!m || blocked.has(m.sender_id) || m.sender_id === store.user?.id) return;
  mentionAlarm(m, 'p');
  if (tab === 'party') loadParty();
  else { partyNew = true; paintPartyDot(); }
  const sheetClosed = !matchMedia('(min-width: 1280px)').matches && !document.body.classList.contains('chat-open');
  if (sheetClosed || tab !== 'party') window.dispatchEvent(new CustomEvent('yh-sfx', { detail: 'chime' }));
  if (sheetClosed) { unread++; badge(); }
}
let partyBgAt = null;
function partyBgTick() {
  if (document.hidden || away || partyLive || tab === 'party' || !partySubId) { if (!partySubId) partyBgAt = null; return; }
  rpc('world_party_chat_snapshot').then(s => {
    const list = s?.messages || [], top = list.reduce((a, m) => m.created_at > a ? m.created_at : a, '');
    if (partyBgAt != null) list.filter(m => m.created_at > partyBgAt).forEach(partyOnce);
    if (top && (partyBgAt == null || top > partyBgAt)) partyBgAt = top; else if (partyBgAt == null) partyBgAt = '';
  }).catch(() => {});
}
function paintPartyDot() { $('.chat-tabs [data-tab="party"]', panel)?.classList.toggle('has-dot', partyNew && tab !== 'party'); }
const circleTopics = () => away ? [] : circles().map(c => `circle:${c.circle_id}`);
function subscribeCircles() {
  bgroup('circle', circleTopics(), 'msg', p => onCircleMsg(p.new), l => { circleLive = l; if (!l) circleLoaded.clear(); });
}

const COLS = 'id,channel_type,sender_id,sender_name,sender_title,sender_color,sender_mark,recipient_id,content,created_at';
let loadFlight = null;
function load() {
  if (loadFlight) return loadFlight;
  return (loadFlight = loadNow().finally(() => { loadFlight = null; }));
}
let roomAt = '';
async function loadNow() {
  roomAt = store.character?.location || '';
  try {
    const { data, error } = await db.from('world_chat_messages').select(COLS).order('created_at', { ascending: false }).limit(80);
    if (error) throw error;
    const keepB = msgs.filter(m => m.channel_type === 'beast');
    msgs = byTime((data || []).reverse().filter(m => m.channel_type !== 'beast').concat(keepB)); lastFull = Date.now(); quiet = 0;
    for (const k of Object.keys(olderDone)) if (!k.startsWith('c:')) delete olderDone[k];
    draw();
  } catch (e) { drawError(friendlyError(e)); }
}
let newAt = 0, newFlight = null;
function loadNew(force, types) {
  if (newFlight) return force ? newFlight.then(() => loadNew(true)) : newFlight;
  if (!force && Date.now() - newAt < 3000) return Promise.resolve();
  newAt = Date.now();
  return (newFlight = loadNewNow(types).finally(() => { newFlight = null; }));
}
let quiet = 0, quietAt = 0;
async function loadNewNow(types) {
  if (loadFlight) return loadFlight;
  const last = msgs[msgs.length - 1]?.created_at;
  if (!last) return load();
  const part = Array.isArray(types) && types.length > 0;
  let from = last;
  if (part) for (const t of types) { const own = msgs.reduce((a, m) => m.channel_type === t && (!a || m.created_at > a) ? m.created_at : a, null); if (own && own < from) from = own; }
  try {
    let q = db.from('world_chat_messages').select(COLS).gt('created_at', from);
    if (part) q = q.in('channel_type', types);
    const { data, error } = await q.order('created_at', { ascending: true }).limit(60);
    if (error) throw error;
    if (!part) lastFull = Date.now();
    quiet = data?.length ? 0 : Math.min(quiet + 1, 3); quietAt = Date.now();
    (data || []).forEach(addMsg);
  } catch {}
}
const KEEP = 600, PAGE = 50, olderDone = {};
let olderBusy = false, holdScroll = false;
async function loadOlder() {
  if (olderBusy) return;
  const circle = tab === 'circle', key = circle ? 'c:' + circleId : tab;
  if (circle ? !circleId || !circleLoaded.has(circleId) : !(tab in chanNew) || tabType() === 'beast') return;
  if (olderDone[key]) return;
  const have = circle ? (circleMsgs[circleId] || []) : msgs.filter(m => m.channel_type === tab);
  const first = have.reduce((a, m) => (!a || m.created_at < a ? m.created_at : a), null);
  olderBusy = true;
  try {
    let q = circle
      ? db.from('world_circle_messages').select('id,circle_id,sender_id,sender_name,sender_title,sender_color,sender_mark,kind,content,created_at').eq('circle_id', circleId)
      : db.from('world_chat_messages').select(COLS).eq('channel_type', tab);
    if (first) q = q.lt('created_at', first);
    const { data, error } = await q.order('created_at', { ascending: false }).limit(PAGE);
    if (error || key !== (tab === 'circle' ? 'c:' + circleId : tab)) return;
    if ((data || []).length < PAGE) olderDone[key] = true;
    const got = (data || []).reverse();
    if (circle) { const seen = new Set(have.map(m => m.id)); circleMsgs[circleId] = got.filter(m => !seen.has(m.id)).concat(have); }
    else { const seen = new Set(msgs.map(m => m.id)); msgs = got.filter(m => !seen.has(m.id)).concat(msgs); }
    const list = $('#chat-list', panel), h0 = list.scrollHeight, top0 = list.scrollTop;
    holdScroll = true; draw(); holdScroll = false;
    list.scrollTop = top0 + (list.scrollHeight - h0); list.dataset.h = String(list.scrollHeight);
  } catch {} finally { olderBusy = false; }
}
const topNote = key => olderDone[key] ? `<li class="chat-notice chat-top">여기까지가 남아 있는 말입니다(채팅은 2일 보관)</li>` : '';
async function loadBlocks() {
  try { const { data, error } = await db.from('world_blocks').select('blocked_id'); if (!error) blocked = new Set((data || []).map(r => r.blocked_id)); } catch {}
}
function mentionAlarm(m, kind = 'm') {
  const n = store.character?.character_name;
  if (!n || !m || m.sender_id === store.user?.id || blocked.has(m.sender_id)) return;
  if (!String(m.content || '').includes('@' + n)) return;
  if (m.created_at && Date.now() - new Date(m.created_at) > 120000) return;
  playAlarm('mention', kind + ':' + (m.id ?? m.message_id ?? m.created_at));
}
function addMsg(m) {
  if (!m) return;
  const old = msgs.find(x => x.id === m.id);
  if (old) { if (m.sender_color != null && old.sender_color == null) { old.sender_color = m.sender_color; if (old.channel_type === tabType()) draw(); } return; }
  msgs.push(m); if (msgs.length > KEEP) msgs.shift();
  if (m.channel_type === 'whisper') { if (!blocked.has(m.sender_id)) onWhisper(m); return; }
  mentionAlarm(m);
  const ck = m.channel_type === 'beast' ? 'region' : m.channel_type;
  if (m.channel_type === tabType()) draw();
  else if (ck in chanNew && (m.channel_type !== 'region' || !beastIn) && m.sender_id !== store.user?.id && !blocked.has(m.sender_id) && !chanNew[ck]) { chanNew[ck] = true; paintChanDots(); }
  const sheetClosed = !matchMedia('(min-width: 1280px)').matches && !document.body.classList.contains('chat-open');
  if (sheetClosed && m.sender_id !== store.user?.id && !blocked.has(m.sender_id)) { unread++; badge(); }
}
async function loadParty() {
  try { const s = await rpc('world_party_chat_snapshot'); partyMsgs = s?.messages || []; partyMsgs.forEach(m => { if (m.created_at && (partyBgAt == null || m.created_at > partyBgAt)) partyBgAt = m.created_at; }); store.partyId = s?.party_id || null; partyLoaded = true; draw(); }
  catch (e) { drawError(friendlyError(e)); }
}

const faces = new Map(); let faceAsk = null; const faceWait = new Set();
function wantFace(id) {
  if (!id || faces.has(id) || faceWait.has(id)) return;
  faceWait.add(id);
  clearTimeout(faceAsk); faceAsk = setTimeout(async () => {
    const ids = [...faceWait].slice(0, 60); ids.forEach(x => faceWait.delete(x));
    try { const r = await rpc('world_chat_faces', { p_ids: ids }); ids.forEach(x => faces.set(x, r?.[x] || {})); draw(); }
    catch { ids.forEach(x => faces.set(x, null)); setTimeout(() => { ids.forEach(x => { if (faces.get(x) === null) faces.delete(x); }); draw(); }, 30000); }
  }, 120);
}
const msgOf = (m, me) => ({ sid: m.sender_id, gm: isGM(m.sender_id), who: m.sender_name, title: m.sender_title, color: m.sender_color, mark: m.sender_mark, text: m.content, at: m.created_at, mine: m.sender_id === me });
function draw() {
  const list = $('#chat-list', panel); if (!list) return;
  const me = store.user?.id;
  let rows;
  list.style.removeProperty('--cc'); list.classList.toggle('circle-feed', tab === 'circle');
  if (tab === 'circle') {
    const c = circles().find(x => x.circle_id === circleId);
    if (!c) { list.innerHTML = `<li class="chat-empty">모임을 골라 주세요.</li>`; return; }
    list.style.setProperty('--cc', c.color);
    const ms = (circleMsgs[c.circle_id] || []).filter(m => !blocked.has(m.sender_id));
    list.innerHTML = ms.length ? topNote('c:' + c.circle_id) + ms.map((m, i) => m.kind === 'notice' ? `<li class="chat-notice">${esc(m.content)}<time>${fmt.time(m.created_at)}</time></li>`
      : msgRow(msgOf(m, me), ms[i - 1]?.kind === 'notice' ? null : ms[i - 1] && { sid: ms[i - 1].sender_id, at: ms[i - 1].created_at })).join('')
      : `<li class="chat-empty">「${esc(c.name)}」에 아직 말이 없습니다.</li>`;
    scrollEnd(); return;
  }
  if (tab === 'party') {
    if (!store.partyId) { list.innerHTML = `<li class="chat-empty">파티에 가입하면 파티 채팅을 쓸 수 있습니다.</li>`; return; }
    rows = partyMsgs.filter(m => !blocked.has(m.sender_id)).map(m => ({ ...msgOf(m, me), who: m.sender_name || m.character_name }));
  } else {
    rows = msgs.filter(m => m.channel_type === tabType() && !blocked.has(m.sender_id)).map(m => ({ sys: m.emote ? { icon: 'heart', cls: 'emote' } : SYS_CHAT[m.sender_name] || null, up: m.sender_name === '구조 알림' && /일어났습니다/.test(m.content || ''), ...msgOf(m, me), to: m.channel_type === 'whisper' && m.sender_id === me }));
  }
  list.innerHTML = rows.length ? (tab in chanNew && !(tab === 'region' && beastIn) ? topNote(tab) : '') + rows.map((r, i) => msgRow(r, rows[i - 1])).join('')
    : `<li class="chat-empty">아직 메시지가 없습니다.</li>`;
  scrollEnd();
  if (tab === 'party') paintReady();
}
export const NAME_STYLES = {
  1001: ['자개빛', '명품 이상 칭호를 하나 얻으면'], 1002: ['주홍 칠', '신품 칭호를 하나 얻으면'], 1003: ['금박', '칭호를 30개 얻으면'],
  1004: ['청자빛', '칭호를 15개 얻으면'], 1005: ['물비늘', '낚시 칭호를 3개 얻으면'], 1006: ['월백', '이야기 칭호를 5개 얻으면'],
  1007: ['묵영', '비밀 칭호를 5개 얻으면'], 1008: ['단풍', '탐사 칭호를 5개 얻으면'], 1009: ['송화', '채집 칭호를 3개 얻으면'],
  1010: ['무쇠', '제작 칭호를 3개 얻으면'], 1011: ['혈홍', '전투 칭호를 6개 얻으면'], 1012: ['무혼', '비무 칭호를 3개 얻으면'],
  1013: ['도화', '교류 칭호를 2개 얻으면'], 1014: ['바람결', '이동 칭호를 4개 얻으면'], 1015: ['성운', '성장 칭호를 4개 얻으면'],
  1016: ['야행묵금', '「야행의 흔적」을 받은 이만'],
  1021: ['정청 남빛', '정통파 비고에서 받으면'], 1022: ['월식 핏빛', '적월교 비고에서 받으면'], 1023: ['흑련 먹자주', '흑련회 비고에서 받으면'],
  1024: ['설한 은청', '북령맹 비고에서 받으면'], 1025: ['물길 청록', '수향연맹 비고에서 받으면'], 1026: ['잔불 주황', '남명회 비고에서 받으면'], 1027: ['성좌 금청', '천명원 비고에서 받으면'], 1028: ['귀허청', '귀허의 주인을 처음 쓰러뜨리면'], 1029: ['장원 금빛', '1:1 비무회에서 우승하면'], 1030: ['쌍룡 청홍', '비무회 팀전에서 우승하면'],
  1031: ['먹빛 금', '묵적록 칭호를 6개 얻으면'],
  1032: ['묵적', '먹그림자를 처음 보내면'],
  1033: ['등롱빛', '챙김 160으로 바꾸면'],
  1034: ['흰 밤 은', '명등기 칭호를 6개 얻으면'],
  1035: ['담묵', '무용담 교환으로 받으면'],
  1036: ['인주', '값귀를 깊은 장부에서 처음 쓰러뜨리면'],
  1037: ['청야', '백야를 깊은 판에서 처음 이기면'],
  ...RB_NAME_STYLES,
  ...DH_NAME_STYLES,
  1052: ['온마을', '열세 갈래 주민 모두와 오랜 벗이 되면'],
};
export const nameStyle = (v, id) => NAME_STYLES[v] ? { cls: ` ns-${v}`, hu: hue(id) } : { cls: '', hu: Number.isInteger(v) ? v : hue(id) };
export function hue(id) { let x = 0; for (const c of String(id || '')) x = (x * 31 + c.charCodeAt(0)) % 360; return x; }
export function richText(t) {
  return linkItems(t, s => patchText(s));
}
function patchText(t) {
  return esc(t).replace(/#패치노트(?::([0-9][0-9.-]{2,11}))?/g, (_, id) => `<a class="patch-link" href="#/patch${id ? `/${id}` : ''}">${icon('scroll', 12)}패치노트${id ? ` ${id}` : ''}</a>`);
}
const hasMark = (r, k) => String(r.mark || '').split(' ').includes(k);
const diceOf = text => { const m = /^\/주사위(?:\s+(\S+))?\s*$/.exec(text); if (!m) return null; if (m[1] == null) return { n: null }; const n = Number(m[1].replace(/면$/, '').replace(/^[\[(<「]|[\])>」]$/g, '')); return Number.isInteger(n) && n >= DICE.min && n <= DICE.max ? { n } : { bad: true }; };
const CMDS = [['/준비확인', 'users', () => READY.hint, '준비 확인'], ['/확인', 'check', () => READY.hintAns, '준비 확인에 답하기'], ['/대기', 'hourglass', () => READY.hintAns, '준비 확인에 답하기'], ['/주사위', 'dice', () => DICE.hint(), '주사위 쓰는 법'], ['/아이템', 'search', () => ITEM_LINK.cmdHint, '내 물품 찾기'], ['/"', 'chain', () => ITEM_LINK.hint, '물품 링크']];
function cmdHint(form) { const el = $('#chat-cmd', panel); if (!el) return; const v = form.text.value, w = v.split(/\s/)[0]; const hits = v.startsWith('/') && !v.includes('\n') && !v.startsWith('/"') ? CMDS.filter(([c]) => c.startsWith(w) || (w === '/' && c)) : []; el.hidden = !hits.length; if (hits.length) el.innerHTML = hits.map(([c, ic, tip, t]) => `${icon(ic, 12)}<span>${esc(c === '/"' ? '/"물품 이름"' : c === '/아이템' ? '/아이템 "이름"' : c)}</span>${helpQ(tip(), t)}`).join(' '); }
let ilTimer = 0;
function ilSuggest(form) { clearTimeout(ilTimer); const el = $('#chat-il', panel); if (!el) return; const ta = form.text, q = linkQuery(ta.value, ta.selectionStart ?? ta.value.length); if (!q) { el.hidden = true; return; } ilTimer = setTimeout(() => { const q2 = linkQuery(ta.value, ta.selectionStart ?? ta.value.length); if (!q2) { el.hidden = true; return; } el.innerHTML = suggestHtml(searchItems(q2.q)); el.hidden = false; }, 150); }
export function pasteItemLink(name) { const form = $('#chat-form', panel); if (!form) return false; toggleSheet(true); insertLink(form.text, name); setTimeout(() => form.text.focus({ preventScroll: true }), 50); return true; }

const readyOf = r => { const t = String(r.mark || '').split(' ').find(k => k.startsWith('ready:')); return t ? Number(t.slice(6)) : null; };
const readyCache = new Map(), readyWait = new Set(); let readyTimer = 0;
function readyBox(id) {
  const v = readyCache.get(id); if (!v) return `<span class="muted small">${esc(READY.loading)}</span>`;
  const left = Math.max(0, Math.ceil((new Date(v.until) - Date.now()) / 1000)), done = v.done || left <= 0, me = store.user?.id;
  const ans = m => m.ans || (done ? 'n' : null), ok = v.members.filter(m => ans(m) === 'y').length;
  const mine = v.members.find(m => m.id === me);
  const rows = v.members.map(m => `<li class="rd-${ans(m) || 'wait'}">${icon(ans(m) === 'y' ? 'check' : ans(m) === 'n' ? 'close' : 'hourglass', 12)}<span>${esc(m.name || '')}</span><small>${esc(READY.state(ans(m), !m.ans && done))}</small></li>`).join('');
  return `<div class="rd-head">${icon('users', 14)}<b>${esc(READY.title(v.by_name))}</b><span class="rd-left">${done ? esc(READY.result(ok, v.members.length)) : esc(READY.left(left))}</span></div><ul class="rd-list">${rows}</ul>`
    + (!done && mine && !mine.ans ? `<div class="rd-btns"><button type="button" class="btn small primary" data-readyans="1">확인</button><button type="button" class="btn small" data-readyans="0">대기</button></div>` : '');
}
function paintReady() {
  const boxes = $$('[data-ready]', panel); let live = false;
  for (const b of boxes) { const id = Number(b.dataset.ready); if (!readyCache.has(id)) fetchReady(id); else { b.innerHTML = readyBox(id); const v = readyCache.get(id); if (!v.done && new Date(v.until) > Date.now()) live = true; } }
  clearTimeout(readyTimer); if (live) readyTimer = setTimeout(paintReady, 1000);
}
async function fetchReady(id) {
  if (!id || readyWait.has(id)) return; readyWait.add(id);
  try { const v = await rpc('world_ready_view', { p_id: id }); if (v) readyCache.set(id, v); } catch {} finally { readyWait.delete(id); }
  paintReady();
}
function onReady(id) { if (id) { readyCache.delete(Number(id)); fetchReady(Number(id)); } }
async function readyCmd(kind, form) {
  try {
    if (kind === 'start') { const r = await rpc('world_ready_start'); if (tab !== 'party') switchTab('party'); else await loadParty(); if (r?.id) onReady(r.id); }
    else { const r = await rpc('world_ready_answer', { p_ok: kind === 'yes' }); if (r?.id) onReady(r.id); toast(kind === 'yes' ? READY.saidYes : READY.saidNo); }
    form.text.value = ''; try { sessionStorage.removeItem('yh-chat-draft'); } catch {} form._fit?.(); cmdHint(form); ilSuggest(form);
  } catch (e) { toast(friendlyError(e), 'error'); }
}
const msgText = r => readyOf(r) ? `<div class="ready-box" data-ready="${readyOf(r)}">${readyBox(readyOf(r))}</div>` : hasMark(r, 'dice') ? `<p class="dice-roll">${icon('dice', 14)}<span>${esc(String(r.text || '').replace(/\s*\d+$/, ''))}</span><b>${esc((/(\d+)$/.exec(r.text || '') || [])[1] || '')}</b></p>` : `<p>${richText(r.text)}</p>`;
const YOHWA_MARK = '<em class="yohwa-mark" title="요괴화 — 요괴의 힘이 몸을 차지한 채 한 시간을 버티는 중입니다">요괴화</em>';
function msgRow(r, prev) {
  if (r.sys) return `<li class="chat-notice sys${r.up ? ' up' : r.sys.cls ? ' ' + r.sys.cls : ''}">${icon(r.up ? 'check' : r.sys.icon, 12)}<span>${richText(r.text)}</span><time>${r.at ? fmt.time(r.at) : ''}</time></li>`;
  const cont = prev && !prev.sys && prev.sid === r.sid && r.at && prev.at && new Date(r.at) - new Date(prev.at) < 300000;
  const cls = ['msg', r.mine ? 'mine' : '', r.gm ? 'gm' : '', cont ? 'cont' : ''].filter(Boolean).join(' ');
  if (cont) return `<li class="${cls}">${msgText(r)}</li>`;
  const fc = faces.get(r.sid);
  if (!faces.has(r.sid)) wantFace(r.sid);
  const av = face(r.sid, fc, 28, r.who);
  const ns = nameStyle(r.color, r.sid);
  return `<li class="${cls}${ns.cls}" style="--hu:${ns.hu}">${av}<div class="meta">${r.gm ? `<b><button type="button" class="name-link" data-card="${esc(r.sid)}" title="운영진(GM)"><span class="gm-badge">GM</span></button></b>` : `<b${hasMark(r, 'nameless') ? ` class="name-broken" title="${esc(NAMELESS.other)}"` : ''}>${cardName(r.sid, hasMark(r, 'nameless') ? brokenName(r.who) : r.who)}</b>`}${hasMark(r, 'frenzy') ? YOHWA_MARK : ''}${r.title ? `<em class="c-title">${esc(r.title)}</em>` : ''}<time>${r.at ? fmt.time(r.at) : ''}</time></div>${msgText(r)}</li>`;
}
function drawError(msg) { const list = $('#chat-list', panel); if (list) list.innerHTML = `<li class="chat-empty">${esc(msg)}</li>`; }
function scrollEnd() {
  const list = $('#chat-list', panel); if (!list) return;
  const grew = list.scrollHeight > (Number(list.dataset.h) || 0); list.dataset.h = String(list.scrollHeight);
  if (holdScroll) return;
  if (forceEnd || stick) { list.scrollTop = list.scrollHeight; stick = true; forceEnd = false; $('#chat-jump', panel).hidden = true; }
  else if (grew) $('#chat-jump', panel).hidden = false;
}

const H_KEY = 'yh-chat-h';
function sheetBounds() {
  const vv = window.visualViewport, vh = vv?.height || innerHeight, vvBottom = vv ? vv.offsetTop + vv.height : innerHeight;
  const gap = Math.max(0, vvBottom - col.getBoundingClientRect().bottom);
  return [Math.round(vh * 0.35), Math.round(vh - gap - 56)];
}
function applyHeight(px) {
  let h = px; if (h == null) { try { h = Number(localStorage.getItem(H_KEY)) || 0; } catch { h = 0; } }
  if (!h) { col.style.removeProperty('--chat-h'); return; }
  const [lo, hi] = sheetBounds(); col.style.setProperty('--chat-h', `${Math.max(lo, Math.min(hi, h))}px`);
}
function bindGrip() {
  const grip = $('.chat-grip', panel); let y0 = 0, h0 = 0, moved = false;
  const move = e => { const h = h0 + (y0 - e.clientY); moved = true; applyHeight(h); };
  const up = () => {
    grip.releasePointerCapture?.(grip._pid); grip.removeEventListener('pointermove', move); grip.classList.remove('drag');
    if (moved) { const h = col.getBoundingClientRect().height; try { localStorage.setItem(H_KEY, String(Math.round(h))); } catch {} if (stick) { forceEnd = true; scrollEnd(); } }
  };
  grip.addEventListener('pointerdown', e => {
    if (!document.body.classList.contains('chat-open')) return;
    e.preventDefault(); y0 = e.clientY; h0 = col.getBoundingClientRect().height; moved = false; grip._pid = e.pointerId;
    grip.setPointerCapture?.(e.pointerId); grip.classList.add('drag');
    grip.addEventListener('pointermove', move); grip.addEventListener('pointerup', up, { once: true }); grip.addEventListener('pointercancel', up, { once: true });
  });
  grip.addEventListener('dblclick', () => { const [, hi] = sheetBounds(); const big = col.getBoundingClientRect().height >= hi - 4; try { big ? localStorage.removeItem(H_KEY) : localStorage.setItem(H_KEY, String(hi)); } catch {} applyHeight(big ? 0 : hi); });
  grip.addEventListener('keydown', e => { if (e.key !== 'ArrowUp' && e.key !== 'ArrowDown') return; e.preventDefault(); const h = col.getBoundingClientRect().height + (e.key === 'ArrowUp' ? 40 : -40); applyHeight(h); try { localStorage.setItem(H_KEY, String(Math.round(h))); } catch {} });
  window.visualViewport?.addEventListener('resize', () => { if (document.body.classList.contains('chat-open')) { fitSheetToKeyboard(); applyHeight(); } });
  window.visualViewport?.addEventListener('scroll', () => { if (document.body.classList.contains('chat-open')) fitSheetToKeyboard(); });
  $('#chat-form textarea', panel)?.addEventListener('focus', () => {
    const go = () => { forceEnd = true; scrollEnd(); };
    go(); setTimeout(go, 120); setTimeout(go, 400);
  });
  $('#chat-form textarea', panel)?.addEventListener('blur', () => { const go = () => { fitSheetToKeyboard(); applyHeight(); }; setTimeout(go, 80); setTimeout(go, 350); });
}

async function send(e) {
  e.preventDefault();
  const form = e.target, text = form.text.value.trim();
  if (!text) return;
  const btn = form.querySelector('button[type=submit]'); if (btn.disabled) return;
  const rcmd = /^\/(준비확인|확인|ㅇㅇ|대기|ㄴㄴ)$/.exec(text);
  if (rcmd) { await readyCmd(rcmd[1] === '준비확인' ? 'start' : rcmd[1] === '확인' || rcmd[1] === 'ㅇㅇ' ? 'yes' : 'no', form); return; }
  const icmd = /^\/아이템(?:\s+검색)?(?:\s+([\s\S]*))?$/.exec(text);
  if (icmd) { await itemCommand(String(icmd[1] || '').trim().replace(/^"|"$/g, '')); form.text.value = ''; try { sessionStorage.removeItem('yh-chat-draft'); } catch {} form._fit?.(); cmdHint(form); ilSuggest(form); return; }
  const dice = diceOf(text);
  if (dice && dice.bad) { toast(DICE.bad(), 'error'); return; }
  btn.disabled = true; forceEnd = true;
  try {
    if (dice) {
      if (tab === 'circle' && !circleId) throw new Error('모임을 골라 주세요.');
      await rpc('world_chat_dice', { p_channel: tab, p_sides: dice.n, p_circle: tab === 'circle' ? circleId : null });
      if (tab === 'party') await loadParty(); else if (tab === 'circle') await loadCircleNew(); else await (live && msgs.length ? loadNew(true) : load());
    } else if (tab === 'party') { await act('world_party_chat_send', { p_content: text }); await loadParty(); }
    else if (tab === 'circle') { if (!circleId) throw new Error('모임을 골라 주세요.'); await rpc('world_circle_send', { p_circle: circleId, p_content: text }); await loadCircleNew(); }
    else {
      const r = await rpc('world_chat_send', { p_channel: tabType(), p_content: text, p_recipient_name: null });
      if (tabType() === 'beast') { if (r?.id) addMsg({ id: r.id, channel_type: 'beast', sender_id: store.user?.id, sender_name: r.sender_name, content: r.content, created_at: r.created_at }); window.dispatchEvent(new CustomEvent('yh-beast-say', { detail: { who: store.user?.id, content: text } })); }
      else await (live && msgs.length ? loadNew(true) : load());
    }
    form.text.value = ''; try { sessionStorage.removeItem('yh-chat-draft'); } catch {} form._fit?.(); cmdHint(form); ilSuggest(form);
  } catch (err) { toast(friendlyError(err), 'error'); }
  finally { btn.disabled = false; }
}

let away = false, beat = 0, bc = null;
function popLink() {
  if (!('BroadcastChannel' in window)) return;
  bc = new BroadcastChannel('yh-pop');
  if (document.body.classList.contains('pop-win')) {
    const say = t => { try { bc.postMessage({ t, uid: store.user?.id }); } catch {} };
    say('chat-open'); setInterval(() => say('chat-open'), 20000);
    bc.onmessage = e => { if (e.data?.t === 'ping') say('chat-open'); if (e.data?.t === 'chat-close-req') window.close(); };
    window.addEventListener('pagehide', () => say('chat-closed'));
    $('.chat-home', panel)?.addEventListener('click', () => { say('chat-closed'); window.close(); setTimeout(() => { if (!window.closed) toast('게임 창의 채팅을 되돌렸습니다. 이 창은 직접 닫아 주세요.'); }, 300); });
    return;
  }
  bc.onmessage = e => {
    if (e.data?.uid && e.data.uid !== store.user?.id) return;
    if (e.data?.t === 'chat-open') { beat = Date.now(); if (!away) suspend(); }
    if (e.data?.t === 'chat-closed' && away) resume();
  };
  try { bc.postMessage({ t: 'ping' }); } catch {}
  setInterval(() => { if (away && Date.now() - beat > 60000) resume(); }, 15000);
}
function suspend() {
  away = true;
  live = circleLive = partyLive = false; partySubId = undefined;
  bclear('chat'); bclear('chatbeast'); bclear('party'); bclear('circle');
  toggleSheet(false);
  document.body.classList.add('chat-out');
  panel.hidden = true;
  const top = $('.top-actions');
  if (top && !$('#btn-chat-back')) {
    const b = h(`<button class="icon-btn chat-back" id="btn-chat-back" aria-label="채팅을 이 창으로 되돌리기" title="채팅을 이 창으로 되돌리기">${icon('chat')}</button>`);
    b.onclick = () => { try { bc?.postMessage({ t: 'chat-close-req' }); } catch {} resume(); };
    top.prepend(b);
  }
  whisperFeed(!whisperOut());
}
function resume() {
  if (!away) return;
  away = false;
  whisperFeed(false);
  document.body.classList.remove('chat-out');
  $('#btn-chat-back')?.remove();
  panel.hidden = false;
  subscribe(); subscribeBeast(); subscribeCircles(); syncPartySub(); refillAfterPop();
}
async function refillAfterPop() {
  await load();
  const got = await Promise.all(['global', 'region', 'faction'].map(t => db.from('world_chat_messages').select(COLS).eq('channel_type', t)
    .order('created_at', { ascending: false }).limit(PAGE).then(r => r.data || [], () => [])));
  const seen = new Set(msgs.map(m => m.id)), add = got.flat().filter(m => !seen.has(m.id));
  if (add.length) { msgs = byTime(msgs.concat(add)); forceEnd = true; draw(); }
  circleLoaded.clear(); partyLoaded = false;
  if (tab === 'circle') loadCircleMsgs(); else if (tab === 'party') loadParty();
}

const denied = new Map();
let arriveTimer = 0;
function subscribe() {
  if (away) { bclear('chat'); return; }
  const c = store.character, me = store.user?.id, now = Date.now();
  const at = c?.travel_arrives_at ? new Date(c.travel_arrives_at).getTime() : 0;
  clearTimeout(arriveTimer);
  if (at > now + 2000) arriveTimer = setTimeout(() => { if (!away) subscribe(); }, at - now - 2000);
  const fresh = t => t && !(now - (denied.get(t) || 0) < 60000);
  const region = c?.location && !beastIn && !(at && at <= now + 2000) ? `chat:region:${c.location}` : null;
  bgroup('chat', ['chat:global', region, c?.major_faction_id && `chat:faction:${c.major_faction_id}`, me && `whisper:${me}`].filter(fresh), 'msg', p => { if (p?.spar) { window.dispatchEvent(new CustomEvent('yh-spar-news', { detail: p.spar })); return; } addMsg(p.new); },
    l => { const was = live; live = l; if (l && !was) loadNew(); if (!l && was) quiet = 0; }, chatDenied, downs => { downTypes = [...new Set(downs.map(TOPIC_TYPE).filter(Boolean))]; });
}
const beastMsg = m => ({ id: m.id, channel_type: 'beast', sender_id: m.who, sender_name: m.name, sender_color: m.color, content: m.content, created_at: m.at });
async function loadBeast() {
  if (!beastIn) return;
  try { const list = await rpc('world_beast_chat'); const seen = new Set(msgs.map(m => m.id)); const add = (list || []).map(beastMsg).filter(m => !seen.has(m.id)); if (add.length) { msgs = byTime(msgs.concat(add)); if (tabType() === 'beast') draw(); } } catch {}
}
function subscribeBeast() {
  if (away || !beastIn) { bclear('chatbeast'); return; }
  bgroup('chatbeast', [`beast:${beastIn}`], 'act', p => { window.dispatchEvent(new CustomEvent('yh-beast-act', { detail: p })); if (p?.k === 'chat' && p.m) addMsg(beastMsg(p.m)); if (p?.k === 'emote' && p.en && !blocked.has(p.who)) addMsg({ id: 'em:' + p.who + ':' + (p.at || Date.now()), channel_type: 'beast', sender_id: p.who, sender_name: '', emote: true, content: BEAST.emoteSay(p.key, p.en, p.name, p.to_name), created_at: p.at || new Date().toISOString() }); }, l => { if (l) loadBeast(); }, () => true);
}
export const beastChatOn = () => !!beastIn && !away;
export function setBeastIn(r) {
  r = r || null; if (r === beastIn) return;
  beastIn = r; bsMode();
  if (!panel) return;
  msgs = msgs.filter(m => m.channel_type !== 'beast');
  renderTabs();
  if (tab === 'region') switchTab('region');
  subscribe(); subscribeBeast();
  if (r) loadBeast();
  window.dispatchEvent(new CustomEvent('yh-beast-in', { detail: r }));
}
let deniedAt = 0;
function chatDenied(topic) {
  if (!/^chat:(region|faction):/.test(topic)) return false;
  denied.set(topic, Date.now());
  setTimeout(() => { if (!away) subscribe(); }, 60500);
  if (Date.now() - deniedAt >= 60000) { deniedAt = Date.now(); loadCharacter().catch(() => {}); }
  return true;
}
