import { rpc, act, store, esc, icon, $, $$, toast, guard, ask, openLayer, isGM } from '../core.js';
import { load } from './common.js';
import { reportFlag } from '../reportflag.js';
import { DRAW_PAL, DRAW_NAMES, PAL_MAX, SIZE_NAME, dimsOf, picURL, palOf, palText } from '../housing/drawing.js';
import { openColorPicker } from '../colorpick.js';
import { helpLine } from '../tips.js';
import { isMirror, padView } from '../housing/pixelpad.js';

let book = null;
export async function drawingBook(force) {
  if (!book || force) book = await rpc('world_drawing_list');
  return book;
}
const setBook = r => { if (r?.mine) book = r; return r; };

const card = (d, btns = '') => `<div class="dr-card"><img class="dr-pic s${d.s}" src="${picURL(d, 4)}" alt="${esc(d.t || '그림')}">
  <b>${esc(d.t || '이름 없는 그림')}</b><small class="muted">${esc(d.a)}${d.gift ? ` · ${esc(d.gift)}님의 선물` : ''}</small>${btns ? `<span class="dr-btns">${btns}</span>` : ''}</div>`;

const GAL_TABS = [['frame', '액자 그림'], ['lantern', '등불 그림']];
export async function openGallery(onChange) {
  let tab = 'frame';
  let b;
  try { b = await drawingBook(true); } catch (e) { return toast(e.message, 'error'); }
  const layer = openLayer({ title: '그림첩', wide: true, body: '<div class="dr-gal"></div>' });
  const box = $('.dr-gal', layer);
  const paint = () => {
    const btns = d => `${d.authored ? `<button class="btn small" data-edit="${d.id}">고치기</button>` : ''}<button class="btn small" data-give="${d.id}">보내기</button><button class="btn small danger" data-del="${d.id}">지우기</button>`;
    const group = (list, note) => `<section class="dr-sec">
      <div class="dr-grid">${list.map(d => card(d, btns(d))).join('') || '<p class="muted small">아직 그림이 없습니다.</p>'}</div><p class="muted small">${esc(note)}</p></section>`;
    const r = b.rules, mine = b.mine || [], left = Math.max(0, r.per_day - b.made_today), full = mine.length >= r.keep;
    box.innerHTML = `${helpLine(`도트 그림을 그려 그림첩에 모아 두고, 별채의 그림 액자에 걸거나 친구에게 보냅니다. 새 그림은 하루 ${r.per_day}장(오늘 ${left}장 더) · 그림첩 ${mine.length}/${r.keep}장 · 보내기 하루 ${r.give_day}장. 이미 그린 그림은 언제든 고칠 수 있고, 받은 그림은 고칠 수 없습니다.`, '그림첩 안내', `오늘 ${left}장 더 · 그림첩 ${mine.length}/${r.keep}장`)}
      ${tab === 'lantern' ? '' : `<div class="btn-row"><button class="btn small primary" data-new="S" ${left && !full ? '' : 'disabled'}>${icon('plus', 14)} ${SIZE_NAME.S} ${dimsOf('S', r).join('×')}</button><button class="btn small primary" data-new="L" ${left && !full ? '' : 'disabled'}>${icon('plus', 14)} ${SIZE_NAME.L} ${dimsOf('L', r).join('×')}</button></div>`}
      <div class="chips kind-chips pb-tabs" role="group" aria-label="그림 갈래">${GAL_TABS.map(([k, n]) => `<button class="chip ${k === tab ? 'on' : ''}" data-gtab="${k}">${esc(n)} <small>${mine.filter(d => (d.s === 'N') === (k === 'lantern')).length}</small></button>`).join('')}</div>
      ${tab === 'lantern' ? group(mine.filter(d => d.s === 'N'), '액자에는 걸리지 않습니다. 항구 물가의 등불 편지에서 「그리기」로 새로 그리고, 그곳에서 골라 띄웁니다.')
        : group(mine.filter(d => d.s !== 'N'), '작은 그림은 「작은 그림 액자」, 큰 그림은 「큰 그림 액자」에 걸립니다. 꾸미기에서 액자를 고른 뒤 「그림 걸기」를 누르세요.')}`;
  };
  paint();
  const changed = (r, x) => { if (r?.mine) b = setBook(r); paint(); onChange?.(r, x); };
  box.addEventListener('click', e => {
    const g = e.target.closest('[data-gtab]'); if (g) { tab = g.dataset.gtab; return paint(); }
    const t = e.target.closest('[data-new],[data-edit],[data-give],[data-del]'); if (!t) return;
    const find = id => (b.mine || []).find(x => String(x.id) === id);
    if (t.dataset.new) return openEditor({ s: t.dataset.new }, b.rules, changed);
    if (t.dataset.edit) return openEditor(find(t.dataset.edit), b.rules, changed);
    if (t.dataset.give) return openGive(find(t.dataset.give));
    guard(t, async () => {
      const d = find(t.dataset.del);
      if (!(await ask(`그림 「${d?.t || '이름 없는 그림'}」을(를) 지울까요? 걸어 둔 액자는 빈 액자가 되고, 되돌릴 수 없습니다.`, { title: '그림 지우기', ok: '지우기', danger: true }))) return;
      const r = await rpc('world_drawing_delete', { p_id: Number(t.dataset.del) }); changed(r, { deleted: Number(t.dataset.del) }); return r;
    });
  });
  return layer;
}

async function openGive(d) {
  if (!d) return;
  let fr; try { fr = await load('world_friend_overview'); } catch (e) { return toast(e.message, 'error'); }
  const friends = (fr?.friends || []).filter(f => !f.is_dead);
  if (!friends.length) return toast('그림은 친구에게만 보낼 수 있습니다. 먼저 친구를 맺으세요.', 'error');
  const layer = openLayer({ title: '그림 보내기', body: `<div class="dr-give">${card(d)}
    <label class="field"><span>받는 사람 (친구)</span><select name="to">${friends.map(f => `<option value="${esc(f.owner_id)}">${esc(f.character_name)} · Lv.${f.level}</option>`).join('')}</select></label>
    <p class="muted small">사본을 보냅니다. 내 그림은 그대로 남습니다.</p><div class="btn-row"><button class="btn primary" data-send>보내기</button></div></div>` });
  $('[data-send]', layer).onclick = e => guard(e.currentTarget, async () => {
    const r = await rpc('world_drawing_give', { p_id: d.id, p_target: $('select', layer).value }); layer.close(); return r;
  });
}

export function openEditor(d, rules, done) {
  const s = d.s, [w, h] = dimsOf(s, rules), px = (d.px || '.'.repeat(w * h)).split(''), undo = [];
  const pal = palOf(d).slice();
  let color = 0, tool = 'pen', drawing = false, title = d.t || '';
  const layer = openLayer({ title: d.id ? '그림 고치기' : `새 ${SIZE_NAME[s]}`, wide: true, body: `<div class="dr-ed">
    <div class="dr-ed-main"><canvas class="dr-cv" aria-label="그림판"></canvas></div>
    <div class="dr-ed-side">
      <div class="dr-tools">${[['pen', '붓'], ['fill', '채우기'], ['erase', '지우개']].map(([k, l]) => `<button class="chip-btn ${k === tool ? 'on' : ''}" data-tool="${k}">${l}</button>`).join('')}<button class="chip-btn" data-undo>되돌리기</button><button class="chip-btn" data-clear>모두 지우기</button></div>
      <div class="dr-pal"></div>
      <div class="dr-paltools"><button class="chip-btn" data-own>색 바꾸기</button><button class="chip-btn" data-add>색 더하기</button><button class="chip-btn" data-drop>색 빼기</button><button class="chip-btn" data-reset>기본색으로</button></div>
      <p class="muted small">색 칸을 고르고 「색 바꾸기」로 원하는 색을 넣습니다. 그 칸으로 칠한 곳이 모두 새 색으로 바뀝니다. 「색 더하기」로 32칸까지 늘리고, 「색 빼기」는 고른 칸을 뺍니다(16칸까지).</p>
      <div class="dr-prev"><img alt="미리 보기"><small class="muted">실제 크기 ${w}×${h}</small></div>
      <label class="field"><span>그림 이름 (${rules?.title_max || 12}자까지)</span><input name="title" maxlength="${rules?.title_max || 12}" value="${esc(title)}" autocomplete="off"></label>
      <div class="btn-row"><button class="btn primary" data-save>${icon('chest', 15)} 그림첩에 담기${s === 'N' && !d.id ? ' · 도안 1장' : ''}</button></div>
      <p class="muted small">${d.id ? (s === 'N' ? '고친 그림은 앞으로 띄울 등불부터 바뀝니다. 이미 띄운 등불은 그대로입니다.' : '고친 그림은 걸어 둔 액자에도 바로 보입니다. 이미 보낸 사본은 그대로입니다.') : s === 'N' ? '담으면 빈 도안 조각 한 장과 오늘 그릴 수 있는 장수 하나를 씁니다. 그림판 전체가 등불이 되고, 아래 물결과 흔들림은 띄울 때 저절로 붙습니다.' : '담으면 오늘 그릴 수 있는 장수가 하나 줄어듭니다. 담은 뒤에는 언제든 고칠 수 있습니다.'}</p>
    </div></div>` });
  const cv = $('.dr-cv', layer), g = cv.getContext('2d'), prev = $('.dr-prev img', layer);
  const swName = i => pal[i].toLowerCase() === DRAW_PAL[i] ? DRAW_NAMES[i] : `색 ${i + 1} · ${pal[i]}`;
  const paintPal = () => { $('[data-add]', layer).disabled = pal.length >= PAL_MAX; $('[data-drop]', layer).disabled = pal.length <= 16; $('.dr-pal', layer).innerHTML = pal.map((c, i) => `<button class="dr-sw ${i === color ? 'on' : ''}" data-c="${i}" style="--c:${c}" title="${esc(swName(i))}" aria-label="${esc(swName(i))}"></button>`).join(''); };
  paintPal();
  const fit = () => {
    const room = Math.min(($('.dr-ed-main', layer).getBoundingClientRect().width || 320) - 4, 520);
    const cs = Math.max(6, Math.min(Math.floor(room / w), Math.floor(Math.max(300, innerHeight * 0.62) / h))); cv.width = w * cs; cv.height = h * cs; cv.dataset.cs = cs; paint();
  };
  const paint = () => {
    const cs = Number(cv.dataset.cs || 10);
    g.fillStyle = '#f6ead0'; g.fillRect(0, 0, cv.width, cv.height);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const ch = px[y * w + x]; if (ch !== '.') { g.fillStyle = pal[parseInt(ch, 32)]; g.fillRect(x * cs, y * cs, cs, cs); } }
    g.strokeStyle = 'rgba(0,0,0,.12)'; g.lineWidth = 1; g.beginPath();
    for (let x = 1; x < w; x++) { g.moveTo(x * cs + .5, 0); g.lineTo(x * cs + .5, cv.height); }
    for (let y = 1; y < h; y++) { g.moveTo(0, y * cs + .5); g.lineTo(cv.width, y * cs + .5); }
    g.stroke();
    prev.src = picURL({ s, px: px.join(''), pal: palText(pal) }, 2);
  };
  const cellAt = e => { const r = cv.getBoundingClientRect(); const x = Math.floor((e.clientX - r.left) / r.width * w), y = Math.floor((e.clientY - r.top) / r.height * h); return x >= 0 && y >= 0 && x < w && y < h ? [x, y] : null; };
  const ink = () => tool === 'erase' ? '.' : color.toString(32);
  const fill = (x, y) => {
    const from = px[y * w + x], to = ink(); if (from === to) return;
    const q = [[x, y]];
    while (q.length) { const [a, b] = q.pop(); if (a < 0 || b < 0 || a >= w || b >= h || px[b * w + a] !== from) continue; px[b * w + a] = to; q.push([a + 1, b], [a - 1, b], [a, b + 1], [a, b - 1]); }
  };
  const put = e => { const c = cellAt(e); if (!c) return; const v = ink(); let hit = false; for (const x of isMirror() ? [c[0], w - 1 - c[0]] : [c[0]]) { const i = c[1] * w + x; if (px[i] !== v) { px[i] = v; hit = true; } } if (hit) paint(); };
  cv.addEventListener('pointerdown', e => {
    const c = cellAt(e); if (!c) return; e.preventDefault();
    undo.push(px.join('')); if (undo.length > 40) undo.shift();
    if (tool === 'fill') { fill(c[0], c[1]); if (isMirror()) fill(w - 1 - c[0], c[1]); return paint(); }
    drawing = true; cv.setPointerCapture?.(e.pointerId); put(e);
  });
  cv.addEventListener('pointermove', e => { if (drawing) put(e); });
  const stop = () => { drawing = false; };
  cv.addEventListener('pointerup', stop); cv.addEventListener('pointercancel', stop);
  padView(cv, { onMulti: () => { if (!drawing) return; drawing = false; const u = undo.pop(); if (u) { px.splice(0, px.length, ...u.split('')); paint(); } } });
  layer.addEventListener('click', e => {
    const t = e.target.closest('[data-tool],[data-c],[data-undo],[data-clear],[data-save],[data-own],[data-reset],[data-add],[data-drop]'); if (!t) return;
    if (t.dataset.add != null) { if (pal.length < PAL_MAX) { pal.push(DRAW_PAL[pal.length]); color = pal.length - 1; paintPal(); } return; }
    if (t.dataset.drop != null) {
      if (pal.length <= 16) return;
      if (px.includes(color.toString(32))) return toast('고른 색으로 칠한 곳이 있어 뺄 수 없습니다. 먼저 다른 색으로 덮어 주세요.', 'error');
      const k = color;
      ask('고른 색 칸을 뺍니다. 색을 빼면 뒤 칸들의 번호가 당겨져서, 지금까지의 「되돌리기」 기록이 모두 지워집니다. 뺀 뒤에는 그 전 모습으로 되돌릴 수 없습니다.', { title: '색 빼기', ok: '빼기' }).then(yes => {
        if (!yes) return;
        for (let i = 0; i < px.length; i++) if (px[i] !== '.') { const n = parseInt(px[i], 32); if (n > k) px[i] = (n - 1).toString(32); }
        undo.length = 0; pal.splice(k, 1); if (color >= pal.length) color = pal.length - 1; paintPal(); paint();
      });
      return;
    }
    if (t.dataset.own != null) { openColorPicker(pal[color], { title: `색 ${color + 1}` }).then(c => { if (c) { pal[color] = c.toLowerCase(); paintPal(); paint(); } }); return; }
    if (t.dataset.reset != null) { pal.forEach((_, i) => { pal[i] = DRAW_PAL[i]; }); paintPal(); return paint(); }
    if (t.dataset.tool) { tool = t.dataset.tool; $$('[data-tool]', layer).forEach(b => b.classList.toggle('on', b === t)); return; }
    if (t.dataset.c) { color = Number(t.dataset.c); if (tool === 'erase') { tool = 'pen'; $$('[data-tool]', layer).forEach(b => b.classList.toggle('on', b.dataset.tool === 'pen')); } paintPal(); return; }
    if (t.dataset.undo != null) { const u = undo.pop(); if (u) { px.splice(0, px.length, ...u.split('')); paint(); } return; }
    if (t.dataset.clear != null) { undo.push(px.join('')); px.fill('.'); return paint(); }
    if (t.dataset.save != null) guard(t, async () => {
      const r = await (s === 'N' && !d.id ? act : rpc)('world_drawing_save', { p_id: d.id || null, p_size: s, p_title: $('[name=title]', layer).value, p_px: px.join(''), p_pal: palText(pal) });
      setBook(r); layer.close(); done?.(r); return r;
    });
  });
  requestAnimationFrame(fit);
  return layer;
}

export async function pickDrawing(size, cur, onPick) {
  let b; try { b = await drawingBook(); } catch (e) { return toast(e.message, 'error'); }
  const list = (b.mine || []).filter(d => d.s === size);
  const layer = openLayer({ title: `그림 걸기 · ${SIZE_NAME[size]}`, wide: true, body: `<div class="dr-pick">
    ${list.length ? `<div class="dr-grid">${list.map(d => `<button class="dr-card pick ${String(d.id) === String(cur) ? 'on' : ''}" data-pick="${d.id}"><img class="dr-pic s${d.s}" src="${picURL(d, 4)}" alt=""><b>${esc(d.t || '이름 없는 그림')}</b><small class="muted">${esc(d.a)}</small></button>`).join('')}</div>`
      : `<p class="muted small">그림첩에 ${SIZE_NAME[size]}이 없습니다.</p>`}
    <div class="btn-row">${cur ? '<button class="btn small" data-pick="">빈 액자로</button>' : ''}<button class="btn small" data-book>그림첩 열기</button></div></div>` });
  layer.addEventListener('click', e => {
    if (e.target.closest('[data-book]')) { layer.close(); return openGallery(); }
    const t = e.target.closest('[data-pick]'); if (!t) return;
    const d = list.find(x => String(x.id) === t.dataset.pick) || null; layer.close(); onPick(d);
  });
}

export function openViewer(d, house, after) {
  const gm = isGM(store.user?.id), me = store.user?.id, foreign = d.ai !== me && !d.mine;
  const layer = openLayer({ title: d.t || '이름 없는 그림', body: `<div class="dr-view">${foreign ? reportFlag('data-report', '그림 제보') : ''}<img class="dr-big s${d.s}" src="${picURL(d, 10)}" alt="${esc(d.t || '그림')}">
    <p>${esc(d.a)}님의 그림${d.gift ? ` · ${esc(d.gift)}님이 보낸 선물` : ''}</p>
    ${foreign || gm ? `<div class="btn-row">${foreign ? '<button class="btn small" data-hide>내 화면에서 숨기기</button>' : ''}${gm ? '<button class="btn small danger" data-remove>운영진 · 그림 내리기</button>' : ''}</div>` : ''}
    ${foreign ? '<p class="muted small">숨기면 이 그림이 나에게만 빈 액자로 보입니다. 불쾌한 그림은 오른쪽 위 깃발로 제보해 주세요. 운영진이 확인해 내립니다.</p>' : ''}</div>` });
  layer.addEventListener('click', e => {
    const t = e.target.closest('[data-hide],[data-report],[data-remove]'); if (!t) return;
    if (t.dataset.report != null) {
      const f = openLayer({ title: '그림 제보', body: `<form class="dr-rep"><label class="field"><span>까닭 (적지 않아도 됩니다, 200자)</span><textarea name="why" rows="3" maxlength="200"></textarea></label><div class="btn-row"><button class="btn primary">보내기</button></div></form>` });
      $('form', f).onsubmit = ev => { ev.preventDefault(); guard($('button', f), async () => { const r = await rpc('world_drawing_report', { p_origin: d.o, p_house: house || null, p_reason: $('textarea', f).value }); f.close(); layer.close(); after?.(); return r; }); };
      return;
    }
    guard(t, async () => {
      if (t.dataset.remove != null) {
        if (!(await ask('이 그림과 모든 사본을 내릴까요? 그린 사람에게 알림이 갑니다.', { title: '그림 내리기', ok: '내리기', danger: true }))) return;
        const r = await rpc('world_drawing_remove', { p_origin: d.o, p_reason: '' }); layer.close(); after?.(); return r;
      }
      const r = await rpc('world_drawing_hide', { p_origin: d.o }); layer.close(); after?.(); return r;
    });
  });
}
