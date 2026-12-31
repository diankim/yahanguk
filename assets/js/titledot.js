import { store, on, rpc, midBattle, throttle } from './core.js';
import { hit } from './changes.js';
import { GAMEDATA } from './gamedata.js';

const inHanul = () => { const r = store.snaps?.['world_field_snapshotnull']?.region; if (!r) return true; const D = GAMEDATA.domains || {}; return ((D[r.territory_id] || Object.values(D).find(d => d.name === r.territory_name))?.realm || 'main') === 'hanul'; };

const seenKey = k => `yh-dot-seen:${k}:${store.character?.owner_id || ''}`;
const seen = k => { try { return !!localStorage.getItem(seenKey(k)); } catch { return false; } };
const DOTS = [
  { key: 'titles', sub: 'titles', text: s => (s.newTitles || 0) > 0 && `새 칭호 ${s.newTitles}개` },
  { key: 'growth', sub: 'growth', text: s => Number(s.character?.stat_points || 0) > 0 && `나누지 않은 능력치 ${s.character.stat_points}점` },
  { key: 'skills', sub: 'skills', text: s => (s.skillPending || 0) > 0 && `고를 기술 ${s.skillPending}개` },
  { key: 'realm', sub: 'realm', text: s => (s.realmDot || 0) > 0 && `권역 인연 할 일 ${s.realmDot}곳` },
  { key: 'faction', sub: 'faction', once: true, text: s => (s.character?.level || 0) >= 5 && !s.character?.major_faction_id && '대세력에 들 수 있습니다' },
  { key: 'facq', sub: 'faction', text: s => !!s.character?.major_faction_id && [s.facDot?.q && '세력 퀘스트 보고 가능', s.facDot?.r > 0 && `세력 의뢰 보고 ${s.facDot.r}건`].filter(Boolean).join(' · ') },
];
export function setFactionDot(part) {
  const was = JSON.stringify(store.facDot || {});
  store.facDot = { ...(store.facDot || {}), ...part };
  if (JSON.stringify(store.facDot) !== was) paintTitleDot();
}

let timer = null;
export async function refreshTitleDot() {
  if (!store.character) return;
  try {
    const d = await rpc('world_dot_counts');
    store.newTitles = Number(d?.titles) || 0;
    store.skillPending = Number(d?.skills) || 0;
    store.realmDot = Number(d?.realm) || 0;
  } catch { return; }
  paintTitleDot();
}
export function paintTitleDot() {
  const live = DOTS.map(d => ({ ...d, label: (!d.once || !seen(d.key)) && d.text(store) || '' }));
  const mark = (sel, label) => document.querySelectorAll(sel).forEach(a => {
    a.classList.toggle('has-dot', !!label);
    if (label) a.setAttribute('data-dot-label', label); else a.removeAttribute('data-dot-label');
  });
  mark('.topnav a[data-view="char"], .tabbar a[data-view="char"]', live.map(d => d.label).filter(Boolean).join(' · '));
  const subs = new Map();
  for (const d of live) subs.set(d.sub, [subs.get(d.sub), d.label].filter(Boolean).join(' · '));
  for (const [sub, label] of subs) mark(`[data-seg="char-sub"] [data-key="${sub}"]`, label);
}
export function dotSeen(sub) {
  const d = DOTS.find(x => x.sub === sub && x.once); if (!d) return;
  try { localStorage.setItem(seenKey(d.key), '1'); } catch {}
  paintTitleDot();
}
export async function markTitlesSeen() {
  try { await rpc('world_title_mark_seen', { p_keys: null }); store.newTitles = 0; paintTitleDot(); } catch {}
}
export function mountTitleDot() {
  setTimeout(refreshTitleDot, 2500);
  const soon = throttle(refreshTitleDot, 120000), slow = throttle(refreshTitleDot, 600000), rankSoon = throttle(refreshTitleDot, 30000);
  let sig = null;
  on('character', c => {
    paintTitleDot();
    const sp = c?.skill_progress || {}, now = c ? JSON.stringify([c.owner_id, c.level, c.job_key, Object.keys(sp).sort().map(k => sp[k]?.rank || 1)]) : null;
    if (sig != null && now !== sig) { clearTimeout(timer); timer = setTimeout(rankSoon, 1500); }
    sig = now;
  });
  on('changed', ev => { if (/faction_report$/.test(ev?.name || '')) setFactionDot({ q: false }); if (/faction_request_claim$/.test(ev?.name || '')) setFactionDot({ r: Math.max(0, (store.facDot?.r || 0) - 1) }); if (midBattle(ev)) return; if (hit('dots', ev?.name)) { setTimeout(refreshTitleDot, 300); return; } const f = (store.character?.level || 0) >= 50 && (hit('realmDot', ev?.name) || (hit('realmDotHere', ev?.name) && inHanul())) ? soon : slow; clearTimeout(timer); timer = setTimeout(f, 1500); });
  window.addEventListener('yh-note', e => { if (/title|cosmetic/.test(e.detail?.kind || '')) setTimeout(refreshTitleDot, 500); if (e.detail?.kind === 'faction_open') paintTitleDot(); if (e.detail?.kind === 'realm_bond') setTimeout(refreshTitleDot, 500); });
}
