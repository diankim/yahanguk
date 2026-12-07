export const OUT = '#1a120e';
const L = [-0.55, -0.75, 0.37];
const LN = Math.hypot(...L);

export function canvas(w, h, oy = 0) { return { w, h, oy, c: new Array(w * h).fill(null), z: new Array(w * h).fill(-1e9) }; }
export function put(g, x, y, col, z = 0) {
  x = Math.round(x + (g.ox || 0)); y = Math.round(y + (g.oy || 0));
  if (x < 0 || y < 0 || x >= g.w || y >= g.h || !col) return;
  const i = y * g.w + x;
  if (z >= g.z[i]) { g.c[i] = col; g.z[i] = z; }
}
function tone(ramp, nx, ny, nz, bias = 0) {
  const d = (nx * L[0] + ny * L[1] + nz * L[2]) / LN + bias;
  const k = d > 0.55 ? 0 : d > 0.12 ? 1 : d > -0.3 ? 2 : 3;
  return ramp[Math.min(ramp.length - 1, k)];
}
export function blob(g, cx, cy, rx, ry, ramp, z = 0, bias = 0) {
  for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
    const nx = (x - cx) / rx, ny = (y - cy) / ry, d = nx * nx + ny * ny;
    if (d > 1) continue;
    put(g, x, y, tone(ramp, nx, ny, Math.sqrt(Math.max(0, 1 - d)), bias), z);
  }
}
export function tube(g, pts, ramp, z = 0, bias = 0) {
  for (let i = 0; i < pts.length - 1; i++) {
    const [x0, y0, r0] = pts[i], [x1, y1, r1] = pts[i + 1];
    const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2) + 1;
    for (let k = 0; k <= n; k++) { const t = k / n; blob(g, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r0 + (r1 - r0) * t, r0 + (r1 - r0) * t, ramp, z, bias); }
  }
}
export function rect(g, x0, y0, w, h, col, z = 0) { for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) put(g, x, y, col, z); }
export function line(g, pts, col, z = 0) {
  for (let i = 0; i < pts.length - 1; i++) {
    const [x0, y0] = pts[i], [x1, y1] = pts[i + 1], n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) || 1;
    for (let k = 0; k <= n; k++) put(g, x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n, col, z);
  }
}
export function outline(g, col = OUT) {
  const c = g.c.slice(), z = g.z.slice();
  for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) {
    if (g.c[y * g.w + x]) continue;
    let m = -1e9;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + dx, Y = y + dy; if (X >= 0 && Y >= 0 && X < g.w && Y < g.h && g.c[Y * g.w + X] && g.c[Y * g.w + X] !== col) m = Math.max(m, g.z[Y * g.w + X]); }
    if (m > -1e9) { c[y * g.w + x] = col; z[y * g.w + x] = m; }
  }
  g.c = c; g.z = z;
}
export function inner(g, col, ramps) {
  const dark = new Set(ramps.map(r => r[r.length - 1]));
  const c = g.c.slice();
  for (let y = 1; y < g.h - 1; y++) for (let x = 1; x < g.w - 1; x++) {
    const i = y * g.w + x; if (!g.c[i] || g.c[i] === OUT) continue;
    const zb = g.z[i + g.w], zr = g.z[i + 1];
    if ((g.c[i + g.w] && zb - g.z[i] > 0.5 && !dark.has(g.c[i])) || (g.c[i + 1] && zr - g.z[i] > 0.5 && !dark.has(g.c[i]))) c[i] = col;
  }
  g.c = c;
}
