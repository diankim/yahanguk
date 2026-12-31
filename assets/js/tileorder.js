import { FIELD_TILES } from './rules.js';

const KEY = 'yh-field-tiles', IDS = FIELD_TILES.map(t => t[0]);
export function tileOrderSaved() {
  try { const a = JSON.parse(localStorage.getItem(KEY) || 'null'); return Array.isArray(a) ? a : null; } catch { return null; }
}
export function tileOrder() {
  const out = [...new Set((tileOrderSaved() || []).filter(k => IDS.includes(k)))];
  IDS.forEach(k => { if (!out.includes(k)) out.push(k); });
  return out;
}
export function setTileOrder(a, save = true) {
  const list = Array.isArray(a) ? a.filter(k => IDS.includes(k)) : null;
  try { if (!list || list.join() === IDS.join()) localStorage.removeItem(KEY); else localStorage.setItem(KEY, JSON.stringify(list)); } catch {}
  if (save) window.dispatchEvent(new Event('yh-prefs-changed'));
}
export const tileStyle = k => { const i = tileOrder().indexOf(k); return i < 0 ? '' : ` style="order:${i - 10}"`; };
