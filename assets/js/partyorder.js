import { PARTY_ORDER } from './rules.js';

const KEY = 'yh-party-order';
export function partyOrderSaved() {
  try { const a = JSON.parse(localStorage.getItem(KEY) || 'null'); return Array.isArray(a) ? a : null; } catch { return null; }
}
export function partyOrder() {
  const a = partyOrderSaved();
  if (!a) return PARTY_ORDER.slice();
  const out = [...new Set(a.filter(j => PARTY_ORDER.includes(j)))];
  PARTY_ORDER.forEach(j => { if (!out.includes(j)) out.splice(Math.min(PARTY_ORDER.indexOf(j), out.length), 0, j); });
  return out;
}
export function setPartyOrder(a, save = true) {
  const list = Array.isArray(a) ? a.filter(j => PARTY_ORDER.includes(j)) : null;
  try { if (!list || list.join() === PARTY_ORDER.join()) localStorage.removeItem(KEY); else localStorage.setItem(KEY, JSON.stringify(list)); } catch {}
  if (save) window.dispatchEvent(new Event('yh-prefs-changed'));
}

const MKEY = 'yh-party-members';
export function memberOrder() {
  try { const a = JSON.parse(localStorage.getItem(MKEY) || 'null'); return Array.isArray(a) ? a.filter(x => typeof x === 'string') : []; } catch { return []; }
}
export function setMemberOrder(ids, drop = []) {
  const now = [...new Set((ids || []).filter(x => typeof x === 'string' && x))];
  const out = [...now, ...memberOrder().filter(x => !now.includes(x) && !drop.includes(x))].slice(0, 80);
  try { localStorage.setItem(MKEY, JSON.stringify(out)); } catch {}
  window.dispatchEvent(new Event('yh-member-order'));
}
