const S = { straw: '#d8b868', strawD: '#b0904a', strawL: '#ecd488', wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', red: '#c8483a', redD: '#9a3226', roof: '#4a6a8a', roofL: '#6a8aaa', hole: '#2a1e18', wa: '#4a8ab8', waL: '#8ac0e0', waH: '#d8f0fa', iron: '#5a5a62', ironL: '#7a7a84', gourd: '#e8c868', gourdD: '#b89838', cream: '#f2e6cc', fur: '#c8a07a', furD: '#9a7452', furL: '#e8cca4', rattan: '#b08a52', rattanD: '#86643a', rattanL: '#d0aa6a', cushion: '#c86a5a', cushionL: '#e8907a', leaf: '#5f9a46', st2: '#8a857a' };
const flat = (x, y, z, rx, ry, c) => ({ t: 'ell', x, y, z, rx, ry, c, flat: 1 });
export const YARD = {
  y_straw_nest: { name: '짚더미 숨숨집', W: 1, D: 1, pet: 'bed', den: [.5, .62], parts: [
    { ...flat(.5, .5, 0, 13, 6.5, S.strawD), o: -9 },
    ...[[0, 12, S.strawD], [.12, 11.4, S.straw], [.24, 10.4, S.strawD], [.36, 9, S.straw], [.48, 7.2, S.strawL], [.58, 5, S.straw], [.66, 2.8, S.strawL]].map(([z, r, c], i) => ({ t: 'ell', x: .5, y: .5, z, rx: r, ry: r * .62, c, o: i })),
    ...Array.from({ length: 14 }, (_, i) => { const a = i / 14 * 6.283; return { x: .5 + Math.cos(a) * .34, y: .5 + Math.sin(a) * .34, w: .02, d: .02, h: .1, z: .1 + (i % 3) * .14, c: S.strawL, o: 7 + i * .001 }; }),
    { t: 'ell', x: .5, y: .82, z: .06, rx: 4.4, ry: 4.6, c: S.strawD, o: 8 }, { t: 'ell', x: .5, y: .84, z: .06, rx: 3.4, ry: 3.6, c: S.hole, flat: 1, o: 8.1, door: 1 }, { t: 'ell', x: .5, y: .845, z: .02, rx: 2.4, ry: 1.2, c: S.cushion, flat: 1, o: 8.2 },
    { x: .48, y: .46, w: .04, d: .04, h: .12, z: .7, c: S.strawD, o: 9 }, { x: .46, y: .44, w: .08, d: .02, h: .02, z: .8, c: S.red, o: 9.1 }] },
  y_bird_pole: { name: '장대 새집', W: 1, D: 1, pet: 'perch', top: 1.86, parts: [
    { ...flat(.5, .5, 0, 7, 3.5, S.st2), o: -9 },
    { x: .45, y: .45, w: .1, d: .1, h: 1.5, c: S.wdD, o: 0 }, { x: .45, y: .54, w: .1, d: .01, h: 1.5, c: S.wd, o: .01 },
    { x: .26, y: .3, w: .48, d: .4, h: .06, z: 1.5, c: S.wd, o: 1 },
    { x: .3, y: .34, w: .4, d: .32, h: .34, z: 1.56, c: S.wdL, o: 2 }, { x: .3, y: .65, w: .4, d: .01, h: .34, z: 1.56, c: '#d8a068', o: 2.01 }, { x: .69, y: .34, w: .01, d: .32, h: .34, z: 1.56, c: S.wd, o: 2.01 },
    { x: .42, y: .662, w: .16, d: .01, h: .16, z: 1.66, c: S.hole, o: 2.1 }, { x: .46, y: .664, w: .08, d: .01, h: .04, z: 1.64, c: '#3a2a20', o: 2.11 },
    { x: .47, y: .66, w: .06, d: .14, h: .03, z: 1.6, c: S.wdD, o: 2.2 },
    ...[0, 1, 2, 3].map(i => ({ x: .24, y: .3 + i * .055, w: .52, d: .26 - i * .11 < .02 ? .02 : .44 - i * .11, h: .06, z: 1.9 + i * .06, c: i % 2 ? S.roofL : S.roof, o: 3 + i * .01 })),
    { x: .24, y: .28, w: .52, d: .46, h: .05, z: 1.88, c: S.roof, o: 2.9 }, { x: .24, y: .73, w: .52, d: .01, h: .05, z: 1.88, c: '#3a5a7a', o: 2.95 },
    { x: .46, y: .46, w: .08, d: .08, h: .08, z: 2.12, c: S.red, o: 3.1 },
    { x: .56, y: .58, w: .26, d: .03, h: .03, z: 1.2, c: S.wdD, o: 1.5 }, { t: 'ell', x: .74, y: .58, z: 1.24, rx: 2, ry: 1.4, c: S.leaf, o: 1.6 }] },
  y_play_tub: { name: '물놀이 함지', W: 1, D: 1, pet: 'toy', parts: [
    { x: .22, y: .22, w: .56, d: .56, h: .22, c: S.wd, o: .1 }, { x: .22, y: .77, w: .56, d: .01, h: .22, c: S.wdL, o: .11 }, { x: .77, y: .22, w: .01, d: .56, h: .22, c: S.wdD, o: .11 },
    ...[.06, .16].map(z => ({ x: .21, y: .78, w: .58, d: .012, h: .025, z, c: S.iron, o: .12 })),
    { t: 'ell', x: .5, y: .5, z: .22, rx: 12.4, ry: 6.2, c: S.wdL, o: 1 }, { ...flat(.5, .5, .25, 10.8, 5.4, S.wdD), o: 1.1 }, { ...flat(.5, .5, .25, 9.8, 4.9, S.wa), o: 1.2 },
    { ...flat(.42, .44, .255, 5, 2.5, S.waL), o: 1.3 }, { ...flat(.38, .42, .26, 1.8, .9, S.waH), o: 1.4 },
    { t: 'ell', x: .58, y: .56, z: .26, rx: 3.2, ry: 2.4, c: S.gourdD, o: 2 }, { ...flat(.58, .56, .3, 2.6, 1.4, S.gourd), o: 2.1 }, { x: .66, y: .55, w: .1, d: .03, h: .03, z: .28, c: S.gourdD, o: 2.2 },
    { t: 'ell', x: .36, y: .6, z: .27, rx: 1.8, ry: 1.8, c: S.red, o: 2.3 }, { t: 'ell', x: .35, y: .59, z: .29, rx: .7, ry: .7, c: '#f6f0e4', o: 2.4 },
    ...[[.14, .84], [.86, .18]].map(([x, y]) => ({ ...flat(x, y, .005, 1.4, .7, S.waL), o: -8 }))] },
  y_yak_bed: { name: '털소 털 쉼자리', W: 1, D: 1, pet: 'bed', parts: [
    { x: .1, y: .1, w: .8, d: .8, h: .05, c: S.rattanD, o: 0 },
    { x: .1, y: .1, w: .8, d: .08, h: .18, z: .05, c: S.rattan, o: .1 }, { x: .1, y: .1, w: .08, d: .8, h: .18, z: .05, c: S.rattan, o: .1 },
    { x: .18, y: .18, w: .64, d: .64, h: .06, z: .05, c: '#4a3628', o: .2 }, { x: .2, y: .2, w: .6, d: .6, h: .02, z: .11, c: '#5e4636', o: .21 },
    ...Array.from({ length: 24 }, (_, i) => { const x = .22 + ((i * 37) % 54) / 100, y = .22 + ((i * 53) % 54) / 100; return { x, y, w: .05, d: .02, h: .006, z: .13, c: ['#8a7058', '#3e2e22', '#a08870'][i % 3], o: .22 + i * .0001 }; }),
    { x: .1, y: .82, w: .8, d: .08, h: .18, z: .05, c: S.rattanL, o: 2 }, { x: .82, y: .1, w: .08, d: .8, h: .18, z: .05, c: S.rattanD, o: 2 },
    ...Array.from({ length: 7 }, (_, i) => ({ x: .12 + i * .11, y: .895, w: .05, d: .01, h: .18, z: .05, c: S.rattan, o: 2.01 })),
    ...Array.from({ length: 16 }, (_, i) => { const front = i < 8, k = i % 8, x = front ? .14 + k * .095 : .9, y = front ? .9 : .14 + k * .095; return { x, y, w: front ? .06 : .02, d: front ? .02 : .06, h: .1 + (k % 3) * .03, z: .14 - (k % 3) * .03, c: ['#4a3628', '#6e5644', '#8a7058'][k % 3], o: 3 }; }),
    { x: .1, y: .82, w: .8, d: .08, h: .02, z: .23, c: '#5e4636', o: 2.5 }, { x: .82, y: .1, w: .08, d: .8, h: .02, z: .23, c: '#5e4636', o: 2.5 }] },
};
