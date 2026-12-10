const S = { bam: '#b8b070', bamD: '#8a8248', bamL: '#d8d098', bamN: '#6a6438', wa: '#4a8ab8', waL: '#8ac0e0', waH: '#d8f0fa', leaf: '#5f9a46', leafD: '#467a36', mossS: '#6a7a5a', weathered: '#7a6a5a', weatheredL: '#9a8a76', weatheredD: '#54483e', wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', log: '#8a5e3a', logD: '#5e3e24', ring: '#d8b080', ringD: '#b08858', straw: '#d8b868', strawD: '#b0904a', strawL: '#ecd488', rice: '#f0e2b0', riceD: '#d8c488', st: '#a8a296', st2: '#8a857a', st3: '#c4beb0', st4: '#6e6a62', iron: '#3e3c42', ironL: '#5e5c66', ironD: '#2a292e', steam: '#e8e4de', red: '#c8382a', redL: '#e8584a', redD: '#8a2a20', gold: '#e0b44a', ink: '#2a2a2e', white: '#f6f0e4', blue: '#4a6aa8', green: '#4a8a4a', leather: '#8a4a2a', leatherL: '#aa6a3e', bark: '#3a3440', barkL: '#5a5262', tile: '#4a4e58', tileL: '#6a707c' };
const flat = (x, y, z, rx, ry, c) => ({ t: 'ell', x, y, z, rx, ry, c, flat: 1 });
const post = (x, y, h, c, s = .1, z = 0) => ({ x, y, w: s, d: s, h, z, c });
const logX = (x, y, z, len, c = S.log) => [{ x, y, w: len, d: .14, h: .12, z, c }, { x, y: y + .13, w: len, d: .01, h: .12, z, c: S.logD }, { x: x + len - .01, y, w: .015, d: .14, h: .12, z, c: S.ring }];
const logY = (x, y, z, len, c = S.log) => [{ x, y, w: .14, d: len, h: .12, z, c }, { x: x + .13, y, w: .01, d: len, h: .12, z, c: S.logD }, { x, y: y + len - .01, w: .14, d: .015, h: .12, z, c: S.ring }];
const drum = (x, y, r, h, z, c, cTop, cRim, o = 0) => { const u = r / 34 * 1.15; return [{ ...flat(x, y, z, r, r * .5, cRim), o }, { x: x - u, y: y - u, w: u * 2, d: u * 2, h, z, c, o: o + .001 }, { x: x - u, y: y + u - .01, w: u * 2, d: .01, h, z, c: cRim, o: o + .002 }, { ...flat(x, y, z + h, r, r * .5, cTop), o: o + .003 }]; };
const roof = (x, y, w, d, z, n, c, cL) => { const out = []; for (let i = 0; i < n; i++) { const k = i / n * .5; out.push({ x, y: y + d * k, w, d: d * (1 - 2 * k), h: .07, z: z + i * .07, c: i === n - 1 ? cL : c }); } return out; };
const jang = (x0, H, top, seed) => { const out = [], seg = 10, o0 = x0 * 10, wob = i => Math.sin(i * .8 + seed * 2) * .05 + Math.sin(i * 1.9 + seed) * .02, W0 = .6, Y0 = .24, D0 = .46, Y = Y0 + D0;
  for (let i = 0; i < seg; i++) { const z = H / seg * i, x = x0 + wob(i), w = W0 - Math.abs(Math.sin(i * 1.3 + seed)) * .06;
    out.push({ x, y: Y0, w, d: D0, h: H / seg + .01, z, c: S.weathered, o: o0 + i * .001 }, { x: x + w - .01, y: Y0, w: .01, d: D0, h: H / seg + .01, z, c: S.weatheredD, o: o0 + i * .001 + .0006 }); }
  const xt = x0 + wob(seg - 1), xf = x0 + wob(Math.round(seg * .74)), f = (dx, dz, ww, hh, c) => ({ x: xf + dx * W0, y: Y + .002, w: ww * W0, d: .012, h: hh, z: dz, c, o: o0 + 1 });
  if (top === 'lattice') { out.push({ x: xt - .04, y: Y0 - .02, w: W0 + .08, d: D0 + .04, h: .36, z: H, c: S.weatheredD, o: o0 + .5 }); for (let k = 0; k < 7; k++) out.push({ x: xt - .03 + k * .12, y: Y + .03, w: .025, d: .01, h: .36, z: H, c: S.ink, o: o0 + .51 }); for (let k = 0; k < 5; k++) out.push({ x: xt - .04, y: Y + .03, w: W0 + .08, d: .01, h: .025, z: H + .03 + k * .07, c: S.ink, o: o0 + .51 }); out.push({ x: xt + W0, y: Y0 + .14, w: .32, d: .12, h: .07, z: H + .14, c: S.weatheredD, o: o0 + .52 }); }
  else { for (let k = 0; k < 11; k++) { const dx = k * .065, hh = .2 + (k % 3) * .1 + (k === 5 ? .16 : 0); out.push({ x: xt + dx, y: Y0 + .12 + (k % 2) * .16, w: .05, d: .05, h: hh, z: H - .04, c: k % 2 ? S.weatheredD : S.weathered, o: o0 + .5 + k * .001 }); } }
  const fz = H * .68, wh = '#ece4d2';
  out.push(f(.02, fz + .5, .96, .06, S.ink), f(.08, fz + .26, .32, .18, wh), f(.6, fz + .26, .32, .18, wh), f(.18, fz + .29, .14, .12, S.ink), f(.68, fz + .29, .14, .12, S.ink),
    f(.4, fz - .1, .2, .38, S.weatheredD), f(.34, fz - .12, .32, .08, S.weatheredD),
    f(.12, fz - .36, .76, .14, wh), f(.12, fz - .37, .76, .025, S.ink), f(.12, fz - .23, .76, .025, S.ink), ...[.24, .36, .5, .64, .76].map(dx => f(dx, fz - .36, .03, .14, S.ink)));
  for (let k = 0; k < 6; k++) { const zz = fz - .66 - k * .2; out.push(f(.34, zz, .32, .035, S.ink), f(.46, zz - .1, .08, .12, S.ink), f(.38, zz - .12, .24, .03, S.ink)); }
  return out; };
const jang0 = (x, face, cap, cheek) => { const w = .34, Y = .66, f = (dx, dz, ww, hh, c) => ({ x: x + dx, y: Y, w: ww, d: .012, h: hh, z: dz, c, o: x + 5 });
  return [{ x, y: .34, w, d: .32, h: 1.4, c: S.wd }, { x, y: .65, w, d: .01, h: 1.4, c: S.wdL }, { x: x + w - .01, y: .34, w: .01, d: .32, h: 1.4, c: S.wdD },
  { x: x - .05, y: .3, w: w + .1, d: .4, h: .32, z: 1.4, c: cap }, { x: x - .05, y: .69, w: w + .1, d: .01, h: .32, z: 1.4, c: cap === S.ink ? '#4a4a52' : S.redL }, { x: x - .08, y: .27, w: w + .16, d: .46, h: .05, z: 1.4, c: cap },
  f(.02, 1.33, .3, .04, S.ink), f(.03, 1.2, .1, .1, S.white), f(.21, 1.2, .1, .1, S.white), f(.06, 1.22, .05, .06, S.ink), f(.24, 1.22, .05, .06, S.ink),
  f(.13, 1.02, .08, .16, S.wdD), f(.01, 1.06, .07, .05, cheek), f(.26, 1.06, .07, .05, cheek),
  f(.05, .88, .24, .07, face), f(.08, .86, .04, .04, S.white), f(.22, .86, .04, .04, S.white),
  f(.15, .2, .04, .58, S.ink)]; };
function jangSpr() {
  const W = 48, H = 104, g = Array.from({ length: H }, () => Array(W).fill(0)), set = (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < W && y < H) g[y][x] = c; };
  const hh = (x, y) => { let h = (x * 374761393 + y * 668265263) >>> 0; h = Math.imul(h ^ (h >>> 13), 1274126177) >>> 0; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
  for (let dx = -20; dx <= 20; dx++) for (let dy = -3; dy <= 3; dy++) if (dx * dx / 400 + dy * dy / 9 <= 1) set(24 + dx, 98 + dy, 9);
  const pole = (cx, top, bot, half, seed, hat) => {
    const midx = y => cx + Math.sin((y + seed * 7) / 11) * 1.6 + Math.sin((y + seed) / 4.3) * .5, hw = y => half + Math.sin((y + seed * 5) / 9) * .9;
    for (let y = top; y <= bot; y++) { const m = midx(y), w = hw(y); for (let x = Math.floor(m - w); x <= Math.ceil(m + w); x++) { const t = (x - (m - w)) / (2 * w); let c = t < .2 ? 4 : t > .78 ? 2 : 3; if (hh(x, y >> 1) < .12) c = c === 4 ? 3 : 2; if (Math.abs(x - m) > w + .4) continue; set(x, y, c); } }
    const fy = top + 14, m = midx(fy);
    if (hat === 'lattice') { for (let y = top - 9; y < top + 1; y++) for (let x = Math.round(m - half - 1); x <= Math.round(m + half + 1); x++) set(x, y, ((x + y) % 3 === 0 || (x - y) % 3 === 0) ? 6 : 2); for (const sd of [-1, 1]) for (let k = 1; k <= 8; k++) { const x = Math.round(m + sd * (half + k)), y = top - 6 - (k > 6 ? 1 : 0); set(x, y, k > 6 ? 4 : 2); set(x, y + 1, 2); if (k > 5) set(x, y - 1, 3); } }
    else for (let k = -5; k <= 5; k++) { const len = 6 + ((k * 7 + 11) % 5) + (k === 0 ? 4 : 0); for (let i = 0; i < len; i++) set(m + k * .9 + (k * i) / 12, top - i, i > len - 2 ? 4 : (k % 2 ? 2 : 3)); }
    for (let x = Math.round(m - half + 1); x <= Math.round(m + half - 1); x++) set(x, fy - 4, 6);
    for (const sx of [-1, 1]) { const ex = m + sx * (half * .45); for (let dx = -2; dx <= 2; dx++) for (let dy = -2; dy <= 1; dy++) if (dx * dx / 5 + dy * dy / 3 <= 1) set(ex + dx, fy + dy, 5); set(ex, fy, 6); set(ex + sx * .6, fy, 6); set(ex, fy - 1, 6); }
    for (let y = fy + 1; y <= fy + 8; y++) { set(m - 1, y, 2); set(m, y, 3); set(m + 1, y, 2); } set(m - 2, fy + 8, 2); set(m + 2, fy + 8, 2);
    for (let x = Math.round(m - half + 2); x <= Math.round(m + half - 2); x++) { set(x, fy + 10, 6); set(x, fy + 11, x % 2 ? 5 : 6); set(x, fy + 12, 5); set(x, fy + 13, 6); }
    for (let k = 0; k < 6; k++) { const y = fy + 18 + k * 6, mx = midx(y); set(mx - 1, y, 6); set(mx, y, 6); set(mx + 1, y, 6); set(mx, y + 1, 6); set(mx, y + 2, 6); set(mx - 1, y + 3, 6); set(mx + 1, y + 3, 6); }
  };
  pole(16, 14, 97, 6.2, 0, 'lattice'); pole(35, 26, 100, 5.6, 3, 'hair');
  const ol = []; for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (!g[y][x] && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => { const v = g[y + b]?.[x + a]; return v && v !== 9; })) ol.push([x, y]); for (const [x, y] of ol) g[y][x] = 1;
  const rows = g.map(r => r.map(c => c ? c.toString(16) : '.').join('')).join('');
  return { w: W, h: H, pal: ['#000', '#1e1814', '#5a4a3c', '#7a6a58', '#9a8a74', '#f0e8d8', '#1e1a1a', '#000', '#000', '#9a8a6a'], front: rows };
}
export const YARD = {
  y_woodpile: { name: '장작더미', W: 1, D: 1, parts: [
    { x: .06, y: .14, w: .88, d: .72, h: .02, c: S.wdD, o: -9 },
    ...[[6, .02], [5, .15], [4, .28], [3, .41], [2, .54], [1, .67]].flatMap(([n, z], r) => Array.from({ length: n }, (_, i) => { const x = .5 + (i - (n - 1) / 2) * .14 - .065, o = r * .1 + i * .001, c = (i + r) % 3 === 1 ? S.logD : S.log;
      return [{ x, y: .2, w: .13, d: .58, h: .12, z, c, o }, { x, y: .2, w: .13, d: .58, h: .02, z: z + .1, c: '#a87a50', o: o + .0001 }, { t: 'ell', x: x + .065, y: .78, z: z + .06, rx: 2.2, ry: 2.2, c: (i + r) % 2 ? S.ring : '#e4c090', o: o + .0002 }, { t: 'ell', x: x + .065, y: .785, z: z + .062, rx: .8, ry: .8, c: S.ringD, flat: 1, o: o + .0003 }]; }).flat()),
    { x: .9, y: .8, w: .04, d: .04, h: .3, c: S.wdD, o: 3 }, { x: .84, y: .78, w: .16, d: .04, h: .08, z: .28, c: S.iron, o: 3.1 }] },
  y_mat: { name: '곡식 말리는 멍석', W: 2, D: 2, layer: 'rug', parts: [
    { x: .1, y: .1, w: 1.8, d: 1.8, h: .02, c: S.strawD, o: -9 }, { x: .12, y: .12, w: 1.76, d: 1.76, h: .005, z: .02, c: S.straw, o: -8 },
    ...Array.from({ length: 22 }, (_, i) => ({ x: .12, y: .14 + i * .08, w: 1.76, d: .025, h: .004, z: .026, c: i % 2 ? S.strawL : S.strawD, o: -7 })),
    { x: .1, y: .1, w: 1.8, d: .05, h: .03, c: S.strawD, o: -6 }, { x: .1, y: 1.85, w: 1.8, d: .05, h: .03, c: '#9a7a3a', o: -6 }, { x: .1, y: .1, w: .05, d: 1.8, h: .03, c: S.strawD, o: -6 }, { x: 1.85, y: .1, w: .05, d: 1.8, h: .03, c: '#9a7a3a', o: -6 },
    { x: .4, y: .4, w: 1.2, d: 1.2, h: .02, z: .025, c: S.rice, o: -5 }, ...Array.from({ length: 50 }, (_, i) => ({ ...flat(.42 + ((i * 37) % 116) / 100, .42 + ((i * 61) % 116) / 100, .05, .8, .5, i % 3 ? S.riceD : S.white), o: -4 })),
    { x: 1.56, y: 1.56, w: .3, d: .06, h: .04, z: .03, c: S.wd }, { x: 1.76, y: 1.4, w: .06, d: .3, h: .04, z: .03, c: S.wd }] },
  y_mailbox: { name: '마당 서신함', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 6, 3, S.st2), o: -9 }, post(.45, .45, .7, S.wdD),
    { x: .26, y: .3, w: .48, d: .4, h: .3, z: .7, c: S.red }, { x: .26, y: .69, w: .48, d: .01, h: .3, z: .7, c: S.redL }, { x: .73, y: .3, w: .01, d: .4, h: .3, z: .7, c: S.redD },
    ...roof(.22, .26, .56, .48, 1.0, 3, S.redD, S.red),
    { x: .36, y: .7, w: .28, d: .01, h: .03, z: .9, c: S.ink }, { x: .44, y: .7, w: .12, d: .012, h: .08, z: .76, c: S.gold },
    { x: .74, y: .44, w: .02, d: .02, h: .2, z: .9, c: S.ironL }, { x: .74, y: .44, w: .02, d: .1, h: .06, z: 1.06, c: S.gold },
    { x: .3, y: .7, w: .1, d: .012, h: .14, z: .98, c: S.white }] },
  y_millstone: { name: '맷돌', W: 1, D: 1, parts: [
    { ...flat(.5, .52, 0, 10, 5, '#8a8274'), o: -9 },
    ...drum(.5, .5, 8, .2, 0, S.st2, S.st, S.st4, 0), { ...flat(.5, .5, .2, 8.6, 4.3, S.st4), o: .9 },
    ...drum(.5, .5, 8, .2, .22, S.st, S.st3, S.st2, 1), { ...flat(.5, .5, .425, 5.6, 2.8, S.st2), o: 1.1 }, { ...flat(.46, .48, .43, 1.4, .7, '#3a3632'), o: 1.2 },
    ...Array.from({ length: 14 }, (_, i) => ({ ...flat(.3 + ((i * 41) % 40) / 100, .3 + ((i * 29) % 40) / 100, .421, .5, .3, S.st4), o: 1.05 })),
    { x: .66, y: .58, w: .08, d: .08, h: .3, z: .4, c: S.wdL, o: 2 }, { x: .66, y: .65, w: .08, d: .01, h: .3, z: .4, c: '#d8a870', o: 2.1 }, { ...flat(.7, .62, .7, 1.6, .8, '#e0b888'), o: 2.2 },
    { ...flat(.2, .84, .01, 2.4, 1.2, S.white), o: -8 }] },
  y_iron_pot: { name: '바깥 무쇠솥', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 12, 6, '#5a4a3a'), o: -9 },
    { x: .16, y: .16, w: .68, d: .68, h: .34, c: S.st2, o: 0 }, { x: .16, y: .83, w: .68, d: .01, h: .34, c: S.st4, o: .1 }, { x: .83, y: .16, w: .01, d: .68, h: .34, c: S.st4, o: .1 },
    { x: .4, y: .835, w: .2, d: .01, h: .16, z: .04, c: '#2a1e1a', o: .2 }, { x: .43, y: .84, w: .14, d: .01, h: .08, z: .05, c: '#e0582a', o: .3 },
    { t: 'ell', x: .5, y: .5, z: .34, rx: 10, ry: 5, c: S.iron, o: 1 }, { ...flat(.5, .5, .42, 8.6, 4.3, S.ironL), o: 1.1 },
    { t: 'ell', x: .5, y: .5, z: .44, rx: 7.4, ry: 3.6, c: S.ironD, o: 1.2 }, { x: .46, y: .46, w: .08, d: .08, h: .06, z: .52, c: S.ironL, o: 1.3 },
    { t: 'ell', x: .44, y: .42, z: .72, rx: 2.4, ry: 2.4, c: S.steam, o: 2 }, { t: 'ell', x: .52, y: .38, z: .92, rx: 3, ry: 2.8, c: '#f4f2ee', o: 2.1 }, { t: 'ell', x: .42, y: .34, z: 1.12, rx: 2, ry: 1.8, c: S.steam, o: 2.2 }] },
  y_pepper_rack: { name: '고추 말리는 평상', W: 2, D: 1, top: .34, parts: [
    ...[[.06, .1], [1.8, .1], [.06, .76], [1.8, .76]].map(([x, y]) => ({ x, y, w: .14, d: .14, h: .26, c: S.wdD })),
    { x: .04, y: .06, w: 1.92, d: .88, h: .08, z: .26, c: S.wdL }, { x: .04, y: .92, w: 1.92, d: .02, h: .08, z: .26, c: S.wd }, { x: 1.94, y: .06, w: .02, d: .88, h: .08, z: .26, c: S.wd },
    ...[.2, .36, .52, .68, .84].map(y => ({ x: .04, y, w: 1.92, d: .012, h: .004, z: .34, c: S.wd })),
    { x: .24, y: .16, w: 1.2, d: .66, h: .012, z: .34, c: S.strawD, o: 5 }, { x: .26, y: .18, w: 1.16, d: .62, h: .004, z: .352, c: S.straw, o: 5.01 },
    ...Array.from({ length: 70 }, (_, i) => { const x = .3 + ((i * 37) % 104) / 100, y = .22 + ((i * 53) % 54) / 100, horiz = i % 3; return { x, y, w: horiz ? .1 : .03, d: horiz ? .03 : .1, h: .025, z: .356, c: i % 5 === 0 ? S.redD : i % 7 === 0 ? S.redL : S.red, o: 5.1 + i * .0001 }; }),
    ...drum(1.66, .48, 6, .06, .34, '#9a7a40', S.strawL, S.strawD, 6), ...Array.from({ length: 8 }, (_, i) => ({ ...flat(1.6 + (i % 4) * .04, .44 + Math.floor(i / 4) * .06, .41, .9, .5, S.red), o: 6.1 }))] },
  y_bamboo_spout: { name: '대나무 물대롱', W: 2, D: 1, parts: [
    { ...flat(1.2, .5, 0, 18, 8, S.mossS), o: -9 },
    ...[[.7, .82], [1.78, .2], [1.8, .78], [.66, .2]].map(([x, y], i) => ({ t: 'ell', x, y, z: 0, rx: 3.6 + (i % 2), ry: 2.6, c: i % 2 ? S.st2 : S.st, o: -8 })),
    ...drum(1.3, .5, 13, .3, 0, S.st2, S.st3, S.st4, 0), { ...flat(1.3, .5, .3, 10.6, 5.3, S.st4), o: .9 }, { ...flat(1.3, .5, .3, 9.4, 4.7, '#2e5a6e'), o: 1 }, { ...flat(1.28, .48, .305, 6, 3, S.wa), o: 1.1 },
    ...[3.6, 6.4, 8.6].map((r, i) => ({ ...flat(1.24, .5, .31, r, r * .5, i === 1 ? S.waH : S.waL), o: 1.2 + i * .01 })), { ...flat(1.24, .5, .312, 2.6, 1.3, S.wa), o: 1.25 },
    { x: .5, y: .42, w: .14, d: .14, h: 1.0, c: S.bam, o: 2 }, { x: .5, y: .55, w: .14, d: .01, h: 1.0, c: S.bamL, o: 2.01 }, ...[.3, .6].map(z => ({ x: .49, y: .41, w: .16, d: .16, h: .03, z, c: S.bamN, o: 2.02 })), { ...flat(.57, .49, 1.0, 2.6, 1.3, S.bamD), o: 2.03 },
    { x: .62, y: .45, w: .58, d: .09, h: .09, z: .8, c: S.bam, o: 3 }, { x: .62, y: .45, w: .58, d: .09, h: .02, z: .87, c: S.bamL, o: 3.01 }, { x: .88, y: .445, w: .03, d: .1, h: .1, z: .8, c: S.bamN, o: 3.02 }, { x: .62, y: .44, w: .06, d: .11, h: .11, z: .79, c: '#5a5a2e', o: 3.03 },
    { x: 1.18, y: .47, w: .03, d: .04, h: .5, z: .31, c: S.waL, o: 4 }, { x: 1.19, y: .475, w: .012, d: .02, h: .5, z: .31, c: S.waH, o: 4.01 },
    { x: 1.0, y: .3, w: .1, d: .1, h: .44, c: S.bam, o: 1.5 }, { x: .98, y: .28, w: .14, d: .14, h: .04, z: .44, c: S.bamD, o: 1.51 },
    ...[[.24, .7, .5], [.3, .78, .62], [.2, .82, .42], [.36, .66, .38]].flatMap(([x, y, h], i) => [{ x, y, w: .03, d: .03, h, c: i % 2 ? '#5a9a46' : '#6aaa4e', o: 5 + i * .01 }, { x: x - .005, y: y - .005, w: .04, d: .04, h: .02, z: h * .5, c: '#3a6a2a', o: 5.005 + i * .01 }]),
    ...[[.16, .3], [.3, .24], [.22, .4]].map(([x, y], i) => ({ t: 'ell', x, y, z: .14, rx: 2, ry: 4, c: i % 2 ? S.leaf : S.leafD, o: -1 }))] },
  y_jangseung: { name: '마을 장승 한 쌍', W: 2, D: 1, spr: jangSpr() },
  y_handcart: { name: '짐 싣는 손수레', W: 2, D: 1, top: .42, parts: [
    { x: .5, y: .18, w: 1.3, d: .64, h: .06, z: .36, c: S.wdD, o: 1 }, { x: .54, y: .22, w: 1.22, d: .56, h: .01, z: .42, c: S.wd, o: 1.01 },
    ...[.3, .5, .7].map(y => ({ x: .54, y, w: 1.22, d: .01, h: .004, z: .43, c: S.wdD, o: 1.02 })),
    { x: .5, y: .18, w: 1.3, d: .04, h: .24, z: .38, c: S.wd, o: .5 }, { x: .5, y: .18, w: .04, d: .64, h: .24, z: .38, c: S.wd, o: .5 },
    { x: .5, y: .78, w: 1.3, d: .04, h: .24, z: .38, c: S.wdL, o: 6 }, { x: .5, y: .78, w: 1.3, d: .04, h: .02, z: .6, c: '#d8a068', o: 6.01 }, { x: 1.76, y: .18, w: .04, d: .64, h: .24, z: .38, c: S.wdD, o: 6.02 }, { x: 1.76, y: .18, w: .04, d: .64, h: .02, z: .6, c: S.wd, o: 6.03 },
    ...[.8, 1.2].map(x => ({ x, y: .785, w: .03, d: .04, h: .24, z: .38, c: S.wdD, o: 6.04 })),
    ...[.12, .82].flatMap((y, wi) => [...Array.from({ length: 22 }, (_, i) => { const a = i / 22 * 6.283; return { x: 1.15 + Math.cos(a) * .24 - .03, y, w: .06, d: .06, h: .06, z: .22 + Math.sin(a) * .24 - .03, c: S.wdD, o: wi * 5 + 3 }; }), ...[0, 1, 2, 3].map(i => { const a = i / 4 * 3.1416; return { x: 1.15 + Math.cos(a) * .12 - .02, y: y + .01, w: .04, d: .04, h: .04, z: .22 + Math.sin(a) * .12 - .02, c: S.wd, o: wi * 5 + 3.1 }; }), ...[0, 1, 2, 3].map(i => { const a = i / 4 * 3.1416 + 3.1416; return { x: 1.15 + Math.cos(a) * .12 - .02, y: y + .01, w: .04, d: .04, h: .04, z: .22 + Math.sin(a) * .12 - .02, c: S.wd, o: wi * 5 + 3.1 }; }), { x: 1.12, y: y + .005, w: .06, d: .05, h: .06, z: .19, c: S.iron, o: wi * 5 + 3.2 }]),
    { x: .06, y: .22, w: .48, d: .05, h: .05, z: .52, c: S.wdD }, { x: .06, y: .73, w: .48, d: .05, h: .05, z: .52, c: S.wdD },
    { x: .02, y: .2, w: .06, d: .6, h: .05, z: .54, c: S.wd },
    { x: .62, y: .26, w: .4, d: .3, h: .26, z: .43, c: S.leather, o: 2 }, { x: .62, y: .26, w: .4, d: .3, h: .03, z: .69, c: S.leatherL, o: 2.01 },
    { x: 1.1, y: .3, w: .44, d: .36, h: .2, z: .43, c: S.straw, o: 3 }, { x: 1.1, y: .3, w: .44, d: .36, h: .03, z: .63, c: S.strawL, o: 3.01 }] },
  y_log_shed: { name: '먹비 껍질 장작 헛간', W: 2, D: 1, top: 1.2, parts: [
    post(.06, .1, 1.1, S.wdD), post(1.84, .1, 1.1, S.wdD), post(.06, .78, 1.0, S.wdD), post(1.84, .78, 1.0, S.wdD),
    { x: .06, y: .1, w: 1.88, d: .04, h: 1.0, c: '#4a4250' },
    ...[0, 1, 2, 3].flatMap(r => Array.from({ length: 11 }, (_, i) => ({ t: 'ell', x: .22 + i * .16 + (r % 2) * .06, y: .5, z: .08 + r * .16, rx: 2.6, ry: 2.6, c: (i + r) % 3 ? S.bark : S.barkL, o: 2 + r * .1 + i * .001 }))),
    ...[0, 1, 2, 3].flatMap(r => Array.from({ length: 11 }, (_, i) => ({ t: 'ell', x: .22 + i * .16 + (r % 2) * .06, y: .52, z: .08 + r * .16, rx: 1.2, ry: 1.2, c: '#9a8aa8', flat: 1, o: 2.05 + r * .1 + i * .001 }))),
    { x: .02, y: .02, w: 1.96, d: .96, h: .06, z: 1.02, c: S.tile }, { x: .02, y: .02, w: 1.96, d: .06, h: .12, z: 1.08, c: S.tile }, { x: .02, y: .94, w: 1.96, d: .04, h: .06, z: 1.02, c: S.tileL },
    ...[.2, .4, .6, .8].map(y => ({ x: .02, y, w: 1.96, d: .02, h: .065, z: 1.03, c: '#3a3d46' }))] },
};
