const S = { st: '#a8a296', st2: '#8a857a', st3: '#c4beb0', wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', rope: '#c8ae78', red: '#c8483a', redD: '#9a3226', gold: '#e0b44a', leaf: '#5f9a46', leafD: '#467a36', leafL: '#86bc5a', straw: '#d8b868', strawD: '#b0904a', strawL: '#ecd488', water: '#4f8fae', waterL: '#9fd2e6', onggi: '#6a4430', onggiL: '#8a6448', onggiD: '#4a2e1e', pink: '#f2a8bc', pinkL: '#fbd6e0', white: '#f6f0e4', bark: '#5e4030', barkL: '#7e5a40', sun: '#f2c43a', sunD: '#d89a2a', seed: '#6a4426', bam: '#9cb05a', bamD: '#6e8a3a', bamL: '#c8d88a', blue: '#4a6aa8', jade: '#5aa08a' };
const roof = (x, y, w, d, z, n, c, cL) => { const out = []; for (let i = 0; i < n; i++) { const k = i / n * .5; out.push({ x: x + w * k * .0, y: y + d * k, w, d: d * (1 - 2 * k), h: .07, z: z + i * .07, c: i === n - 1 ? cL : c }); } return out; };
const jar = (x, y, h, r) => { const u = r / 34, o = x + y;
  return [{ t: 'ell', x, y, z: .15, rx: r * .62, ry: r * .31, c: '#4a2e1e', o },
    { x: x - u * .62 * 1.4, y: y - u * .62 * 1.4, w: u * 1.75, d: u * 1.75, h: h * .5, z: .15, c: '#5e3c28', o },
    { t: 'ell', x, y, z: .15 + h * .5, rx: r, ry: r * .5, c: '#6a4430', o: o + .001 },
    { x: x - u * .5 * 1.4, y: y - u * .5 * 1.4, w: u * 1.4, d: u * 1.4, h: h * .38, z: .15 + h * .5, c: '#6a4430', o: o + .002 },
    { t: 'ell', x, y, z: .15 + h * .88, rx: r * .78, ry: r * .39, c: '#7a5038', o: o + .003 },
    { t: 'ell', x, y, z: .15 + h * .94, rx: r * .55, ry: r * .27, c: '#4a2e1e', flat: 1, o: o + .004 },
    { t: 'ell', x, y, z: .2 + h, rx: r * .62, ry: r * .31, c: '#8a6448', o: o + .005 },
    { t: 'ell', x: x - .04, y: y - .02, z: .15 + h * .62, rx: r * .16, ry: r * .26, c: '#946a50', flat: 1, o: o + .006 }]; };
function treeSpr() {
  const W = 64, H = 96, g = Array.from({ length: H }, () => Array(W).fill(0)), rnd = (() => { let a = 777; return () => { a = (a * 1103515245 + 12345) & 0x7fffffff; return a / 0x7fffffff; }; })();
  const hh = (x, y) => { let h = (x * 374761393 + y * 668265263) >>> 0; h = Math.imul(h ^ (h >>> 13), 1274126177) >>> 0; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
  const set = (x, y, c, only0) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < W && y < H && (!only0 || !g[y][x])) g[y][x] = c; };
  const thick = (x0, y0, x1, y1, w0, w1) => { const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2); for (let i = 0; i <= n; i++) { const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, w = w0 + (w1 - w0) * t; if (w < 1.3) { set(x, y, 1); continue; } for (let dx = -w / 2; dx <= w / 2; dx += .5) { const sd = dx / (w / 2 + .01); set(x + dx, y, sd < -.35 ? 4 : sd > .4 ? 2 : 3); } } };
  for (let dx = -9; dx <= 9; dx++) for (let dy = -2; dy <= 2; dy++) if (dx * dx / 81 + dy * dy / 5 <= 1) set(32 + dx, 90 + dy, 9);
  thick(32, 90, 30, 78, 9, 6); thick(30, 78, 33, 64, 6, 5); thick(26, 91, 30, 86, 3, 2); thick(38, 91, 35, 86, 3, 2);
  const CX = 32, CY = 34, RX = 29, RY = 22, inDome = (x, y) => ((x - CX) / RX) ** 2 + ((y - CY) / RY) ** 2 <= 1;
  const limbs = [[8, 34], [16, 18], [27, 12], [40, 13], [50, 20], [57, 33], [22, 40], [45, 40]];
  for (const [tx, ty] of limbs) { const mx = (33 + tx) / 2 + (tx < 33 ? -3 : 3), my = (64 + ty) / 2 + 4; thick(33, 64, mx, my, 4, 2.6); thick(mx, my, tx, ty, 2.6, 1.2); for (const d of [-1, 1]) { const ex = tx + d * (2 + rnd() * 3) + (tx - 33) * .12, ey = ty - 2 - rnd() * 3; thick(tx, ty, ex, ey, 1, 1); } }
  const cl = []; let guard = 0;
  while (cl.length < 46 && guard++ < 4000) { const x = CX + (rnd() * 2 - 1) * RX, y = CY + (rnd() * 2 - 1) * RY; if (!inDome(x, y)) continue; if (y > 46 && Math.abs(x - 33) < 9) continue; cl.push([x, y, 3.4 + rnd() * 2.4]); }
  const can = Array.from({ length: H }, () => Array(W).fill(0));
  for (const [cx, cy, r] of cl.sort((a, b) => a[1] - b[1])) for (let y = Math.floor(cy - r - 1); y <= cy + r + 1; y++) for (let x = Math.floor(cx - r - 1); x <= cx + r + 1; x++) {
    if (x < 0 || y < 0 || x >= W || y >= H) continue; const nx = (x - cx) / r, ny = (y - cy) / (r * .9), d = Math.hypot(nx, ny) - hh(x, y) * .3; if (d > 1) continue;
    const gl = -((x - CX) / RX) * .4 - ((y - CY) / RY) * .9, loc = -nx * .3 - ny * .6, lit = gl + loc;
    can[y][x] = (d > .78 && ny > .25) ? 5 : lit > .75 ? 7 : lit < -.5 ? 5 : 6; }
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (can[y][x]) { if (hh(x >> 1, (y >> 1) + 99) < .07) continue; let c = can[y][x]; if (c === 6 && hh(x * 7, y * 3) < .16) c = 7; if (c !== 5 && hh(x * 5, y * 11) < .06) c = 8; g[y][x] = c; }
  for (let i = 0; i < 22; i++) { const a = rnd() * 6.28, r = 2 + rnd() * 10; set(32 + Math.cos(a) * r * 1.5, 90 + Math.sin(a) * r * .45, rnd() < .5 ? 7 : 8); }
  const rows = g.map(r => r.map(c => c ? c.toString(16) : '.').join('')).join('');
  return { w: W, h: H, pal: ['#000', '#3a2420', '#4a2e24', '#6a4434', '#8a5e48', '#d97a98', '#f0a2b8', '#fbcbd6', '#fff4f6', '#5a8a42'], front: rows };
}
export const YARD = {
  y_swing: { name: '끈 그네', W: 2, D: 1, sway: { from: .2, to: 1.3 }, parts: [
    { x: .08, y: .4, w: .12, d: .14, h: 1.7, c: S.wdD }, { x: 1.8, y: .4, w: .12, d: .14, h: 1.7, c: S.wdD },
    { x: .02, y: .38, w: 1.96, d: .18, h: .12, z: 1.7, c: S.wd }, { x: .02, y: .38, w: 1.96, d: .18, h: .03, z: 1.82, c: S.wdL },
    { x: .62, y: .45, w: .03, d: .03, h: 1.32, z: .4, c: S.rope }, { x: 1.35, y: .45, w: .03, d: .03, h: 1.32, z: .4, c: S.rope },
    { x: .55, y: .32, w: .9, d: .3, h: .05, z: .36, c: S.wdL }, { x: .55, y: .6, w: .9, d: .02, h: .05, z: .36, c: S.wdD },
    { t: 'ell', x: 1.86, y: .3, z: 1.76, rx: 4, ry: 2.5, c: S.leafL }, { t: 'ell', x: 1.9, y: .5, z: 1.66, rx: 3, ry: 2, c: S.leaf }] },
  y_pyeongsang: { name: '들마루 평상', W: 2, D: 2, top: .38, parts: [
    { x: .1, y: .1, w: .12, d: .12, h: .3, c: S.wdD }, { x: 1.78, y: .1, w: .12, d: .12, h: .3, c: S.wdD }, { x: .1, y: 1.78, w: .12, d: .12, h: .3, c: S.wdD }, { x: 1.78, y: 1.78, w: .12, d: .12, h: .3, c: S.wdD },
    { x: .04, y: .04, w: 1.92, d: 1.92, h: .08, z: .3, c: S.wdL }, { x: .04, y: 1.9, w: 1.92, d: .06, h: .08, z: .3, c: S.wd }, { x: 1.9, y: .04, w: .06, d: 1.92, h: .08, z: .3, c: S.wd },
    { x: .5, y: .04, w: .03, d: 1.92, h: .005, z: .38, c: S.wd }, { x: 1, y: .04, w: .03, d: 1.92, h: .005, z: .38, c: S.wd }, { x: 1.5, y: .04, w: .03, d: 1.92, h: .005, z: .38, c: S.wd },
    { x: .24, y: .28, w: .6, d: .5, h: .06, z: .385, c: S.blue }, { x: .24, y: .28, w: .6, d: .1, h: .06, z: .385, c: '#6a8ac8' },
    { x: 1.1, y: 1.0, w: .6, d: .45, h: .1, z: .385, c: S.redD }, { x: 1.1, y: 1.0, w: .6, d: .45, h: .02, z: .485, c: S.red },
    { t: 'ell', x: 1.28, y: 1.2, z: .53, rx: 3, ry: 2, c: S.white }, { t: 'ell', x: 1.52, y: 1.16, z: .53, rx: 2.4, ry: 1.6, c: S.white }, { t: 'ell', x: 1.4, y: 1.3, z: .54, rx: 3, ry: 1.4, c: '#e8843a' }] },
  y_stonelamp: { name: '마당 석등', W: 1, D: 1, glow: true, parts: [
    { x: .12, y: .12, w: .76, d: .76, h: .14, c: S.st2 }, { x: .22, y: .22, w: .56, d: .56, h: .12, z: .14, c: S.st },
    { x: .38, y: .38, w: .24, d: .24, h: .8, z: .26, c: S.st }, { t: 'ell', x: .5, y: .5, z: .7, rx: 6, ry: 3, c: S.st3 },
    { x: .24, y: .24, w: .52, d: .52, h: .1, z: 1.06, c: S.st2 }, { x: .3, y: .3, w: .4, d: .4, h: .4, z: 1.16, c: S.st },
    { x: .4, y: .69, w: .2, d: .02, h: .24, z: 1.24, c: '#f8d878' }, { x: .69, y: .4, w: .02, d: .2, h: .24, z: 1.24, c: '#e8b85a' },
    { x: .1, y: .1, w: .8, d: .8, h: .08, z: 1.56, c: S.st2 }, { x: .2, y: .2, w: .6, d: .6, h: .1, z: 1.64, c: S.st }, { x: .32, y: .32, w: .36, d: .36, h: .08, z: 1.74, c: S.st3 }, { x: .44, y: .44, w: .12, d: .12, h: .14, z: 1.82, c: S.st2 },
    { t: 'ell', x: .2, y: .8, z: .02, rx: 4, ry: 2, c: S.leafD, flat: 1 }, { t: 'ell', x: .82, y: .3, z: .02, rx: 3, ry: 1.5, c: S.leaf, flat: 1 }] },
  y_pole_lantern: { name: '장대 초롱', W: 1, D: 1, sway: { from: 1.1 }, glow: true, parts: [
    { t: 'ell', x: .5, y: .5, z: 0, rx: 7, ry: 3.5, c: S.st2 }, { x: .44, y: .44, w: .12, d: .12, h: 2.3, z: .04, c: S.wdD },
    { x: .44, y: .1, w: .1, d: .5, h: .07, z: 2.1, c: S.wd }, { x: .47, y: .14, w: .02, d: .02, h: .26, z: 1.84, c: S.ink || '#2a2a2e' },
    { t: 'ell', x: .5, y: .16, z: 1.62, rx: 5, ry: 7, c: S.red }, { t: 'ell', x: .5, y: .16, z: 1.62, rx: 3, ry: 5.5, c: '#f07a52' },
    { x: .44, y: .12, w: .12, d: .08, h: .04, z: 1.84, c: S.gold }, { x: .44, y: .12, w: .12, d: .08, h: .04, z: 1.36, c: S.gold },
    { x: .48, y: .14, w: .03, d: .03, h: .16, z: 1.2, c: S.gold }] },
  y_well: { name: '두레박 우물', W: 2, D: 2, parts: [
    { t: 'ell', x: 1, y: 1, z: 0, rx: 26, ry: 13, c: S.st2 }, { x: .36, y: .36, w: 1.28, d: 1.28, h: .5, c: S.st },
    { t: 'ell', x: 1, y: 1, z: .5, rx: 22, ry: 11, c: S.st3 }, { t: 'ell', x: 1, y: 1, z: .52, rx: 16, ry: 8, c: '#2e4e5e', flat: 1 }, { t: 'ell', x: .92, y: .96, z: .53, rx: 8, ry: 3, c: S.water, flat: 1 }, { t: 'ell', x: .86, y: .92, z: .54, rx: 3, ry: 1, c: S.waterL, flat: 1 },
    { x: .38, y: .9, w: .12, d: .12, h: 1.5, z: .5, c: S.wdD }, { x: 1.5, y: .9, w: .12, d: .12, h: 1.5, z: .5, c: S.wdD },
    { x: .3, y: .93, w: 1.4, d: .06, h: .08, z: 1.5, c: S.wd },
    ...roof(.2, .5, 1.6, 1.0, 1.98, 5, S.wdD, S.wdL),
    { x: .98, y: .94, w: .02, d: .02, h: .7, z: .8, c: S.rope }, { x: .9, y: .88, w: .2, d: .16, h: .16, z: .7, c: S.wdL }, { x: .9, y: .88, w: .2, d: .16, h: .02, z: .86, c: S.wd },
    { t: 'ell', x: 1.8, y: 1.7, z: .02, rx: 5, ry: 2.5, c: S.leaf, flat: 1 }, { x: 1.7, y: 1.5, w: .22, d: .18, h: .14, c: S.wdL }] },
  y_shishi: { name: '대통 물받이', W: 2, D: 1, parts: [
    { t: 'ell', x: 1.45, y: .5, z: 0, rx: 13, ry: 6.5, c: S.st2 }, { x: 1.12, y: .2, w: .66, d: .6, h: .26, c: S.st }, { t: 'ell', x: 1.45, y: .5, z: .26, rx: 9, ry: 4.4, c: '#2e4e5e', flat: 1 }, { t: 'ell', x: 1.42, y: .48, z: .27, rx: 5, ry: 2, c: S.water, flat: 1 },
    { x: .3, y: .42, w: .08, d: .08, h: .62, c: S.bamD }, { x: .3, y: .62, w: .08, d: .08, h: .62, c: S.bamD },
    { x: .14, y: .46, w: .9, d: .14, h: .12, z: .6, c: S.bam }, { x: .14, y: .46, w: .9, d: .14, h: .03, z: .72, c: S.bamL }, { x: .5, y: .46, w: .03, d: .14, h: .12, z: .6, c: S.bamD },
    { x: .08, y: .48, w: .08, d: .1, h: .1, z: .62, c: '#3a4a2a' },
    { x: 1.1, y: .44, w: .5, d: .1, h: .08, z: .88, c: S.bam }, { x: 1.55, y: .46, w: .08, d: .06, h: .3, z: .6, c: S.bamD },
    { x: 1.06, y: .46, w: .04, d: .06, h: .02, z: .86, c: S.waterL },
    { t: 'ell', x: .2, y: .82, z: .02, rx: 3, ry: 1.6, c: '#b8b0a0' }, { t: 'ell', x: .72, y: .2, z: .02, rx: 2.6, ry: 1.4, c: '#c8c0b0' }, { t: 'ell', x: .86, y: .82, z: .02, rx: 4, ry: 2, c: S.leafD, flat: 1 }] },
  y_plum: { name: '매화나무', W: 2, D: 2, foot: [[1, 1]], over: 1, spr: treeSpr() },
  y_sunflower: { name: '해바라기 두둑', W: 2, D: 1, parts: [
    { x: .06, y: .2, w: 1.88, d: .6, h: .1, c: '#7a5a3a' }, { x: .06, y: .2, w: 1.88, d: .6, h: .02, z: .1, c: '#94704a' },
    ...[[.3, .45, 1.4], [.72, .55, 1.7], [1.14, .42, 1.5], [1.6, .55, 1.8]].flatMap(([x, y, h]) => [
      { x: x - .02, y: y - .02, w: .05, d: .05, h, z: .1, c: S.leafD },
      { t: 'ell', x: x + .1, y, z: h * .45, rx: 4, ry: 2, c: S.leaf }, { t: 'ell', x: x - .1, y, z: h * .65, rx: 3.6, ry: 1.8, c: S.leafL },
      { t: 'ell', x, y: y + .05, z: h + .12, rx: 7, ry: 7, c: S.sun }, { t: 'ell', x, y: y + .05, z: h + .12, rx: 5.6, ry: 5.6, c: S.sunD }, { t: 'ell', x, y: y + .06, z: h + .12, rx: 3.4, ry: 3.4, c: S.seed }, { t: 'ell', x: x - .02, y: y + .04, z: h + .14, rx: 1.4, ry: 1.2, c: '#8a603a', flat: 1 }])] },
  y_jars: { name: '큰 장독대', W: 2, D: 2, parts: [
    { x: .02, y: .02, w: 1.96, d: 1.96, h: .12, c: S.st2 }, { x: .02, y: .02, w: 1.96, d: 1.96, h: .03, z: .12, c: S.st },
    ...[[.48, .48, .6, 12], [1.45, .5, .46, 10], [.5, 1.45, .44, 9], [1.42, 1.42, .66, 12], [.98, .98, .5, 9]].sort((a, b) => (a[0] + a[1]) - (b[0] + b[1])).flatMap(([x, y, h, r]) => jar(x, y, h, r))] },
  y_sotdae: { name: '솟대', W: 1, D: 1, sway: { from: 2.4 }, parts: [
    { t: 'ell', x: .5, y: .5, z: 0, rx: 9, ry: 4.5, c: S.st2 }, { t: 'ell', x: .5, y: .5, z: .06, rx: 7, ry: 3.5, c: S.st },
    { x: .46, y: .46, w: .08, d: .08, h: 2.4, z: .08, c: S.wdD }, { x: .47, y: .47, w: .02, d: .02, h: 2.4, z: .08, c: S.wdL },
    { t: 'ell', x: .52, y: .5, z: 2.6, rx: 6, ry: 3.4, c: S.wd }, { t: 'ell', x: .5, y: .48, z: 2.66, rx: 4, ry: 2, c: S.wdL },
    { x: .26, y: .47, w: .1, d: .06, h: .3, z: 2.6, c: S.wd }, { t: 'ell', x: .27, y: .5, z: 2.96, rx: 3, ry: 2.6, c: S.wd }, { x: .14, y: .48, w: .1, d: .04, h: .04, z: 2.94, c: S.gold },
    { t: 'ell', x: .25, y: .52, z: 2.98, rx: .8, ry: .8, c: '#2a2a2e', flat: 1 }, { x: .74, y: .46, w: .16, d: .08, h: .06, z: 2.66, c: S.wdD },
    { x: .44, y: .3, w: .12, d: .4, h: .02, z: 2.2, c: S.red }, { x: .44, y: .3, w: .02, d: .02, h: .24, z: 1.98, c: S.blue }, { x: .54, y: .68, w: .02, d: .02, h: .2, z: 2.02, c: S.gold }] },
  y_windbell: { name: '바람 방울 기둥', W: 1, D: 1, sway: { from: 1.5, to: 1.95 }, parts: [
    { x: .2, y: .2, w: .6, d: .6, h: .1, c: S.st2 }, { x: .44, y: .44, w: .12, d: .12, h: 1.9, z: .1, c: S.red },
    { x: .14, y: .3, w: .72, d: .4, h: .06, z: 1.96, c: S.redD }, ...roof(.08, .2, .84, .6, 2.02, 4, '#3e5a6a', '#5f8090'),
    ...[[.2, .4], [.8, .4], [.5, .25]].flatMap(([x, y]) => [{ x: x - .01, y: y - .01, w: .02, d: .02, h: .26, z: 1.7, c: '#6a6a6a' }, { t: 'ell', x, y, z: 1.64, rx: 2.4, ry: 3, c: S.gold }, { x: x - .02, y: y - .02, w: .04, d: .02, h: .14, z: 1.42, c: ['#d84a5a', '#4a8ad8', '#e8c040'][Math.round(x * 3) % 3] }])] },
  y_doghouse: { name: '짚 지붕 개집', W: 2, D: 2, pet: 'bed', den: [1.28, 1.0], parts: [
    { x: .3, y: .4, w: 1.3, d: 1.2, h: .7, c: S.wdL }, { x: .3, y: 1.58, w: 1.3, d: .02, h: .7, c: S.wd }, { x: 1.58, y: .4, w: .02, d: 1.2, h: .7, c: S.wd },
    { x: 1.6, y: .78, w: .02, d: .44, h: .48, c: '#3a2a20', door: 1 }, { x: 1.61, y: .76, w: .03, d: .48, h: .04, z: .48, c: S.wdD },
    { x: .3, y: .62, w: 1.3, d: .02, h: .7, c: '#b07a48' }, { x: .3, y: 1.0, w: 1.3, d: .02, h: .7, c: '#b07a48' }, { x: .3, y: 1.38, w: 1.3, d: .02, h: .7, c: '#b07a48' },
    ...[0, 1, 2, 3, 4, 5, 6, 7].map(i => ({ x: .16, y: .24 + i * .095, w: 1.58, d: 1.52 - i * .19, h: .1, z: .66 + i * .1, c: i % 2 ? S.straw : S.strawD, o: 2.9 + i * .01 })),
    { x: .16, y: .24, w: 1.58, d: .04, h: .04, z: .62, c: S.strawL, o: 2.88 }, { x: .16, y: 1.72, w: 1.58, d: .04, h: .04, z: .62, c: S.strawL, o: 2.89 },
    { x: .14, y: .94, w: 1.62, d: .12, h: .06, z: 1.46, c: '#8a6a38', o: 2.99 },
    { t: 'ell', x: 1.78, y: 1.7, z: 0, rx: 5, ry: 2.6, c: '#8a8aa0' }, { t: 'ell', x: 1.78, y: 1.7, z: .06, rx: 3.6, ry: 1.8, c: '#c8a070', flat: 1 },
    { x: 1.66, y: .28, w: .16, d: .06, h: .04, c: S.white }, { t: 'ell', x: 1.86, y: .3, z: .02, rx: 1.6, ry: 1.2, c: S.white }] },
};
