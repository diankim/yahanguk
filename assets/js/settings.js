import { gmBadge, ask, db, store, rpc, act, rideGoLater, esc, icon, h, $, openModal, closeModal, toast, guard, fmt, emblem, profileOf, loadCharacter, nameOf, JOBS, on, emit, midBattle, throttle } from './core.js';
import { IDENTITY_NOTE, MARKET_SOLD } from './rules.js';
import { patternLayer, sealMark } from './cosmetics.js';
import { logout } from './session.js';
import { bgroup } from './rtb.js';
import { hit } from './changes.js';
import { GAMEDATA } from './gamedata.js';
export { initSound, playSfx } from './sound.js';

export { THEMES, deriveCustom, readCustom, themeOf, applyTheme, savedThemeId, applySavedTheme, themeCard, FONT_SIZES, savedFontSize, applyFontSize } from './theme.js';

export function openProfile() {
  const c = store.character || {}, p = profileOf(c.owner_id, c.profile);
  openModal({ title: '프로필', body: `<div class="profile-view">
    <div class="profile-card">${patternLayer(c.profile?.pattern)}<div class="pc-emblem">${emblem(c.owner_id, c.profile, 80)}</div>
      <div><h3>${esc(c.character_name || '')}${sealMark(c.profile?.seal)}${gmBadge(c.owner_id)}</h3>${c.profile?.title_name ? `<p class="title-badge">「${esc(c.profile.title_name)}」</p>` : ''}
        <p>${esc(nameOf(c.job_key))} · ${esc(nameOf(c.faction_key))}${c.major_faction_id ? ' · ' + esc(nameOf(c.major_faction_id)) : ''}</p>
        <p class="muted small">Lv.${c.level || 1} · ${esc(JOBS[c.job_key]?.trait || '')} · ${esc(c.location || '')}</p></div></div>
    <p class="bio">${p.bio ? esc(p.bio) : '<span class="muted">한 줄 소개가 없습니다.</span>'}</p>
    <div class="btn-row"><a class="btn primary" href="#/settings/profile" data-close>${icon('gear', 16)}<span>프로필 수정</span></a>
      <a class="btn" href="#/char/titles" data-close>${icon('spark', 16)}<span>칭호 보기</span></a>
      <button class="btn ghost" id="pf-logout">${icon('logout', 16)}<span>로그아웃</span></button></div>
    <p class="muted small">${esc(IDENTITY_NOTE)}</p></div>` });
  document.getElementById('pf-logout').onclick = async () => { if (await ask('로그아웃할까요?', { title: '로그아웃', ok: '로그아웃' })) { closeModal(); logout(); } };
}

export function bindCrop(root, onReady) {
  const cv = $('#crop-cv', root), g = cv.getContext('2d'), zoom = $('#av-zoom', root);
  let img = null, k = 1, ox = 0, oy = 0, drag = null;
  const S = cv.width;
  const paint = () => {
    g.fillStyle = '#111'; g.fillRect(0, 0, S, S);
    if (!img) return;
    const base = S / Math.min(img.width, img.height), w = img.width * base * k, hgt = img.height * base * k;
    ox = Math.min(0, Math.max(S - w, ox)); oy = Math.min(0, Math.max(S - hgt, oy));
    g.drawImage(img, ox, oy, w, hgt);
  };
  $('#av-file', root).onchange = e => {
    const f = e.target.files?.[0]; if (!f) return;
    if (f.size > 15 * 1024 * 1024) return toast('15MB 이하의 사진을 고르세요.', 'error');
    const url = URL.createObjectURL(f), im = new Image();
    im.onload = () => { img = im; k = 1; zoom.value = 1; zoom.disabled = false;
      const base = S / Math.min(im.width, im.height); ox = (S - im.width * base) / 2; oy = (S - im.height * base) / 2; paint(); URL.revokeObjectURL(url); onReady?.(); };
    im.onerror = () => toast('사진을 읽지 못했습니다.', 'error');
    im.src = url;
  };
  zoom.oninput = () => { const c0 = (S / 2 - ox) / k, c1 = (S / 2 - oy) / k; k = Number(zoom.value); ox = S / 2 - c0 * k; oy = S / 2 - c1 * k; paint(); };
  cv.onpointerdown = e => { if (!img) return; cv.setPointerCapture(e.pointerId); drag = { x: e.clientX, y: e.clientY }; };
  cv.onpointermove = e => { if (!drag) return; const r = S / cv.getBoundingClientRect().width; ox += (e.clientX - drag.x) * r; oy += (e.clientY - drag.y) * r; drag = { x: e.clientX, y: e.clientY }; paint(); };
  cv.onpointerup = cv.onpointercancel = () => { drag = null; };
  paint();
  return {
    has: () => !!img,
    dataUrl() {
      const out = document.createElement('canvas'); out.width = out.height = 128;
      out.getContext('2d').drawImage(cv, 0, 0, 128, 128);
      const d = out.toDataURL('image/webp', 0.82);
      return d.startsWith('data:image/webp') ? d : out.toDataURL('image/jpeg', 0.82);
    },
  };
}

let notes = [], bell, notesLive = false;
const selfSoon = throttle(() => loadCharacter({ hud: true }).catch(() => {}).then(() => emit('changed', { name: 'world_notice' })), 5000);
const NOTE_NO_SELF = /^(title|cosmetic|friend_|circle_invite|bug_|faction_open|raid_notice|pet_new|meisho_open$|housing_visit$|pet_play$|pet_clean$|bond_emote$|masil_arrive$|regular_stage$)/;
const shown = new Set();
const POP_KINDS = new Set(['ready_check', 'ride_request', 'housing_merge', 'well', 'party_exp_offer', 'party_expedition', 'party_invite', 'expedition_done', 'bag_overflow', 'trade_offer', 'friend_request', 'circle_invite', 'bond_request', 'bond_broken', 'bond_accepted', 'spar_request', 'spar_result', 'tourney_start', 'raid_invite', 'raid_vote', 'gw_vote', 'gw_invite', 'pfight_invite', 'tourney_partner', 'bond_wedding_ask', 'wedding_invite', 'yohwa', 'guide', 'trade_board', 'trade_raid']);
export function mountNotifications(btn) {
  bell = btn;
  bell.onclick = openNotifications;
  loadNotes(true);
  let first = true, hiddenAt = 0, lastRead = Date.now();
  try {
    const onNote = p => {
      const n = p.new; if (!n?.id || n.user_id !== store.user?.id || notes.some(x => x.id === n.id)) return;
      shown.add(n.id); notes.unshift(n); drawDot();
      window.dispatchEvent(new CustomEvent('yh-note', { detail: n }));
      if (/^party_exp_(departed|result)$/.test(n.kind)) loadCharacter().catch(() => {}).then(() => emit('changed', { name: 'world_party_expedition_notice' }));
      else if (n.kind === 'ride_departed') loadCharacter({ hud: true }).catch(() => {}).then(() => emit('changed', { name: 'world_travel_party_notice' }));
      else if (!NOTE_NO_SELF.test(n.kind)) selfSoon();
      if (POP_KINDS.has(n.kind)) notePop(n); else noteToast(n);
    };
    const onSold = p => {
      const c = store.character; if (!c || !p?.item) return;
      if (p.gil != null && (!c.updated_at || !p.at || new Date(p.at) >= new Date(c.updated_at))) { c.gil = Number(p.gil); if (p.at) c.updated_at = p.at; emit('character', c); }
      toast(MARKET_SOLD.toast(nameOf(p.item), Number(p.qty) || 0, !!p.stall), 'ok');
      window.dispatchEvent(new CustomEvent('yh-market-sold', { detail: p }));
    };
    if (store.user?.id) bgroup('note', [`note:${store.user.id}`], '*', (p, ev) => { if (ev === 'note') onNote(p); else if (ev === 'sold') onSold(p); }, l => {
      const was = notesLive; notesLive = l;
      if (l && !was) { if (!first) loadNotes(); first = false; }
    });
  } catch {}
  const read = () => { lastRead = Date.now(); return loadNotes(); };
  const soon = throttle(read, 15000);
  on('changed', ev => {
    const done = hit('noteExpDone', ev.name) ? 'expedition_done' : hit('noteTrade', ev.name) ? 'trade_offer' : '';
    if (done) document.querySelectorAll(`.note-pop[data-kind="${done}"]`).forEach(x => { const n = byId(x.dataset.id); x.remove(); if (n) markRead(n); });
    if (hit('noteFriend', ev.name)) { const who = String(ev.args?.p_from || ev.args?.p_target || ''); if (who) notes.filter(n => n.kind === 'friend_request' && String(n.payload?.from_id) === who).forEach(n => { document.querySelectorAll(`.note-pop[data-id="${CSS.escape(String(n.id))}"]`).forEach(x => x.remove()); markRead(n); }); }
    if (!midBattle(ev) && !notesLive) setTimeout(soon, 600);
  });
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) { hiddenAt = Date.now(); return; }
    if (!notesLive || Date.now() - hiddenAt > 60000) read();
  });
  setInterval(() => { if (!document.hidden && (!notesLive || Date.now() - lastRead > 300000)) read(); }, 60000);
  window.addEventListener('yh-local-note', e => { if (e.detail) notePop(e.detail); });
}
let notesFlight = null, notesAt = 0;
function loadNotes(first) {
  if (notesFlight) return notesFlight;
  if (!first && Date.now() - notesAt < 2500) return Promise.resolve();
  return (notesFlight = loadNotesNow(first).finally(() => { notesFlight = null; notesAt = Date.now(); }));
}
async function loadNotesNow(first) {
  try {
    const { data, error } = await db.from('world_notifications').select('*').is('read_at', null).order('created_at', { ascending: false }).limit(30);
    if (error) throw error;
    const seen = new Set(notes.map(n => n.id));
    const fresh = (data || []).filter(n => n?.id != null);
    if (!first) fresh.filter(n => !seen.has(n.id) && !shown.has(n.id)).slice(0, 3).forEach(n => { shown.add(n.id); if (POP_KINDS.has(n.kind)) { if (!staleFight(n)) notePop(n); } else noteToast(n); });
    fresh.forEach(n => shown.add(n.id));
    notes = fresh; drawDot();
    if (first) notes.filter(n => POP_KINDS.has(n.kind) && !staleFight(n)).slice(0, 2).forEach(notePop);
  } catch {}
}
let toastQ = [], toastT = 0;
const noteName = n => !/^(title|cosmetic)$/.test(n.kind) ? '' : (String(n.content || '').match(/「([^」]+)」/) || [])[1] || '';
function noteToast(n) {
  toastQ.push(n); clearTimeout(toastT);
  toastT = setTimeout(() => {
    const groups = new Map();
    toastQ.forEach(x => { const t = x.title || '새 알림'; if (!groups.has(t)) groups.set(t, []); groups.get(t).push(noteName(x)); });
    toastQ = [];
    groups.forEach((names, t) => { const ns = names.filter(Boolean); toast(ns.length ? `${t} · ${ns.map(x => `「${x}」`).join(' ')}` : names.length > 1 ? `${t} (${names.length})` : t, 'info'); });
  }, 400);
}
const FIGHT_NOTE = new Set(['gw_invite', 'raid_invite', 'raid_vote', 'gw_vote', 'pfight_invite', 'trade_raid']);
const RIDE_MS = (Number(GAMEDATA.ride?.wait_s) || 60) * 1000;
const rideLeftMs = n => (n.payload?.expires_at ? new Date(n.payload.expires_at).getTime() : new Date(n.created_at).getTime() + RIDE_MS) - Date.now();
const readyLeftMs = n => (n.payload?.until ? new Date(n.payload.until).getTime() : new Date(n.created_at).getTime() + 60000) - Date.now();
const boardLeftMs = n => (n.payload?.ends ? new Date(n.payload.ends).getTime() : new Date(n.created_at).getTime() + (Number(GAMEDATA.trade?.sail?.board_s) || 60) * 1000) - Date.now();
const staleFight = n => (FIGHT_NOTE.has(n.kind) && Date.now() - new Date(n.created_at).getTime() > 3 * 60000) || (n.kind === 'ride_request' && rideLeftMs(n) <= 0) || (n.kind === 'trade_board' && boardLeftMs(n) <= 0);
export function clearFightNotes(kinds, key, id) {
  if (id == null) return;
  const ks = new Set(kinds), hit = notes.filter(n => ks.has(n.kind) && String(n.payload?.[key]) === String(id));
  if (!hit.length) return;
  const ids = new Set(hit.map(n => String(n.id)));
  notes = notes.filter(n => !ids.has(String(n.id))); drawDot();
  document.querySelectorAll('.note-pop').forEach(x => { if (ids.has(x.dataset.id)) x.remove(); });
  hit.forEach(n => rpc('world_mark_notification_read', { p_id: n.id }).catch(() => {}));
}
function drawDot() { const d = bell?.querySelector('.dot'); if (d) { d.hidden = !notes.length; d.textContent = notes.length > 9 ? '9+' : String(notes.length || ''); } }
let pastNotes = [];
const byId = id => notes.find(n => String(n.id) === String(id)) || pastNotes.find(n => String(n.id) === String(id));
async function markRead(n) {
  if (!n) return;
  if (/^\d+$/.test(String(n.id))) try { await rpc('world_mark_notification_read', { p_id: n.id }); } catch {}
  notes = notes.filter(x => x.id !== n.id); drawDot();
}
function noteActs(n) {
  if (n.kind === 'ready_check' && n.payload?.id && readyLeftMs(n) > 0) return `<button class="btn primary small" data-readyn="${esc(n.id)}" data-acc="1">확인</button><button class="btn small" data-readyn="${esc(n.id)}" data-acc="0">대기</button>`;
  if (n.kind === 'rescue_request' && n.payload?.target_id) return `<button class="btn primary small" data-here="구조" data-rescue="${esc(n.id)}">구조</button>`;
  if (n.kind === 'party_invite' && n.payload?.invite_id) return `<button class="btn primary small" data-invite="${esc(n.id)}" data-acc="1">수락</button><button class="btn small" data-invite="${esc(n.id)}" data-acc="0">거절</button>`;
  if (n.kind === 'ride_request' && n.payload?.request_id && rideLeftMs(n) > 0) return `<button class="btn primary small" data-ride="${esc(n.id)}" data-acc="1">함께 타기</button><button class="btn small" data-ride="${esc(n.id)}" data-acc="0">사양</button>`;
  if (n.kind === 'trade_board' && n.payload?.voyage_id && boardLeftMs(n) > 0) return `<button class="btn primary small" data-tboard="${esc(n.id)}" data-acc="1">함께 타기</button><button class="btn small" data-tboard="${esc(n.id)}" data-acc="0">사양</button>`;
  if (n.kind === 'trade_raid' && n.payload?.fight_id && n.payload?.won == null) return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="pfight/${esc(n.payload.fight_id)}">싸움으로</button>`;
  if (n.kind === 'trade_offer' && n.payload?.trade_id) return `<button class="btn primary small" data-trade="${esc(n.id)}" data-acc="1" data-here="직접 거래">수락</button><button class="btn small" data-trade="${esc(n.id)}" data-acc="0">거절</button>`;
  if (n.kind === 'friend_request' && n.payload?.from_id) return `<button class="btn primary small" data-friend="${esc(n.id)}" data-acc="1">수락</button><button class="btn small" data-friend="${esc(n.id)}" data-acc="0">거절</button>`;
  if (n.kind === 'circle_invite' && n.payload?.invite_id) return `<button class="btn primary small" data-circle="${esc(n.id)}" data-acc="1">수락</button><button class="btn small" data-circle="${esc(n.id)}" data-acc="0">거절</button>`;
  if (n.kind === 'bond_request' && n.payload?.request_id) return `<button class="btn primary small" data-bondn="${esc(n.id)}" data-acc="1">받기</button><button class="btn small" data-bondn="${esc(n.id)}" data-acc="0">돌려보내기</button>`;
  if (n.kind === 'spar_request' && n.payload?.spar_id) return `<button class="btn primary small" data-spar="${esc(n.id)}" data-acc="1">겨루기</button><button class="btn small" data-spar="${esc(n.id)}" data-acc="0">사양</button>`;
  if (n.kind === 'spar_watch' && n.payload?.spar_id) return `<button class="btn primary small" data-sparw="${esc(n.id)}">관전</button>`;
  if (n.kind === 'spar_result' && n.payload?.spar_id && /비무에서/.test(n.title || '')) return `<button class="btn primary small" data-sparv="${esc(n.id)}">결과 보기</button>`;
  if (n.kind === 'bug_report' || n.kind === 'bug_reply') return `<button class="btn primary small" data-bug="${esc(n.id)}">보기</button>`;
  if (n.kind === 'bag_overflow') return `<button class="btn primary small" data-ov="${esc(n.id)}">정리하기</button>`;
  if (n.kind === 'party_exp_offer' && n.payload?.offer_id) return `<button class="btn primary small" data-pexo="${esc(n.id)}" data-acc="1">함께 가기</button><button class="btn small" data-pexo="${esc(n.id)}" data-acc="0">빠지기</button>`;
  if (n.kind === 'party_expedition' && n.payload?.node_id) return `<button class="btn primary small" data-pexp="${esc(n.id)}">함께 가기</button>`;
  if (n.kind === 'gw_invite' && n.payload?.fight_id) return `<button class="btn primary small" data-gw="${esc(n.id)}" data-join="1" data-here="합류">합류</button>`;
  if (n.kind === 'bond_wedding_ask' && n.payload?.wed_id) return `<button class="btn primary small" data-wed="${esc(n.id)}" data-acc="1">혼례 받기</button><button class="btn small" data-wed="${esc(n.id)}" data-acc="0">다음에</button>`;
  if ((n.kind === 'wedding_invite' || n.kind === 'bond_wedding') && n.payload?.wed_id) return `<button class="btn primary small" data-wedv="${esc(n.id)}">혼례 보기</button>`;
  if (n.kind === 'feast') return `<button class="btn primary small" data-feastv="${esc(n.id)}">행사 보기</button>`;
  if (n.kind === 'lantern_reply' || n.kind === 'lantern_removed') return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="lantern">등불 편지</button>`;
  if (n.kind === 'realm_bond') return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="realmbond/${esc(n.payload?.realm || '')}">인연 보기</button>`;
  if (n.kind === 'hfeast') return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="hfeast/${esc(n.payload?.port || '')}">잔칫상 보기</button>`;
  if (n.kind.startsWith('tourney_') && n.payload?.t_id) return `<button class="btn primary small" data-tn="${esc(n.id)}">${n.kind === 'tourney_start' ? '대진표 보기' : '비무 방'}</button>`;
  if ((n.kind === 'pfight_invite' || n.kind === 'pfight_join') && n.payload?.fight_id) return `<button class="btn primary small" data-pfight="${esc(n.id)}" data-join="${n.kind === 'pfight_invite' ? 1 : ''}">${n.kind === 'pfight_invite' ? '합류 · 탐색력 1' : '보기'}</button>`;
  if (n.kind === 'housing_item' || n.kind === 'housing_merge') return `<button class="btn primary small" data-house="${esc(n.id)}">별채 보기</button>`;
  if (n.kind === 'letter' && n.payload?.removed?.length) return `<button class="btn primary small" data-lgone="${esc(n.id)}">지워진 서신 보기</button>`;
  if (n.kind === 'letter' && n.payload?.letter_id) return `<button class="btn primary small" data-letter="${esc(n.id)}">서신함</button>`;
  if (n.kind === 'meisho_open' && n.payload?.location) return `<button class="btn primary small" data-fdown="${esc(n.id)}">지도에서 보기</button>`;
  if (n.kind === 'friend_down' && n.payload?.location) return `<button class="btn primary small" data-fdown="${esc(n.id)}">지도에서 보기</button>`;
  if (n.kind === 'raid_invite' && n.payload?.raid_id) return `<button class="btn primary small" data-raid="${esc(n.id)}" data-join="1" data-here="토벌 합류">합류</button>`;
  if ((n.kind === 'raid_notice' || n.kind === 'raid_result') && n.payload?.raid_id) return `<button class="btn primary small" data-raid="${esc(n.id)}">보기</button>`;
  if (n.kind === 'gw_vote' && n.payload?.fight_id) return `<button class="btn primary small" data-gw="${esc(n.id)}">싸움 화면에서 답하기</button>`;
  if (n.kind === 'raid_vote' && n.payload?.raid_id) return `<button class="btn primary small" data-raid="${esc(n.id)}">결전 화면에서 답하기</button>`;
  if (n.kind === 'guide' && n.payload?.tip === 'ch1' && n.payload?.location) return `<button class="btn primary small" data-fdown="${esc(n.id)}">정청 위치 보기</button>`;
  if (n.kind === 'guide' && n.payload?.tip === 'gwiryeong') return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="bag/items">가방 보기</button>`;
  if (n.kind === 'guide' && /^mentor_/.test(n.payload?.tip || '')) return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="party">동료 보기</button>`;
  if (n.kind === 'guide' && n.payload?.tip === 'mount_realm') return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="map/travel">탈것 보기</button>`;
  if (n.kind === 'guide' && n.payload?.tip === 'erosion') return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="char/status">상태 보기</button>`;
  if (n.kind === 'yohwa' || n.kind === 'erosion_warn') return `<a class="btn primary small" href="#/char" data-pop-close>상태 보기</a>`;
  if (n.kind === 'expedition_done') return `<a class="btn primary small" href="#/home" data-go-exp="${esc(n.id)}">결과 보기</a>`;
  if (n.kind === 'pet_skin') return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="house">동무 보기</button>`;
  if (n.kind === 'well') return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="well${n.payload?.run_id ? `/${esc(n.payload.run_id)}` : ''}">${n.payload?.join ? '우물 길 보기' : '우물 보기'}</button>`;
  if (n.kind === 'bijang' && n.payload?.run_id) return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="bijang/${esc(n.payload.run_id)}">비장고 보기</button>`;
  const go = GO_KIND[n.kind] || (/^bond_/.test(n.kind) ? 'party' : /^faction/.test(n.kind) ? 'char/faction' : /^(housing_|pet_)/.test(n.kind) ? 'house' : '');
  if (go) return `<button class="btn primary small" data-goto="${esc(n.id)}" data-to="${esc(go)}">보러 가기</button>`;
  return '';
}
const GO_KIND = { garden_shoo: 'garden', bond_emote: 'house', masil_arrive: 'house', title: 'char/titles', cosmetic: 'settings', reward: 'bag/items', bag_full: 'bag/items', trade_result: 'bag/items', skill_rerank: 'char/skills',
  yohwa: 'char/status', notice: 'patch', friend_accepted: 'party', party_leave: 'party', party_join: 'party', party_kick: 'party', party_leader: 'party', party_disband: 'party', party_exp_departed: 'home', tourney_partner: 'tourney',
  drawing_gift: 'house', drawing_removed: 'house', ucomm_done: 'log/commission', ucomm_note_removed: 'log/commission', outfit_gift: 'char/look', outfit_removed: 'char/look', outfit_got: 'char/look', project_stage: 'home', regular_stage: 'log/side',
  trade_arrive: 'port', trade_sail: 'port', trade_cancel: 'port', trade_board_reply: 'port', trade_raid: 'port', mentor_gift: 'bag/items', mentor_gift_sent: 'party' };
const pastActs = n => { if (n.kind === 'trade_offer' && n.payload?.trade_id) return '<button class="btn small" data-tview="1">받은 거래 보기</button>';
  const a = noteActs(n); return /data-(invite|trade|tboard|friend|circle|bondn|spar|pexo|pexp|wed|rescue)="|data-join="1"/.test(a) ? '' : a; };
const ACT_SEL = ['ride', 'tboard', 'invite', 'trade', 'friend', 'circle', 'bondn', 'bug', 'rescue', 'go-exp', 'ov', 'spar', 'sparv', 'sparw', 'pexp', 'pexo', 'raid', 'gw', 'pfight', 'tn', 'wed', 'wedv', 'feastv', 'fdown', 'letter', 'lgone', 'house', 'goto', 'tview', 'readyn'].map(k => `[data-${k}]`).join(',');
async function runAct(btn) {
  if (btn.dataset.tview) { (await import('./views/services.js')).openDirectInbox(); return true; }
  if (btn.dataset.lgone) { const o = byId(btn.dataset.lgone); if (!o) return false; await markRead(o); (await import('./letters.js')).openRemoved(o.payload.removed); return true; }
  if (btn.dataset.readyn) { const o = byId(btn.dataset.readyn); if (!o) return false; await guard(btn, async () => { try { return await rpc('world_ready_answer', { p_ok: btn.dataset.acc === '1' }); } finally { await markRead(o); } }, { success: '' }); window.dispatchEvent(new CustomEvent('yh-ready', { detail: { id: o.payload?.id } })); return true; }
  if (btn.dataset.ov) { const o = byId(btn.dataset.ov); if (o) await markRead(o); closeModal(); (await import('./overflow.js')).openOverflow(); return true; }
  const n = byId(btn.dataset.ride || btn.dataset.tboard || btn.dataset.rescue || btn.dataset.invite || btn.dataset.trade || btn.dataset.friend || btn.dataset.circle || btn.dataset.bondn || btn.dataset.bug || btn.dataset.goExp || btn.dataset.spar || btn.dataset.sparv || btn.dataset.sparw || btn.dataset.pexp || btn.dataset.pexo || btn.dataset.raid || btn.dataset.gw || btn.dataset.pfight || btn.dataset.tn || btn.dataset.wed || btn.dataset.wedv || btn.dataset.feastv || btn.dataset.fdown || btn.dataset.letter || btn.dataset.house || btn.dataset.goto);
  if (!n) { if (btn.dataset.goExp) { window.dispatchEvent(new CustomEvent('yh-open-expedition')); return true; } return false; }
  if (btn.dataset.rescue) { await guard(btn, () => act('world_rescue_character', { p_target: n.payload.target_id })); return true; }
  if (btn.dataset.ride) {
    await guard(btn, async () => { try { const res = await act('world_travel_party_respond_v2', { p_request_id: n.payload.request_id, p_accept: btn.dataset.acc === '1' }); if (res?.waiting) rideGoLater(res.group_id, res.expires_at); return res; } finally { await markRead(n); } });
    return true;
  }
  if (btn.dataset.invite) {
    await guard(btn, async () => { try { return btn.dataset.acc === '1' ? await (await import('./partyact.js')).acceptPartyInvite(n.payload.invite_id) : await act('world_party_respond', { p_invite_id: n.payload.invite_id, p_accept: false }); } finally { await markRead(n); } });
    return true;
  }
  if (btn.dataset.trade) {
    if (btn.dataset.acc === '1' && !(await ask('이 거래를 받아들일까요? 바로 맞바꿉니다.', { title: '거래 수락', ok: '받아들이기' }))) return false;
    await guard(btn, async () => { try { return await act('world_trade_direct_respond', { p_trade_id: n.payload.trade_id, p_accept: btn.dataset.acc === '1' }); } finally { await markRead(n); } });
    return true;
  }
  if (btn.dataset.friend) {
    await guard(btn, async () => { try { return await act('world_friend_respond', { p_from: n.payload.from_id, p_accept: btn.dataset.acc === '1' }); } finally { await markRead(n); } });
    return true;
  }
  if (btn.dataset.circle) {
    await guard(btn, async () => { try { return await act('world_circle_respond', { p_invite: n.payload.invite_id, p_accept: btn.dataset.acc === '1' }); } finally { await markRead(n); (await import('./circles.js')).loadCircles(true); } });
    return true;
  }
  if (btn.dataset.bondn) {
    await guard(btn, async () => { try { return await act('world_bond_respond', { p_request: n.payload.request_id, p_accept: btn.dataset.acc === '1' }); } finally { await markRead(n); (await import('./bond.js')).loadBond(true); } });
    return true;
  }
  if (btn.dataset.spar) {
    let r = null;
    await guard(btn, async () => { try { r = await act('world_spar_respond', { p_spar: n.payload.spar_id, p_accept: btn.dataset.acc === '1' }); return r?.result ? null : r; } finally { await markRead(n); } });
    if (r?.result) (await import('./spar.js')).openSparResult(r.result);
    return true;
  }
  if (btn.dataset.sparw) { await markRead(n); closeModal(); (await import('./spar.js')).openSparWatch(n.payload.spar_id); return true; }
  if (btn.dataset.sparv) { await markRead(n); await guard(btn, async () => { await (await import('./spar.js')).viewSpar(n.payload.spar_id); return null; }); return true; }
  if (btn.dataset.bug) { await markRead(n); closeModal(); window.dispatchEvent(new CustomEvent('yh-open-bug', { detail: { tab: n.kind === 'bug_report' ? 'inbox' : 'send' } })); return true; }
  if (btn.dataset.pexo) { await guard(btn, async () => { try { return await act('world_party_expedition_respond', { p_offer: n.payload.offer_id, p_accept: btn.dataset.acc === '1' }); } finally { await markRead(n); } }); return true; }
  if (btn.dataset.pexp) { await markRead(n); const p = n.payload || {};
    if (store.character?.location !== p.location) { toast(`${p.location || '그곳'}에 있어야 같은 곳으로 원정을 보낼 수 있습니다.`, 'warn'); return true; }
    window.dispatchEvent(new CustomEvent('yh-open-expedition', { detail: { node: p.node_id, minutes: p.minutes, stance: p.stance } })); return true; }
  if (btn.dataset.raid || btn.dataset.gw) {
    const raid = !!btn.dataset.raid, id = raid ? n.payload.raid_id : n.payload.fight_id;
    let go = true;
    if (btn.dataset.join) { btn.disabled = true; try { await act(raid ? 'world_raid_join' : 'world_gw_join', raid ? { p_raid: id } : { p_fight: id }); } catch (e) { const m = e.message || String(e); go = /이미|관전/.test(m); if (!go) toast(m, 'warn'); } }
    await markRead(n); closeModal(); btn.closest('.note-pop')?.remove(); if (go) window.yahangGo(raid ? 'raid' : 'gw', id); return true; }
  if (btn.dataset.wed) {
    let ok = false;
    await guard(btn, async () => { try { const r = await act('world_wedding_respond', { p_wed: n.payload.wed_id, p_accept: btn.dataset.acc === '1' }); ok = btn.dataset.acc === '1'; return r; } finally { await markRead(n); } });
    if (ok) (await import('./bond.js')).openWedding(n.payload.wed_id);
    return true;
  }
  if (btn.dataset.wedv) { await markRead(n); closeModal(); btn.closest('.note-pop')?.remove(); (await import('./bond.js')).openWedding(n.payload.wed_id); return true; }
  if (btn.dataset.feastv) { await markRead(n); closeModal(); btn.closest('.note-pop')?.remove(); (await import('./feast.js')).openFeast(); return true; }
  if (btn.dataset.tn) { await markRead(n); closeModal(); btn.closest('.note-pop')?.remove(); window.yahangGo('tourney', (n.kind === 'tourney_result' || n.kind === 'tourney_start') ? n.payload.t_id : ''); return true; }
  if (btn.dataset.pfight) {
    let ok = true;
    if (btn.dataset.join) await guard(btn, async () => { try { const { staminaRetry } = await import('./views/item.js'); const r = await staminaRetry(() => act('world_pfight_join', { p_fight: n.payload.fight_id })); if (r === null) ok = false; return r; } catch (e) { ok = false; throw e; } finally { await markRead(n); } });
    else await markRead(n);
    if (ok) { closeModal(); btn.closest('.note-pop')?.remove(); window.yahangGo('pfight', n.payload.fight_id); }
    return true;
  }
  if (btn.dataset.house) { await markRead(n); closeModal(); btn.closest('.note-pop')?.remove(); window.yahangGo('house'); return true; }
  if (btn.dataset.letter) { await markRead(n); closeModal(); btn.closest('.note-pop')?.remove(); window.yahangGo('party'); return true; }
  if (btn.dataset.fdown) { await markRead(n); closeModal(); btn.closest('.note-pop')?.remove(); const { focusRegion } = await import('./views/map.js'); focusRegion(n.payload?.location); window.yahangGo('map', 'world'); return true; }
  if (btn.dataset.goExp) { await markRead(n); window.dispatchEvent(new CustomEvent('yh-open-expedition')); return true; }
  if (btn.dataset.tboard) {
    await guard(btn, async () => { try { return await act('world_trade_board_respond', { p_voyage: n.payload.voyage_id, p_accept: btn.dataset.acc === '1' }); } finally { await markRead(n); } });
    return true;
  }
  if (btn.dataset.goto) {
    await markRead(n); closeModal(); btn.closest('.note-pop')?.remove(); const [v, sub] = btn.dataset.to.split('/');
    if (v === 'lantern') { (await import('./lantern.js')).openLantern(); return true; }
    if (v === 'hfeast') { (await import('./hfeast.js')).openHarborFeast(sub || null); return true; }
    if (v === 'realmbond') { (await import('./views/realmbond.js')).openRealmBond(sub || null); return true; }
    try {
      if (n.kind === 'title' && n.payload?.title_key) sessionStorage.setItem('yh-title-focus', n.payload.title_key);
      if (n.kind === 'cosmetic' && n.payload?.cosmetic_key) sessionStorage.setItem('yh-cos-focus', n.payload.cosmetic_key);
      if (n.kind === 'pet_skin') sessionStorage.setItem('yh-pets-open', '1');
    } catch {} window.yahangGo(v, sub || ''); return true; }
  return false;
}
const POP_ANSWER = new Set(['ready_check', 'ride_request', 'housing_merge', 'party_exp_offer', 'party_invite', 'trade_offer', 'friend_request', 'circle_invite', 'bond_request', 'spar_request', 'raid_invite', 'raid_vote', 'gw_vote', 'gw_invite', 'pfight_invite', 'tourney_partner', 'bond_wedding_ask', 'wedding_invite', 'trade_board']);
const popAnswer = n => POP_ANSWER.has(n.kind) && !(n.kind === 'housing_merge' && (n.payload?.moved || n.payload?.home || !n.payload?.from));
const popKey = () => `yh-pop-closed:${store.user?.id || ''}`;
const popClosed = () => { try { return new Set(JSON.parse(localStorage.getItem(popKey()) || '[]')); } catch { return new Set(); } };
const closePop = id => { if (id == null) return; try { const a = [...popClosed()].filter(x => x !== String(id)); a.push(String(id)); localStorage.setItem(popKey(), JSON.stringify(a.slice(-200))); } catch {} };
function notePop(n) {
  if (n.id != null && popClosed().has(String(n.id))) return;
  if (document.querySelector(`.note-pop[data-id="${n.id}"]`)) return;
  let stack = document.querySelector('.note-pops');
  if (!stack) { stack = document.createElement('div'); stack.className = 'note-pops'; stack.setAttribute('aria-live', 'polite'); document.body.append(stack); }
  const card = h(`<div class="note-pop" data-id="${esc(n.id)}" data-kind="${esc(n.kind)}" role="alertdialog" aria-label="${esc(n.title || '알림')}">
    ${icon(/^bond_/.test(n.kind) ? 'heart' : n.kind === 'circle_invite' ? 'chat' : /^party_/.test(n.kind) ? 'users' : n.kind === 'friend_request' ? 'heart' : n.kind === 'trade_offer' ? 'coin' : n.kind === 'letter' ? 'letter' : /^spar_|^raid_/.test(n.kind) ? 'sword' : 'flame', 20)}<div><b>${esc(n.title || '알림')}</b><span>${esc(n.content || '')}</span></div>
    <div class="note-actions">${noteActs(n)}${popAnswer(n) ? '<button class="btn ghost small" data-pop-close aria-label="나중에">나중에</button>' : '<button class="btn ghost small" data-pop-ok aria-label="확인">확인</button>'}</div></div>`);
  card.addEventListener('click', async e => {
    const b = e.target.closest(ACT_SEL);
    if (b) { if (await runAct(b)) { closePop(n.id); card.remove(); } return; }
    if (e.target.closest('[data-pop-close]')) { closePop(n.id); card.remove(); }
    if (e.target.closest('[data-pop-ok]')) { closePop(n.id); card.remove(); markRead(n); }
  });
  if (n.kind === 'ride_request') {
    document.querySelectorAll('.note-pop[data-kind="ride_request"]').forEach(x => x.remove());
    setTimeout(() => card.remove(), Math.max(0, rideLeftMs(n)));
  }
  if (n.kind === 'trade_board') setTimeout(() => card.remove(), Math.max(0, boardLeftMs(n)));
  if (n.kind === 'ready_check') setTimeout(() => card.remove(), Math.max(0, readyLeftMs(n)));
  stack.append(card);
  window.dispatchEvent(new CustomEvent('yh-sfx', { detail: 'reward' }));
}
const pastWhen = t => { const d = new Date(t), o = { timeZone: 'Asia/Seoul' };
  return `${d.toLocaleDateString('ko-KR', { ...o, month: 'numeric', day: 'numeric' })} ${d.toLocaleTimeString('ko-KR', { ...o, hour: '2-digit', minute: '2-digit', hour12: false })}`; };
async function drawPastNotes(box) {
  box.innerHTML = '<p class="muted small">불러오는 중…</p>';
  try {
    const { data, error } = await db.from('world_notifications').select('id,kind,title,content,payload,created_at,read_at').not('read_at', 'is', null).order('created_at', { ascending: false }).limit(60);
    if (error) throw error;
    pastNotes = data || [];
    box.innerHTML = pastNotes.length ? pastNotes.map(n => { const a = pastActs(n); return `<article class="note-item past"><div><b>${esc(n.title || '알림')}</b><p>${esc(n.content || '')}</p><time>${pastWhen(n.created_at)}</time></div>${a ? `<div class="note-actions">${a}</div>` : ''}</article>`; }).join('')
      + '<p class="muted small note-keep">확인한 알림은 14일 동안 남습니다.</p>' : '<p class="muted">지난 알림이 없습니다.</p>';
  } catch { box.innerHTML = '<p class="muted">지난 알림을 불러오지 못했습니다.</p>'; }
}
function openNotifications() {
  const wrap = h(`<div class="notes-wrap"><div class="seg-mini" role="tablist"><button class="on" data-nt="new">새 알림${notes.length ? ` ${notes.length}` : ''}</button><button data-nt="past">지난 알림</button></div><div class="notes-past notes" hidden></div></div>`);
  const body = h(`<div class="notes">${notes.length ? notes.map(n => `<article class="note-item" data-note="${esc(n.id)}">
      <div><b>${esc(n.title || '알림')}</b><p>${esc(n.content || '')}</p><time>${fmt.time(n.created_at)}</time></div>
      <div class="note-actions">${noteActs(n)}<button class="btn ghost small" data-read="${esc(n.id)}">확인</button></div></article>`).join('') : '<p class="muted">새 알림이 없습니다.</p>'}
      ${notes.length > 1 ? '<button class="btn block" data-read-all>모두 확인</button>' : ''}</div>`);
  body.addEventListener('click', async e => {
    const r = e.target.closest('[data-read]'), a = e.target.closest(ACT_SEL), all = e.target.closest('[data-read-all]');
    if (a) { const row = a.closest('.note-item'); if (await runAct(a) && (a.dataset.ride || a.dataset.tboard || a.dataset.invite || a.dataset.trade || a.dataset.friend || a.dataset.circle || a.dataset.bondn || a.dataset.spar || a.dataset.sparv || a.dataset.pexo)) row?.remove(); if (a.dataset.goExp) closeModal(); return; }
    if (r) { const n = byId(r.dataset.read); r.closest('.note-item')?.remove(); if (n) await guard(r, () => markRead(n), { success: '' }); emptyNew(); }
    if (all) { await guard(all, async () => { for (const n of [...notes]) await markRead(n); body.innerHTML = '<p class="muted">새 알림이 없습니다.</p>'; emptyNew(); }, { success: '알림을 모두 확인했습니다.' }); }
  });
  wrap.insertBefore(body, wrap.querySelector('.notes-past'));
  function emptyNew() {
    const t = wrap.querySelector('[data-nt="new"]'); if (t) t.textContent = `새 알림${notes.length ? ` ${notes.length}` : ''}`;
    delete past.dataset.loaded;
    if (!notes.length && !body.querySelector('.note-item')) body.innerHTML = '<p class="muted">새 알림이 없습니다.</p>';
  }
  const past = wrap.querySelector('.notes-past');
  past.addEventListener('click', async e => { const a = e.target.closest(ACT_SEL); if (a) await runAct(a); });
  wrap.querySelector('.seg-mini').addEventListener('click', e => {
    const t = e.target.closest('[data-nt]'); if (!t) return;
    wrap.querySelectorAll('[data-nt]').forEach(x => x.classList.toggle('on', x === t));
    const isPast = t.dataset.nt === 'past'; body.hidden = isPast; past.hidden = !isPast;
    if (isPast && !past.dataset.loaded) { past.dataset.loaded = '1'; drawPastNotes(past); }
  });
  openModal({ title: '알림', body: wrap });
}
export { loadCharacter };
