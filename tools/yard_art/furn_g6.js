const S = { st: '#a8a296', st2: '#8a857a', st3: '#c4beb0', st4: '#6e6a62', wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', rope: '#e8dcc0', red: '#c8382a', blue: '#2e4e9a', gold: '#d8a840', goldL: '#f0d070', goldD: '#a07a28', brass: '#b8903a', brassL: '#e0bc5a', brassD: '#7a5e22', paper: '#f4ecd8', ink: '#2a2a2e', star: '#bfe4ff', starL: '#ffffff', iron: '#4e4c52', ironL: '#6e6c74', scale: '#e8b04a', scaleL: '#f8d880', scaleD: '#c07a2a' };
const flat = (x, y, z, rx, ry, c) => ({ t: 'ell', x, y, z, rx, ry, c, flat: 1 });
const post = (x, y, h, c, s = .1, z = 0) => ({ x, y, w: s, d: s, h, z, c });
const ring = (cx, cy, cz, r, plane, n, c, s = .05, o = 0) => Array.from({ length: n }, (_, i) => { const a = i / n * Math.PI * 2, ca = Math.cos(a) * r, sa = Math.sin(a) * r;
  const [x, y, z] = plane === 'xz' ? [cx + ca, cy, cz + sa] : plane === 'yz' ? [cx, cy + ca, cz + sa] : [cx + ca, cy + sa, cz];
  return { x: x - s / 2, y: y - s / 2, w: s, d: s, h: s, z: z - s / 2, c, o: o + (x + y) * .01 + (z > cz ? .001 : 0) }; });
export const YARD = {
  y_kite_pole: { name: '연 걸이 장대', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 8, 4, S.st2), o: -9 },
    { x: .2, y: .2, w: .1, d: .1, h: 2.2, c: S.wdD, o: 0 }, { x: .2, y: .29, w: .1, d: .01, h: 2.2, c: S.wd, o: .01 },
    ...Array.from({ length: 14 }, (_, i) => ({ x: .26 + i * .045, y: .3 + i * .016, w: .03, d: .02, h: .03, z: 2.18 + i * .055 + Math.sin(i / 13 * 3.14) * .08, c: S.rope, o: 1 + i * .001 })),
    { x: .8, y: .52, w: .56, d: .012, h: .7, z: 2.7, c: S.paper, o: 2 }, { x: .8, y: .532, w: .56, d: .01, h: .16, z: 3.24, c: S.red, o: 2.01 }, { x: .8, y: .532, w: .28, d: .01, h: .08, z: 3.24, c: S.blue, o: 2.015 },
    { x: .8, y: .532, w: .03, d: .01, h: .7, z: 2.7, c: S.blue, o: 2.02 }, { x: 1.33, y: .532, w: .03, d: .01, h: .7, z: 2.7, c: S.blue, o: 2.02 }, { x: .8, y: .532, w: .56, d: .01, h: .03, z: 2.7, c: S.blue, o: 2.02 },
    { x: 1.0, y: .534, w: .16, d: .01, h: .2, z: 2.9, c: '#a8c0d8', o: 2.03 }, { x: 1.03, y: .536, w: .1, d: .01, h: .14, z: 2.93, c: '#d8e8f4', o: 2.04 },
    { x: 1.075, y: .534, w: .012, d: .01, h: .7, z: 2.7, c: S.ink, o: 2.05 }, { x: .8, y: .534, w: .56, d: .01, h: .012, z: 3.0, c: S.ink, o: 2.05 },
    ...Array.from({ length: 10 }, (_, i) => ({ x: 1.06 + Math.sin(i * .9) * .06, y: .53, w: .04, d: .01, h: .07, z: 2.62 - i * .09, c: i % 2 ? S.red : S.gold, o: 2.1 })),
    { x: .3, y: .36, w: .18, d: .16, h: .14, z: .7, c: S.wdL, o: 3 }, { x: .36, y: .34, w: .05, d: .2, h: .05, z: .74, c: S.wdD, o: 3.01 }, { x: .32, y: .38, w: .14, d: .12, h: .02, z: .84, c: S.rope, o: 3.02 }] },
  y_sundial: { name: '앙부 해시계', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 12, 6, S.st4), o: -9 }, { x: .2, y: .2, w: .6, d: .6, h: .3, c: S.st2, o: -8 }, { x: .2, y: .79, w: .6, d: .01, h: .3, c: S.st4, o: -7.9 }, { x: .79, y: .2, w: .01, d: .6, h: .3, c: S.st4, o: -7.9 }, { x: .18, y: .18, w: .64, d: .64, h: .03, z: .3, c: S.st3, o: -7.8 },
    ...[[.3, .3], [.64, .3], [.3, .64], [.64, .64]].map(([x, y]) => ({ x, y, w: .06, d: .06, h: .2, z: .33, c: S.brassD, o: -7 + x + y })),
    { t: 'ell', x: .5, y: .5, z: .4, rx: 6, ry: 4.6, c: S.brassD, o: 0 }, { t: 'ell', x: .5, y: .5, z: .52, rx: 7.6, ry: 4.4, c: S.brass, o: .1 },
    { ...flat(.5, .5, .62, 8.2, 4.1, S.brassL), o: .2 }, { ...flat(.5, .5, .62, 7, 3.5, '#4a3a1e'), o: .3 }, { ...flat(.52, .52, .62, 5.6, 2.8, '#6a5430'), o: .31 },
    ...[-.12, -.06, 0, .06, .12].map(d => ({ x: .5 + d - .005, y: .38, w: .008, d: .24, h: .004, z: .625, c: S.goldL, o: .4 })), ...[-.06, .02].map(d => ({ x: .38, y: .5 + d, w: .24, d: .008, h: .004, z: .626, c: S.goldL, o: .4 })),
    ...Array.from({ length: 5 }, (_, i) => ({ x: .41 + i * .02, y: .41 + i * .02, w: .02, d: .02, h: .02, z: .62 + i * .04, c: S.ink, o: .5 + i * .001 })),
    { x: .44, y: .5, w: .14, d: .015, h: .004, z: .627, c: '#22180c', o: .45 }] },
  y_armillary: { name: '별바라기 혼천대', W: 2, D: 2, glow: true, parts: [
    { x: .14, y: .14, w: 1.72, d: 1.72, h: .14, c: S.st2, o: -9 }, { x: .14, y: 1.85, w: 1.72, d: .01, h: .14, c: S.st4, o: -8.9 }, { x: 1.85, y: .14, w: .01, d: 1.72, h: .14, c: S.st4, o: -8.9 }, { x: .3, y: .3, w: 1.4, d: 1.4, h: .14, z: .14, c: S.st, o: -8.8 }, { x: .3, y: .3, w: 1.4, d: 1.4, h: .02, z: .28, c: S.st3, o: -8.7 },
    { x: .5, y: 1.86, w: .4, d: .14, h: .07, c: S.st3, o: -8.6 },
    ...[[.7, .7], [1.24, .7], [.7, 1.24], [1.24, 1.24]].map(([x, y]) => ({ x, y, w: .06, d: .06, h: .42, z: .3, c: S.brassD, o: -2 + (x + y) * .5 })),
    ...ring(1, 1, 1.24, .5, 'xy', 40, S.brassD, .06, 0),
    ...ring(1, 1, 1.24, .62, 'xz', 48, S.brass, .06, 1), ...ring(1, 1, 1.24, .62, 'yz', 48, S.brass, .06, 1),
    ...Array.from({ length: 44 }, (_, i) => { const a = i / 44 * Math.PI * 2, r = .52, x = 1 + Math.cos(a) * r * .7, y = 1 + Math.cos(a) * r * .7, z = 1.24 + Math.sin(a) * r; return { x: x - .025, y: y - .025, w: .05, d: .05, h: .05, z: z - .025, c: S.brassL, o: 1 + (x + y) * .01 + .002 }; }),
    { t: 'ell', x: 1, y: 1, z: 1.18, rx: 4, ry: 4, c: '#2a4a8a', o: 1.01 }, { t: 'ell', x: .98, y: .98, z: 1.24, rx: 2.4, ry: 2.4, c: S.star, o: 1.02 }, { t: 'ell', x: .97, y: .97, z: 1.28, rx: 1, ry: 1, c: S.starL, o: 1.03 },
    { x: .98, y: .98, w: .04, d: .04, h: 1.3, z: .58, c: S.brassD, o: .99 },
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
