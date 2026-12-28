import { act, store, esc, icon, guard, $, $$, openLayer, ask, toast, nameOf, fmt, isGM } from '../core.js';
import { load, knownRecipes, errorBox, invalidate } from './common.js';
import { AV, AW, AH, avatarImage, avatarPixels, fixLook, defaultLook, registerDesigns, faceStart, hairStart } from '../housing/avatarsprite.js';
import { GAMEDATA as GD } from '../gamedata.js';
import { pixelPad, recentRowHtml, pushRecent } from '../housing/pixelpad.js';
import { PAL, PAL_NAMES } from '../housing/drawing.js';
import { openColorPicker } from '../colorpick.js';
import { hqCount } from '../hq.js';
import { reportFlag } from '../reportflag.js';
import { furnPicURL } from '../housing/furndef.js';
import { wornBar, wornLook, wornImg, onWorn } from './wornbar.js';

const SLOT_NAME = { top: '윗옷', bottom: '아랫옷', face: '얼굴', hair: '머리', furn: '가구' };
const FREE = new Set(['face', 'hair']);
const FB = AV.face, HB = AV.hairBox;
const freeCrop = slot => slot === 'face' ? [FB.x - 1, FB.y - 3, FB.w + 4, FB.h + 6] : [0, 0, AW, AH];
const freeRule = slot => GD.outfit?.[slot] || { keep: slot === 'face' ? 3 : 10, colors: slot === 'face' ? 8 : 16 };
const DECO_NAME = { c: '장식 하나', d: '장식 둘', e: '장식 셋', z: '신' };
const EDIT = 'axyb';
let seq = 0;

const partOf = (slot, base) => slot === 'top' ? AV.top[base]?.part : AV.bottom[base]?.stand;
const maskOf = (slot, base) => AV[slot][base]?.mask || null;

function layout(slot, base) {
  const p = partOf(slot, base), pos = [];
  let x0 = AW, y0 = 99, x1 = 0, y1 = 0;
  p.rows.forEach((r, y) => { for (let x = 0; x < r.length; x++) { if (r[x] === '.') continue; const gx = p.x + x + 1, gy = p.y + y + 1; x0 = Math.min(x0, gx); y0 = Math.min(y0, gy); x1 = Math.max(x1, gx); y1 = Math.max(y1, gy); if (EDIT.includes(r[x])) pos.push([gx, gy]); } });
  return { pos, crop: [x0 - 1, y0 - 1, x1 - x0 + 3, y1 - y0 + 3] };
}

export function cropOf(slot, base) { return AV[slot]?.[base]?.mask ? layout(slot, base).crop : null; }

export function designPic(d, { job, scale = 3, look } = {}) {
  if (d?.slot === 'furn') return d.px ? furnPicURL(d.base, d.pal, d.px, { scale: 2 }) : '';
  if (d?.px && FREE.has(d.slot)) {
    const fid = 'v' + (++seq);
    registerDesigns({ [fid]: { slot: d.slot, base: d.slot, pal: d.pal, px: d.px } });
    return avatarImage({ ...fixLook(look || {}, job), [d.slot + '_d']: fid }, { scale, crop: freeCrop(d.slot), job });
  }
  if (!d?.px || !AV[d.slot]?.[d.base]?.mask) return '';
  const id = 'v' + (++seq);
  registerDesigns({ [id]: { slot: d.slot, base: d.base, pal: d.pal, px: d.px, deco: d.deco || '' } });
  const l = { ...fixLook(look || {}, job), [d.slot]: d.base, [d.slot + '_d']: id };
  return avatarImage(l, { scale, crop: layout(d.slot, d.base).crop, job });
}

const ownedBases = (snap, slot) => Object.keys(AV[slot]).filter(k => AV[slot][k].mask && (AV.jobDefault[snap.job]?.[slot] === k || (snap.owned || []).includes(`${slot}:${k}`)));

function startPal(slot, base) {
  const p = AV[slot][base].pal, out = [];
  for (const c of [p.a, p.b, p.c, p.d, p.e, p.z, '#f4efe2', '#1a1a1f', '#c8382e', '#3f6fb5', '#f2c94c', '#5b9a4b']) if (c && /^#[0-9a-f]{6}$/i.test(c) && !out.includes(c.toLowerCase())) out.push(c.toLowerCase());
  return out.slice(0, 8);
}
const rgbOf = c => [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16));
function startCur(pal, a) {
  if (!a) return 0;
  const [r, g, b] = rgbOf(a.toLowerCase()), far = pal.findIndex(c => { const [x, y, z] = rgbOf(c); return Math.abs(x - r) + Math.abs(y - g) + Math.abs(z - b) > 150; });
  return far >= 0 ? far : Math.max(0, pal.findIndex(c => c !== a.toLowerCase()));
}

const palOf = s => (s || '').match(/[0-9a-f]{6}/gi)?.map(c => '#' + c.toLowerCase()) || [];
const edited = r => {
  const d = (r?.items || []).find(x => String(x.id) === String(r?.saved));
  if (d) registerDesigns({ [d.id]: { slot: d.slot, base: d.base, pal: d.pal, px: d.px, deco: d.deco } });
  invalidate('world_avatar_get');
};

export function openDesignEditor(snap, rules, done, { slot: s0, edit, from } = {}) {
  const src = edit || from;
  let slot = src?.slot || s0 || 'top';
  let base = src?.base || ownedBases(snap, slot)[0];
  if (!base) { slot = slot === 'top' ? 'bottom' : 'top'; base = ownedBases(snap, slot)[0]; }
  if (!base || !AV[slot]?.[base]) return toast('도안 바탕으로 쓸 옷이 없습니다.', 'error');
  const me = fixLook(snap.look, snap.job), max = rules?.colors || 8;
  let pal = startPal(slot, base), deco = [], cells = [], lay = null, pad = null, cur = 0, flip = false, frame = 0, title = '', timer = null, look = null;
  const reset = () => {
    lay = layout(slot, base); cells = Array(maskOf(slot, base).n).fill('.'); deco = (maskOf(slot, base).deco || []).map(() => ''); pal = startPal(slot, base); cur = startCur(pal, AV[slot][base].pal.a);
    if (src && src.slot === slot && src.base === base && src.px?.length === cells.length) {
      src.px.split('').forEach((c, i) => { cells[i] = c; });
      pal = palOf(src.pal).slice(0, max); if (!pal.length) pal = startPal(slot, base); cur = 0;
      deco = deco.map((_, j) => { const c = (src.deco || '').slice(j * 6, j * 6 + 6); return /^[0-9a-f]{6}$/i.test(c) ? '#' + c.toLowerCase() : ''; });
    }
  };
  reset();
  const first = edit ? JSON.stringify([cells.join(''), pal, deco]) : null;
  const palStr = () => pal.map(c => c.slice(1)).join('');
  const decoStr = () => deco.map(c => c ? c.slice(1) : '......').join('');
  const draft = () => ({ slot, base, pal: palStr(), px: cells.join(''), deco: decoStr() });
  const sync = () => { const id = 'e' + (++seq); registerDesigns({ [id]: draft() }); look = { ...me, [slot]: base, [slot + '_d']: id }; };
  const touched = () => edit ? JSON.stringify([cells.join(''), pal, deco]) !== first || ($('[name=t]', layer)?.value.trim() || '') !== (edit.t || '')
    : from ? true
    : cells.some(c => c !== '.') || deco.some(Boolean) || !!$('[name=t]', layer)?.value.trim();
  const confirmClose = async () => !touched() || ask(edit ? '고친 것을 담지 않고 닫을까요? 고친 칸은 사라집니다.' : '그리던 도안을 도안첩에 담지 않고 닫을까요? 칠한 칸은 사라집니다.', { title: '도안 닫기', ok: '닫기', cancel: '계속 그리기' });
  const layer = openLayer({ title: edit ? '옷 도안 고치기' : from ? '복사해 그리기' : '새 옷 도안', wide: true, confirmClose, body: `<div class="od-ed">
    <div class="od-left">
      <div class="seg od-slot"${edit ? ' hidden' : ''}>${['top', 'bottom'].map(k => `<button class="chip-btn" data-slot="${k}">${SLOT_NAME[k]}</button>`).join('')}</div>
      <div class="od-bases"${edit ? ' hidden' : ''}></div>
      <canvas class="od-canvas" aria-label="도안 칸"></canvas>
      <div class="dr-tools od-tools">${[['pen', '붓'], ['fill', '채우기'], ['erase', '지우개']].map(([k, l]) => `<button class="chip-btn" data-tool="${k}">${l}</button>`).join('')}<button class="chip-btn" data-undo>되돌리기</button><button class="chip-btn" data-clear>모두 지우기</button></div>
    </div>
    <div class="od-right">
      <div class="od-prev"><img class="od-anim" alt="걷는 모습"><div class="od-frames"></div><button class="chip-btn" data-flip>좌우 바꿔 보기</button>${wornBar(slot)}</div>
      <p class="od-h">내 색 <small class="muted">칸을 고르고 아래에서 색을 정합니다</small></p>
      <div class="od-pal"></div>
      <div class="dr-pal od-picks">${recentRowHtml(PAL, PAL_NAMES, esc)}<button class="chip-btn" data-own>${icon('palette', 14)} 직접 고르기</button></div>
      <div class="od-deco"></div>
      <label class="field"><span>도안 이름</span><input maxlength="${rules?.title_max || 12}" name="t" placeholder="비워 두어도 됩니다" value="${esc(edit?.t || '')}"></label>
      <p class="muted small">밝고 어두운 부분은 원래 옷의 명암을 따라 저절로 칠해집니다. ${edit ? (edit.woven ? '이미 지은 옷도 고친 모습으로 바뀝니다. 친구에게 보낸 사본은 그대로입니다.' : '고쳐도 하루 새 도안 수에 들지 않습니다.') : `${from ? '원래 도안은 그대로 두고 새 도안으로 담으며, 하루 새 도안 수와 도안첩 칸에 듭니다. ' : ''}저장한 도안은 「옷 짓기」로 지어야 입을 수 있습니다.`}</p>
      <div class="btn-row"><button class="btn primary" data-save>${icon('check', 16)} ${edit ? '고친 것 담기' : from ? '새 도안으로 담기' : '도안첩에 담기'}</button></div>
    </div></div>` });
  let cv = $('.od-canvas', layer), g = cv.getContext('2d');
  onWorn(layer, () => draw());
  const at = (x, y) => { const gx = x + lay.crop[0], gy = y + lay.crop[1]; return lay.pos.findIndex(([px, py]) => px === gx && py === gy); };
  const draw = () => {
    sync();
    const [cx, cy, cw, ch] = lay.crop, px = avatarPixels(wornLook(look, slot), 'stand', { front: slot }), sc = cv.width / cw;
    g.fillStyle = '#efe6d2'; g.fillRect(0, 0, cv.width, cv.height);
    for (let y = 0; y < ch; y++) for (let x = 0; x < cw; x++) {
      const v = px[(cy + y) * AW + cx + x];
      if (v) { g.fillStyle = v; g.fillRect(x * sc, y * sc, sc, sc); }
      if (at(x, y) < 0) { g.fillStyle = 'rgba(20,16,14,.45)'; g.fillRect(x * sc, y * sc, sc, sc); }
      else { g.strokeStyle = 'rgba(255,255,255,.18)'; g.strokeRect(x * sc + .5, y * sc + .5, sc - 1, sc - 1); }
    }
    paintPrev();
  };
  const paintPrev = () => {
    $('.od-frames', layer).innerHTML = ['stand', 'blink', 'walk'].map(f => `<img src="${avatarImage(wornLook(look, slot), { frame: f, scale: 2, job: snap.job })}" alt="">`).join('');
    anim();
  };
  const anim = () => { const img = $('.od-anim', layer); if (img) { img.src = avatarImage(wornLook(look, slot), { frame: ['walk', 'stand', 'walk2', 'stand'][frame % 4], scale: 4, job: snap.job }); img.style.transform = flip ? 'scaleX(-1)' : ''; } };
  timer = setInterval(() => { if (!layer.isConnected) return clearInterval(timer); frame++; anim(); }, 260);
  const paintPal = () => {
    $('.od-pal', layer).innerHTML = pal.map((c, i) => `<button class="od-sw${i === cur ? ' on' : ''}" data-slotc="${i}" style="--c:${c}" aria-label="색 ${i + 1}"><b>${i + 1}</b></button>`).join('') + (pal.length < max ? `<button class="chip-btn" data-addc>+ 색</button>` : '');
    $$('[data-slotc]', layer).forEach(b => b.onclick = () => { cur = +b.dataset.slotc; if (pad) pad.color = String(cur); paintPal(); });
    $('[data-addc]', layer)?.addEventListener('click', () => { pal.push('#f4efe2'); cur = pal.length - 1; if (pad) pad.color = String(cur); paintPal(); draw(); });
  };
  const paintDeco = () => {
    const ks = maskOf(slot, base).deco || [], bp = AV[slot][base].pal;
    $('.od-deco', layer).innerHTML = ks.length ? `<p class="od-h">장식 색 <small class="muted">비우면 원래 색</small></p><div class="od-decos">${ks.map((k, j) => `<span class="od-dk"><button class="od-sw sm" data-deco="${j}" style="--c:${deco[j] || bp[k]}" aria-label="${DECO_NAME[k] || k}"></button><small>${DECO_NAME[k] || k}</small>${deco[j] ? `<button class="chip-btn" data-deco0="${j}">원래대로</button>` : ''}</span>`).join('')}</div>` : '';
    $$('[data-deco]', layer).forEach(b => b.onclick = async () => { const j = +b.dataset.deco, c = await openColorPicker(deco[j] || bp[ks[j]], { title: '장식 색' }); if (c) { deco[j] = c.toLowerCase(); paintDeco(); draw(); } });
    $$('[data-deco0]', layer).forEach(b => b.onclick = () => { deco[+b.dataset.deco0] = ''; paintDeco(); draw(); });
  };
  const paintBases = () => {
    $$('[data-slot]', layer).forEach(b => b.classList.toggle('on', b.dataset.slot === slot));
    $('.od-bases', layer).innerHTML = ownedBases(snap, slot).map(k => `<button class="lk-opt${k === base ? ' on' : ''}" data-base="${esc(k)}" title="${esc(AV[slot][k].name)}"><img src="${avatarImage(wornLook({ ...me, [slot]: k, top_d: undefined, bottom_d: undefined }, slot), { scale: 2, crop: layout(slot, k).crop, job: snap.job })}" alt=""></button>`).join('') || '<p class="muted small">이 칸에 고를 옷이 없습니다.</p>';
    $$('[data-base]', layer).forEach(b => b.onclick = async () => { if (b.dataset.base === base) return; if (cells.some(c => c !== '.') && !(await ask('바탕 옷을 바꾸면 칠한 칸이 지워집니다. 바꿀까요?', { ok: '바꾸기' }))) return; base = b.dataset.base; build(); });
  };
  const build = () => {
    reset();
    const n = cv.cloneNode(); cv.replaceWith(n); cv = n; g = cv.getContext('2d');
    const sc = Math.max(10, Math.min(24, Math.floor(Math.min(innerWidth - 64, 420) / lay.crop[2])));
    pad = pixelPad(cv, { w: lay.crop[2], h: lay.crop[3], scale: sc, at, cells, draw, mx: x => AV.w - 1 - x - 2 * lay.crop[0] });
    pad.color = String(cur);
    $$('[data-tool]', layer).forEach(b => b.classList.toggle('on', b.dataset.tool === pad.tool));
    paintBases(); paintPal(); paintDeco();
  };
  $$('[data-slot]', layer).forEach(b => b.onclick = async () => {
    const k = b.dataset.slot; if (k === slot) return;
    const nb = ownedBases(snap, k)[0]; if (!nb) return toast(`${SLOT_NAME[k]}으로 고를 옷이 없습니다.`, 'error');
    if (cells.some(c => c !== '.') && !(await ask('바탕 옷을 바꾸면 칠한 칸이 지워집니다. 바꿀까요?', { ok: '바꾸기' }))) return;
    slot = k; base = nb; build();
  });
  $$('[data-tool]', layer).forEach(b => b.onclick = () => { pad.tool = b.dataset.tool; $$('[data-tool]', layer).forEach(x => x.classList.toggle('on', x === b)); });
  $('[data-undo]', layer).onclick = () => pad.undo();
  $('[data-clear]', layer).onclick = () => pad.clear();
  $('[data-flip]', layer).onclick = () => { flip = !flip; anim(); };
  $$('[data-pick]', layer).forEach(b => b.onclick = () => { pal[cur] = b.dataset.pick.toLowerCase(); paintPal(); draw(); });
  $('[data-own]', layer).onclick = async () => { const c = await openColorPicker(pal[cur], { title: `색 ${cur + 1}` }); if (c) { pal[cur] = c.toLowerCase(); pushRecent(pal[cur]); paintPal(); draw(); } };
  $('[data-save]', layer).onclick = e => guard(e.currentTarget, async () => {
    pushRecent(pal);
    if (!cells.some(c => c !== '.')) throw new Error('한 칸 이상 칠해 주세요.');
    const r = edit ? await act('world_outfit_design_edit', { p_id: Number(edit.id), p_title: $('[name=t]', layer).value.trim(), p_pal: palStr(), p_px: cells.join(''), p_deco: decoStr() })
      : await act('world_outfit_design_save', { p_slot: slot, p_base: base, p_title: $('[name=t]', layer).value.trim(), p_pal: palStr(), p_px: cells.join(''), p_deco: decoStr() });
    if (edit) edited(r);
    clearInterval(timer); layer.close(); done?.(r); return r;
  });
  build();
  return layer;
}

export function openFreeEditor(slot, snap, done, edit = null, from = null) {
  const rule = freeRule(slot), max = rule.colors, crop = freeCrop(slot), me = fixLook(snap.look, snap.job);
  const src = edit || from;
  const st = src?.px ? { pal: palOf(src.pal), px: src.px.split('') } : slot === 'face' ? faceStart(me) : hairStart(me);
  let pal = st.pal.length ? st.pal.slice(0, max) : ['#2a1c22'], cur = 0, pad = null, look = null, frame = 0, flip = false;
  const nF = slot === 'face' ? FB.w * FB.h : 0, two = nF && st.px.length === 2 * nF;
  const cells = two ? st.px.slice(0, nF) : st.px.slice();
  let other = two ? st.px.slice(nF) : null, eye = 0;
  const pxStr = () => !nF ? cells.join('') : eye ? other.join('') + cells.join('') : cells.join('') + (other ? other.join('') : '');
  const openCells = () => eye ? other : cells;
  const code = k => slot === 'face' ? String(k) : k.toString(32);
  const at = (x, y) => {
    const ax = x + crop[0] - 1, ay = y + crop[1] - 1;
    if (slot === 'face') { const i = ax - FB.x, j = ay - FB.y; return i >= 0 && j >= 0 && i < FB.w && j < FB.h ? j * FB.w + i : -1; }
    const i = ax - HB.x, j = ay - HB.y;
    return i >= 0 && j >= 0 && i < HB.w && j < HB.h ? j * HB.w + i : -1;
  };
  const palStr = () => pal.map(c => c.slice(1)).join('');
  const sync = () => { const id = 'e' + (++seq); registerDesigns({ [id]: { slot, base: slot, pal: palStr(), px: pxStr() } }); look = { ...me, [slot + '_d']: id }; };
  const first = pxStr() + palStr();
  const confirmClose = async () => (!from && pxStr() + palStr() === first) || ask(edit ? '고친 것을 담지 않고 닫을까요? 고친 칸은 사라집니다.' : '그리던 도안을 담지 않고 닫을까요? 칠한 칸은 사라집니다.', { title: '도안 닫기', ok: '닫기', cancel: '계속 그리기' });
  const note = (slot === 'face'
    ? '눈·입 자리만 칠합니다. 지운 칸에는 피부가 보입니다. 「감은 눈」을 그려 두면 그 모습으로 눈을 깜빡이고, 그리지 않으면 깜빡이지 않습니다.'
    : '얼굴 위에 칠한 칸은 눈·입보다 앞으로, 머리 밖으로 나간 칸은 몸 뒤로 그려집니다. 앞머리를 눈·입 칸까지 내려 그릴 수 있습니다.')
    + (from ? ' 원래 도안은 그대로 두고 새 도안으로 담습니다.' : '') + (edit ? ' 고쳐 담으면 바로 바뀝니다.' + (slot === 'hair' ? ' 고칠 때는 빈 도안 조각을 쓰지 않습니다.' : '') : slot === 'face' ? ' 담으면 바로 쓸 수 있습니다.' : ' 담으면 빈 도안 조각 한 장을 쓰고, 바로 쓸 수 있습니다.');
  const layer = openLayer({ title: (slot === 'face' ? '눈·입 ' : '머리 ') + (edit ? '고치기' : from ? '복사해 그리기' : '그리기'), wide: true, confirmClose, body: `<div class="od-ed">
    <div class="od-left">
      ${nF ? '<div class="dr-tools od-eye"><button class="chip-btn" data-eye="0">뜬 눈</button><button class="chip-btn" data-eye="1">감은 눈</button><button class="chip-btn" data-eyecopy hidden>뜬 눈 베껴 오기</button><button class="chip-btn" data-eyedrop hidden>감은 눈 없애기</button></div>' : ''}
      <canvas class="od-canvas" aria-label="도안 칸"></canvas>
      <div class="dr-tools od-tools">${[['pen', '붓'], ['fill', '채우기'], ['erase', '지우개']].map(([k, l]) => `<button class="chip-btn" data-tool="${k}">${l}</button>`).join('')}<button class="chip-btn" data-undo>되돌리기</button><button class="chip-btn" data-clear>모두 지우기</button></div>
    </div>
    <div class="od-right">
      <div class="od-prev"><img class="od-anim" alt="걷는 모습"><div class="od-frames"></div><button class="chip-btn" data-flip>좌우 바꿔 보기</button>${wornBar(slot)}</div>
      <p class="od-h">내 색 <small class="muted">${max}칸까지 · 칸을 고르고 아래에서 색을 정합니다</small></p>
      <div class="od-pal"></div>
      <div class="dr-pal od-picks">${recentRowHtml(PAL, PAL_NAMES, esc)}<button class="chip-btn" data-own>${icon('palette', 14)} 직접 고르기</button></div>
      <label class="field"><span>도안 이름</span><input maxlength="${GD.outfit?.title_max || 12}" name="t" placeholder="비워 두어도 됩니다" value="${esc(edit?.t || '')}"></label>
      <p class="muted small">${note}</p>
      <div class="btn-row"><button class="btn primary" data-save>${icon('check', 16)} ${edit ? '고친 것 담기' : from ? '새 도안으로 담기' : '도안첩에 담기'}</button></div>
    </div></div>` });
  const cv = $('.od-canvas', layer), g = cv.getContext('2d');
  onWorn(layer, () => draw());
  const anim = () => { const img = $('.od-anim', layer); if (img && look) { img.src = avatarImage(wornLook(look, slot), { frame: ['walk', 'stand', 'walk2', 'stand'][frame % 4], scale: 4, job: snap.job }); img.style.transform = flip ? 'scaleX(-1)' : ''; } };
  const draw = () => {
    sync();
    const [cx, cy, cw, ch] = crop, px = avatarPixels(wornLook(look, slot), eye ? 'blink' : 'stand', { front: slot }), sc = cv.width / cw;
    g.fillStyle = '#efe6d2'; g.fillRect(0, 0, cv.width, cv.height);
    for (let y = 0; y < ch; y++) for (let x = 0; x < cw; x++) {
      const v = px[(cy + y) * AW + cx + x];
      if (v) { g.fillStyle = v; g.fillRect(x * sc, y * sc, sc, sc); }
      if (at(x, y) < 0) { g.fillStyle = 'rgba(20,16,14,.45)'; g.fillRect(x * sc, y * sc, sc, sc); }
      else { g.strokeStyle = 'rgba(120,100,80,.25)'; g.strokeRect(x * sc + .5, y * sc + .5, sc - 1, sc - 1); }
    }
    $('.od-frames', layer).innerHTML = ['stand', 'blink', 'walk'].map(f => `<img src="${avatarImage(wornLook(look, slot), { frame: f, scale: 2, job: snap.job })}" alt="">`).join('');
    anim();
  };
  const timer = setInterval(() => { if (!layer.isConnected) return clearInterval(timer); frame++; anim(); }, 260);
  const paintPal = () => {
    $('.od-pal', layer).innerHTML = pal.map((c, i) => `<button class="od-sw${i === cur ? ' on' : ''}" data-slotc="${i}" style="--c:${c}" aria-label="색 ${i + 1}"><b>${i + 1}</b></button>`).join('') + (pal.length < max ? '<button class="chip-btn" data-addc>+ 색</button>' : '');
    $$('[data-slotc]', layer).forEach(b => b.onclick = () => { cur = +b.dataset.slotc; pad.color = code(cur); paintPal(); });
    $('[data-addc]', layer)?.addEventListener('click', () => { pal.push('#f4efe2'); cur = pal.length - 1; pad.color = code(cur); paintPal(); draw(); });
  };
  const sc = Math.max(slot === 'face' ? 14 : 8, Math.min(slot === 'face' ? 24 : 14, Math.floor(Math.min(innerWidth - 64, 420) / crop[2])));
  pad = pixelPad(cv, { w: crop[2], h: crop[3], scale: sc, at, cells, draw, mx: x => AV.w - 1 - x - 2 * (crop[0] - 1) });
  pad.color = code(cur);
  $$('[data-tool]', layer).forEach(b => { b.classList.toggle('on', b.dataset.tool === pad.tool); b.onclick = () => { pad.tool = b.dataset.tool; $$('[data-tool]', layer).forEach(x => x.classList.toggle('on', x === b)); }; });
  $('[data-undo]', layer).onclick = () => pad.undo();
  $('[data-clear]', layer).onclick = () => pad.clear();
  $('[data-flip]', layer).onclick = () => { flip = !flip; anim(); };
  $$('[data-pick]', layer).forEach(b => b.onclick = () => { pal[cur] = b.dataset.pick.toLowerCase(); paintPal(); draw(); });
  $('[data-own]', layer).onclick = async () => { const c = await openColorPicker(pal[cur], { title: `색 ${cur + 1}` }); if (c) { pal[cur] = c.toLowerCase(); pushRecent(pal[cur]); paintPal(); draw(); } };
  $('[data-save]', layer).onclick = e => guard(e.currentTarget, async () => {
    pushRecent(pal);
    if (!openCells().some(c => c !== '.')) throw new Error('한 칸 이상 칠해 주세요.');
    const tv = $('[name=t]', layer).value.trim();
    const r = edit ? await act('world_outfit_design_edit', { p_id: Number(edit.id), p_title: edit.t == null && !tv ? null : tv, p_pal: palStr(), p_px: pxStr(), p_deco: '' })
      : await act('world_outfit_design_save', { p_slot: slot, p_base: slot, p_title: tv, p_pal: palStr(), p_px: pxStr(), p_deco: '' });
    if (edit) edited(r);
    clearInterval(timer); layer.close(); done?.(r); return r;
  });
  const paintEye = () => {
    if (!nF) return;
    $$('[data-eye]', layer).forEach(b => b.classList.toggle('on', +b.dataset.eye === eye));
    $('[data-eyecopy]', layer).hidden = !eye; $('[data-eyedrop]', layer).hidden = !eye;
  };
  const toEye = k => {
    if (k === eye) return;
    if (k && !other) other = cells.slice();
    const keep = cells.slice(); cells.splice(0, cells.length, ...other); other = keep; eye = k;
    pad.forget(); paintEye(); draw();
  };
  if (nF) {
    $$('[data-eye]', layer).forEach(b => b.onclick = () => toEye(+b.dataset.eye));
    $('[data-eyecopy]', layer).onclick = () => { pad.save(); cells.splice(0, cells.length, ...other); draw(); };
    $('[data-eyedrop]', layer).onclick = async () => { if (!await ask('감은 눈 그림을 없앨까요? 없애면 눈을 깜빡이지 않습니다.', { title: '감은 눈 없애기', ok: '없애기', cancel: '그대로 두기' })) return; cells.splice(0, cells.length, ...other); other = null; eye = 0; pad.forget(); paintEye(); draw(); };
    paintEye();
  }
  paintPal();
  return layer;
}

export async function itemPic(id, it) {
  const job = store.character?.job_key;
  let look = defaultLook(job);
  try { const s = await load('world_avatar_get', undefined, { maxAge: 600000 }); if (s?.look) { registerDesigns(s.designs); look = fixLook(s.look, s.job); } } catch {}
  if (it?.equipment_traits?.hair_pattern) {
    const blank = 'b' + (++seq);
    registerDesigns({ [blank]: { slot: 'hair', base: 'hair', pal: 'ffffff', px: '.'.repeat(HB.w * HB.h) } });
    const px = avatarPixels({ ...look, hair_d: blank }), sc = 3, c = document.createElement('canvas'), g = c.getContext('2d');
    c.width = AW * sc; c.height = AH * sc;
    px.forEach((v, i) => { if (v) { g.fillStyle = v; g.fillRect(i % AW * sc, Math.floor(i / AW) * sc, sc, sc); } });
    for (let j = 0; j < HB.h; j++) for (let i = 0; i < HB.w; i++) {
      const x = HB.x + i + 1, y = HB.y + j + 1;
      g.fillStyle = (i + j) % 2 ? 'rgba(214,170,82,.38)' : 'rgba(214,170,82,.2)'; g.fillRect(x * sc, y * sc, sc, sc);
    }
    return `<img class="fpic-img" src="${c.toDataURL()}" alt="머리를 그리는 칸">`;
  }
  const [slot, key] = String(it?.equipment_traits?.look || '').split(':');
  if (!AV[slot]?.[key]) return '';
  const l = { ...look, [slot]: key };
  delete l[slot + '_d'];
  return `<span class="worn-pic">${wornImg(l, slot, { scale: 3, job })}${wornBar(slot)}</span>`;
}

function recipeLine(slot, rules, st) {
  const r = knownRecipes().find(x => x.id === rules?.weave?.[slot]);
  if (!r) return { html: '<p class="muted small">옷 짓는 재료를 불러오지 못했습니다. 가방을 한 번 연 뒤 다시 보세요.</p>', why: '' };
  const inv = store.character?.inventory || {}, stored = new Map((st?.can_move ? st.items || [] : []).map(i => [i.item_id, Number(i.qty) || 0]));
  const has = k => hqCount(inv, k);
  const box = k => hqCount(Object.fromEntries(stored), k);
  const lack = Object.entries(r.ingredients || {}).some(([k, n]) => has(k) + box(k) < n), lv = Number(store.character?.level) || 0;
  const why = r.minimum_level > lv ? `Lv.${r.minimum_level}부터 지을 수 있습니다.` : lack ? '재료가 모자랍니다.' : '';
  const html = `<p class="small od-mats">재료 ${Object.entries(r.ingredients || {}).map(([k, n]) => { const ok = has(k) + box(k) >= n; return `<span class="${ok ? 'ok' : 'bad'}">${esc(nameOf(k))} ${n}개 (가방 ${has(k)}${box(k) ? ` · 창고 ${box(k)}` : ''})</span>`; }).join(' · ')}${r.minimum_level > 1 ? ` · Lv.${r.minimum_level}부터` : ''}</p>`;
  return { html, why };
}

export async function designBook(box, snap, { onWear, onDel } = {}, data = null) {
  if (!data) box.innerHTML = '<p class="muted small">불러오는 중…</p>';
  let r, st;
  try { [r, st] = await Promise.all([data || load('world_outfit_design_list', undefined, { maxAge: 60000 }), load('world_storage_snapshot', undefined, { maxAge: 300000 }).catch(() => null)]); }
  catch (e) { box.innerHTML = errorBox(e.message); return; }
  const rules = r.rules || {}, items = (r.items || []).filter(d => d.slot !== 'furn'), trash = (r.trash || []).filter(d => d.slot !== 'furn');
  const clothes = items.filter(d => !FREE.has(d.slot)), faces = items.filter(d => d.slot === 'face'), hairs = items.filter(d => d.slot === 'hair');
  const gm = isGM(store.user?.id), full = !gm && r.kept >= rules.keep, dayFull = !gm && r.made_today >= rules.per_day;
  const faceRule = rules.face || freeRule('face'), hairRule = rules.hair || freeRule('hair'), hairItems = Number(r.hair_items) || 0;
  const faceFull = !gm && (r.faces || 0) >= faceRule.keep, hairFull = !gm && (r.hairs || 0) >= hairRule.keep;
  const woven = new Set((snap.owned || []).filter(k => /:@\d+$/.test(k)).map(k => k.split('@')[1]));
  const wornNow = d => FREE.has(d.slot) && String(snap.look?.[d.slot + '_d'] ?? '') === String(d.id);
  const copyOff = d => d.slot === 'face' ? faceFull : d.slot === 'hair' ? hairFull || hairItems < 1 : full || dayFull;
  const card = d => {
    const free = FREE.has(d.slot);
    const wear = free ? (onWear ? `<button class="btn small primary" data-wear="${d.id}">${wornNow(d) ? '쓰는 중' : '쓰기'}</button>` : '')
      : d.woven ? (woven.has(String(d.id)) && onWear ? `<button class="btn small primary" data-wear="${d.id}">입기</button>` : '') : `<button class="btn small primary" data-weave="${d.id}" data-here="옷 짓기">${icon('palette', 14)} 옷 짓기</button>`;
    const give = d.slot === 'face' ? '' : d.mine ? `<button class="btn small" data-give="${d.id}">보내기</button>` : '';
    return `<li class="od-card" data-id="${d.id}">${d.mine || d.slot === 'face' ? '' : reportFlag(`data-report="${d.id}"`, '도안 제보')}
      <img class="od-pic" src="${designPic(d, { job: snap.job, look: snap.look })}" alt="">
      <div class="od-meta"><b>${esc(d.t || '이름 없는 도안')}</b><small class="muted">${SLOT_NAME[d.slot]}${free ? '' : ` · ${esc(AV[d.slot][d.base]?.name || '')}`}</small>
        <small class="muted">${d.mine ? '내가 그림' : `${esc(d.a)} 그림${d.gift ? ` · ${esc(d.gift)}님이 보냄` : ''}`}</small>
        ${!free && d.woven ? '<span class="chip ok">옷장에 있음</span>' : ''}</div>
      <div class="od-acts">${wear}${d.mine ? `<button class="btn small" data-edit="${d.id}">고치기</button><button class="btn small" data-copy="${d.id}" ${copyOff(d) ? 'disabled' : ''} title="이 도안을 바탕으로 새 도안을 그립니다">복사</button>` : ''}${give}<button class="btn small ghost" data-del="${d.id}">지우기</button></div></li>`;
  };
  const list = (arr, empty) => arr.length ? `<ul class="od-list">${arr.map(card).join('')}</ul>` : `<p class="muted small">${empty}</p>`;
  box.innerHTML = `<div class="od-book">
    <h4 class="sub-h small">옷 도안</h4>
    <div class="od-head"><span class="chip">오늘 새 도안 ${r.made_today}/${rules.per_day}</span><span class="chip">도안첩 ${r.kept}/${rules.keep}</span><span class="chip">오늘 보낸 도안 ${r.given_today}/${rules.give_day}</span>
      <button class="btn small primary" data-new ${full || dayFull ? 'disabled' : ''}>${icon('plus', 14)} 새 도안</button></div>
    ${full ? '<p class="muted small">도안첩이 가득 찼습니다. 안 쓰는 도안을 지우면 새로 그릴 수 있습니다.</p>' : dayFull ? '<p class="muted small">오늘은 새 도안을 다 그렸습니다. 내일 다시 그릴 수 있습니다.</p>' : ''}
    ${list(clothes, '아직 옷 도안이 없습니다. 옷장에 있는 옷을 바탕으로 무늬를 직접 칠해 보세요.')}
    <h4 class="sub-h small">눈·입 도안</h4>
    <div class="od-head"><span class="chip">${r.faces || 0}/${faceRule.keep}장</span>
      <button class="btn small primary" data-newf="face" ${faceFull ? 'disabled' : ''}>${icon('plus', 14)} 눈·입 그리기</button></div>
    ${list(faces, '눈과 입을 직접 그려 담으면 바로 쓸 수 있습니다.')}
    <h4 class="sub-h small">머리 도안</h4>
    <div class="od-head"><span class="chip">${r.hairs || 0}/${hairRule.keep}장</span><span class="chip">빈 도안 조각 ${hairItems}장</span>
      <button class="btn small primary" data-newf="hair" ${hairFull || hairItems < 1 ? 'disabled' : ''}>${icon('plus', 14)} 머리 그리기</button></div>
    ${hairItems < 1 ? '<p class="muted small">머리를 그리려면 「빈 도안 조각」이 있어야 합니다. 비장고에서 나오고, 거래소에서 사고팔 수 있습니다.</p>' : ''}
    ${list(hairs, '아직 그린 머리가 없습니다.')}
    ${trash.length ? `<details class="fold od-trash"><summary>지운 도안 ${trash.length}</summary><ul class="od-list">${trash.map(d => `<li class="od-card"><img class="od-pic" src="${designPic(d, { job: snap.job, look: snap.look })}" alt=""><div class="od-meta"><b>${esc(d.t || '이름 없는 도안')}</b><small class="muted">${SLOT_NAME[d.slot]}</small></div><div class="od-acts"><button class="btn small" data-restore="${d.id}">되살리기</button></div></li>`).join('')}</ul></details>` : ''}
  </div>`;
  const again = (res, x) => {
    let next = Array.isArray(res?.items) ? res : null;
    if (!next && x?.woven != null) next = { ...r, items: (r.items || []).map(v => String(v.id) === String(x.woven) ? { ...v, woven: true } : v) };
    if (!next && x?.gave) next = { ...r, given_today: (Number(r.given_today) || 0) + 1 };
    if (!next && x?.hide != null) next = { ...r, items: (r.items || []).filter(v => String(v.id) !== String(x.hide)) };
    return designBook(box, snap, { onWear, onDel }, next);
  };
  const find = id => items.find(x => String(x.id) === String(id));
  $('[data-new]', box).onclick = () => openDesignEditor(snap, rules, again);
  $$('[data-newf]', box).forEach(b => b.onclick = () => openFreeEditor(b.dataset.newf, snap, res => { if (onWear && res?.saved) onWear(b.dataset.newf, null, res.saved); else again(res); }));
  $$('[data-edit]', box).forEach(b => b.onclick = () => {
    const d = find(b.dataset.edit); if (!d) return;
    const back = res => { if (onWear && res?.saved && FREE.has(d.slot)) onWear(d.slot, null, d.id); else again(res); };
    if (FREE.has(d.slot)) openFreeEditor(d.slot, snap, back, d); else openDesignEditor(snap, rules, back, { edit: d });
  });
  $$('[data-copy]', box).forEach(b => b.onclick = () => {
    const d = find(b.dataset.copy); if (!d) return;
    if (FREE.has(d.slot)) openFreeEditor(d.slot, snap, res => { if (onWear && res?.saved) onWear(d.slot, null, res.saved); else again(res); }, null, d);
    else openDesignEditor(snap, rules, again, { from: d });
  });
  $$('[data-wear]', box).forEach(b => b.onclick = () => { const d = find(b.dataset.wear); if (d) onWear(d.slot, FREE.has(d.slot) ? null : d.base, d.id); });
  $$('[data-weave]', box).forEach(b => b.onclick = async () => {
    const d = find(b.dataset.weave); if (!d) return;
    const rl = recipeLine(d.slot, rules, st);
    const l = openLayer({ title: '옷 짓기', body: `<div class="od-weave"><img class="od-pic" src="${designPic(d, { job: snap.job, look: snap.look })}" alt="">
      <p>${esc(d.t || '이 도안')}으로 ${SLOT_NAME[d.slot]}을 지어 옷장에 넣습니다. 도안은 도안첩에 그대로 남습니다.</p>${rl.html}
      <div class="btn-row"><button class="btn primary" data-go data-here="옷 짓기" ${rl.why ? 'disabled' : ''}>짓기</button>${rl.why ? `<small class="od-why bad">${esc(rl.why)}</small>` : ''}</div></div>` });
    $('[data-go]', l).onclick = e => guard(e.currentTarget, async () => { const res = await act('world_outfit_design_weave', { p_id: d.id }); l.close(); if (res?.look && Array.isArray(snap.owned) && !snap.owned.includes(res.look)) snap.owned.push(res.look); again(res, { woven: d.id }); return res; });
  });
  $$('[data-give]', box).forEach(b => b.onclick = () => { const d = find(b.dataset.give); if (d) openDesignGive(d, designPic(d, { job: snap.job, look: snap.look }), d.slot === 'hair' ? '받은 사람이 바로 쓸 수 있고' : '받은 사람이 옷을 지어 입을 수 있고', r, res => again(res, { gave: true })); });
  $$('[data-del]', box).forEach(b => b.onclick = async () => {
    const d = find(b.dataset.del); if (!d) return;
    const tail = FREE.has(d.slot) ? `쓰던 ${SLOT_NAME[d.slot]}이라면 처음 고른 모양으로 돌아가고, 「지운 도안」에서 되살릴 수 있습니다.${d.slot === 'face' ? ' 새 눈·입을 그리면 가장 먼저 지운 눈·입 자리에 덮어 담깁니다.' : ''}` : '이미 지은 옷은 그대로 입을 수 있고, 「지운 도안」에서 되살릴 수 있습니다. 오늘 그린 장수는 돌아오지 않습니다.';
    if (!(await ask(`도안 「${d.t || '이름 없는 도안'}」을(를) 지울까요? ${tail}`, { title: '도안 지우기', ok: '지우기' }))) return;
    guard(b, async () => { const res = await act('world_outfit_design_delete', { p_id: d.id }); onDel?.(d); again(res); return res; });
  });
  $$('[data-restore]', box).forEach(b => b.onclick = () => guard(b, async () => { const res = await act('world_outfit_design_restore', { p_id: Number(b.dataset.restore) }); again(res); return res; }));
  $$('[data-report]', box).forEach(b => b.onclick = () => openDesignReport(Number(b.dataset.report), () => again(null, { hide: b.dataset.report })));
}

export async function openDesignGive(d, pic, how, r, done) {
  let fr; try { fr = await load('world_friend_overview'); } catch (e) { return toast(e.message, 'error'); }
  const friends = (fr?.friends || []).filter(f => !f.is_dead), rules = r.rules || {};
  if (!friends.length) return toast('도안은 친구에게만 보낼 수 있습니다. 먼저 친구를 맺으세요.', 'error');
  const l = openLayer({ title: '도안 보내기', body: `<div class="od-weave"><img class="od-pic" src="${pic}" alt="">
    <label class="field"><span>받는 사람 (친구)</span><select name="to">${friends.map(f => `<option value="${esc(f.owner_id)}">${esc(f.character_name)} · Lv.${f.level}</option>`).join('')}</select></label>
    <p class="muted small">사본을 보냅니다. ${how}, 받은 사본은 다시 넘길 수 없습니다. 오늘 ${r.given_today}/${rules.give_day}번 보냈습니다.</p>
    <div class="btn-row"><button class="btn primary" data-send>보내기</button></div></div>` });
  $('[data-send]', l).onclick = e => guard(e.currentTarget, async () => { const res = await act('world_outfit_design_give', { p_id: d.id, p_target: $('select', l).value }); l.close(); done?.(res); return res; });
}

export function openDesignReport(id, done) {
  const l = openLayer({ title: '도안 제보', body: `<div class="od-weave"><p class="small">이 도안이 부적절하면 운영진에게 알립니다. 제보한 도안은 내 화면에서 숨겨집니다.</p>
    <label class="field"><span>까닭 (200자까지)</span><textarea name="why" rows="3" maxlength="200"></textarea></label>
    <div class="btn-row"><button class="btn danger" data-rep>제보하기</button></div></div>` });
  $('[data-rep]', l).onclick = e => guard(e.currentTarget, async () => { const res = await act('world_outfit_design_report', { p_id: id, p_reason: $('textarea', l).value.trim() }); l.close(); done?.(); return res; });
}

export function wornDesigns(look, designs) {
  return ['top', 'bottom', 'face', 'hair'].map(s => ({ slot: s, id: Number(look?.[`${s}_d`]) })).filter(x => x.id && designs?.[x.id]).map(x => ({ ...x, name: SLOT_NAME[x.slot] }));
}

export const fmtDesign = d => `${SLOT_NAME[d.slot] || ''}${FREE.has(d.slot) ? '' : ` · ${esc(AV[d.slot]?.[d.base]?.name || '')}`}${d.copies != null ? ` · 사본 ${fmt.num(d.copies)}장` : ''}`;
