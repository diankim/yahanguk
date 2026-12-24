import { esc } from './core.js';

let tipEl = null, tipTimer = 0, tipAt = null;
function showTip(t, text = t.dataset.tip) {
  if (!tipEl) { tipEl = document.createElement('div'); tipEl.className = 'fx-tip'; tipEl.setAttribute('role', 'tooltip'); document.body.appendChild(tipEl); }
  tipEl.textContent = text; tipEl.hidden = false; tipAt = t;
  const r = t.getBoundingClientRect(), w = tipEl.offsetWidth, h = tipEl.offsetHeight;
  const x = Math.max(8, Math.min(window.innerWidth - w - 8, r.left + r.width / 2 - w / 2));
  const y = r.top - h - 6 >= 8 ? r.top - h - 6 : r.bottom + 6;
  tipEl.style.left = `${x}px`; tipEl.style.top = `${y}px`;
}
export function hideTip() { clearTimeout(tipTimer); if (tipEl) tipEl.hidden = true; }
export function bindTips(root) {
  if (!root || root.dataset.tips) return; root.dataset.tips = '1';
  root.addEventListener('mouseout', e => { if (touch) return; const t = e.target.closest?.('[data-tip]'); if (t && !t.contains(e.relatedTarget)) hideTip(); });
  const hold = (t, text = t.dataset.tip) => { showTip(t, text); clearTimeout(tipTimer); tipTimer = setTimeout(hideTip, Math.min(7000, 1800 + (text || '').length * 25)); };
  const pressed = el => { const t = el.closest?.('[data-tip]'); if (t) return [t, t.dataset.tip]; const h = el.closest?.('[title]') || el.closest?.('[data-info], [data-eqinfo], li')?.querySelector('[title]'); return h && h.title.trim() ? [h, h.title] : null; };
  let touch = false, press = 0, sx = 0, sy = 0, held = null;
  root.addEventListener('pointerdown', e => {
    touch = e.pointerType === 'touch'; clearTimeout(press); held = null;
    const hit = touch && pressed(e.target); if (!hit) return;
    sx = e.clientX; sy = e.clientY; press = setTimeout(() => { let h = hit; if (!h[0].isConnected) { const at = document.elementFromPoint(sx, sy); h = at && pressed(at); if (!h) return; } held = h[0]; hold(...h); }, 450);
  }, true);
  root.addEventListener('mouseover', e => { if (touch) return; const t = e.target.closest?.('[data-tip]'); if (t && root.contains(t)) showTip(t); });
  root.addEventListener('pointermove', e => {
    if (press && Math.hypot(e.clientX - sx, e.clientY - sy) > 10) clearTimeout(press);
    if (e.pointerType !== 'touch' && tipEl && !tipEl.hidden && tipAt) { const r = tipAt.isConnected ? tipAt.getBoundingClientRect() : null; if (!r || e.clientX < r.left - 2 || e.clientX > r.right + 2 || e.clientY < r.top - 2 || e.clientY > r.bottom + 2) hideTip(); }
  }, true);
  ['pointerup', 'pointercancel'].forEach(k => root.addEventListener(k, () => clearTimeout(press), true));
  root.addEventListener('contextmenu', e => { if (!touch) return; const h = held ? null : pressed(e.target); if (!held && !h) return; e.preventDefault(); if (h) { clearTimeout(press); held = h[0]; hold(...h); } }, true);
  root.addEventListener('click', e => {
    if (touch && held) { e.stopPropagation(); e.preventDefault(); held = null; return; }
    const t = e.target.closest?.('[data-tip]'); if (!t) return;
    if (touch && !t.matches('.help-q, .wr-tq, [data-tip-tap]')) return;
    if (!t.matches('button, input, select, summary, label')) { e.stopPropagation(); e.preventDefault(); }
    hold(t);
  }, true);
  window.addEventListener('scroll', e => { if (!tipEl || tipEl.hidden) return; const g = e.target; if (g === document || g === document.documentElement || g === document.scrollingElement || (g.contains && tipAt && g.contains(tipAt))) hideTip(); }, { passive: true, capture: true });
}
export const helpQ = (text, label = '안내') => `<i class="help-q" role="img" tabindex="0" aria-label="${esc(label)}" data-tip="${esc(text)}">?</i>`;
if (typeof document !== 'undefined' && document.body) bindTips(document.body);
else if (typeof document !== 'undefined') document.addEventListener('DOMContentLoaded', () => bindTips(document.body), { once: true });
export const helpLine = (text, label = '안내', lead = '') => `<p class="muted small help-line">${lead || esc(label)}${helpQ(String(text).replace(/<[^>]+>/g, '').replace(/\s+/g, ' ').trim(), label)}</p>`;
