import { db } from './core.js';

const groups = {};
const upCh = new Map();

function open(topic, event, fn, onUp, onDeny) {
  const slot = { ch: null, dead: false, up: false, fails: 0 };
  const join = () => {
    if (slot.dead) return;
    try {
      const ch = db.channel(topic, { config: { private: true } }).on('broadcast', { event }, m => { try { fn(m?.payload || {}, m?.event || event); } catch {} });
      slot.ch = ch;
      ch.subscribe((status, err) => {
        if (slot.ch !== ch || slot.dead) return;
        if (status === 'SUBSCRIBED') { upCh.set(topic, ch); slot.up = true; slot.fails = 0; onUp(true); return; }
        if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT' || status === 'CLOSED') {
          const deny = status === 'CHANNEL_ERROR' && /unauthori|permission/i.test(String(err?.message || err || ''));
          const wait = deny ? 60000 : slot.up && status === 'CLOSED' ? 3000 : Math.min(60000, 5000 * 2 ** slot.fails++);
          let quit = false;
          if (deny) try { quit = onDeny?.(topic) === true; } catch {}
          if (quit || slot.dead) { if (upCh.get(topic) === ch) upCh.delete(topic); slot.ch = null; slot.up = false; try { db.removeChannel(ch); } catch {} return; }
          if (upCh.get(topic) === ch) upCh.delete(topic);
          slot.ch = null; slot.up = false;
          onUp(false);
          try { db.removeChannel(ch); } catch {}
          setTimeout(join, wait);
        }
      });
    } catch { onUp(false); }
  };
  join();
  return () => { slot.dead = true; if (slot.ch) { const c = slot.ch; if (upCh.get(topic) === c) upCh.delete(topic); slot.ch = null; try { db.removeChannel(c); } catch {} } };
}

export function bgroup(key, topics, event, fn, onLive, onDeny, onDown) {
  const g = groups[key] || (groups[key] = { subs: new Map(), up: new Set(), since: new Map(), live: null, onLive: null, down: '' });
  g.onLive = onLive || null; g.onDeny = onDeny || null; g.onDown = onDown || null;
  const report = () => {
    const downs = [...g.subs.keys()].filter(t => !g.up.has(t)), dk = downs.join('|');
    if (dk !== g.down) { g.down = dk; try { g.onDown?.(downs); } catch {} }
    const live = g.subs.size > 0 && !downs.length;
    if (live === g.live) return;
    g.live = live;
    try { g.onLive?.(live); } catch {}
  };
  const want = new Set((topics || []).filter(Boolean));
  for (const [t, close] of g.subs) if (!want.has(t)) { close(); g.subs.delete(t); g.up.delete(t); g.since.delete(t); }
  for (const t of want) if (!g.subs.has(t)) g.subs.set(t, open(t, event, fn, up => {
    if (!g.subs.has(t)) return;
    if (up) { if (!g.up.has(t)) g.since.set(t, Date.now()); g.up.add(t); } else { g.up.delete(t); g.since.delete(t); }
    report();
  }, t2 => {
    if (!g.subs.has(t2) || g.onDeny?.(t2) !== true) return false;
    const close = g.subs.get(t2); g.subs.delete(t2); g.up.delete(t2); g.since.delete(t2); close(); report();
    return true;
  }));
  report();
}

export function bupSince(topic) {
  let at = 0;
  for (const g of Object.values(groups)) if (g.up.has(topic)) { const t = g.since.get(topic) || 0; at = at ? Math.min(at, t) : t; }
  return at;
}
export const bclear = key => bgroup(key, [], '', () => {});
export function bsend(topic, event, payload) {
  const ch = upCh.get(topic);
  if (!ch) return false;
  try { ch.send({ type: 'broadcast', event, payload }).catch(() => {}); return true; } catch { return false; }
}
