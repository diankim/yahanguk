export function pixelPad(canvas, { w, h, scale, at, cells, draw, onChange, nb, mx }) {
  const undo = [];
  const pad = { tool: 'pen', color: '0', cells, mirror: false };
  const mirX = mx || (x => w - 1 - x);
  let down = false, last = null;
  canvas.width = w * scale; canvas.height = h * scale;
  canvas.style.touchAction = 'none';
  const xyOf = e => { const r = canvas.getBoundingClientRect(); return [Math.floor((e.clientX - r.left) / r.width * w), Math.floor((e.clientY - r.top) / r.height * h)]; };
  const atXY = ([x, y]) => x >= 0 && y >= 0 && x < w && y < h ? at(x, y) : -1;
  const cellAt = e => atXY(xyOf(e));
  const near = k => {
    if (nb) return nb(k);
    const out = [];
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (at(x, y) === k) [[1, 0], [-1, 0], [0, 1], [0, -1]].forEach(([dx, dy]) => { const j = at(x + dx, y + dy); if (j >= 0) out.push(j); });
    return out;
  };
  const fill = (k, v) => {
    const from = cells[k];
    if (from === v) return;
    const seen = new Set([k]), todo = [k];
    while (todo.length) { const j = todo.pop(); cells[j] = v; for (const n of near(j)) if (!seen.has(n) && cells[n] === from) { seen.add(n); todo.push(n); } }
  };
  const paint = k => {
    if (k < 0) return false;
    const v = pad.tool === 'erase' ? '.' : pad.color;
    if (pad.tool === 'fill') { fill(k, v); return true; }
    if (cells[k] === v) return false;
    cells[k] = v; return true;
  };
  const paintXY = xy => { let hit = paint(atXY(xy)); if (pad.mirror) { const m = [mirX(xy[0]), xy[1]]; if (m[0] !== xy[0] && paint(atXY(m))) hit = true; } return hit; };
  const changed = () => { draw(); onChange?.(); };
  pad.render = draw;
  pad.view = padView(canvas, { onMirror: on => { pad.mirror = on; }, onMulti: () => { if (down) { down = false; last = null; pad.undo(); } } });
  pad.mirror = mirrorOn;
  pad.save = () => { undo.push(cells.join('')); if (undo.length > 40) undo.shift(); };
  pad.undo = () => { const u = undo.pop(); if (u == null) return false; u.split('').forEach((c, i) => { cells[i] = c; }); changed(); return true; };
  pad.clear = () => { pad.save(); cells.fill('.'); changed(); };
  pad.canUndo = () => undo.length > 0;
  pad.forget = () => { undo.length = 0; };
  canvas.addEventListener('pointerdown', e => {
    const k = cellAt(e); if (k < 0) return;
    e.preventDefault(); down = true; canvas.setPointerCapture?.(e.pointerId);
    pad.save(); if (paintXY(xyOf(e))) changed();
    last = xyOf(e);
    if (pad.tool === 'fill') down = false;
  });
  canvas.addEventListener('pointermove', e => {
    if (!down) return;
    const to = xyOf(e), from = last || to, n = Math.max(Math.abs(to[0] - from[0]), Math.abs(to[1] - from[1]));
    let hit = false;
    for (let i = 1; i <= n || (i === 1 && n === 0); i++) { const t = n ? i / n : 1; if (paintXY([Math.round(from[0] + (to[0] - from[0]) * t), Math.round(from[1] + (to[1] - from[1]) * t)])) hit = true; }
    last = to;
    if (hit) changed();
  });
  const up = () => { down = false; last = null; };
  canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up); canvas.addEventListener('pointerleave', up);
  draw();
  return pad;
}
let mirrorOn = false;
export const isMirror = () => mirrorOn;
const SVG = (d) => `<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
const PV_ICON = {
  mirror: SVG('<path d="M12 3v18" stroke-dasharray="2 3"/><path d="M9 7 4 12l5 5z"/><path d="M15 7l5 5-5 5z"/>'),
  out: SVG('<circle cx="10.5" cy="10.5" r="6.5"/><path d="m20 20-4.6-4.6M7.5 10.5h6"/>'),
  in: SVG('<circle cx="10.5" cy="10.5" r="6.5"/><path d="m20 20-4.6-4.6M7.5 10.5h6M10.5 7.5v6"/>')
};
const Z_MIN = 1, Z_MAX = 6;
export function padView(canvas, opts = {}) {
  let frame = canvas.closest('.pp-frame');
  if (frame?._pv) { const v = frame._pv; v.opts = opts; v.canvas = canvas; v.apply(); return v; }
  frame = document.createElement('div'); frame.className = 'pp-frame';
  const box = document.createElement('div'); box.className = 'pp-scroll';
  canvas.replaceWith(frame); box.appendChild(canvas); frame.appendChild(box);
  const ctl = document.createElement('div'); ctl.className = 'pp-ctl';
  ctl.innerHTML = `${opts.mirror === false ? '' : `<button type="button" data-pv="mirror" title="좌우 대칭 — 한쪽을 칠하면 반대쪽도 똑같이" aria-label="좌우 대칭">${PV_ICON.mirror}</button>`}<button type="button" data-pv="out" title="축소" aria-label="축소">${PV_ICON.out}</button><button type="button" data-pv="in" title="확대 (두 손가락·Ctrl+휠도 됩니다)" aria-label="확대">${PV_ICON.in}</button>`;
  frame.insertBefore(ctl, box);
  const v = { opts, canvas, z: 1, base: null };
  frame._pv = v;
  const paintCtl = () => {
    ctl.querySelector('[data-pv=mirror]')?.classList.toggle('on', mirrorOn);
    ctl.querySelector('[data-pv=out]').disabled = v.z <= Z_MIN + 0.01;
    ctl.querySelector('[data-pv=in]').disabled = v.z >= Z_MAX - 0.01;
  };
  v.apply = () => {
    const c = v.canvas;
    if (v.z <= Z_MIN + 0.01) { v.z = 1; c.style.width = ''; c.style.maxWidth = ''; box.style.width = ''; box.style.height = ''; v.base = null; }
    else {
      if (!v.base) { c.style.width = ''; c.style.maxWidth = ''; v.base = [c.offsetWidth, c.offsetHeight]; }
      box.style.width = v.base[0] + 'px'; box.style.height = v.base[1] + 'px';
      c.style.maxWidth = 'none'; c.style.width = Math.round(v.base[0] * v.z) + 'px';
    }
    paintCtl();
  };
  const zoomTo = (z, cx, cy) => {
    z = Math.max(Z_MIN, Math.min(Z_MAX, z));
    const r = box.getBoundingClientRect();
    const px = cx == null ? r.width / 2 : cx - r.left, py = cy == null ? r.height / 2 : cy - r.top;
    const fx = (box.scrollLeft + px) / (v.canvas.offsetWidth || 1), fy = (box.scrollTop + py) / (v.canvas.offsetHeight || 1);
    v.z = z; v.apply();
    box.scrollLeft = fx * v.canvas.offsetWidth - px; box.scrollTop = fy * v.canvas.offsetHeight - py;
  };
  v.zoomTo = zoomTo;
  ctl.addEventListener('click', e => {
    const b = e.target.closest('[data-pv]'); if (!b) return;
    const k = b.dataset.pv;
    if (k === 'mirror') { mirrorOn = !mirrorOn; paintCtl(); v.opts.onMirror?.(mirrorOn); return; }
    const steps = [1, 1.5, 2, 3, 4, 6];
    const next = k === 'in' ? steps.find(s => s > v.z + 0.01) || Z_MAX : [...steps].reverse().find(s => s < v.z - 0.01) || Z_MIN;
    zoomTo(next);
  });
  const pts = new Map(); let pinch = null;
  const mid = () => { const a = [...pts.values()]; return [(a[0][0] + a[1][0]) / 2, (a[0][1] + a[1][1]) / 2, Math.hypot(a[0][0] - a[1][0], a[0][1] - a[1][1])]; };
  box.addEventListener('pointerdown', e => {
    if (e.pointerType !== 'touch') return;
    pts.set(e.pointerId, [e.clientX, e.clientY]);
    if (pts.size === 2) { v.opts.onMulti?.(); const [x, y, d] = mid(); pinch = { x, y, d, z: v.z }; }
    if (pts.size >= 2) { e.stopPropagation(); e.preventDefault(); }
  }, true);
  box.addEventListener('pointermove', e => {
    if (!pts.has(e.pointerId)) return;
    pts.set(e.pointerId, [e.clientX, e.clientY]);
    if (!pinch || pts.size < 2) return;
    e.stopPropagation(); e.preventDefault();
    const [x, y, d] = mid();
    if (pinch.d > 0) zoomTo(pinch.z * d / pinch.d, x, y);
    box.scrollLeft -= x - pinch.x; box.scrollTop -= y - pinch.y;
    pinch.x = x; pinch.y = y;
  }, true);
  const lift = e => { if (!pts.delete(e.pointerId)) return; if (pinch) { e.stopPropagation(); if (pts.size < 2) pinch = pts.size ? { ...pinch, d: 0 } : null; } };
  ['pointerup', 'pointercancel'].forEach(t => box.addEventListener(t, lift, true));
  box.addEventListener('wheel', e => { if (!e.ctrlKey) return; e.preventDefault(); zoomTo(v.z * (e.deltaY < 0 ? 1.15 : 1 / 1.15), e.clientX, e.clientY); }, { passive: false });
  paintCtl();
  return v;
}
const RECENT_KEY = 'yh-recent-colors', RECENT_N = 24;
const hexOk = c => /^#[0-9a-f]{6}$/.test(c);
export function recentColors() { try { const v = JSON.parse(localStorage.getItem(RECENT_KEY) || '[]'); return Array.isArray(v) ? v.filter(hexOk) : []; } catch { return []; } }
export function pushRecent(cs) {
  const add = (Array.isArray(cs) ? cs : [cs]).map(c => String(c || '').toLowerCase()).filter(hexOk);
  if (!add.length) return;
  const out = [...new Set([...add, ...recentColors()])].slice(0, RECENT_N);
  try { localStorage.setItem(RECENT_KEY, JSON.stringify(out)); } catch {}
}
export function recentRowHtml(pal, names, esc) {
  const mine = recentColors(), rest = pal.map((c, i) => [c.toLowerCase(), names[i]]).filter(([c]) => !mine.includes(c));
  const row = [...mine.map(c => [c, '최근 쓴 색']), ...rest].slice(0, RECENT_N);
  return row.map(([c, n]) => `<button class="dr-sw" data-pick="${c}" style="--c:${c}" title="${esc(n)}" aria-label="${esc(n)}"></button>`).join('');
}
