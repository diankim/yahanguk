const S = { st: '#a8a296', st2: '#8a857a', st3: '#c4beb0', st4: '#6e6a62', gv: '#b8b2a4', gv2: '#9a9486', gv3: '#d4cec0', wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', bam: '#9cb05a', bamD: '#6e8a3a', bamL: '#c8d88a', wa: '#4a8ab8', waL: '#7ab4d8', waH: '#c8ecf8', waD: '#356a98', moss: '#6a9a46', mossL: '#8aba5a', leaf: '#5f9a46', leafD: '#467a36', lily: '#e88aa8', lilyL: '#f8c8d8', red: '#c8483a', redD: '#9a3226', gold: '#e0b44a', koi: '#e8783a', koiW: '#f6f0e4', jade: '#5aa88a', jadeL: '#8ad0b4', jadeD: '#3a7a62', ink: '#3a3a44', inkL: '#5a5a66', obs: '#2e2a36', obsL: '#5a4a6a', salt: '#dce8f0', saltD: '#a8bccc', sea: '#3a9aa8', seaL: '#6ac8c8', seaH: '#c8f4f0', shell: '#e8d8c0', shellD: '#c0a888', kelp: '#4a7a5a' };
const flat = (x, y, z, rx, ry, c) => ({ t: 'ell', x, y, z, rx, ry, c, flat: 1 });
const rock = (x, y, z, r, c, cL) => [{ t: 'ell', x, y, z, rx: r, ry: r * .7, c }, { t: 'ell', x: x - .03, y: y - .03, z: z + r * .02, rx: r * .55, ry: r * .4, c: cL }];
export const YARD = {
  y_stepstone: { name: '디딤돌', W: 1, D: 1, layer: 'rug', parts: [
    ...[[.28, .3, 3.4], [.7, .68, 3.8]].flatMap(([x, y, r], i) => [{ ...flat(x, y + .03, 0, r + .8, r * .5 + .6, S.st4), o: i * 3 }, { ...flat(x, y, .02, r, r * .5, S.st), o: i * 3 + 1 }, { ...flat(x - .04, y - .03, .03, r * .5, r * .25, S.st3), o: i * 3 + 2 }]),
    flat(.78, .24, .01, 2, 1, S.moss), flat(.2, .74, .01, 2.4, 1.2, S.mossL)] },
  y_gravel: { name: '자갈 깐 길', W: 1, D: 1, layer: 'rug', parts: [
    { x: .04, y: .04, w: .92, d: .92, h: .02, c: S.gv2 }, { x: .04, y: .04, w: .92, d: .92, h: .005, z: .02, c: S.gv },
    ...Array.from({ length: 22 }, (_, i) => { const x = .1 + ((i * 37) % 80) / 100, y = .1 + ((i * 53) % 80) / 100; return flat(x, y, .03, 1.2 + (i % 3) * .3, .7 + (i % 3) * .2, [S.gv3, S.st4, S.gv3, S.st2][i % 4]); }),
    { x: .02, y: .02, w: .96, d: .03, h: .04, c: S.st4 }, { x: .02, y: .95, w: .96, d: .03, h: .04, c: S.st4 }] },
  y_dolhwak: { name: '돌확 물받이', W: 1, D: 1, parts: [
    flat(.5, .5, 0, 13, 6.5, S.st4),
    { x: .2, y: .2, w: .6, d: .6, h: .3, c: S.st2 }, { x: .2, y: .79, w: .6, d: .01, h: .3, c: S.st4 }, { x: .79, y: .2, w: .01, d: .6, h: .3, c: S.st4 },
    { x: .2, y: .2, w: .6, d: .6, h: .02, z: .3, c: S.st3, o: 5 },
    { ...flat(.5, .5, .32, 7.4, 3.7, S.st4), o: 6 }, { ...flat(.5, .5, .32, 6.2, 3.1, S.waD), o: 7 }, { ...flat(.5, .5, .32, 5, 2.5, S.wa), o: 8 }, { ...flat(.44, .46, .32, 1.8, .9, S.waH), o: 9 }, { ...flat(.58, .54, .32, 1.6, .8, S.leaf), o: 9 },
    { ...flat(.2, .82, .01, 3, 1.5, S.moss), o: -1 }, { x: .2, y: .5, w: .01, d: .14, h: .1, z: .1, c: S.moss }] },
  y_pond: { name: '마당 작은 못', W: 2, D: 2, parts: [
    flat(1, 1, 0, 30, 15, S.st4), flat(1, 1, .02, 26, 13, S.waD), flat(1, 1, .03, 23, 11.5, S.wa), flat(.84, .88, .04, 10, 5, S.waL), flat(.7, .8, .05, 3, 1.5, S.waH), flat(1.2, 1.18, .05, 2, 1, S.waH),
    ...[[.2, 1], [.34, .5], [.66, .26], [1.1, .18], [1.56, .3], [1.82, .7], [1.82, 1.2], [1.56, 1.68], [1.1, 1.82], [.6, 1.76], [.28, 1.44]].flatMap(([x, y], i) => rock(x, y, 0, 2.6 + (i % 3) * .6, i % 2 ? S.st2 : S.st, S.st3)),
    flat(1.24, .8, .05, 3.6, 1.8, S.leafD), flat(1.24, .79, .06, 2.4, 1.2, S.leaf), { t: 'ell', x: 1.26, y: .8, z: .07, rx: 1.4, ry: 1.4, c: S.lily }, { t: 'ell', x: 1.26, y: .8, z: .1, rx: .7, ry: .7, c: S.lilyL },
    flat(.74, 1.24, .05, 3, 1.5, S.leaf),
    flat(1.04, 1.04, .045, 2.6, 1, S.koi), flat(.98, 1.02, .046, 1, .6, S.koiW), flat(.6, 1.0, .045, 2, .8, S.koiW), flat(.56, 1.0, .046, .8, .5, S.koi),
    ...[0, 1, 2].map(i => ({ x: 1.62 + i * .06, y: 1.4 - i * .04, w: .03, d: .03, h: .34 + i * .08, c: S.leafD }))] },
  y_rainbow_bridge: { name: '무지개 돌다리', W: 3, D: 1, layer: 'rug', parts: [
    { ...flat(1.5, .5, 0, 26, 7, S.waD), o: -9 }, { ...flat(1.5, .5, .01, 22, 5, S.wa), o: -8 }, { ...flat(1.3, .5, .02, 6, 1.4, S.waH), o: -7 },
    ...Array.from({ length: 15 }, (_, i) => { const x = .1 + i * .2, u = (x + .01 - 1.51) / 1.41; return [x, .82 * Math.sqrt(Math.max(0, 1 - u * u)) ** .7]; }).flatMap(([x, z], i) => [
      { x: x - .1, y: .28, w: .22, d: .44, h: .08, z: z - .02, c: S.st2 }, { x: x - .1, y: .71, w: .22, d: .01, h: .08, z: z - .02, c: S.st4 },
      { x: x - .1, y: .28, w: .22, d: .44, h: .012, z: z + .06, c: i % 2 ? S.st3 : S.st },
      { x: x - .1, y: .24, w: .22, d: .05, h: .1, z: z + .06, c: S.st2 }, { x: x - .1, y: .71, w: .22, d: .05, h: .1, z: z + .06, c: S.st }]),
    ...[[.04, 0], [2.86, 0]].flatMap(([x, z]) => [{ x: x - .02, y: .22, w: .08, d: .08, h: .26, z, c: S.st2 }, { x: x - .02, y: .7, w: .08, d: .08, h: .26, z, c: S.st2 }]),
    flat(.2, .9, .01, 3, 1.5, S.moss), flat(2.8, .14, .01, 2.6, 1.3, S.mossL)] },
  y_rock_garden: { name: '괴석 뜰', W: 2, D: 2, parts: [
    { x: .1, y: .1, w: 1.8, d: 1.8, h: .02, c: S.gv2, o: -9 }, { x: .1, y: .1, w: 1.8, d: 1.8, h: .005, z: .02, c: S.gv3, o: -8 },
    ...[.3, .5, .7, .9, 1.1, 1.3, 1.5, 1.7].map(y => ({ x: .14, y, w: 1.72, d: .015, h: .006, z: .025, c: S.gv2, o: -7 })),
    ...[[.7, .7, 0, 9], [.68, .7, .26, 7.4], [.74, .66, .5, 6], [.66, .72, .72, 5], [.72, .7, .92, 3.6]].map(([x, y, z, r], i) => ({ t: 'ell', x, y, z, rx: r, ry: r * .8, c: i % 2 ? S.inkL : S.ink, o: 1 + i * .01 })),
    { t: 'ell', x: .64, y: .74, z: .36, rx: 1.6, ry: 2, c: '#1a1a20', flat: 1, o: 1.1 }, { t: 'ell', x: .76, y: .7, z: .76, rx: 1.2, ry: 1.4, c: '#1a1a20', flat: 1, o: 1.1 },
    ...rock(1.36, 1.3, 0, 9, S.jadeD, S.jade), ...rock(1.4, 1.26, .16, 5.4, S.jade, S.jadeL),
    ...rock(.5, 1.46, 0, 5, S.st2, S.st3),
    flat(.86, 1.0, .03, 3.4, 1.7, S.moss), flat(1.1, .5, .03, 2.6, 1.3, S.mossL), flat(.36, .4, .03, 2, 1, S.moss),
    { x: 1.6, y: .36, w: .04, d: .04, h: .3, c: S.leafD }, { t: 'ell', x: 1.62, y: .38, z: .3, rx: 3, ry: 2.4, c: S.leaf }] },
  y_spring_box: { name: '샘물 돌함', W: 2, D: 2, parts: [
    { x: .2, y: .2, w: 1.6, d: 1.6, h: .32, c: S.st2 }, { x: .2, y: 1.78, w: 1.6, d: .02, h: .32, c: S.st4 }, { x: 1.78, y: .2, w: .02, d: 1.6, h: .32, c: S.st4 },
    { x: .18, y: .18, w: 1.64, d: .14, h: .05, z: .32, c: S.st3 }, { x: .18, y: 1.68, w: 1.64, d: .14, h: .05, z: .32, c: S.st3 }, { x: .18, y: .32, w: .14, d: 1.36, h: .05, z: .32, c: S.st3 }, { x: 1.68, y: .32, w: .14, d: 1.36, h: .05, z: .32, c: S.st3 },
    { x: .32, y: .32, w: 1.36, d: 1.36, h: .01, z: .3, c: S.waD }, flat(1, 1, .31, 16, 8, S.wa), flat(.9, .94, .32, 8, 4, S.waL), flat(.8, .84, .33, 2.6, 1.3, S.waH), flat(1.2, 1.14, .33, 1.6, .8, S.waH),
    { x: .3, y: .3, w: .3, d: .3, h: .7, z: .37, c: S.obs }, { x: .3, y: .59, w: .3, d: .01, h: .7, z: .37, c: S.obsL }, { x: .26, y: .26, w: .38, d: .38, h: .06, z: 1.07, c: S.obsL },
    { x: .52, y: .4, w: .2, d: .06, h: .05, z: .8, c: S.obsL }, { x: .7, y: .42, w: .03, d: .03, h: .44, z: .36, c: S.waL }, flat(.72, .44, .33, 2.4, 1.2, S.waH),
    ...[[1.56, .4], [1.6, 1.54], [.44, 1.58]].flatMap(([x, y]) => [{ x: x - .05, y: y - .05, w: .1, d: .1, h: .08, z: .37, c: S.salt }, { x: x - .03, y: y - .03, w: .06, d: .06, h: .06, z: .45, c: S.saltD }])] },
  y_waterwheel: { name: '연밥 둑 물레방아', W: 2, D: 2, parts: [
    { ...flat(1, 1.1, 0, 26, 12, '#7a6a50'), o: -9 }, { x: .2, y: .98, w: 1.6, d: .6, h: .06, c: S.waD, o: -8 }, { x: .2, y: .98, w: 1.6, d: .6, h: .01, z: .06, c: S.wa, o: -7 }, { ...flat(1.3, 1.3, .07, 6, 2, S.waL), o: -6 }, { ...flat(.5, 1.2, .07, 3, 1, S.waH), o: -6 },
    { x: .2, y: .9, w: 1.6, d: .08, h: .14, c: S.wdD }, { x: .2, y: 1.58, w: 1.6, d: .08, h: .14, c: S.wdD },
    { x: .62, y: .88, w: .1, d: .1, h: .74, c: S.wdD }, { x: 1.2, y: .88, w: .1, d: .1, h: .74, c: S.wdD }, { x: .62, y: .9, w: .68, d: .06, h: .06, z: .7, c: S.wd },
    ...[.74, 1.06].flatMap(x => Array.from({ length: 28 }, (_, i) => { const a = i / 28 * Math.PI * 2; return { x, y: 1.0 + Math.cos(a) * .52 - .03, w: .06, d: .06, h: .06, z: .66 + Math.sin(a) * .52 - .03, c: x > 1 ? S.wdD : '#5a3e26', o: (x > 1 ? 3.5 : 2.5) + Math.cos(a) * .3 }; })),
    ...Array.from({ length: 10 }, (_, i) => { const a = i / 10 * Math.PI * 2; return { x: .76, y: 1.0 + Math.cos(a) * .5 - .05, w: .32, d: .1, h: .1, z: .66 + Math.sin(a) * .5 - .05, c: i % 2 ? S.wdL : S.wd, o: 3 + Math.cos(a) * .3 }; }),
    ...Array.from({ length: 6 }, (_, i) => { const r = .1 + i * .07; return [0, 1, 2, 3].map(q => { const a = q / 4 * Math.PI * 2 + Math.PI / 4; return { x: 1.07, y: 1.0 + Math.cos(a) * r - .02, w: .03, d: .04, h: .04, z: .66 + Math.sin(a) * r - .02, c: S.wd, o: 3.6 }; }); }).flat(),
    { x: .7, y: .96, w: .44, d: .08, h: .08, z: .62, c: S.wdD, o: 4 },
    { x: .86, y: .96, w: .2, d: .08, h: .08, z: .62, c: S.wdD, o: 4 },
    flat(1.5, 1.2, .07, 3.4, 1.7, S.leafD), flat(1.5, 1.19, .08, 2.4, 1.2, S.leaf), { x: 1.6, y: 1.36, w: .03, d: .03, h: .4, c: S.leafD }, { t: 'ell', x: 1.62, y: 1.37, z: .42, rx: 2.4, ry: 1.6, c: '#b0a050' },
    { x: 1.68, y: .4, w: .03, d: .03, h: .34, c: S.leafD }, { t: 'ell', x: 1.7, y: .41, z: .36, rx: 2, ry: 1.4, c: '#b0a050' },
    { t: 'ell', x: .96, y: 1.5, z: .12, rx: 2, ry: 2, c: S.waH, o: 5 }] },
  y_neol_basin: { name: '너울 수반', W: 2, D: 2, parts: [
    { ...flat(1, 1, 0, 22, 11, S.shellD), o: -9 },
    { ...flat(1, 1, .05, 12, 6, S.shell), o: -5 }, { ...flat(1, 1, .15, 9, 4.5, S.shellD), o: -4 }, { ...flat(1, 1, .25, 12, 6, S.shell), o: -3 },
    { t: 'ell', x: 1, y: 1, z: .3, rx: 25, ry: 12.5, c: S.shellD, o: 0 }, { t: 'ell', x: 1, y: 1, z: .38, rx: 24, ry: 12, c: S.shell, o: 1 }, { ...flat(1, 1, .46, 21, 10.5, '#2a7a88'), o: 2 },
    ...[[1, 1, .47, 18, 9, S.sea], [.9, .94, .48, 12, 6, S.seaL], [1.1, 1.06, .49, 5, 2.5, S.seaH], [.72, .82, .49, 2.4, 1.2, S.seaH], [.56, .96, .49, 3.4, .8, S.seaH], [.9, .62, .49, 3.4, .8, S.seaH], [1.4, 1.0, .49, 3.4, .8, S.seaH], [1.06, 1.38, .49, 3.4, .8, S.seaH]].map(([x, y, z, rx, ry, c], i) => ({ ...flat(x, y, z, rx, ry, c), o: 3 + i * .01 })),
    ...[[.5, .9], [1.5, 1.08]].flatMap(([x, y]) => [{ x: x - .02, y: y - .02, w: .04, d: .04, h: .24, z: .46, c: S.kelp, o: 4 }, { t: 'ell', x, y, z: .74, rx: 2, ry: 3, c: S.kelp, o: 4.1 }]),
    { t: 'ell', x: 1, y: 1, z: .58, rx: 2.4, ry: 2.4, c: S.seaH, o: 5 }, { t: 'ell', x: 1.06, y: .96, z: .74, rx: 1.2, ry: 1.2, c: S.seaL, o: 5.1 },
    { t: 'ell', x: .6, y: 1.6, z: .02, rx: 3, ry: 2, c: S.shell, o: 6 }, { t: 'ell', x: 1.6, y: .56, z: .02, rx: 2.4, ry: 1.6, c: '#e8a898', o: -1 }] },
};
