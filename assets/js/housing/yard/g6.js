const S = { st: '#a8a296', st2: '#8a857a', st3: '#c4beb0', st4: '#6e6a62', wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', rope: '#e8dcc0', red: '#c8382a', blue: '#2e4e9a', gold: '#d8a840', goldL: '#f0d070', goldD: '#a07a28', brass: '#b8903a', brassL: '#e0bc5a', brassD: '#7a5e22', paper: '#f4ecd8', ink: '#2a2a2e', star: '#bfe4ff', starL: '#ffffff', iron: '#4e4c52', ironL: '#6e6c74', scale: '#e8b04a', scaleL: '#f8d880', scaleD: '#c07a2a' };
const flat = (x, y, z, rx, ry, c) => ({ t: 'ell', x, y, z, rx, ry, c, flat: 1 });
const post = (x, y, h, c, s = .1, z = 0) => ({ x, y, w: s, d: s, h, z, c });
const ring = (cx, cy, cz, r, plane, n, c, s = .05, o = 0) => Array.from({ length: n }, (_, i) => { const a = i / n * Math.PI * 2, ca = Math.cos(a) * r, sa = Math.sin(a) * r;
  const [x, y, z] = plane === 'xz' ? [cx + ca, cy, cz + sa] : plane === 'yz' ? [cx, cy + ca, cz + sa] : [cx + ca, cy + sa, cz];
  return { x: x - s / 2, y: y - s / 2, w: s, d: s, h: s, z: z - s / 2, c, o: o + (x + y) * .01 + (z > cz ? .001 : 0) }; });
export const YARD = {
  y_kite_pole: { name: '바람자루 장대', W: 1, D: 1, sway: { from: 2.2 }, parts: [
    { ...flat(.5, .5, 0, 7, 3.5, S.st2), o: -9 }, { x: .2, y: .4, w: .2, d: .2, h: .1, c: S.st, o: -8 },
    { x: .26, y: .46, w: .07, d: .07, h: 2.5, z: .1, c: '#8a8a90', o: 0 }, { x: .26, y: .52, w: .07, d: .01, h: 2.5, z: .1, c: '#b8b8c0', o: .01 },
    { x: .25, y: .45, w: .09, d: .09, h: .06, z: 2.6, c: S.iron, o: .02 },
    ...Array.from({ length: 16 }, (_, i) => { const t = i / 15, sz = .3 - t * .15, x = .33 + i * .055, z = 2.42 - t * t * .5 - t * .1, band = Math.floor(i / 3) % 2;
      return [{ x, y: .5 - sz / 2, w: .065, d: sz, h: sz, z: z - sz / 2, c: band ? '#f0e4c8' : '#e8602a', o: 1 + i * .01 }]; }).flat(),
    ...Array.from({ length: 16 }, (_, i) => { const t = i / 15, sz = .3 - t * .15, x = .33 + i * .055, z = 2.42 - t * t * .5 - t * .1, band = Math.floor(i / 3) % 2;
      return { x, y: .5 - sz / 2, w: .065, d: sz, h: .02, z: z + sz / 2 - .02, c: band ? '#fff6e0' : '#f88a4a', o: 1 + i * .01 + .005 }; }),
    { x: .32, y: .34, w: .03, d: .32, h: .32, z: 2.26, c: S.iron, o: .9 }] },
  y_sundial: { name: '앙부 해시계', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 12, 6, S.st4), o: -9 }, { x: .2, y: .2, w: .6, d: .6, h: .3, c: S.st2, o: -8 }, { x: .2, y: .79, w: .6, d: .01, h: .3, c: S.st4, o: -7.9 }, { x: .79, y: .2, w: .01, d: .6, h: .3, c: S.st4, o: -7.9 }, { x: .18, y: .18, w: .64, d: .64, h: .03, z: .3, c: S.st3, o: -7.8 },
    ...[[.3, .3], [.64, .3], [.3, .64], [.64, .64]].map(([x, y]) => ({ x, y, w: .06, d: .06, h: .2, z: .33, c: S.brassD, o: -7 + x + y })),
    { t: 'ell', x: .5, y: .5, z: .4, rx: 6, ry: 4.6, c: S.brassD, o: 0 }, { t: 'ell', x: .5, y: .5, z: .52, rx: 7.6, ry: 4.4, c: S.brass, o: .1 },
    { ...flat(.5, .5, .62, 8.2, 4.1, S.brassL), o: .2 }, { ...flat(.5, .5, .62, 7, 3.5, '#4a3a1e'), o: .3 }, { ...flat(.52, .52, .62, 5.6, 2.8, '#6a5430'), o: .31 },
    ...[-.12, -.06, 0, .06, .12].map(d => ({ x: .5 + d - .005, y: .38, w: .008, d: .24, h: .004, z: .625, c: S.goldL, o: .4 })), ...[-.06, .02].map(d => ({ x: .38, y: .5 + d, w: .24, d: .008, h: .004, z: .626, c: S.goldL, o: .4 })),
    ...Array.from({ length: 5 }, (_, i) => ({ x: .41 + i * .02, y: .41 + i * .02, w: .02, d: .02, h: .02, z: .62 + i * .04, c: S.ink, o: .5 + i * .001 })),
    { x: .44, y: .5, w: .14, d: .015, h: .004, z: .627, c: '#22180c', o: .45 }] },
  y_armillary: { name: '별바라기 혼천대', W: 2, D: 2, glow: true, parts: [
    ...[[.7, .7], [1.24, .7], [.7, 1.24], [1.24, 1.24]].map(([x, y]) => ({ x, y, w: .07, d: .07, h: .62, c: S.brassD, o: -2 + (x + y) * .5 })),
    ...ring(1, 1, 1.24, .5, 'xy', 40, S.brassD, .06, 0),
    ...ring(1, 1, 1.24, .62, 'xz', 48, S.brass, .06, 1), ...ring(1, 1, 1.24, .62, 'yz', 48, S.brass, .06, 1),
    ...Array.from({ length: 44 }, (_, i) => { const a = i / 44 * Math.PI * 2, r = .52, x = 1 + Math.cos(a) * r * .7, y = 1 + Math.cos(a) * r * .7, z = 1.24 + Math.sin(a) * r; return { x: x - .025, y: y - .025, w: .05, d: .05, h: .05, z: z - .025, c: S.brassL, o: 1 + (x + y) * .01 + .002 }; }),
    { t: 'ell', x: 1, y: 1, z: 1.18, rx: 4, ry: 4, c: '#2a4a8a', o: 1.01 }, { t: 'ell', x: .98, y: .98, z: 1.24, rx: 2.4, ry: 2.4, c: S.star, o: 1.02 }, { t: 'ell', x: .97, y: .97, z: 1.28, rx: 1, ry: 1, c: S.starL, o: 1.03 },
    { x: .98, y: .98, w: .04, d: .04, h: 1.5, c: S.brassD, o: .99 }, { ...flat(1, 1, 0, 14, 7, '#7a7a5a'), o: -9 }, ...[[.7, .7], [1.24, .7], [.7, 1.24], [1.24, 1.24]].map(([x, y]) => ({ ...flat(x + .035, y + .035, 0, 2.6, 1.3, S.st2), o: -8 })),
    ...[[.6, .4, 1.8], [1.46, .5, 1.96], [1.4, 1.5, 1.7], [.5, 1.4, 1.9]].map(([x, y, z]) => ({ x, y, w: .03, d: .03, h: .03, z, c: S.starL, o: 3 }))] },
  y_vane: { name: '첫볕 풍향계', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 7, 3.5, S.st2), o: -9 }, { x: .4, y: .4, w: .2, d: .2, h: .14, c: S.st, o: -8 },
    { x: .46, y: .46, w: .08, d: .08, h: 1.9, z: .14, c: S.iron, o: 0 }, { x: .47, y: .53, w: .06, d: .01, h: 1.9, z: .14, c: S.ironL, o: .01 },
    { x: .14, y: .48, w: .72, d: .04, h: .03, z: 1.5, c: S.iron, o: .1 }, { x: .48, y: .14, w: .04, d: .72, h: .03, z: 1.5, c: S.iron, o: .1 },
    ...[[.08, .46, '#d8c8a0'], [.86, .46, '#d8c8a0'], [.46, .08, '#d8c8a0'], [.46, .86, S.red]].map(([x, y, c]) => ({ x, y, w: .08, d: .08, h: .08, z: 1.48, c, o: .2 + x + y })),
    { x: .2, y: .47, w: .5, d: .06, h: .04, z: 2.0, c: S.iron, o: 1 },
    ...Array.from({ length: 7 }, (_, i) => ({ x: .66 - i * .07, y: .44, w: .07, d: .12, h: .16 - Math.abs(i - 2) * .02, z: 1.94 - (i === 0 ? 0 : 0), c: i % 2 ? S.scale : S.scaleL, o: 1.1 + i * .001 })),
    { x: .18, y: .4, w: .12, d: .2, h: .26, z: 1.92, c: S.scaleD, o: 1.2 }, { x: .14, y: .42, w: .06, d: .16, h: .14, z: 1.98, c: S.scale, o: 1.21 },
    { x: .7, y: .46, w: .1, d: .08, h: .1, z: 1.97, c: S.scaleD, o: 1.22 }, { x: .76, y: .5, w: .02, d: .01, h: .02, z: 2.02, c: S.ink, o: 1.23 },
    { t: 'ell', x: .5, y: .5, z: 2.14, rx: 1.4, ry: 1.4, c: S.goldL, o: 2 }] },
};
