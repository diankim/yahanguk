const S = { fur: '#8a6a4e', furD: '#5e4634', furL: '#b0906c', furH: '#d2b892', stripe: '#3e2e22', tuft: '#c8aa82', st: '#8a857a', st2: '#6e6a62', st3: '#a8a296', iron: '#4e4c52', ironL: '#6e6c74', ironD: '#34333a', ash: '#3a3430', ember: '#e0582a', flame: '#f2a03a', flameL: '#ffe08a', bark: '#5e4030', barkL: '#7e5a40', red: '#c8483a', rope: '#c8ae78' };
const flat = (x, y, z, rx, ry, c) => ({ t: 'ell', x, y, z, rx, ry, c, flat: 1 });
const fire = (x, y, z, k = 1) => [
  { t: 'ell', x, y, z, rx: 5 * k, ry: 7 * k, c: S.ember }, { t: 'ell', x, y, z: z + .06 * k, rx: 3.6 * k, ry: 5.6 * k, c: S.flame }, { t: 'ell', x, y, z: z + .1 * k, rx: 2 * k, ry: 3.4 * k, c: S.flameL }];
export const BEAST_YARD = {
  y_beast_rug: { name: '짐승 털 깔개', W: 2, D: 2, layer: 'rug', parts: [
    ...[[.42, .42], [1.58, .42], [.42, 1.58], [1.58, 1.58]].map(([x, y]) => ({ ...flat(x, y, 0, 5.2, 2.8, S.furD), o: -9.1 })),
    ...[[.3, .3], [1.7, .3], [.3, 1.7], [1.7, 1.7]].map(([x, y]) => ({ ...flat(x, y, .004, 3, 1.6, S.fur), o: -9.05 })),
    { ...flat(1, .22, 0, 4.4, 2.2, S.furD), o: -9.1 }, { ...flat(1, .2, .006, 2.6, 1.3, S.stripe), o: -9.04 },
    { ...flat(1, 1.84, 0, 3.2, 1.6, S.furD), o: -9.1 },
    { ...flat(1, 1, .005, 19, 10.2, S.furD), o: -9 },
    { ...flat(1, 1, .012, 17.6, 9.2, S.fur), o: -8.9 },
    ...[-.5, -.17, .17, .5].flatMap((d, i) => Array.from({ length: 6 }, (_, j) => ({ ...flat(1 + d + (j - 2.5) * .02, .5 + j * .2, .016, 1.6, .9, i % 2 ? S.stripe : S.furD), o: -8.8 + i * .01 }))),
    { ...flat(1, 1, .02, 7, 3.6, S.furL), o: -8.6 }, { ...flat(1, 1, .022, 3.6, 1.8, S.furH), o: -8.55 },
    ...Array.from({ length: 30 }, (_, i) => ({ ...flat(.4 + ((i * 37) % 120) / 100, .4 + ((i * 59) % 120) / 100, .03, .8, .45, [S.tuft, S.furD, S.furH][i % 3]), o: -8.5 })),
    { x: 1.5, y: 1.62, w: .24, d: .05, h: .03, z: .02, c: S.rope, o: -8 }, { t: 'ell', x: 1.76, y: 1.64, z: .03, rx: 1.4, ry: 1, c: S.red, o: -7.9 }] },
  y_beast_brazier: { name: '모닥불 화로', W: 1, D: 1, glow: true, parts: [
    { ...flat(.5, .5, 0, 12, 6, S.ash), o: -9 },
    ...[[.2, .5], [.3, .26], [.5, .18], [.7, .26], [.8, .5], [.7, .74], [.5, .82], [.3, .74]].map(([x, y], i) => ({ t: 'ell', x, y, z: 0, rx: 2.6, ry: 1.7, c: i % 2 ? S.st : S.st3 })),
    ...[[.3, .3], [.62, .3], [.3, .62], [.62, .62]].map(([x, y], i) => ({ x, y, w: .08, d: .08, h: .26, c: i > 1 ? S.ironL : S.iron, o: .1 })),
    { t: 'ell', x: .5, y: .5, z: .24, rx: 9, ry: 4.5, c: S.ironD, o: 1 }, { x: .26, y: .26, w: .48, d: .48, h: .14, z: .22, c: S.iron, o: 1.1 },
    { x: .26, y: .73, w: .48, d: .01, h: .14, z: .22, c: S.ironL, o: 1.2 }, { x: .73, y: .26, w: .01, d: .48, h: .14, z: .22, c: S.ironL, o: 1.2 },
    { t: 'ell', x: .5, y: .5, z: .36, rx: 8.6, ry: 4.3, c: S.ironL, o: 2 }, { ...flat(.5, .5, .37, 7, 3.5, '#5a2a1a'), o: 2.1 },
    { x: .34, y: .44, w: .32, d: .08, h: .07, z: .37, c: S.bark, o: 2.2 }, { x: .44, y: .34, w: .08, d: .32, h: .07, z: .44, c: S.barkL, o: 2.3 },
    ...fire(.5, .5, .46, 1.15),
    { x: .42, y: .46, w: .03, d: .03, h: .03, z: 1.2, c: S.flameL, o: 3 }, { x: .58, y: .54, w: .025, d: .025, h: .025, z: 1.34, c: S.flame, o: 3 },
    { x: .18, y: .5, w: .14, d: .04, h: .04, z: .3, c: S.ironD, o: 1.3 }, { x: .68, y: .5, w: .14, d: .04, h: .04, z: .3, c: S.ironD, o: 1.3 }] },
};
