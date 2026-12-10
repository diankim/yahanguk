const S = { wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', log: '#8a5e3a', logD: '#5e3e24', ring: '#d8b080', ringD: '#b08858', straw: '#d8b868', strawD: '#b0904a', strawL: '#ecd488', rice: '#f0e2b0', riceD: '#d8c488', st: '#a8a296', st2: '#8a857a', st3: '#c4beb0', st4: '#6e6a62', iron: '#3e3c42', ironL: '#5e5c66', ironD: '#2a292e', steam: '#e8e4de', red: '#c8382a', redL: '#e8584a', redD: '#8a2a20', gold: '#e0b44a', ink: '#2a2a2e', white: '#f6f0e4', blue: '#4a6aa8', green: '#4a8a4a', leather: '#8a4a2a', leatherL: '#aa6a3e', bark: '#3a3440', barkL: '#5a5262', tile: '#4a4e58', tileL: '#6a707c' };
const flat = (x, y, z, rx, ry, c) => ({ t: 'ell', x, y, z, rx, ry, c, flat: 1 });
const post = (x, y, h, c, s = .1, z = 0) => ({ x, y, w: s, d: s, h, z, c });
const logX = (x, y, z, len, c = S.log) => [{ x, y, w: len, d: .14, h: .12, z, c }, { x, y: y + .13, w: len, d: .01, h: .12, z, c: S.logD }, { x: x + len - .01, y, w: .015, d: .14, h: .12, z, c: S.ring }];
const logY = (x, y, z, len, c = S.log) => [{ x, y, w: .14, d: len, h: .12, z, c }, { x: x + .13, y, w: .01, d: len, h: .12, z, c: S.logD }, { x, y: y + len - .01, w: .14, d: .015, h: .12, z, c: S.ring }];
const roof = (x, y, w, d, z, n, c, cL) => { const out = []; for (let i = 0; i < n; i++) { const k = i / n * .5; out.push({ x, y: y + d * k, w, d: d * (1 - 2 * k), h: .07, z: z + i * .07, c: i === n - 1 ? cL : c }); } return out; };
const jang = (x, face, cap, cheek) => { const w = .34, Y = .66, f = (dx, dz, ww, hh, c) => ({ x: x + dx, y: Y, w: ww, d: .012, h: hh, z: dz, c, o: x + 5 });
  return [{ x, y: .34, w, d: .32, h: 1.4, c: S.wd }, { x, y: .65, w, d: .01, h: 1.4, c: S.wdL }, { x: x + w - .01, y: .34, w: .01, d: .32, h: 1.4, c: S.wdD },
  { x: x - .05, y: .3, w: w + .1, d: .4, h: .32, z: 1.4, c: cap }, { x: x - .05, y: .69, w: w + .1, d: .01, h: .32, z: 1.4, c: cap === S.ink ? '#4a4a52' : S.redL }, { x: x - .08, y: .27, w: w + .16, d: .46, h: .05, z: 1.4, c: cap },
  f(.02, 1.33, .3, .04, S.ink), f(.03, 1.2, .1, .1, S.white), f(.21, 1.2, .1, .1, S.white), f(.06, 1.22, .05, .06, S.ink), f(.24, 1.22, .05, .06, S.ink),
  f(.13, 1.02, .08, .16, S.wdD), f(.01, 1.06, .07, .05, cheek), f(.26, 1.06, .07, .05, cheek),
  f(.05, .88, .24, .07, face), f(.08, .86, .04, .04, S.white), f(.22, .86, .04, .04, S.white),
  f(.15, .2, .04, .58, S.ink)]; };
export const YARD = {
  y_woodpile: { name: '장작더미', W: 1, D: 1, parts: [
    { x: .1, y: .14, w: .8, d: .72, h: .02, c: S.wdD, o: -9 },
    { x: .14, y: .16, w: .72, d: .56, h: .5, z: .02, c: S.logD, o: 0 }, { x: .85, y: .16, w: .01, d: .56, h: .5, z: .02, c: S.log, o: .1 },
    ...[[5, .12], [4, .26], [3, .4], [2, .54]].flatMap(([n, z], r) => Array.from({ length: n }, (_, i) => { const x = .5 + (i - (n - 1) / 2) * .15, o = 1 + r * .1 + i * .001;
      return [{ t: 'ell', x, y: .74, z, rx: 2.6, ry: 2.6, c: S.logD, o }, { t: 'ell', x, y: .75, z: z + .005, rx: 2.1, ry: 2.1, c: (i + r) % 2 ? S.ring : '#e4c090', flat: 1, o: o + .0001 }, { t: 'ell', x, y: .76, z: z + .01, rx: .8, ry: .8, c: S.ringD, flat: 1, o: o + .0002 }]; }).flat()),
    { x: .8, y: .84, w: .04, d: .04, h: .3, c: S.wdD, o: 3 }, { x: .74, y: .82, w: .16, d: .04, h: .08, z: .28, c: S.iron, o: 3.1 }] },
  y_mat: { name: '곡식 말리는 멍석', W: 2, D: 2, layer: 'rug', parts: [
    { ...flat(1, 1, 0, 28, 14, S.strawD), o: -9 }, { ...flat(1, 1, .01, 26, 13, S.straw), o: -8 },
    ...Array.from({ length: 7 }, (_, i) => ({ ...flat(1, 1, .015, 24 - i * 3.4, 12 - i * 1.7, i % 2 ? S.strawL : S.straw), o: -7 + i * .01 })),
    { ...flat(1, 1, .03, 18, 9, S.rice), o: -6 }, ...Array.from({ length: 40 }, (_, i) => ({ ...flat(.5 + ((i * 37) % 100) / 100, .5 + ((i * 61) % 100) / 100, .035, .8, .5, i % 3 ? S.riceD : S.white), o: -5 })),
    { x: 1.5, y: 1.4, w: .3, d: .06, h: .04, z: .03, c: S.wd }, { x: 1.78, y: 1.3, w: .06, d: .26, h: .04, z: .03, c: S.wd }] },
  y_mailbox: { name: '마당 서신함', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 6, 3, S.st2), o: -9 }, post(.45, .45, .7, S.wdD),
    { x: .26, y: .3, w: .48, d: .4, h: .3, z: .7, c: S.red }, { x: .26, y: .69, w: .48, d: .01, h: .3, z: .7, c: S.redL }, { x: .73, y: .3, w: .01, d: .4, h: .3, z: .7, c: S.redD },
    ...roof(.22, .26, .56, .48, 1.0, 3, S.redD, S.red),
    { x: .36, y: .7, w: .28, d: .01, h: .03, z: .9, c: S.ink }, { x: .44, y: .7, w: .12, d: .012, h: .08, z: .76, c: S.gold },
    { x: .74, y: .44, w: .02, d: .02, h: .2, z: .9, c: S.ironL }, { x: .74, y: .44, w: .02, d: .1, h: .06, z: 1.06, c: S.gold },
    { x: .3, y: .7, w: .1, d: .012, h: .14, z: .98, c: S.white }] },
  y_millstone: { name: '맷돌', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 13, 6.5, S.st4), o: -9 }, { ...flat(.5, .5, .02, 12, 6, S.st2), o: -8 }, { ...flat(.5, .5, .03, 11, 5.5, S.st3), o: -7 },
    { x: .28, y: .28, w: .44, d: .44, h: .18, z: .04, c: S.st2, o: 0 }, { x: .28, y: .71, w: .44, d: .01, h: .18, z: .04, c: S.st4, o: .1 }, { x: .71, y: .28, w: .01, d: .44, h: .18, z: .04, c: S.st4, o: .1 },
    { ...flat(.5, .5, .22, 8.4, 4.2, S.st), o: 1 }, { ...flat(.5, .5, .23, 2, 1, S.st4), o: 1.1 },
    { x: .26, y: .48, w: .2, d: .04, h: .04, z: .14, c: S.wd, o: 1.2 }, { x: .2, y: .47, w: .06, d: .06, h: .26, z: .14, c: S.wdD, o: 1.3 },
    { ...flat(.72, .78, .04, 2.4, 1.2, S.white), o: 2 }, { ...flat(.84, .64, .04, 1.6, .8, S.rice), o: 2 }] },
  y_iron_pot: { name: '바깥 무쇠솥', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 12, 6, '#5a4a3a'), o: -9 },
    { x: .16, y: .16, w: .68, d: .68, h: .34, c: S.st2, o: 0 }, { x: .16, y: .83, w: .68, d: .01, h: .34, c: S.st4, o: .1 }, { x: .83, y: .16, w: .01, d: .68, h: .34, c: S.st4, o: .1 },
    { x: .4, y: .835, w: .2, d: .01, h: .16, z: .04, c: '#2a1e1a', o: .2 }, { x: .43, y: .84, w: .14, d: .01, h: .08, z: .05, c: '#e0582a', o: .3 },
    { t: 'ell', x: .5, y: .5, z: .34, rx: 10, ry: 5, c: S.iron, o: 1 }, { ...flat(.5, .5, .42, 8.6, 4.3, S.ironL), o: 1.1 },
    { t: 'ell', x: .5, y: .5, z: .44, rx: 7.4, ry: 3.6, c: S.ironD, o: 1.2 }, { x: .46, y: .46, w: .08, d: .08, h: .06, z: .52, c: S.ironL, o: 1.3 },
    { t: 'ell', x: .44, y: .42, z: .72, rx: 2.4, ry: 2.4, c: S.steam, o: 2 }, { t: 'ell', x: .52, y: .38, z: .92, rx: 3, ry: 2.8, c: '#f4f2ee', o: 2.1 }, { t: 'ell', x: .42, y: .34, z: 1.12, rx: 2, ry: 1.8, c: S.steam, o: 2.2 }] },
  y_pepper_rack: { name: '고추 말리는 채반', W: 2, D: 1, parts: [
    ...[[.1, .2], [1.8, .2], [.1, .7], [1.8, .7]].map(([x, y]) => post(x, y, .4, S.wdD, .08)),
    { t: 'ell', x: .56, y: .5, z: .4, rx: 15, ry: 7.5, c: S.strawD }, { ...flat(.56, .5, .46, 13.6, 6.8, S.straw), o: 2 },
    { t: 'ell', x: 1.44, y: .5, z: .4, rx: 15, ry: 7.5, c: S.strawD }, { ...flat(1.44, .5, .46, 13.6, 6.8, S.straw), o: 2 },
    ...Array.from({ length: 36 }, (_, i) => { const cx = i < 18 ? .56 : 1.44, a = (i % 18) / 18 * 6.28 * 1.7, r = .08 + (i % 18) / 18 * .32; return { ...flat(cx + Math.cos(a) * r, .5 + Math.sin(a) * r * .9, .47, 1.8, .9, i % 4 ? S.red : S.redD), o: 3 + i * .001 }; }),
    ...Array.from({ length: 12 }, (_, i) => { const cx = i < 6 ? .56 : 1.44, a = i * 1.1; return { ...flat(cx + Math.cos(a) * .2, .5 + Math.sin(a) * .16, .475, .6, .4, S.green), o: 3.1 }; })] },
  y_didil: { name: '디딜방아', W: 2, D: 1, parts: [
    { ...flat(1.55, .5, 0, 8, 4, S.st4), o: -9 }, { x: 1.38, y: .34, w: .34, d: .32, h: .16, c: S.st2 }, { x: 1.38, y: .65, w: .34, d: .01, h: .16, c: S.st4 }, { ...flat(1.55, .5, .16, 4.4, 2.2, '#3a3632'), o: 1 }, { ...flat(1.55, .5, .165, 3, 1.5, S.rice), o: 1.1 },
    post(.72, .26, .46, S.wdD, .1), post(.72, .64, .46, S.wdD, .1), { x: .7, y: .26, w: .14, d: .48, h: .06, z: .4, c: S.wd },
    { x: .1, y: .44, w: 1.46, d: .12, h: .1, z: .3, c: S.wd, o: 2 }, { x: .1, y: .55, w: 1.46, d: .01, h: .1, z: .3, c: S.wdL, o: 2.01 }, { x: .1, y: .44, w: 1.46, d: .12, h: .015, z: .4, c: S.wdL, o: 2.02 },
    { x: .06, y: .34, w: .3, d: .32, h: .05, z: .25, c: S.wdD, o: 1.9 },
    { x: 1.46, y: .44, w: .12, d: .12, h: .16, z: .16, c: S.wdD, o: 2.1 }, { x: 1.42, y: .4, w: .2, d: .2, h: .14, z: .4, c: S.wd, o: 2.2 }, { x: 1.46, y: .44, w: .12, d: .12, h: .02, z: .54, c: S.iron, o: 2.3 }] },
  y_jangseung: { name: '마을 장승 한 쌍', W: 2, D: 1, parts: [
    { ...flat(.6, .5, 0, 6, 3, S.st2), o: -9 }, { ...flat(1.4, .5, 0, 6, 3, S.st2), o: -9 },
    ...jang(.36, S.red, S.ink, '#e88a7a'), ...jang(1.24, S.redD, S.red, '#e8a07a')] },
  y_handcart: { name: '짐 싣는 손수레', W: 2, D: 1, top: .58, parts: [
    { x: .5, y: .18, w: 1.3, d: .64, h: .2, z: .38, c: S.wd }, { x: .5, y: .8, w: 1.3, d: .02, h: .2, z: .38, c: S.wdD }, { x: 1.78, y: .18, w: .02, d: .64, h: .2, z: .38, c: S.wdD },
    { x: .5, y: .18, w: 1.3, d: .64, h: .02, z: .56, c: S.wdL },
    ...[.12, .82].flatMap((y, wi) => [...Array.from({ length: 22 }, (_, i) => { const a = i / 22 * 6.283; return { x: 1.15 + Math.cos(a) * .24 - .03, y, w: .06, d: .06, h: .06, z: .22 + Math.sin(a) * .24 - .03, c: S.wdD, o: wi * 5 + 3 }; }), ...[0, 1, 2, 3].map(i => { const a = i / 4 * 3.1416; return { x: 1.15 + Math.cos(a) * .12 - .02, y: y + .01, w: .04, d: .04, h: .04, z: .22 + Math.sin(a) * .12 - .02, c: S.wd, o: wi * 5 + 3.1 }; }), ...[0, 1, 2, 3].map(i => { const a = i / 4 * 3.1416 + 3.1416; return { x: 1.15 + Math.cos(a) * .12 - .02, y: y + .01, w: .04, d: .04, h: .04, z: .22 + Math.sin(a) * .12 - .02, c: S.wd, o: wi * 5 + 3.1 }; }), { x: 1.12, y: y + .005, w: .06, d: .05, h: .06, z: .19, c: S.iron, o: wi * 5 + 3.2 }]),
    { x: .06, y: .22, w: .48, d: .05, h: .05, z: .52, c: S.wdD }, { x: .06, y: .73, w: .48, d: .05, h: .05, z: .52, c: S.wdD },
    { x: .02, y: .2, w: .06, d: .6, h: .05, z: .54, c: S.wd },
    { x: .62, y: .26, w: .4, d: .3, h: .22, z: .58, c: S.leather }, { x: .62, y: .26, w: .4, d: .3, h: .03, z: .8, c: S.leatherL },
    { x: 1.1, y: .3, w: .44, d: .36, h: .18, z: .58, c: S.straw }, { x: 1.1, y: .3, w: .44, d: .36, h: .03, z: .76, c: S.strawL }] },
  y_log_shed: { name: '먹비 껍질 장작 헛간', W: 2, D: 1, top: 1.2, parts: [
    post(.06, .1, 1.1, S.wdD), post(1.84, .1, 1.1, S.wdD), post(.06, .78, 1.0, S.wdD), post(1.84, .78, 1.0, S.wdD),
    { x: .06, y: .1, w: 1.88, d: .04, h: 1.0, c: '#4a4250' },
    ...[0, 1, 2, 3].flatMap(r => Array.from({ length: 11 }, (_, i) => ({ t: 'ell', x: .22 + i * .16 + (r % 2) * .06, y: .5, z: .08 + r * .16, rx: 2.6, ry: 2.6, c: (i + r) % 3 ? S.bark : S.barkL, o: 2 + r * .1 + i * .001 }))),
    ...[0, 1, 2, 3].flatMap(r => Array.from({ length: 11 }, (_, i) => ({ t: 'ell', x: .22 + i * .16 + (r % 2) * .06, y: .52, z: .08 + r * .16, rx: 1.2, ry: 1.2, c: '#9a8aa8', flat: 1, o: 2.05 + r * .1 + i * .001 }))),
    { x: .02, y: .02, w: 1.96, d: .96, h: .06, z: 1.02, c: S.tile }, { x: .02, y: .02, w: 1.96, d: .06, h: .12, z: 1.08, c: S.tile }, { x: .02, y: .94, w: 1.96, d: .04, h: .06, z: 1.02, c: S.tileL },
    ...[.2, .4, .6, .8].map(y => ({ x: .02, y, w: 1.96, d: .02, h: .065, z: 1.03, c: '#3a3d46' }))] },
};
