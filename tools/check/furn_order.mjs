const { FUR } = await import(new URL('../../assets/js/housing/furniture.js', import.meta.url));
const e = 1e-6;
const key = p => p.o != null ? p.o : p.t === 'ell' || p.t === 'spr' ? p.x + p.y : p.x + p.w / 2 + p.y + p.d / 2;
const on = (hi, lo) => hi.t !== 'ell' && lo.t !== 'ell' && hi.t !== 'spr' && lo.t !== 'spr' && Math.abs(hi.z - lo.z - lo.h) < .02 && hi.x >= lo.x - e && hi.x + hi.w <= lo.x + lo.w + e && hi.y >= lo.y - e && hi.y + hi.d <= lo.y + lo.d + e;
function order(parts) {
  const out = parts.map(p => Object.assign({ z: 0, t: 'box' }, p)).sort((a, b) => (key(a) - key(b)) || (a.z - b.z));
  for (let n = 0, moved = true; moved && n < 64; n++) { moved = false;
    for (let i = 0; i < out.length && !moved; i++) for (let j = i + 1; j < out.length; j++) if (on(out[i], out[j])) { out.splice(j, 0, out.splice(i, 1)[0]); moved = true; break; } }
  return out;
}
const iso = (x, y, z) => [(x - y) * 16, (x + y) * 8 - z * 20];
function hull(p) {
  const pts = []; for (const dx of [0, p.w]) for (const dy of [0, p.d]) for (const dz of [0, p.h]) pts.push(iso(p.x + dx, p.y + dy, p.z + dz));
  pts.sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const cr = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
  const lo = [], up = [];
  for (const q of pts) { while (lo.length >= 2 && cr(lo[lo.length - 2], lo[lo.length - 1], q) <= 0) lo.pop(); lo.push(q); }
  for (const q of pts.slice().reverse()) { while (up.length >= 2 && cr(up[up.length - 2], up[up.length - 1], q) <= 0) up.pop(); up.push(q); }
  return lo.slice(0, -1).concat(up.slice(0, -1));
}
const inside = (h, x, y) => { for (let i = 0; i < h.length; i++) { const a = h[i], b = h[(i + 1) % h.length]; if ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0]) < -1e-9) return false; } return true; };
function overlap(a, b) {
  const ha = hull(a), hb = hull(b);
  const xs = [...ha, ...hb].map(p => p[0]), ys = [...ha, ...hb].map(p => p[1]);
  const x0 = Math.max(Math.min(...ha.map(p => p[0])), Math.min(...hb.map(p => p[0]))), x1 = Math.min(Math.max(...ha.map(p => p[0])), Math.max(...hb.map(p => p[0])));
  const y0 = Math.max(Math.min(...ha.map(p => p[1])), Math.min(...hb.map(p => p[1]))), y1 = Math.min(Math.max(...ha.map(p => p[1])), Math.max(...hb.map(p => p[1])));
  let n = 0; for (let x = Math.ceil(x0) + .5; x < x1; x++) for (let y = Math.ceil(y0) + .5; y < y1; y++) if (inside(ha, x, y) && inside(hb, x, y)) n++;
  return n;
}
const front = (b, a) => b.x >= a.x + a.w - e || b.y >= a.y + a.d - e || b.z >= a.z + a.h - e;
const res = [];
for (const [k, f] of Object.entries(FUR)) {
  if (!f.parts) continue;
  const ps = order(f.parts).filter(p => p.t === 'box');
  let worst = 0, pairs = [];
  for (let i = 0; i < ps.length; i++) for (let j = i + 1; j < ps.length; j++) {
    const B = ps[i], A = ps[j];
    if (front(B, A) && !front(A, B)) { const n = overlap(A, B); if (n >= 6) { pairs.push(n); worst = Math.max(worst, n); } }
  }
  if (pairs.length) res.push([k, f.name, pairs.length, worst]);
}
res.sort((a, b) => b[3] - a[3]);
console.log(JSON.stringify(res));
