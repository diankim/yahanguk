const Q = {
  oak: '#c49a6c', oakL: '#d6b388', oakD: '#9a7450', wal: '#6e4a32', walL: '#86603f', walD: '#4e3424', teak: '#8a5a3a', teakL: '#a6714c',
  rat: '#c8a26a', ratL: '#dcbd86', ratD: '#a07c4c', lin: '#e6ddcc', linL: '#f2ece0', linD: '#cbbfa9', oat: '#d4c3a3', oatD: '#b8a684',
  sage: '#93a48e', sageL: '#adbca8', sageD: '#72836e', terra: '#b8735a', terraL: '#cc8c72', terraD: '#8e5442', clay: '#c9a080', clayL: '#dcb898',
  iron: '#2f2e2e', ironL: '#4a4846', brass: '#b89a68', brassL: '#d4bb88', brassD: '#8c7350', ivory: '#eee8dc', ivoryD: '#d6cebf', glaze: '#9aa8a4', glazeD: '#768682',
  trav: '#d6c8ac', travL: '#e4d8c0', travD: '#b8a98c', leaf: '#5e7a4a', leafL: '#7f9c60', leafD: '#435a35', olive: '#7d8a5c', oliveL: '#9aa678',
  dry: '#c9ad7e', pampas: '#e6d9bc', pampasD: '#cdbd9a', ind: '#5f6b7e', indL: '#7e899b', indD: '#47515f', must: '#c4a050', rust: '#a8603e', wine: '#8a5252', wineL: '#a46a68',
  char: '#3c3a3a', charL: '#545150', paper: '#f2e6c8', glow: '#fff1cc', flame: '#ffd27a', flameW: '#fff4d0', book1: '#8a5252', book2: '#5f6b7e', book3: '#c4a050', book4: '#72836e', book5: '#d8cfbf',
  water: '#6e9aa6', waterL: '#a6c8cc', moss: '#7a8a56',
};
const hx = c => [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16));
const tone = (c, k) => '#' + hx(c).map(v => Math.max(0, Math.min(255, Math.round(k > 1 ? v + (255 - v) * (k - 1) : v * k))).toString(16).padStart(2, '0')).join('');
const legs4 = (x0, y0, x1, y1, h, c, s = .06, z = 0) => [
  { x: x0, y: y0, w: s, d: s, h, z, c }, { x: x1, y: y0, w: s, d: s, h, z, c }, { x: x0, y: y1, w: s, d: s, h, z, c }, { x: x1, y: y1, w: s, d: s, h, z, c }];
const at = (pr, z) => { for (let i = 1; i < pr.length; i++) if (z <= pr[i][0] + 1e-9) { const [z0, r0] = pr[i - 1], [z1, r1] = pr[i]; return r0 + (r1 - r0) * (z1 > z0 ? (z - z0) / (z1 - z0) : 1); } return pr[pr.length - 1][1]; };
const lathe = (x, y, z0, pr, c, o = {}) => {
  const out = [], st = o.step || .05, top = pr[pr.length - 1][0], sq = o.sq || .5, dk = tone(c, .72), lt = tone(c, 1.12);
  for (let z = pr[0][0]; z <= top + 1e-9; z += st) {
    const r = Math.round(at(pr, z) * 2) / 2; if (r <= .3) continue; const sh = Math.max(1, Math.round(r * .3)) / 32, hs = Math.round(r * .45) / 32;
    out.push({ t: 'ell', x, y, z: z0 + z, rx: r, ry: r * sq, c: dk, flat: 1 });
    out.push({ t: 'ell', x: x - sh, y: y + sh, z: z0 + z, rx: r - sh * 32, ry: r * sq, c, flat: 1 });
    if (o.hi && r > 3) out.push({ t: 'ell', x: x - hs, y: y + hs, z: z0 + z, rx: Math.max(1, Math.round(r * .2)), ry: r * sq * .6, c: lt, flat: 1 });
  }
  const rt = at(pr, top);
  out.push({ t: 'ell', x, y, z: z0 + top + .01, rx: rt, ry: rt * sq, c: o.rim || tone(c, 1.06), flat: 1 });
  if (o.open) out.push({ t: 'ell', x, y, z: z0 + top + .015, rx: rt * .72, ry: rt * sq * .7, c: o.open, flat: 1 });
  return out;
};
const disc = (x, y, z, r, c, th = .05) => [{ t: 'ell', x, y, z, rx: r, ry: r / 2, c: tone(c, .7), flat: 1 }, { t: 'ell', x, y, z: z + th, rx: r, ry: r / 2, c, flat: 1 }, { t: 'ell', x: x - r / 140, y: y + r / 140, z: z + th + .003, rx: r * .8, ry: r * .38, c: tone(c, 1.06), flat: 1 }];
const leaf = (x, y, z, r, c, ang = 0) => { const dx = Math.cos(ang) * r / 40, dy = Math.sin(ang) * r / 40; return [
  { t: 'ell', x, y, z, rx: r, ry: r * .55, c: tone(c, .78), flat: 1 }, { t: 'ell', x: x - .01, y: y + .01, z: z + .01, rx: r * .86, ry: r * .45, c, flat: 1 },
  { t: 'ell', x: x - dx * .3 - .02, y: y - dy * .3 + .02, z: z + .02, rx: r * .4, ry: r * .2, c: tone(c, 1.14), flat: 1 },
  { t: 'ell', x: x + dx * .4, y: y + dy * .4, z: z + .025, rx: .8, ry: .8, c: tone(c, .6), flat: 1 }]; };
const tuft = (x, y, z, list, cs) => list.map(([dx, dy, dz, r], i) => ({ t: 'ell', x: x + dx, y: y + dy, z: z + dz, rx: r, ry: r * .72, c: cs[i % cs.length], flat: 1 }));
const books = (x, y, z, w, d, cs, hs) => { const n = cs.length, out = []; let cx = x; for (let i = 0; i < n; i++) { const bw = w / n * (i % 3 === 1 ? .8 : 1.05); out.push({ x: cx, y, w: Math.max(.03, bw - .008), d, h: hs[i % hs.length], z, c: cs[i] }); cx += bw; } return out; };
const ring = (x, y, z, R, n, r, c, a0 = 0, a1 = 6.283) => Array.from({ length: n }, (_, i) => { const a = a0 + (a1 - a0) * i / (n - 1); return { t: 'ell', x: x + Math.cos(a) * R, y: y + Math.sin(a) * R, z, rx: r, ry: r * .7, c, flat: 1 }; });
const slatsX = (x0, x1, y, z, h, n, c, d = .012) => Array.from({ length: n }, (_, i) => ({ x: x0 + (x1 - x0) * (i + .5) / n - .012, y, w: .024, d, h, z, c }));
const slatsY = (y0, y1, x, z, h, n, c, w = .012) => Array.from({ length: n }, (_, i) => ({ x, y: y0 + (y1 - y0) * (i + .5) / n - .012, w, d: .024, h, z, c }));
const pillow = (x, y, z, w, h, c, d = .1) => [{ x, y, w, d, h, z, c }, { x: x + .02, y: y + d - .01, w: w - .04, d: .012, h: .02, z: z + h - .05, c: tone(c, 1.12) }];
const SOFA_BASE = [
  ...legs4(.12, .22, 1.84, .82, .06, Q.walD, .06),
  { x: .06, y: .16, w: 1.88, d: .78, h: .2, z: .06, c: Q.oat },
  { x: .22, y: .38, w: .76, d: .54, h: .1, z: .26, c: Q.lin }, { x: 1.02, y: .38, w: .76, d: .54, h: .1, z: .26, c: Q.lin },
  { x: .22, y: .16, w: .76, d: .22, h: .4, z: .26, c: Q.lin }, { x: 1.02, y: .16, w: .76, d: .22, h: .4, z: .26, c: Q.lin },
  { x: .06, y: .16, w: .16, d: .78, h: .3, z: .26, c: Q.oat }, { x: 1.78, y: .16, w: .16, d: .78, h: .3, z: .26, c: Q.oat }];
export const F60_FUR = {
  f6_rattan_arm: { name: '등나무 팔걸이 의자', grade: 2, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    ...legs4(.2, .24, .74, .78, .28, Q.ratD, .06),
    { x: .18, y: .22, w: .64, d: .62, h: .06, z: .26, c: Q.rat }, { x: .2, y: .8, w: .6, d: .02, h: .05, z: .265, c: Q.ratD },
    { x: .22, y: .32, w: .56, d: .48, h: .08, z: .32, c: Q.lin }, { x: .24, y: .34, w: .52, d: .44, h: .02, z: .4, c: Q.linL },
    { x: .18, y: .2, w: .64, d: .07, h: .5, z: .32, c: Q.ratL }, ...slatsX(.2, .8, .275, .34, .44, 7, Q.ratD), { x: .18, y: .2, w: .64, d: .08, h: .05, z: .82, c: Q.rat },
    { x: .14, y: .22, w: .07, d: .62, h: .05, z: .56, c: Q.rat }, { x: .79, y: .22, w: .07, d: .62, h: .05, z: .56, c: Q.rat },
    { x: .15, y: .76, w: .05, d: .05, h: .26, z: .32, c: Q.ratD }, { x: .8, y: .76, w: .05, d: .05, h: .26, z: .32, c: Q.ratD },
    ...pillow(.32, .28, .42, .34, .24, Q.terra)] },
  f6_linen_sofa: { name: '리넨 모듈 소파', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    ...SOFA_BASE, ...pillow(.3, .34, .36, .3, .26, Q.sage), ...pillow(.62, .34, .36, .24, .22, Q.ivory), ...pillow(1.48, .34, .36, .26, .24, Q.rust),
    { x: 1.78, y: .3, w: .17, d: .5, h: .02, z: .56, c: Q.ind }, { x: 1.93, y: .3, w: .02, d: .5, h: .34, z: .24, c: Q.ind }, ...slatsY(.32, .78, 1.945, .24, .3, 4, Q.indL)] },
  f6_sofa_corner: { name: '리넨 소파 모서리', grade: 2, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    ...legs4(.12, .12, .84, .84, .06, Q.walD, .06), { x: .06, y: .06, w: .88, d: .88, h: .2, z: .06, c: Q.oat },
    { x: .28, y: .28, w: .64, d: .64, h: .1, z: .26, c: Q.lin },
    { x: .06, y: .06, w: .88, d: .22, h: .4, z: .26, c: Q.lin }, { x: .06, y: .28, w: .22, d: .66, h: .4, z: .26, c: Q.lin },
    ...pillow(.32, .26, .36, .3, .26, Q.ind), { x: .26, y: .4, w: .1, d: .26, h: .22, z: .36, c: Q.must }] },
  f6_knit_pouf: { name: '뜨개 둥근 앉은방석', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', pet: 'bed', parts: [
    ...lathe(.5, .5, 0, [[0, 8], [.04, 10], [.22, 10.5], [.28, 9]], Q.oat, { rim: tone(Q.oat, 1.05) }),
    ...[.06, .12, .18, .24].map(z => ({ t: 'ell', x: .5, y: .5, z, rx: 10.4, ry: 5.2, c: Q.oatD, flat: 1, dith: 2 })), { t: 'ell', x: .5, y: .5, z: .295, rx: 2, ry: 1, c: Q.oatD, flat: 1 }] },
  f6_spindle_chair: { name: '살 등받이 원목 의자', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    { x: .22, y: .3, w: .05, d: .05, h: .32, c: Q.wal }, { x: .72, y: .3, w: .05, d: .05, h: .32, c: Q.wal }, { x: .26, y: .74, w: .05, d: .05, h: .32, c: Q.wal }, { x: .68, y: .74, w: .05, d: .05, h: .32, c: Q.wal },
    { x: .24, y: .5, w: .5, d: .03, h: .03, z: .12, c: Q.walD },
    { x: .18, y: .24, w: .64, d: .6, h: .05, z: .32, c: Q.walL }, { x: .2, y: .26, w: .6, d: .56, h: .02, z: .37, c: tone(Q.walL, 1.1) },
    { x: .2, y: .24, w: .06, d: .05, h: .6, z: .37, c: Q.wal }, { x: .74, y: .24, w: .06, d: .05, h: .6, z: .37, c: Q.wal },
    ...slatsX(.26, .74, .25, .37, .54, 5, Q.walL, .03), { x: .18, y: .22, w: .64, d: .07, h: .07, z: .9, c: Q.walL },
    { x: .3, y: .36, w: .4, d: .38, h: .04, z: .39, c: Q.sage }] },
  f6_egg_chair: { name: '매단 등나무 둥지 의자', grade: 3, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', sway: { from: .2 }, parts: [
    ...disc(.5, .5, 0, 9, Q.iron, .03), { x: .16, y: .16, w: .05, d: .05, h: 1.9, z: .04, c: Q.iron, o: .3 },
    { x: .16, y: .16, w: .38, d: .38, h: .04, z: 1.9, c: Q.iron, o: .4 }, { x: .5, y: .5, w: .025, d: .025, h: .4, z: 1.5, c: Q.ironL, o: .45 },
    ...lathe(.5, .5, .2, [[0, 3], [.12, 9], [.36, 12], [.6, 12], [.9, 10], [1.1, 6], [1.24, 2]], Q.rat, { rim: Q.ratD }),
    ...[.4, .6, .8, 1].map(z => ({ t: 'ell', x: .5, y: .5, z: .2 + z, rx: at([[0, 3], [.12, 9], [.36, 12], [.6, 12], [.9, 10], [1.1, 6], [1.24, 2]], z), ry: at([[0, 3], [.12, 9], [.36, 12], [.6, 12], [.9, 10], [1.1, 6], [1.24, 2]], z) / 2, c: Q.ratD, flat: 1, dith: 2 })),
    { t: 'ell', x: .62, y: .62, z: .62, rx: 9, ry: 7, c: '#4a3a28', flat: 1 }, { t: 'ell', x: .64, y: .64, z: .56, rx: 8, ry: 4, c: Q.lin, flat: 1 }, { t: 'ell', x: .58, y: .66, z: .72, rx: 4, ry: 3, c: Q.sage, flat: 1 }] },
  f6_bench_cushion: { name: '방석 얹은 긴 걸상', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    ...legs4(.12, .36, 1.82, .7, .28, Q.oakD, .06), { x: .14, y: .5, w: 1.72, d: .04, h: .04, z: .1, c: Q.oakD },
    { x: .08, y: .32, w: 1.84, d: .46, h: .06, z: .28, c: Q.oak }, { x: .14, y: .36, w: 1.4, d: .38, h: .05, z: .34, c: Q.lin },
    { x: 1.5, y: .34, w: .32, d: .42, h: .1, z: .34, c: Q.rust }, { x: 1.5, y: .34, w: .32, d: .42, h: .02, z: .44, c: Q.terraL }, { x: 1.5, y: .76, w: .32, d: .02, h: .18, z: .2, c: Q.rust }] },
  f6_floor_cushions: { name: '쪽빛 홀치기 방석 더미', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', pet: 'bed', parts: [
    { x: .1, y: .14, w: .78, d: .74, h: .08, c: Q.indD }, { x: .12, y: .16, w: .74, d: .7, h: .01, z: .08, c: Q.ind },
    ...[[.22, .26], [.56, .26], [.22, .58], [.56, .58]].map(([x, y]) => ({ x, y, w: .14, d: .14, h: .01, z: .09, c: Q.indL })),
    { x: .2, y: .22, w: .64, d: .6, h: .08, z: .09, c: Q.oat }, { x: .22, y: .24, w: .6, d: .56, h: .01, z: .17, c: tone(Q.oat, 1.06) }, { x: .48, y: .48, w: .06, d: .06, h: .01, z: .18, c: Q.oatD },
    ...pillow(.24, .18, .18, .44, .2, Q.rust, .14)] },
  f6_teak_daybed: { name: '티크 낮은 데이베드', grade: 3, W: 2, D: 1, layer: 'floor', cat: '침구', use: 'lie', nap: .34, pet: 'bed', parts: [
    ...legs4(.1, .14, 1.84, .82, .16, Q.teak, .07), { x: .08, y: .12, w: 1.84, d: .78, h: .08, z: .16, c: Q.teak },
    { x: .12, y: .16, w: 1.76, d: .7, h: .1, z: .24, c: Q.lin }, { x: .14, y: .18, w: 1.72, d: .66, h: .02, z: .34, c: Q.linL },
    { x: .08, y: .08, w: 1.84, d: .06, h: .3, z: .24, c: Q.teakL }, ...slatsX(.14, 1.86, .14, .26, .26, 14, Q.teak, .01), { x: .08, y: .08, w: 1.84, d: .08, h: .04, z: .54, c: Q.teak },
    { x: .14, y: .2, w: .5, d: .14, h: .14, z: .34, c: Q.sage }, { x: .2, y: .33, w: .38, d: .01, h: .02, z: .44, c: Q.sageL },
    { x: 1.2, y: .4, w: .5, d: .48, h: .03, z: .34, c: Q.ind }, { x: 1.2, y: .86, w: .5, d: .02, h: .16, z: .2, c: Q.ind }, ...slatsX(1.22, 1.68, .87, .14, .06, 6, Q.indL)] },
  f6_low_bed: { name: '낮은 원목 침대', grade: 3, W: 2, D: 2, layer: 'floor', cat: '침구', use: 'lie', nap: .36, parts: [
    { x: .08, y: .08, w: 1.84, d: 1.84, h: .14, c: Q.oak }, { x: .08, y: .08, w: 1.84, d: 1.84, h: .02, z: .14, c: Q.oakL },
    { x: .14, y: .14, w: 1.72, d: 1.72, h: .14, z: .14, c: Q.linL },
    { x: .06, y: .04, w: 1.88, d: .1, h: .6, c: Q.oakD }, { x: .1, y: .08, w: 1.8, d: .04, h: .5, z: .06, c: Q.oak },
    { x: .22, y: .18, w: .66, d: .3, h: .14, z: .28, c: Q.ivory }, { x: 1.1, y: .18, w: .66, d: .3, h: .14, z: .28, c: Q.ivory },
    { x: .32, y: .4, w: .5, d: .12, h: .14, z: .3, c: Q.sage }, { x: 1.2, y: .4, w: .5, d: .12, h: .14, z: .3, c: Q.oat },
    { x: .12, y: .7, w: 1.76, d: 1.2, h: .04, z: .28, c: Q.lin }, { x: .12, y: 1.86, w: 1.76, d: .04, h: .14, z: .18, c: Q.lin },
    { x: .12, y: 1.36, w: 1.76, d: .42, h: .02, z: .32, c: Q.rust }, { x: .12, y: 1.36, w: .02, d: .42, h: .14, z: .2, c: Q.rust }, { x: 1.86, y: 1.36, w: .02, d: .42, h: .14, z: .2, c: Q.rust }] },
  f6_round_side: { name: '세 다리 둥근 곁탁자', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', top: .52, parts: [
    { x: .32, y: .3, w: .05, d: .05, h: .46, c: Q.walD, o: .5 }, { x: .64, y: .36, w: .05, d: .05, h: .46, c: Q.walD, o: .8 }, { x: .42, y: .66, w: .05, d: .05, h: .46, c: Q.walD, o: 1.1 },
    ...disc(.5, .5, .2, 7, Q.wal, .03).map(p => ({ ...p, o: .95 })), ...disc(.5, .5, .46, 11, Q.oak).map(p => ({ ...p, o: 2 }))] },
  f6_round_coffee: { name: '둥근 원목 낮은 탁자', grade: 2, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', top: .3, parts: [
    ...lathe(.5, .5, 0, [[0, 9], [.2, 9]], Q.wal, { rim: Q.wal }), ...disc(.5, .5, .2, 14, Q.oak, .05).map(p => ({ ...p, o: 2 })), { t: 'ell', x: .5, y: .5, z: .254, rx: 9, ry: 4.5, c: tone(Q.oak, .95), flat: 1, o: 2.1 }] },
  f6_trav_coffee: { name: '돌 낮은 차탁', grade: 3, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', top: .3, parts: [
    { x: .3, y: .28, w: 1.4, d: .44, h: .22, c: Q.travD }, { x: .14, y: .16, w: 1.72, d: .68, h: .08, z: .22, c: Q.trav }, { x: .16, y: .18, w: 1.68, d: .64, h: .005, z: .3, c: Q.travL },
    ...[[.4, .3], [.9, .5], [1.4, .26], [.6, .66], [1.6, .64]].map(([x, y]) => ({ x, y, w: .08, d: .03, h: .005, z: .305, c: Q.travD }))] },
  f6_console: { name: '좁은 원목 콘솔', grade: 2, W: 2, D: 1, layer: 'floor', cat: '수납', top: .66, parts: [
    { x: .12, y: .2, w: .05, d: .05, h: .62, c: Q.wal }, { x: 1.83, y: .2, w: .05, d: .05, h: .62, c: Q.wal }, { x: .12, y: .5, w: .05, d: .05, h: .62, c: Q.wal }, { x: 1.83, y: .5, w: .05, d: .05, h: .62, c: Q.wal },
    { x: .14, y: .2, w: 1.72, d: .34, h: .03, z: .14, c: Q.walL }, ...books(.3, .24, .17, .5, .24, [Q.book5, Q.book2, Q.book4], [.06, .05, .07]).map(b => ({ ...b, h: .05 })),
    { x: 1.2, y: .24, w: .4, d: .26, h: .14, z: .17, c: Q.rat }, { x: 1.2, y: .24, w: .4, d: .26, h: .02, z: .31, c: Q.ratD },
    { x: .08, y: .16, w: 1.84, d: .42, h: .06, z: .62, c: Q.wal }, { x: .1, y: .18, w: 1.8, d: .38, h: .005, z: .68, c: Q.walL }] },
  f6_nest_tables: { name: '겹쳐 놓는 탁자 한 벌', grade: 2, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', top: .48, parts: [
    ...legs4(.44, .44, .82, .82, .32, Q.iron, .04), { x: .42, y: .42, w: .44, d: .44, h: .04, z: .32, c: Q.wal },
    ...legs4(.14, .14, .62, .62, .44, Q.iron, .04), { x: .12, y: .12, w: .54, d: .54, h: .04, z: .44, c: Q.oak }, { x: .14, y: .14, w: .5, d: .5, h: .005, z: .48, c: Q.oakL }] },
  f6_desk: { name: '서랍 달린 원목 책상', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', top: .7, parts: [
    { x: .14, y: .16, w: .06, d: .06, h: .62, c: Q.oakD }, { x: .14, y: .72, w: .06, d: .06, h: .62, c: Q.oakD }, { x: 1.8, y: .16, w: .06, d: .06, h: .62, c: Q.oakD }, { x: 1.8, y: .72, w: .06, d: .06, h: .62, c: Q.oakD },
    { x: 1.2, y: .16, w: .64, d: .62, h: .3, z: .32, c: Q.oak }, { x: 1.24, y: .78, w: .56, d: .01, h: .12, z: .44, c: Q.oakD }, { x: 1.46, y: .79, w: .12, d: .01, h: .02, z: .5, c: Q.brass },
    { x: .1, y: .12, w: 1.8, d: .7, h: .06, z: .62, c: Q.oak }, { x: .12, y: .14, w: 1.76, d: .66, h: .005, z: .68, c: Q.oakL },
    { x: .3, y: .3, w: .46, d: .32, h: .01, z: .685, c: Q.paper }, { x: .34, y: .34, w: .3, d: .02, h: .005, z: .695, c: Q.char }, { x: .8, y: .4, w: .14, d: .03, h: .02, z: .685, c: Q.wal }] },
  f6_open_shelf: { name: '원목 트인 책장', grade: 2, W: 1, D: 1, layer: 'floor', cat: '수납', top: 1.62, parts: [
    { x: .14, y: .14, w: .05, d: .44, h: 1.62, c: Q.oakD }, { x: .81, y: .14, w: .05, d: .44, h: 1.62, c: Q.oakD },
    { x: .19, y: .14, w: .62, d: .03, h: 1.6, c: tone(Q.oak, .9) },
    ...[0, .4, .8, 1.2, 1.58].map(z => ({ x: .14, y: .14, w: .72, d: .44, h: .04, z, c: Q.oak })),
    ...books(.22, .2, .04, .4, .3, [Q.book1, Q.book4, Q.book5, Q.book2], [.3, .26, .32, .24]), ...lathe(.7, .38, .04, [[0, 2.6], [.08, 3.6], [.2, 2.4], [.24, 1.6]], Q.glaze),
    { x: .22, y: .2, w: .3, d: .3, h: .06, z: .44, c: Q.book2 }, { x: .23, y: .2, w: .28, d: .3, h: .05, z: .5, c: Q.book5 }, ...lathe(.66, .36, .44, [[0, 3], [.12, 3.6]], Q.ivory, { open: '#4e3a2c' }),
    ...leaf(.6, .42, .64, 2.6, Q.leaf), ...leaf(.72, .32, .68, 2.4, Q.leafL), { x: .64, y: .5, w: .02, d: .02, h: .3, z: .32, c: Q.leaf }, { x: .74, y: .46, w: .02, d: .02, h: .36, z: .2, c: Q.leafL },
    ...books(.4, .2, .84, .38, .3, [Q.book3, Q.book1, Q.book5, Q.book4, Q.book2], [.28, .32, .26, .3, .27]), { x: .24, y: .26, w: .12, d: .12, h: .1, z: .84, c: Q.brass },
    ...lathe(.34, .36, 1.24, [[0, 3], [.12, 4.4], [.22, 2.6], [.28, 1.6]], Q.terra), { x: .56, y: .22, w: .22, d: .24, h: .14, z: 1.24, c: Q.rat }, { x: .56, y: .22, w: .22, d: .24, h: .02, z: 1.38, c: Q.ratD }] },
  f6_cane_sideboard: { name: '등나무 문 낮은 장', grade: 3, W: 2, D: 1, layer: 'floor', cat: '수납', top: .62, parts: [
    ...legs4(.14, .26, 1.8, .74, .12, Q.walD, .06), { x: .08, y: .2, w: 1.84, d: .6, h: .5, z: .12, c: Q.wal },
    ...[.12, .58, 1.04, 1.5].flatMap(x => [{ x, y: .8, w: .42, d: .01, h: .42, z: .16, c: Q.ratL }, ...slatsX(x + .02, x + .4, .805, .16, .42, 6, Q.ratD, .005), { x: x + .02, y: .805, w: .38, d: .005, h: .02, z: .36, c: Q.ratD }]),
    { x: .5, y: .815, w: .03, d: .01, h: .08, z: .34, c: Q.brass }, { x: .96, y: .815, w: .03, d: .01, h: .08, z: .34, c: Q.brass }, { x: 1.42, y: .815, w: .03, d: .01, h: .08, z: .34, c: Q.brass },
    { x: .06, y: .18, w: 1.88, d: .64, h: .04, z: .6, c: Q.walL }] },
  f6_ladder_shelf: { name: '기대 세운 사다리 선반', grade: 1, W: 1, D: 1, layer: 'floor', cat: '수납', parts: [
    { x: .14, y: .5, w: .05, d: .05, h: 1.6, c: Q.oak }, { x: .78, y: .5, w: .05, d: .05, h: 1.6, c: Q.oak },
    ...[.4, .8, 1.2].map(z => ({ x: .14, y: .5, w: .69, d: .04, h: .04, z, c: Q.oakD })),
    { x: .2, y: .46, w: .56, d: .1, h: .02, z: 1.24, c: Q.oat }, { x: .2, y: .55, w: .56, d: .02, h: .4, z: .86, c: Q.oat }, ...slatsX(.22, .74, .565, .86, .4, 5, Q.oatD, .005),
    { x: .24, y: .45, w: .4, d: .12, h: .02, z: .84, c: Q.rust }, { x: .24, y: .56, w: .4, d: .02, h: .34, z: .52, c: Q.rust },
    ...lathe(.5, .3, 0, [[0, 4], [.18, 5]], Q.ivory, { open: '#4e3a2c' }), ...leaf(.44, .36, .3, 3.4, Q.leaf), ...leaf(.56, .24, .36, 3, Q.leafL), ...leaf(.5, .32, .42, 2.6, Q.leafD)] },
  f6_baskets: { name: '엮은 수납 바구니 셋', grade: 1, W: 1, D: 1, layer: 'floor', cat: '수납', parts: [
    ...lathe(.34, .38, 0, [[0, 6], [.24, 7]], Q.rat, { open: Q.ratD }), ...[.06, .12, .18].map(z => ({ t: 'ell', x: .34, y: .38, z, rx: 6.6, ry: 3.3, c: Q.ratD, flat: 1, dith: 2 })),
    { x: .26, y: .3, w: .2, d: .18, h: .1, z: .2, c: Q.lin },
    ...lathe(.66, .62, 0, [[0, 5], [.18, 5.6]], Q.sageD, { open: '#4e4434' }), ...[.06, .12].map(z => ({ t: 'ell', x: .66, y: .62, z, rx: 5.4, ry: 2.7, c: Q.sage, flat: 1, dith: 2 })),
    ...lathe(.68, .28, 0, [[0, 4], [.14, 4.4]], Q.ratL, { open: Q.ratD })] },
  f6_clothes_rack: { name: '옷 걸린 원목 행거', grade: 2, W: 2, D: 1, layer: 'floor', cat: '수납', parts: [
    { x: .14, y: .4, w: .06, d: .06, h: 1.5, c: Q.oak }, { x: 1.8, y: .4, w: .06, d: .06, h: 1.5, c: Q.oak }, { x: .1, y: .3, w: .14, d: .26, h: .04, c: Q.oakD }, { x: 1.76, y: .3, w: .14, d: .26, h: .04, c: Q.oakD },
    { x: .14, y: .41, w: 1.72, d: .04, h: .04, z: 1.42, c: Q.oak },
    ...[[.36, Q.lin, .8], [.56, Q.sage, .9], [.78, Q.oat, .7], [1.0, Q.ind, .95], [1.24, Q.rust, .75], [1.48, Q.ivory, .85]].flatMap(([x, c, h]) => [
      { x: x + .07, y: .42, w: .02, d: .02, h: .06, z: 1.38, c: Q.brassD }, { x, y: .34, w: .16, d: .18, h, z: 1.38 - h, c }, { x: x - .02, y: .36, w: .2, d: .14, h: .05, z: 1.33, c: tone(c, .9) }]),
    { x: .3, y: .28, w: 1.4, d: .3, h: .03, z: .14, c: Q.oakD }, { x: .4, y: .32, w: .22, d: .16, h: .1, z: .17, c: Q.char }, { x: .7, y: .32, w: .22, d: .16, h: .08, z: .17, c: Q.terraD }] },
  f6_glass_cabinet: { name: '유리문 그릇 진열장', grade: 3, W: 1, D: 1, layer: 'floor', cat: '수납', parts: [
    { x: .14, y: .14, w: .72, d: .46, h: .1, c: Q.walD }, { x: .14, y: .14, w: .72, d: .46, h: 1.44, z: .1, c: Q.wal, o: .2 },
    { x: .2, y: .18, w: .6, d: .4, h: 1.3, z: .16, c: '#3c2c22', o: .25 },
    ...[.52, .94].map(z => ({ x: .2, y: .18, w: .6, d: .4, h: .03, z, c: Q.walL, o: .3 })),
    ...lathe(.34, .4, .19, [[0, 2.4], [.12, 3.6], [.24, 2], [.3, 2.2]], Q.glaze), ...lathe(.62, .38, .19, [[0, 3], [.14, 3.4]], Q.ivory, { open: Q.ivoryD }),
    ...lathe(.4, .38, .55, [[0, 3.6], [.06, 4.4]], Q.ivory, { open: Q.ivoryD }), ...lathe(.66, .4, .55, [[0, 2], [.16, 3.4], [.26, 1.4]], Q.terra),
    ...lathe(.5, .4, .97, [[0, 2.4], [.18, 4], [.3, 2.6]], Q.sage), { x: .24, y: .5, w: .12, d: .1, h: .14, z: .97, c: Q.char },
    { x: .14, y: .14, w: .72, d: .46, h: .06, z: 1.54, c: Q.walL },
    { x: .18, y: .59, w: .64, d: .01, h: 1.36, z: .14, c: '#cfe0e0', a: .55, o: 9 }, { x: .49, y: .6, w: .02, d: .01, h: 1.36, z: .14, c: Q.walD, o: 9.1 },
    { x: .18, y: .6, w: .64, d: .01, h: .04, z: 1.48, c: Q.walD, o: 9.1 }, { x: .24, y: .605, w: .04, d: .005, h: .5, z: .8, c: '#eef6f6', o: 9.2 }, { x: .43, y: .61, w: .03, d: .01, h: .1, z: .76, c: Q.brass, o: 9.3 }] },
  f6_paper_floorlamp: { name: '둥근 한지 스탠드', grade: 1, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, parts: [
    { x: .3, y: .48, w: .04, d: .04, h: .78, c: Q.wal, o: .5 }, { x: .64, y: .44, w: .04, d: .04, h: .78, c: Q.wal, o: .6 }, { x: .48, y: .68, w: .04, d: .04, h: .78, c: Q.wal, o: 1.3 },
    { x: .3, y: .44, w: .4, d: .28, h: .03, z: .3, c: Q.wal, o: .9 },
    ...lathe(.5, .54, .76, [[0, 2], [.06, 7.5], [.16, 10], [.3, 10], [.42, 7.5], [.48, 3]], Q.paper),
    ...[.86, .98, 1.1].map((z, i) => ({ t: 'ell', x: .5, y: .54, z, rx: [9.4, 10.1, 9.4][i], ry: [4.7, 5.05, 4.7][i], c: tone(Q.paper, .86), flat: 1, o: 3 + i })),
    ...[.86, .98, 1.1].map((z, i) => ({ t: 'ell', x: .5, y: .54, z: z + .02, rx: [9.4, 10.1, 9.4][i], ry: [4.7, 5.05, 4.7][i] - .6, c: Q.paper, flat: 1, o: 3.01 + i })),
    { x: .48, y: .52, w: .04, d: .04, h: .06, z: 1.24, c: Q.wal, o: 7 }] },
  f6_drum_floorlamp: { name: '천 갓 놋 스탠드', grade: 2, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, parts: [
    ...disc(.5, .5, 0, 8, Q.brassD, .04), { x: .48, y: .48, w: .04, d: .04, h: 1.1, z: .04, c: Q.brass },
    ...lathe(.5, .5, 1.04, [[0, 9.5], [.34, 8.5]], Q.lin, { rim: Q.linD, open: Q.glow }), { t: 'ell', x: .5, y: .5, z: 1.035, rx: 9.5, ry: 4.75, c: Q.glow, flat: 1, o: -1 }] },
  f6_rattan_floorlamp: { name: '등나무 갓 큰 스탠드', grade: 3, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, parts: [
    ...disc(.5, .5, 0, 6, Q.iron, .03), { x: .48, y: .48, w: .035, d: .035, h: 1.2, z: .04, c: Q.iron },
    ...lathe(.5, .5, 1.02, [[0, 13], [.08, 12], [.24, 8], [.36, 3], [.4, 1.5]], Q.rat, { hi: 1 }),
    ...[.06, .14, .22].map(z => ({ t: 'ell', x: .5, y: .5, z: 1.02 + z, rx: at([[0, 13], [.08, 12], [.24, 8], [.36, 3]], z), ry: at([[0, 13], [.08, 12], [.24, 8], [.36, 3]], z) / 2, c: Q.ratD, flat: 1, dith: 2 })),
    { t: 'ell', x: .5, y: .5, z: 1.015, rx: 11, ry: 5.5, c: Q.glow, flat: 1, o: -1 }] },
  f6_brass_oil_lamp: { name: '층층 놋 기름 등잔대', grade: 3, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, glowC: [255, 200, 120], anim: { per: 2.4, glow: true }, parts: [
    ...disc(.5, .5, 0, 8, Q.brassD, .04), ...lathe(.5, .5, .05, [[0, 4], [.06, 2], [.12, 1.6]], Q.brass), { x: .475, y: .475, w: .05, d: .05, h: .92, z: .16, c: Q.brass },
    ...[[.42, 9], [.72, 7], [1.0, 5]].flatMap(([z, r]) => [...disc(.5, .5, z, r, Q.brass, .03), ...ring(.5, .5, z + .07, r / 38, 7, .9, Q.flame, 0, 5.4), ...ring(.5, .5, z + .1, r / 38, 7, .5, Q.flameW, 0, 5.4).map(p => ({ ...p, an: [.01, 0, 0] }))]),
    ...lathe(.5, .5, 1.08, [[0, 2], [.08, 2.6], [.16, 1]], Q.brass, { hi: 1 }), { t: 'ell', x: .5, y: .5, z: 1.3, rx: 1.2, ry: 1.6, c: Q.flame, flat: 1 }] },
  f6_iron_lantern: { name: '철 테 바닥 등롱', grade: 1, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, yard: true, anim: { per: 3, glow: true }, parts: [
    { x: .32, y: .32, w: .36, d: .36, h: .04, c: Q.iron }, ...legs4(.32, .32, .64, .64, .5, Q.iron, .04, .04),
    { x: .34, y: .34, w: .32, d: .32, h: .46, z: .04, c: '#dfe8e4', a: .35 }, ...lathe(.5, .5, .06, [[0, 3], [.16, 3]], Q.ivory), { t: 'ell', x: .5, y: .5, z: .28, rx: 1.2, ry: 1.8, c: Q.flame, flat: 1, an: [.01, .0, 0] },
    { x: .3, y: .3, w: .4, d: .4, h: .04, z: .54, c: Q.iron }, { x: .36, y: .36, w: .28, d: .28, h: .06, z: .58, c: Q.ironL }, { x: .47, y: .47, w: .06, d: .06, h: .1, z: .64, c: Q.iron }] },
  f6_monstera: { name: '구멍잎 화분', grade: 2, W: 1, D: 1, layer: 'floor', cat: '화분', parts: [
    ...lathe(.5, .5, 0, [[0, 6], [.12, 7.4], [.3, 8.4]], Q.terra, { open: '#4e3a2c', rim: Q.terraL }),
    ...[[.44, .54, .54], [.56, .44, .66], [.5, .5, .78], [.4, .4, .6], [.6, .6, .5]].map(([x, y, h]) => ({ x, y, w: .025, d: .025, h, z: .3, c: Q.leafD })),
    ...leaf(.3, .66, .82, 6.5, Q.leaf, 2.2), ...leaf(.7, .3, .96, 6.5, Q.leafD, -.8), ...leaf(.5, .46, 1.12, 7, Q.leafL, -2), ...leaf(.28, .32, 1, 5.5, Q.leafD, 3.5), ...leaf(.72, .7, .84, 5.5, Q.leaf, .8), ...leaf(.56, .6, 1.02, 5, Q.leafL, 1.4)] },
  f6_olive_tree: { name: '올리브 나무 화분', grade: 2, W: 1, D: 1, layer: 'floor', cat: '화분', parts: [
    ...lathe(.5, .5, 0, [[0, 6], [.34, 7]], Q.char, { open: '#4e3a2c', rim: Q.charL }),
    { x: .48, y: .5, w: .04, d: .04, h: .7, z: .34, c: Q.walD }, { x: .5, y: .46, w: .03, d: .03, h: .4, z: .8, c: Q.walD }, { x: .44, y: .52, w: .03, d: .03, h: .36, z: .9, c: Q.walD },
    ...tuft(.5, .5, 1.1, [[-.16, .1, 0, 4], [.14, -.1, .06, 4], [0, 0, .2, 4.6], [-.1, -.14, .32, 3.6], [.12, .14, .28, 3.6], [-.2, .02, .2, 3], [.2, -.02, .16, 3.2], [.02, .04, .42, 3.4], [-.04, .16, .06, 3], [.06, -.18, .3, 3]],
      [Q.olive, tone(Q.olive, .82), Q.oliveL, Q.olive, tone(Q.olive, .82), Q.oliveL, Q.olive, Q.oliveL, tone(Q.olive, .82), Q.olive]),
    ...tuft(.5, .5, 1.12, [[-.12, .12, .04, 1], [.16, -.06, .12, 1], [.04, .06, .3, 1], [-.08, -.1, .38, 1]], [tone(Q.oliveL, 1.15)])] },
  f6_pampas_vase: { name: '마른 억새 큰 화병', grade: 2, W: 1, D: 1, layer: 'floor', cat: '화분', parts: [
    ...lathe(.5, .5, 0, [[0, 4], [.1, 7.5], [.3, 8.5], [.48, 6], [.58, 3], [.66, 3.4]], Q.clay, { open: '#5a4a3a' }),
    ...[[-.12, .1, .7], [.12, -.12, .76], [.0, .0, .86], [.16, .12, .6], [-.16, -.1, .66]].flatMap(([dx, dy, h], i) => [
      ...Array.from({ length: 6 }, (_, k) => ({ x: .49 + dx * k / 6, y: .49 + dy * k / 6, w: .02, d: .02, h: h / 6 + .01, z: .64 + h * k / 6, c: i % 2 ? Q.dry : Q.pampasD })),
      ...tuft(.5 + dx * 1.2, .5 + dy * 1.2, .64 + h, [[0, 0, 0, 2.2], [.02, -.02, .08, 2], [-.02, .02, .15, 1.8], [0, 0, .22, 1.4]], [Q.pampas, tone(Q.pampas, 1.08), Q.pampasD])])] },
  f6_banana_plant: { name: '파초 화분', grade: 3, W: 1, D: 1, layer: 'floor', cat: '화분', parts: [
    ...lathe(.5, .5, 0, [[0, 7], [.3, 8.5]], Q.ivoryD, { open: '#4e3a2c', rim: Q.ivory }),
    ...[[.4, .56, 1.3, 2.4], [.58, .42, 1.5, -.7], [.52, .58, 1.1, 1.2], [.44, .42, 1.4, 3.6]].flatMap(([x, y, h, a], i) => {
      const ex = .5 + Math.cos(a) * .32, ey = .5 + Math.sin(a) * .32, c = [Q.leaf, Q.leafL, Q.leafD, Q.leaf][i];
      return [{ x, y, w: .03, d: .03, h: h * .5, z: .3, c: Q.leafD },
        ...Array.from({ length: 5 }, (_, k) => ({ t: 'ell', x: x + (ex - x) * k / 4, y: y + (ey - y) * k / 4, z: .3 + h * (.5 + .45 * Math.sin(k / 4 * 2.6)), rx: 3.6 - Math.abs(k - 2) * .5, ry: 3, c: k % 2 ? c : tone(c, .9), flat: 1 })),
        ...Array.from({ length: 4 }, (_, k) => ({ t: 'ell', x: x + (ex - x) * (k + .5) / 4, y: y + (ey - y) * (k + .5) / 4, z: .32 + h * (.5 + .45 * Math.sin((k + .5) / 4 * 2.6)), rx: .8, ry: .8, c: tone(c, 1.2), flat: 1 }))];
    })] },
  f6_plant_stand: { name: '층층 화분대와 덩굴', grade: 2, W: 1, D: 1, layer: 'floor', cat: '화분', parts: [
    { x: .2, y: .3, w: .05, d: .05, h: 1, c: Q.oakD }, { x: .74, y: .3, w: .05, d: .05, h: 1, c: Q.oakD }, { x: .2, y: .62, w: .05, d: .05, h: .5, c: Q.oakD }, { x: .74, y: .62, w: .05, d: .05, h: .5, c: Q.oakD },
    { x: .18, y: .28, w: .64, d: .44, h: .04, z: .48, c: Q.oak }, { x: .18, y: .28, w: .64, d: .24, h: .04, z: .96, c: Q.oak }, { x: .18, y: .28, w: .64, d: .44, h: .04, z: .08, c: Q.oak },
    ...lathe(.34, .48, .52, [[0, 3.2], [.16, 4]], Q.terra, { open: '#4e3a2c' }), ...lathe(.64, .5, .52, [[0, 3], [.14, 3.6]], Q.ivory, { open: '#4e3a2c' }), ...lathe(.5, .4, 1, [[0, 3], [.16, 3.8]], Q.sage, { open: '#4e3a2c' }),
    ...lathe(.46, .52, .12, [[0, 4], [.2, 4.6]], Q.clay, { open: '#4e3a2c' }),
    ...tuft(.34, .48, .74, [[0, 0, 0, 2.6], [-.06, .04, .06, 2], [.05, -.04, .04, 2]], [Q.leafL, Q.leaf]), ...tuft(.64, .5, .7, [[0, 0, 0, 2.2], [.04, .04, .06, 1.8]], [Q.olive, Q.oliveL]),
    ...tuft(.46, .52, .36, [[0, 0, 0, 3], [-.06, .06, .04, 2.4], [.06, -.04, .06, 2.4]], [Q.leaf, Q.leafD]),
    ...[[.3, .66], [.5, .62], [.64, .3]].flatMap(([x, y], i) => Array.from({ length: 6 }, (_, k) => ({ t: 'ell', x: x + (i - 1) * .04 * k / 5, y, z: 1.14 - k * .14, rx: 1.6, ry: 1.2, c: k % 2 ? Q.leafL : Q.leaf, flat: 1 }))),
    ...tuft(.5, .4, 1.2, [[0, 0, 0, 2.4], [-.06, .06, -.04, 2], [.06, -.04, -.02, 2]], [Q.leaf, Q.leafL])] },
  f6_snake_plant: { name: '칼잎 바구니 화분', grade: 1, W: 1, D: 1, layer: 'floor', cat: '화분', parts: [
    ...lathe(.5, .5, 0, [[0, 6], [.3, 7.5]], Q.rat, { open: '#4e3a2c' }), ...[.08, .16, .24].map(z => ({ t: 'ell', x: .5, y: .5, z, rx: at([[0, 6], [.3, 7.5]], z), ry: at([[0, 6], [.3, 7.5]], z) / 2, c: Q.ratD, flat: 1, dith: 2 })),
    ...[[.42, .5, .7], [.5, .44, .86], [.56, .54, .64], [.46, .58, .54], [.58, .42, .74], [.38, .42, .6]].flatMap(([x, y, h], i) => [
      { x, y, w: .05, d: .03, h, z: .28, c: i % 2 ? Q.leaf : Q.leafD }, { x: x + .01, y: y + .025, w: .03, d: .005, h: h * .8, z: .3, c: i % 2 ? '#a9b46c' : Q.leafL }])] },
  f6_s_dried_vase: { name: '마른 꽃 작은 화병', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    ...lathe(.5, .5, 0, [[0, 3], [.08, 4.4], [.18, 3.6], [.26, 1.6], [.3, 2]], Q.glaze, { open: '#4e4a42' }),
    { x: .47, y: .5, w: .02, d: .02, h: .26, z: .28, c: Q.dry }, { x: .53, y: .47, w: .02, d: .02, h: .22, z: .28, c: Q.oliveL }, { x: .5, y: .54, w: .02, d: .02, h: .18, z: .28, c: Q.dry },
    ...tuft(.5, .5, .52, [[-.04, .02, 0, 2], [.05, -.04, -.04, 1.6], [.01, .06, -.08, 1.6]], [Q.wineL, Q.dry, Q.pampas])] },
  f6_s_book_candle: { name: '책 더미와 놋 촛대', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', glow: true, anim: { per: 2.6, glow: true }, parts: [
    { x: .2, y: .3, w: .44, d: .34, h: .05, c: Q.book2 }, { x: .22, y: .32, w: .4, d: .3, h: .04, z: .05, c: Q.book5 }, { x: .21, y: .3, w: .38, d: .32, h: .05, z: .09, c: Q.book1 },
    ...disc(.7, .7, 0, 3.6, Q.brass, .02), { x: .68, y: .68, w: .05, d: .05, h: .1, z: .02, c: Q.brass }, { x: .67, y: .67, w: .07, d: .07, h: .22, z: .12, c: Q.ivory, o: 3 }, { t: 'ell', x: .705, y: .705, z: .39, rx: .9, ry: 1.6, c: Q.flame, flat: 1, an: [.01, 0, 0], o: 3.1 }] },
  f6_s_ceramics: { name: '흙빛 도자 한 쌍', grade: 2, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    ...lathe(.36, .4, 0, [[0, 3], [.1, 4.6], [.24, 4], [.34, 1.6], [.4, 2]], Q.ivory, { open: Q.ivoryD }), ...lathe(.64, .62, 0, [[0, 3.5], [.06, 4.5], [.14, 4.2], [.18, 3.4]], Q.terraD, { open: '#4e3a2c' }),
    { x: .6, y: .26, w: .18, d: .16, h: .04, c: Q.oak }] },
  f6_s_teapot: { name: '무쇠 주전자와 찻잔', grade: 2, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    { x: .26, y: .3, w: .4, d: .34, h: .02, c: Q.walD }, ...lathe(.46, .47, .02, [[0, 4], [.08, 5.6], [.18, 5], [.22, 2.4]], Q.char, { hi: 1 }), { x: .44, y: .45, w: .04, d: .04, h: .04, z: .26, c: Q.charL },
    { x: .52, y: .38, w: .08, d: .03, h: .03, z: .12, c: Q.char }, { x: .36, y: .44, w: .02, d: .02, h: .08, z: .18, c: Q.char }, { x: .52, y: .44, w: .02, d: .02, h: .08, z: .18, c: Q.char },
    ...lathe(.7, .62, .02, [[0, 1.6], [.06, 2.2]], Q.ivory, { open: Q.must }), ...lathe(.32, .68, .02, [[0, 1.6], [.06, 2.2]], Q.ivory, { open: Q.must })] },
  f6_s_fruit: { name: '과일 담은 나무 그릇', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    ...lathe(.5, .5, 0, [[0, 3], [.04, 6], [.08, 7]], Q.wal, { open: Q.walD }),
    ...tuft(.5, .5, .1, [[-.08, .04, 0, 2.2], [.08, -.04, 0, 2.2], [0, .08, .02, 2], [.02, -.1, .02, 2], [0, 0, .06, 2.2]], [Q.must, Q.rust, Q.oliveL, '#d68a3c', Q.wineL])] },
  f6_s_succulent: { name: '다육 작은 화분 셋', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    ...[[.3, .36, Q.terra], [.62, .34, Q.ivory], [.46, .66, Q.char]].flatMap(([x, y, c]) => [...lathe(x, y, 0, [[0, 2.6], [.1, 3]], c, { open: '#4e3a2c' }),
      ...tuft(x, y, .14, [[0, 0, 0, 1.8], [-.04, .02, .02, 1.4], [.04, -.02, .02, 1.4], [0, 0, .06, 1.2]], [Q.sage, Q.sageL, '#8fa89a'])])] },
  f6_s_jar_candle: { name: '유리 단지 향초', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', glow: true, anim: { per: 3, glow: true }, parts: [
    ...lathe(.5, .5, 0, [[0, 3.6], [.18, 3.6]], Q.ivory, { open: '#e8dcc0' }), { x: .43, y: .48, w: .12, d: .04, h: .04, z: .06, c: Q.sage }, { t: 'ell', x: .5, y: .5, z: .22, rx: .8, ry: 1.4, c: Q.flame, flat: 1, an: [.01, 0, 0] },
    { x: .66, y: .58, w: .1, d: .1, h: .04, c: Q.wal }] },
  f6_s_music_box: { name: '태엽 소리 상자', grade: 3, W: 1, D: 1, layer: 'surface', cat: '악기', anim: { per: 2 }, parts: [
    { x: .2, y: .26, w: .6, d: .48, h: .14, c: Q.wal }, { x: .22, y: .28, w: .56, d: .44, h: .01, z: .14, c: Q.walL },
    ...disc(.5, .5, .15, 6.5, Q.char, .01), { t: 'ell', x: .5, y: .5, z: .17, rx: 1.4, ry: .7, c: Q.must, flat: 1 },
    { x: .66, y: .3, w: .04, d: .04, h: .1, z: .15, c: Q.brass }, { x: .5, y: .3, w: .18, d: .03, h: .03, z: .24, c: Q.brass, an: [.01, 0, 0] },
    { x: .2, y: .2, w: .16, d: .1, h: .3, z: .14, c: Q.brassD }, { t: 'ell', x: .3, y: .16, z: .5, rx: 5, ry: 3.6, c: Q.brass }, { t: 'ell', x: .28, y: .18, z: .5, rx: 3, ry: 2, c: Q.brassD, flat: 1 }] },
  f6_r_jute: { name: '둥근 황마 깔개', grade: 1, W: 2, D: 2, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    ...[[30, Q.oatD], [28.6, Q.oat], [25, tone(Q.oat, .92)], [23.6, Q.oat], [19, tone(Q.oat, .92)], [17.6, Q.oat], [13, tone(Q.oat, .92)], [11.6, Q.oat], [7, tone(Q.oat, .92)], [5.6, Q.oat]]
      .map(([r, c], i) => ({ t: 'ell', x: 1, y: 1, z: .005 + i * .001, rx: r, ry: r * .5, c, flat: 1 }))] },
  f6_r_berber: { name: '마름모 줄 흰 깔개', grade: 2, W: 2, D: 2, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    { x: .12, y: .12, w: 1.76, d: 1.76, h: .012, c: Q.linL },
    ...Array.from({ length: 4 }, (_, i) => Array.from({ length: 4 }, (_, j) => { const cx = .34 + i * .44, cy = .34 + j * .44; return [[-.16, 0], [-.08, -.08], [0, -.16], [.08, -.08], [.16, 0], [.08, .08], [0, .16], [-.08, .08]].map(([dx, dy]) => ({ x: cx + dx - .03, y: cy + dy - .03, w: .04, d: .04, h: .004, z: .012, c: Q.charL })); }).flat()).flat(),
    ...slatsX(.12, 1.88, 1.88, 0, .01, 22, Q.linD, .06), ...slatsY(.12, 1.88, 1.88, 0, .01, 22, Q.linD, .06)] },
  f6_r_faded: { name: '빛바랜 꽃무늬 깔개', grade: 3, W: 2, D: 2, layer: 'rug', cat: '깔개', parts: [
    { x: .1, y: .1, w: 1.8, d: 1.8, h: .012, c: Q.terraD }, { x: .18, y: .18, w: 1.64, d: 1.64, h: .002, z: .012, c: Q.ind },
    { x: .26, y: .26, w: 1.48, d: 1.48, h: .002, z: .014, c: Q.terra }, { x: .3, y: .3, w: 1.4, d: 1.4, h: .002, z: .016, c: tone(Q.terra, 1.08) },
    ...[[.7, .1], [.5, .3], [.3, .5]].map(([o, s]) => ({ x: .3 + o - .3 + .4, y: 1 - s - .1, w: .2 + (1 - o) * .0, d: .2, h: .002, z: .018, c: Q.oat })),
    { x: .76, y: .76, w: .48, d: .48, h: .002, z: .018, c: Q.indD }, { x: .86, y: .86, w: .28, d: .28, h: .002, z: .02, c: Q.oat }, { x: .95, y: .95, w: .1, d: .1, h: .002, z: .022, c: Q.rust },
    ...[[.42, .42], [1.42, .42], [.42, 1.42], [1.42, 1.42]].flatMap(([x, y]) => [{ x: x - .06, y: y - .06, w: .28, d: .28, h: .002, z: .018, c: Q.oat }, { x, y, w: .16, d: .16, h: .002, z: .02, c: Q.indL }]),
    ...[[1, .44], [1, 1.56], [.44, 1], [1.56, 1]].map(([x, y]) => ({ x: x - .08, y: y - .08, w: .16, d: .16, h: .002, z: .018, c: Q.must })),
    ...slatsX(.1, 1.9, 1.9, 0, .01, 20, Q.oat, .05)] },
  f6_r_sheepskin: { name: '양털 깔개', grade: 2, W: 1, D: 1, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    ...tuft(.5, .5, .005, [[0, 0, 0, 11.6], [-.2, -.1, 0, 7.6], [.2, .14, 0, 7.6], [-.14, .22, 0, 6.6], [.18, -.2, 0, 6.6], [-.28, .1, 0, 5.6], [.3, -.04, 0, 5.6]], [Q.ivoryD]),
    ...tuft(.5, .5, .01, [[0, 0, 0, 11], [-.2, -.1, 0, 7], [.2, .14, 0, 7], [-.14, .22, 0, 6], [.18, -.2, 0, 6], [-.28, .1, 0, 5], [.3, -.04, 0, 5]], [Q.ivory]),
    ...Array.from({ length: 22 }, (_, i) => ({ t: 'ell', x: .5 + Math.cos(i * 2.4) * (.08 + (i % 5) * .05), y: .5 + Math.sin(i * 2.4) * (.08 + (i % 5) * .05), z: .012, rx: 1.4, ry: .8, c: i % 2 ? Q.ivoryD : Q.linL, flat: 1 })),
    ...tuft(.5, .5, .015, [[-.04, -.04, 0, 7], [.12, .1, 0, 3], [-.16, .1, 0, 3], [.06, -.16, 0, 3]], [tone(Q.ivory, 1.06), Q.linL, tone(Q.ivory, .96)]), { t: 'ell', x: .5, y: .5, z: .02, rx: 2, ry: 1, c: Q.ivoryD, flat: 1 }] },
  f6_r_runner: { name: '술 달린 줄무늬 긴 깔개', grade: 1, W: 2, D: 1, layer: 'rug', cat: '깔개', parts: [
    { x: .14, y: .14, w: 1.72, d: .72, h: .012, c: Q.oat },
    ...[.22, .28, .66, .72].map(y => ({ x: .14, y, w: 1.72, d: .03, h: .002, z: .012, c: Q.char })), { x: .14, y: .46, w: 1.72, d: .08, h: .002, z: .012, c: Q.rust },
    ...slatsY(.14, .86, .06, 0, .006, 12, Q.oatD, .08), ...slatsY(.14, .86, 1.86, 0, .006, 12, Q.oatD, .08)] },
  f6_r_check: { name: '세이지 바둑 무늬 깔개', grade: 2, W: 2, D: 2, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    { x: .12, y: .12, w: 1.76, d: 1.76, h: .012, c: Q.lin },
    ...Array.from({ length: 36 }, (_, n) => { const i = n % 6, j = Math.floor(n / 6); return (i + j) % 2 ? null : { x: .2 + i * .27, y: .2 + j * .27, w: .26, d: .26, h: .002, z: .012, c: Q.sage }; }).filter(Boolean),
    { x: .12, y: .12, w: 1.76, d: .06, h: .003, z: .013, c: Q.sageD }, { x: .12, y: 1.82, w: 1.76, d: .06, h: .003, z: .013, c: Q.sageD }, { x: .12, y: .12, w: .06, d: 1.76, h: .003, z: .013, c: Q.sageD }, { x: 1.82, y: .12, w: .06, d: 1.76, h: .003, z: .013, c: Q.sageD }] },
  f6_cane_screen: { name: '등나무 접이 가리개', grade: 2, W: 2, D: 1, layer: 'floor', cat: '칸막이', parts: [
    ...[.08, .66, 1.24].flatMap(x => [{ x, y: .46, w: .04, d: .06, h: 1.5, c: Q.wal }, { x: x + .58, y: .46, w: .04, d: .06, h: 1.5, c: Q.wal },
      { x: x + .04, y: .47, w: .54, d: .03, h: .06, z: .06, c: Q.wal }, { x: x + .04, y: .47, w: .54, d: .03, h: .06, z: 1.4, c: Q.wal },
      { x: x + .04, y: .48, w: .54, d: .01, h: 1.28, z: .12, c: Q.ratL }, ...slatsX(x + .05, x + .57, .49, .12, 1.28, 9, Q.ratD, .005),
      ...[.3, .6, .9, 1.2].map(z => ({ x: x + .05, y: .49, w: .52, d: .005, h: .02, z, c: Q.ratD }))])] },
  f6_shelf_divider: { name: '화분 얹은 칸막이 선반', grade: 3, W: 2, D: 1, layer: 'floor', cat: '칸막이', parts: [
    { x: .08, y: .36, w: .05, d: .28, h: 1.4, c: Q.oakD }, { x: .96, y: .36, w: .04, d: .28, h: 1.4, c: Q.oakD }, { x: 1.87, y: .36, w: .05, d: .28, h: 1.4, c: Q.oakD },
    ...[0, .46, .92, 1.36].map(z => ({ x: .08, y: .36, w: 1.84, d: .28, h: .04, z, c: Q.oak })),
    ...books(.2, .4, .04, .5, .2, [Q.book2, Q.book5, Q.book1, Q.book4], [.3, .34, .28, .32]), ...lathe(1.4, .5, .04, [[0, 3.6], [.18, 4.4]], Q.terra, { open: '#4e3a2c' }), ...leaf(1.36, .54, .32, 3.6, Q.leaf), ...leaf(1.48, .44, .36, 3.2, Q.leafL),
    ...lathe(.44, .5, .5, [[0, 2.4], [.16, 4], [.28, 2.4], [.34, 1.4]], Q.glaze), { x: 1.1, y: .42, w: .3, d: .18, h: .06, z: .5, c: Q.book1 }, { x: 1.12, y: .42, w: .26, d: .18, h: .05, z: .56, c: Q.book5 },
    ...lathe(1.64, .5, .5, [[0, 3], [.14, 3.6]], Q.ivory, { open: '#4e3a2c' }), ...Array.from({ length: 6 }, (_, k) => ({ t: 'ell', x: 1.6 + k * .02, y: .62, z: .62 - k * .1, rx: 1.6, ry: 1.2, c: k % 2 ? Q.leafL : Q.leaf, flat: 1 })),
    ...lathe(.6, .5, .96, [[0, 3.4], [.16, 4]], Q.char, { open: '#4e3a2c' }), ...tuft(.6, .5, 1.18, [[0, 0, 0, 3], [-.06, .06, .06, 2.4], [.06, -.06, .08, 2.4]], [Q.olive, Q.oliveL]), { x: 1.3, y: .4, w: .4, d: .2, h: .2, z: .96, c: Q.rat }] },
  f6_wood_stove: { name: '무쇠 장작 난로', grade: 3, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, glowC: [255, 150, 80], anim: { per: 2, glow: true }, parts: [
    { x: .18, y: .16, w: .64, d: .7, h: .04, c: Q.travD }, ...legs4(.28, .3, .66, .66, .1, Q.iron, .05, .04),
    { x: .26, y: .28, w: .48, d: .44, h: .4, z: .14, c: Q.iron }, { x: .24, y: .26, w: .52, d: .48, h: .04, z: .54, c: Q.ironL },
    { x: .34, y: .72, w: .32, d: .01, h: .22, z: .2, c: '#1e1c1c' }, { x: .36, y: .725, w: .28, d: .01, h: .16, z: .22, c: '#c8602a', an: [0, .02, 0] }, { x: .4, y: .73, w: .2, d: .01, h: .08, z: .22, c: Q.flame, an: [0, .02, .3] },
    { x: .44, y: .38, w: .12, d: .12, h: 1.1, z: .58, c: Q.iron }, { x: .42, y: .36, w: .16, d: .16, h: .04, z: .9, c: Q.ironL },
    ...[0, 1, 2].map(i => ({ x: .72, y: .2 + i * .06, w: .2, d: .05, h: .05, z: .04 + i * .0, c: i % 2 ? Q.walL : Q.wal })), { x: .74, y: .22, w: .18, d: .05, h: .05, z: .09, c: Q.oakD }] },
  f6_easel: { name: '그림 얹은 이젤', grade: 2, W: 1, D: 1, layer: 'floor', cat: '장식', parts: [
    { x: .24, y: .56, w: .04, d: .04, h: 1.3, c: Q.oak }, { x: .72, y: .56, w: .04, d: .04, h: 1.3, c: Q.oak }, { x: .48, y: .28, w: .04, d: .04, h: 1.2, c: Q.oakD },
    { x: .2, y: .56, w: .6, d: .06, h: .04, z: .4, c: Q.oak },
    { x: .26, y: .52, w: .48, d: .04, h: .6, z: .44, c: Q.linL }, { x: .28, y: .56, w: .44, d: .005, h: .2, z: .46, c: Q.sage }, { x: .28, y: .56, w: .44, d: .005, h: .1, z: .66, c: Q.must },
    { t: 'ell', x: .58, y: .565, z: .86, rx: 2, ry: 2, c: Q.terra, flat: 1 }, { x: .28, y: .56, w: .2, d: .005, h: .06, z: .76, c: Q.olive },
    { x: .64, y: .66, w: .1, d: .08, h: .06, c: Q.char }, { x: .3, y: .66, w: .14, d: .08, h: .02, c: Q.oat }] },
  f6_fish_bowl: { name: '원목 받침 둥근 어항', grade: 3, W: 1, D: 1, layer: 'floor', cat: '어항', tank: 2, parts: [
    { x: .2, y: .2, w: .6, d: .6, h: .34, c: Q.oak, o: -20 }, { x: .18, y: .18, w: .64, d: .64, h: .04, z: .34, c: Q.oakL, o: -19 },
    { x: .26, y: .82, w: .48, d: .005, h: .2, z: .08, c: Q.oakD, o: -19 },
    { t: 'ell', x: .5, y: .5, z: .42, rx: 11, ry: 5.5, c: '#8a9a7a', o: -18 },
    { x: .32, y: .4, w: .03, d: .03, h: .3, z: .4, c: Q.leaf, o: -16 }, { x: .64, y: .6, w: .03, d: .03, h: .22, z: .4, c: Q.leafL, o: -16 },
    { t: 'ell', x: .5, y: .5, z: .6, rx: 11, ry: 9, c: '#6e9aa6', a: .3, o: -10 }, { t: 'ell', x: .5, y: .5, z: .78, rx: 9, ry: 4.5, c: '#a6c8cc', o: -9 },
    { t: 'ell', x: .42, y: .58, z: .66, rx: 2, ry: 4, c: '#eaf4f4', a: .5, o: -8 }] },
  f6_floor_mirror: { name: '원목 테 기대 큰 거울', grade: 2, W: 1, D: 1, layer: 'floor', cat: '장식', parts: [
    { x: .24, y: .34, w: .52, d: .08, h: 1.62, c: Q.oak }, { x: .28, y: .41, w: .44, d: .01, h: 1.5, z: .06, c: '#a9b9bc' },
    { x: .32, y: .42, w: .06, d: .005, h: .9, z: .5, c: '#d2dee0' }, { x: .42, y: .42, w: .04, d: .005, h: .5, z: .7, c: '#d2dee0' },
    { x: .26, y: .5, w: .48, d: .04, h: .03, c: Q.oakD }] },
  f6_pet_tower: { name: '원목 동무 오름 탑', grade: 2, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'perch', top: 1.2, parts: [
    { x: .12, y: .12, w: .76, d: .76, h: .06, c: Q.oak }, { x: .3, y: .3, w: .12, d: .12, h: 1.14, z: .06, c: Q.ratL }, ...slatsY(.3, .42, .425, .06, 1.14, 0, Q.ratD),
    ...[.16, .36, .56, .76, .96].map(z => ({ x: .3, y: .3, w: .12, d: .12, h: .015, z, c: Q.ratD })),
    { x: .5, y: .5, w: .3, d: .3, h: .5, z: .06, c: Q.oak }, { x: .58, y: .79, w: .14, d: .01, h: .16, z: .14, c: '#3a2a20' },
    { x: .46, y: .46, w: .38, d: .38, h: .04, z: .56, c: Q.oakL }, { x: .48, y: .48, w: .34, d: .34, h: .03, z: .6, c: Q.lin },
    { x: .14, y: .14, w: .46, d: .46, h: .05, z: 1.2, c: Q.oakL }, { x: .16, y: .16, w: .42, d: .42, h: .03, z: 1.25, c: Q.sage },
    { x: .76, y: .7, w: .02, d: .02, h: .14, z: .42, c: Q.char }, { t: 'ell', x: .77, y: .71, z: .4, rx: 1.6, ry: 1.6, c: Q.rust }] },
  f6_pet_bed: { name: '둥근 털 동무 침대', grade: 1, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'bed', parts: [
    ...lathe(.5, .5, 0, [[0, 10], [.12, 12], [.18, 11]], Q.oatD, { rim: Q.oat }), { t: 'ell', x: .5, y: .5, z: .12, rx: 8, ry: 4, c: Q.ivory, flat: 1 },
    ...ring(.5, .5, .2, .3, 14, 3, Q.oat, 0, 6.283), { t: 'ell', x: .52, y: .52, z: .13, rx: 5, ry: 2.4, c: Q.linL, flat: 1 }] },
  f6_pet_bowls: { name: '도자기 동무 그릇 한 쌍', grade: 1, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'bowl', parts: [
    { x: .14, y: .3, w: .72, d: .4, h: .06, c: Q.oak }, ...lathe(.32, .5, .06, [[0, 3.6], [.08, 5]], Q.sage, { open: Q.waterL }), ...lathe(.68, .5, .06, [[0, 3.6], [.08, 5]], Q.ivory, { open: Q.rust }),
    ...tuft(.68, .5, .15, [[0, 0, 0, 1], [.03, .02, 0, 1], [-.02, .03, 0, 1]], [Q.terraD])] },
  f6_pet_yarn: { name: '털실 공 바구니', grade: 1, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'toy', parts: [
    ...lathe(.5, .5, 0, [[0, 6], [.16, 7]], Q.rat, { open: Q.ratD }), ...[.06, .12].map(z => ({ t: 'ell', x: .5, y: .5, z, rx: 6.6, ry: 3.3, c: Q.ratD, flat: 1, dith: 2 })),
    { t: 'ell', x: .44, y: .5, z: .24, rx: 3.4, ry: 3, c: Q.rust }, { t: 'ell', x: .58, y: .46, z: .24, rx: 3, ry: 2.8, c: Q.sage }, { t: 'ell', x: .5, y: .58, z: .26, rx: 2.8, ry: 2.6, c: Q.must },
    { t: 'ell', x: .76, y: .76, z: .06, rx: 2.8, ry: 2.6, c: Q.indL }, { x: .7, y: .66, w: .08, d: .01, h: .005, z: .01, c: Q.indL }] },
  f6_y_bistro: { name: '철제 둥근 마당 탁자 한 벌', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', yard: true, parts: [
    ...disc(1, .5, 0, 5, Q.iron, .03), { x: .98, y: .48, w: .04, d: .04, h: .5, c: Q.iron }, ...disc(1, .5, .5, 9, Q.iron, .03), ...disc(1, .5, .53, 8, '#5a5856', .01),
    ...[.4, 1.6].flatMap(x => [...legs4(x - .16, .34, x + .12, .64, .3, Q.iron, .035), { x: x - .18, y: .32, w: .34, d: .34, h: .03, z: .3, c: Q.ironL },
      { x: x - .18, y: x < 1 ? .3 : .3, w: .34, d: .04, h: .34, z: .33, c: Q.iron }, ...slatsX(x - .16, x + .14, .29, .36, .26, 4, Q.ironL, .01), { x: x - .14, y: .36, w: .26, d: .26, h: .02, z: .33, c: Q.terraL }]),
    ...lathe(1, .5, .54, [[0, 1.6], [.1, 2.2]], Q.ivory, { open: Q.must })] },
  f6_y_hammock: { name: '받침대 해먹', grade: 3, W: 2, D: 1, layer: 'floor', cat: '침구', use: 'lie', nap: .3, yard: true, sway: { from: .15 }, parts: [
    { x: .04, y: .44, w: 1.92, d: .1, h: .06, c: Q.oakD }, { x: .04, y: .44, w: .08, d: .1, h: 1, z: .06, c: Q.oak }, { x: 1.88, y: .44, w: .08, d: .1, h: 1, z: .06, c: Q.oak },
    ...Array.from({ length: 13 }, (_, i) => { const u = i / 12, sag = Math.sin(u * Math.PI); const z = .86 - sag * .56; return [{ x: .14 + u * 1.66, y: .26, w: .15, d: .5, h: .04, z, c: Q.oat }, { x: .14 + u * 1.66, y: .34, w: .15, d: .05, h: .005, z: z + .04, c: Q.rust }, { x: .14 + u * 1.66, y: .64, w: .15, d: .05, h: .005, z: z + .04, c: Q.rust }]; }).flat(),
    { x: .12, y: .48, w: .1, d: .02, h: .02, z: .9, c: Q.oatD }, { x: 1.78, y: .48, w: .1, d: .02, h: .02, z: .9, c: Q.oatD },
    { x: .5, y: .3, w: .24, d: .1, h: .14, z: .42, c: Q.sage }] },
  f6_y_big_pot: { name: '테라코타 큰 항아리 화분', grade: 2, W: 1, D: 1, layer: 'floor', cat: '화분', yard: true, parts: [
    ...lathe(.5, .5, 0, [[0, 6], [.16, 11], [.4, 12], [.56, 9], [.62, 8], [.66, 8.6]], Q.terra, { open: '#4e3a2c', rim: Q.terraL }),
    ...tuft(.5, .5, .72, [[-.12, .08, 0, 4.4], [.12, -.1, .04, 4.4], [0, 0, .14, 5], [-.14, -.14, .1, 3.6], [.14, .14, .06, 3.6]], [Q.leaf, Q.leafD, Q.leafL, Q.leaf, Q.leafD]),
    ...tuft(.5, .5, .76, [[-.1, .1, .04, 1.2], [.08, -.08, .12, 1.2], [.02, .04, .2, 1.2], [.14, .12, .1, 1]], ['#e8d8a0', '#f2e6c8', '#e8d8a0'])] },
};
const circ = (cx, cz, R, c, dz = 1, sq = 1) => { const o = []; for (let z = -R; z < R; z += dz) { const w = Math.sqrt(Math.max(0, R * R - (z + dz / 2) ** 2)) / 16 * sq; o.push([cx - w, cz + z, w * 2, dz, c]); } return o; };
const arch = (x, z, w, h, c) => { const o = [[x, z, w, h - w * 8, c]], R = w * 8; for (let k = 0; k < R; k++) { const hw = Math.sqrt(R * R - (k + .5) ** 2) / 16; o.push([x + w / 2 - hw, z + h - R + k, hw * 2, 1, c]); } return o; };
const frameR = (x, z, w, h, f, inner, pad = .06, pz = 2) => [[x, z, w, h, f], [x + pad, z + pz, w - pad * 2, h - pz * 2, inner]];
export const F60_WALL = {
  f6_w_round_mirror: { name: '원목 테 둥근 거울', grade: 2, kind: 'deco', cat: '장식', w: 1.3, h: 30, rects: [
    ...circ(.65, 15, 14.5, Q.oakD), ...circ(.65, 15, 13, Q.oak), ...circ(.65, 15, 11.4, '#a9b9bc'), ...circ(.55, 18, 5, '#c6d4d6'), [.32, 20, .06, 5, '#e6eef0'], [.4, 22, .05, 3, '#e6eef0']] },
  f6_w_arch_mirror: { name: '놋테 아치 거울', grade: 3, kind: 'deco', cat: '장식', w: 1, h: 40, rects: [
    ...arch(.08, 0, .84, 40, Q.brassD), ...arch(.14, 1, .72, 38, Q.brass), ...arch(.2, 2, .6, 35, '#a9b9bc'), [.28, 8, .06, 18, '#d2dee0'], [.38, 12, .04, 10, '#d2dee0']] },
  f6_w_shelf: { name: '화분 얹은 벽 선반', grade: 1, kind: 'deco', cat: '수납', w: 1.6, h: 22, rects: [
    [.1, 2, .1, 6, Q.iron], [1.4, 2, .1, 6, Q.iron], [0, 8, 1.6, 2, Q.oak], [0, 7, 1.6, 1, Q.oakD],
    [.16, 10, .3, 7, Q.terra], [.14, 17, .34, 1, Q.terraL], [.18, 18, .1, 3, Q.leaf], [.3, 18, .12, 4, Q.leafL], [.22, 21, .1, 2, Q.leaf], [.2, 12, .04, 8, Q.leaf], [.24, 4, .04, 6, Q.leafL], [.3, 2, .04, 4, Q.leaf],
    [.62, 10, .08, 9, Q.book2], [.7, 10, .07, 10, Q.book5], [.77, 10, .08, 8, Q.book1], [.86, 10, .14, 3, Q.book4],
    [1.12, 10, .2, 6, Q.ivory], [1.16, 16, .12, 3, Q.ivory], [1.18, 19, .08, 2, Q.ivoryD]] },
  f6_w_gallery: { name: '세 폭 그림 액자 모음', grade: 2, kind: 'deco', cat: '액자', w: 2, h: 34, rects: [
    ...frameR(0, 8, .7, 24, Q.walD, Q.linL), [.1, 12, .5, 6, Q.sage], [.1, 18, .5, 4, Q.oat], ...circ(.42, 23, 3, Q.terra),
    ...frameR(.84, 14, .5, 18, Q.oakL, Q.lin), [.92, 17, .34, 1, Q.char], [.92, 20, .26, 1, Q.char], [.92, 23, .3, 1, Q.char], [1.06, 26, .08, 3, Q.char],
    ...frameR(1.46, 0, .54, 26, Q.char, '#eae2d2'), [1.54, 4, .38, 8, Q.indL], [1.6, 12, .1, 6, Q.ind], [1.74, 12, .12, 10, Q.must], [1.54, 22, .38, 1, Q.indD]] },
  f6_w_fabric: { name: '나뭇잎 그린 천 포스터', grade: 1, kind: 'deco', cat: '족자', w: 1, h: 38, rects: [
    [-.06, 34, 1.12, 2, Q.oak], [.46, 36, .08, 2, Q.char], [0, 2, 1, 32, Q.lin], [-.06, 0, 1.12, 2, Q.oak],
    [.48, 6, .04, 24, Q.leafD], ...[0, 1, 2, 3, 4].flatMap(i => [[.18, 9 + i * 4.4, .3, 2, i % 2 ? Q.leaf : Q.olive], [.52, 11 + i * 4.4, .3, 2, i % 2 ? Q.olive : Q.leaf]]), [.36, 4, .28, 1, Q.charL]] },
  f6_w_macrame: { name: '매듭 짠 무명 벽걸이', grade: 1, kind: 'deco', cat: '장식', w: 1, h: 34, rects: [
    [-.1, 31, 1.2, 2, Q.oak], ...Array.from({ length: 8 }, (_, i) => [.06 + i * .12, 4 + (i % 2) * 2 + Math.abs(i - 3.5) * 1.6, .06, 27 - Math.abs(i - 3.5) * 1.6, Q.lin]),
    ...[22, 16].flatMap((z, r) => Array.from({ length: 4 - r }, (_, i) => [.18 + r * .12 + i * .24, z, .16, 2, Q.oatD])), [.42, 10, .16, 2, Q.oatD],
    ...Array.from({ length: 8 }, (_, i) => [.06 + i * .12, 2 + (i % 2) * 2 + Math.abs(i - 3.5) * 1.6, .06, 2, Q.linD])] },
  f6_w_sconce: { name: '놋 갓 벽등', grade: 2, kind: 'deco', cat: '조명', glow: true, glowAt: [.5, .55], w: .6, h: 22, rects: [
    [.22, 4, .16, 8, Q.brassD], [.26, 12, .08, 3, Q.brass], [.08, 14, .44, 2, Q.brassD], [.12, 16, .36, 5, Q.brass], [.18, 21, .24, 1, Q.brassL], [.2, 13, .2, 1, Q.glow]] },
  f6_w_plates: { name: '벽에 건 접시 셋', grade: 1, kind: 'deco', cat: '장식', w: 1.8, h: 30, rects: [
    ...circ(.38, 20, 8, Q.ivoryD), ...circ(.38, 20, 6.6, Q.ivory), ...circ(.38, 20, 3.4, Q.indL), ...circ(.38, 20, 2.2, Q.ivory),
    ...circ(1.06, 22, 6, Q.terraD), ...circ(1.06, 22, 4.8, Q.terra), ...circ(1.06, 22, 2, Q.terraL),
    ...circ(1.06, 8, 6, Q.sageD), ...circ(1.06, 8, 4.8, Q.sage), ...circ(1.06, 8, 1.6, Q.sageL), ...circ(1.5, 14, 4, Q.must), ...circ(1.5, 14, 2.8, tone(Q.must, 1.1))] },
  f6_w_curtain_window: { name: '리넨 커튼 드리운 창', grade: 2, kind: 'window', cat: '창문', w: 1.8, h: 44, pane: { kind: 'glass', view: 'window', col: '#8cc7ea', box: [4, 4, 22, 34] }, rects: [
    [.2, 0, 1.4, 3, Q.oak], [.2, 38, 1.4, 2, Q.oakD], [.2, 0, .08, 40, Q.oakD], [1.52, 0, .08, 40, Q.oakD], [.86, 3, .08, 35, Q.oak], [.28, 20, 1.24, 1, Q.oak],
    [-.1, 42, 2, 2, Q.char], ...[0, 1, 2].flatMap(i => [[-.08 + i * .14, 2, .14, 40, i % 2 ? Q.lin : Q.linL], [1.52 + i * .14, 2, .14, 40, i % 2 ? Q.linL : Q.lin]]), [-.06, 18, .44, 2, Q.oatD], [1.48, 18, .44, 2, Q.oatD]] },
  f6_w_hanging_plant: { name: '벽에 건 덩굴 화분', grade: 1, kind: 'deco', cat: '장식', w: .8, h: 36, rects: [
    [.36, 30, .08, 6, Q.brassD], [.2, 22, .4, 8, Q.ivory], [.18, 29, .44, 1, Q.ivoryD],
    ...Array.from({ length: 9 }, (_, i) => [.14 + (i % 3) * .2 + (i > 5 ? .04 : 0), 20 - i * 2.2, .12, 3, i % 2 ? Q.leaf : Q.leafL]), [.12, 24, .14, 3, Q.leaf], [.58, 25, .14, 3, Q.leafL], [.3, 30, .2, 2, Q.leaf]] },
  f6_w_clock: { name: '원목 둥근 벽시계', grade: 1, kind: 'deco', cat: '장식', w: 1, h: 20, rects: [
    ...circ(.5, 10, 9.5, Q.oakD), ...circ(.5, 10, 8.4, Q.ivory), ...Array.from({ length: 12 }, (_, i) => [.5 + Math.sin(i / 12 * 6.283) * .42 - .02, 10 + Math.cos(i / 12 * 6.283) * 6.6, .04, 1, Q.char]),
    [.48, 10, .04, 6, Q.char], [.5, 10, .26, 1, Q.char], [.47, 9, .06, 2, Q.rust]] },
  f6_w_seven: { name: '일곱 나그네 그림', grade: 4, kind: 'deco', cat: '액자', w: 2.2, h: 28, rects: [
    [0, 0, 2.2, 28, Q.walD], [.08, 2, 2.04, 24, Q.brassD], [.14, 3, 1.92, 22, '#c8cdc0'],
    [.14, 14, 1.92, 11, '#d8d8c8'], [.14, 3, 1.92, 6, '#9a9478'], [.14, 9, 1.92, 5, '#a8a88a'], [1.5, 18, .4, 3, '#b8b8a4'],
    ...Array.from({ length: 7 }, (_, i) => { const x = .3 + i * .24; return [[x, 7, .08, 6, [Q.ind, Q.rust, Q.sage, Q.char, Q.must, Q.wine, Q.indL][i]], [x + .01, 13, .06, 2, '#e8d4b8'], [x - .01, 14.5, .1, 1, Q.char]]; }).flat(),
    [.3, 7, 1.6, .6, '#6a6450']] },
};
export const F60_PAPER = {
  f6_p_limewash: { name: '석회 바른 따뜻한 벽', grade: 1, c: '#e6dccb', l: '#ece4d6', f: '#c8b9a0', pat: 'clean' },
  f6_p_wainscot: { name: '세이지 징두리 벽', grade: 2, c: '#ece6da', l: '#f3eee4', f: '#93a48e', pat: 'wainscot' },
  f6_p_terra: { name: '테라코타 석회벽', grade: 2, c: '#c99a80', l: '#d2a68c', f: '#a8785e', pat: 'clean' },
  f6_p_ink: { name: '짙은 먹빛 벽', grade: 3, c: '#3e4044', l: '#484a4e', f: '#2e3034', pat: 'clean' },
  f6_p_walnut: { name: '호두빛 징두리 벽', grade: 3, c: '#e2d8c6', l: '#eae2d2', f: '#6e4a32', pat: 'wainscot' },
};
export const F60_GROUND = {
  f6_g_oak_plank: { name: '꿀빛 오크 널마루', grade: 2, a: '#cfa77a', b: '#c49c70', pat: 'plank' },
  f6_g_travertine: { name: '트래버틴 돌 바닥', grade: 3, a: '#d8ccb2', b: '#cfc2a6', c: '#b8a98c', pat: 'stagger' },
  f6_g_terracotta: { name: '테라코타 타일', grade: 2, a: '#b97a5e', b: '#ad6e54', pat: 'stone' },
  f6_g_walnut: { name: '짙은 호두 널마루', grade: 2, a: '#6e4a32', b: '#634229', pat: 'plank' },
  f6_g_checker: { name: '흙빛 바둑 타일', grade: 2, a: '#d8ccb6', b: '#7a6a5a', pat: 'check' },
};
