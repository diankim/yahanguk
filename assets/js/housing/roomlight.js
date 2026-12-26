import { FUR, WALL } from './furniture.js';

export const ROOM_LIGHT = { def: 60, dimCap: 25 };
const AMB = { day: 1, dawn: .8, dusk: .62, night: .24 };
const HUE = { day: [1, 1, 1], dawn: [1, .93, .86], dusk: [1, .86, .76], night: [1, 1, 1] };
const DARKWX = { cloudy: .9, rain: .84, drizzle: .9, fog: .9, snow: .94, blood: .86 };
const SHADE = [.34, .4, .62], WARM = [1, .9, .74];
const BEAM = { day: [[255, 246, 214], .26, 1.1], dawn: [[255, 196, 150], .22, 2.2], dusk: [[255, 170, 110], .22, 2.2] };
const NOBEAM = { rain: 1, cloudy: 1, fog: 1, blood: 1 };

const inPoly = (x, y, q) => { let s = 0; for (let i = 0; i < 4; i++) { const [ax, ay] = q[i], [bx, by] = q[(i + 1) % 4], c = (bx - ax) * (y - ay) - (by - ay) * (x - ax); if (c !== 0) { if (s && Math.sign(c) !== s) return false; s = Math.sign(c); } } return true; };

function beams(room, wall, phase, wx) {
  const B = BEAM[phase]; if (!B || NOBEAM[wx]) return [];
  const N = room.N, out = [], skew = phase === 'dawn' ? .7 : phase === 'dusk' ? -.7 : 0, k = B[1] * (wx === 'drizzle' || wx === 'snow' ? .55 : 1);
  for (const it of wall || []) {
    const d = WALL[it.k]; if (d?.kind !== 'window' || !d.pane) continue;
    const a = Math.max(0, (it.z || 0) / 44), len = (d.h || 30) / 30 * B[2], soft = d.pane.kind === 'paper' ? .65 : 1;
    const c = v => Math.max(0, Math.min(N, v));
    const q = it.side === 'R'
      ? [[it.t + skew * a, a], [it.t + d.w + skew * a, a], [it.t + d.w + skew * (a + len), a + len], [it.t + skew * (a + len), a + len]]
      : [[a, it.t - skew * a], [a, it.t + d.w - skew * a], [a + len, it.t + d.w - skew * (a + len)], [a + len, it.t - skew * (a + len)]];
    out.push({ q: q.map(([x, y]) => room.iso(c(x), c(y), 0)), g: q.map(([x, y]) => [c(x), c(y)]), col: B[0], k: k * soft });
  }
  return out;
}

export function lightRoom(A, out, W, Wt, ex, room, { phase, wx, level, state }) {
  const items = (state?.items || []).filter(i => FUR[i.k]?.glow), walls = (state?.wall || []).filter(w => WALL[w.k]?.glow);
  const lamp = items.length + walls.length > 0, lv = Math.min(level ?? ROOM_LIGHT.def, lamp ? 100 : ROOM_LIGHT.dimCap) / 100;
  const amb = (AMB[phase] ?? 1) * (DARKWX[wx] ?? 1), b = amb + (1 - amb) * lv, hue = HUE[phase] || HUE.day;
  const share = amb < 1 ? (b - amb) / (1 - amb) * (lamp ? 1 : .4) : 0;
  const mul = [0, 1, 2].map(i => hue[i] * (b + (1 - b) * SHADE[i] * .4) * (1 + (WARM[i] - 1) * share * (1 - amb)));
  const bs = beams(room, state?.wall, phase, wx), night = Math.min(1, Math.max(0, 1 - amb) / .7);
  const ids = room.ids, fk = room.folk, litAt = new Map();
  const standsIn = (it, s) => { const f = FUR[it?.k]; if (!f || it.side) return false; const w = it.r % 2 ? f.D : f.W, d = it.r % 2 ? f.W : f.D; return [[.5, .5], [.15, .15], [.85, .15], [.15, .85], [.85, .85]].some(([u, v]) => inPoly(it.x + w * u, it.y + d * v, s.g)); };
  const litBy = (p, s, n) => { if (fk?.[p]) return false; const id = ids?.[p]; if (id == null || id < 0) return true; const key = id * 64 + n; if (!litAt.has(key)) { const it = room.itemAt?.(id); litAt.set(key, FUR[it?.k]?.layer === 'rug' || standsIn(it, s)); } return litAt.get(key); };
  const gk = room.gk, gc = room.gc, gl = lamp && lv > 0 ? Math.min(1, night * (.2 + .8 * lv)) : 0;
  const pools = gl ? items.map(it => { const f = FUR[it.k], w = it.r % 2 ? f.D : f.W, d = it.r % 2 ? f.W : f.D, [cx, cy] = room.iso(it.x + w / 2, it.y + d / 2, (it.z0 || 0) + (f.top || 10) * .6); return [cx, cy, f.glowC || [255, 196, 110]]; }).concat(walls.map(w => { const d = WALL[w.k], at = d.glowAt || [.5, .5], q = room.wallPoly(w.side, w.t + d.w * at[0], w.z + d.h * (1 - at[1]), 0, 0); return [q[0][0], q[0][1], d.glowC || [255, 196, 110]]; })) : [];
  for (let i = 0; i < A.length; i += 4) {
    if (A[i] === 1 && A[i + 1] === 2 && A[i + 2] === 3) continue;
    const p = i >> 2, x = p % W, y = (p / W) | 0, j = ((y * Wt) + x + ex) * 4;
    let r = A[i] * mul[0], g = A[i + 1] * mul[1], bl = A[i + 2] * mul[2];
    if (gl && gk?.[p]) { const k = Math.min(.85, gk[p] * gl * 2.2), c = gc[p]; r += ((c & 255) - r) * k; g += ((c >> 8 & 255) - g) * k; bl += ((c >> 16 & 255) - bl) * k; }
    for (const [cx, cy, c] of pools) { const q = ((x - cx) / 70) ** 2 + ((y - cy) / 44) ** 2; if (q >= 1) continue; const k = (1 - q) ** 2 * .28 * gl; r += r * k * (c[0] / 255) + 18 * k; g += g * k * (c[1] / 255) + 8 * k; bl += bl * k * (c[2] / 255) * .6; }
    for (const [n, s] of bs.entries()) if (inPoly(x + .5, y + .5, s.q) && ((x + y) & 1 || s.k > .15) && litBy(p, s, n)) { r += (s.col[0] - r) * s.k; g += (s.col[1] - g) * s.k; bl += (s.col[2] - bl) * s.k; }
    out[j] = r; out[j + 1] = g; out[j + 2] = bl; out[j + 3] = 255;
  }
}
