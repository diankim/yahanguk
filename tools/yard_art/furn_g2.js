const S = { st: '#a8a296', st2: '#8a857a', st3: '#c4beb0', st4: '#6e6a62', wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', bark: '#5e4030', barkL: '#7e5a40', ash: '#4a4440', ember: '#e0582a', flame: '#f2a03a', flameL: '#ffe08a', iron: '#4e4c52', ironL: '#6e6c74', ironD: '#34333a', red: '#c8483a', redD: '#9a3226', gold: '#e0b44a', paper: '#f2e2b0', paperD: '#d8bc78', rope: '#c8ae78', glass: '#9ac8c0', glassL: '#c8ece4', glassD: '#6a9a92', cork: '#b08858', fly: '#f6ff9a', flyD: '#c8e86a', brick: '#a85a40', brickD: '#80402e', brickL: '#c87a5a', smoke: '#cfcac4', smokeL: '#e6e2dc', obs: '#2e2a36', obsL: '#5a4a6a', obsH: '#8a6a9a', blueW: '#4a8ab8', blueL: '#8ac8e8', blueH: '#c8f0ff', salt: '#e8f0f4', saltD: '#b8c8d4', saltS: '#9aaebe', leaf: '#5f9a46', leafD: '#467a36' };
const post = (x, y, h, c, s = .12, z = 0) => ({ x, y, w: s, d: s, h, z, c });
const fire = (x, y, z, k = 1) => [
  { t: 'ell', x, y, z, rx: 5 * k, ry: 7 * k, c: S.ember }, { t: 'ell', x, y, z: z + .06 * k, rx: 3.6 * k, ry: 5.6 * k, c: S.flame }, { t: 'ell', x, y, z: z + .1 * k, rx: 2 * k, ry: 3.4 * k, c: S.flameL }];
export const YARD = {
  y_bonfire: { name: '화톳불', W: 1, D: 1, glow: true, parts: [
    { t: 'ell', x: .5, y: .5, z: 0, rx: 13, ry: 6.5, c: S.ash, flat: 1 },
    ...[[.2, .5], [.3, .26], [.5, .18], [.7, .26], [.8, .5], [.7, .74], [.5, .82], [.3, .74]].map(([x, y], i) => ({ t: 'ell', x, y, z: 0, rx: 2.8, ry: 1.8, c: i % 2 ? S.st2 : S.st })),
    { x: .28, y: .4, w: .44, d: .1, h: .09, z: .02, c: S.bark }, { x: .28, y: .5, w: .44, d: .1, h: .09, z: .02, c: S.barkL }, { x: .26, y: .4, w: .03, d: .2, h: .09, z: .02, c: S.ring || '#d8b080' }, { x: .71, y: .4, w: .02, d: .2, h: .09, z: .02, c: '#d8b080' },
    { x: .4, y: .28, w: .1, d: .44, h: .09, z: .11, c: S.bark }, { x: .5, y: .28, w: .1, d: .44, h: .09, z: .11, c: S.barkL }, { x: .4, y: .71, w: .2, d: .02, h: .09, z: .11, c: '#d8b080' },
    ...fire(.5, .5, .24, .8),
    { x: .4, y: .46, w: .03, d: .03, h: .03, z: .82, c: S.flameL }, { x: .58, y: .52, w: .025, d: .025, h: .025, z: .95, c: S.flame }, { x: .48, y: .56, w: .02, d: .02, h: .02, z: 1.06, c: S.ember }] },
  y_torch_post: { name: '횃불 기둥', W: 1, D: 1, glow: true, parts: [
    { t: 'ell', x: .5, y: .5, z: 0, rx: 7, ry: 3.5, c: S.st2 },
    { x: .44, y: .44, w: .12, d: .12, h: 1.7, z: .02, c: S.wdD }, { x: .44, y: .55, w: .12, d: .01, h: 1.7, z: .02, c: S.wd },
    { x: .44, y: .44, w: .12, d: .12, h: .04, z: .6, c: S.iron }, { x: .44, y: .44, w: .12, d: .12, h: .04, z: 1.2, c: S.iron },
    { x: .36, y: .36, w: .28, d: .28, h: .14, z: 1.72, c: S.iron }, { x: .36, y: .63, w: .28, d: .01, h: .14, z: 1.72, c: S.ironD }, { x: .34, y: .34, w: .32, d: .32, h: .03, z: 1.86, c: S.ironL },
    { x: .4, y: .4, w: .2, d: .2, h: .06, z: 1.86, c: S.bark },
    ...fire(.5, .5, 1.9, 1)] },
  y_lotus_string: { name: '마당 연등 줄', W: 2, D: 1, sway: { from: .9, to: 1.65 }, glow: true, parts: [
    { t: 'ell', x: .12, y: .5, z: 0, rx: 4, ry: 2, c: S.st2 }, { t: 'ell', x: 1.88, y: .5, z: 0, rx: 4, ry: 2, c: S.st2 },
    post(.06, .44, 1.7, S.wdD, .1), post(1.84, .44, 1.7, S.wdD, .1), { x: .06, y: .53, w: .1, d: .01, h: 1.7, c: S.wd }, { x: 1.84, y: .53, w: .1, d: .01, h: 1.7, c: S.wd },
    { x: .04, y: .42, w: .14, d: .14, h: .04, z: 1.7, c: S.redD }, { x: 1.82, y: .42, w: .14, d: .14, h: .04, z: 1.7, c: S.redD },
    ...[[.16, 1.64], [.3, 1.56], [.46, 1.5], [.62, 1.46], [.78, 1.44], [.94, 1.43], [1.1, 1.43], [1.26, 1.44], [1.42, 1.46], [1.58, 1.5], [1.72, 1.56], [1.84, 1.64]].map(([x, z]) => ({ x, y: .48, w: .16, d: .02, h: .015, z, c: S.rope })),
    ...[[.36, 1.54, S.red, '#f08a6a'], [.68, 1.45, S.gold, '#f8dc8a'], [1.0, 1.43, '#d86a9a', '#f4a6c4'], [1.32, 1.45, S.gold, '#f8dc8a'], [1.64, 1.54, S.red, '#f08a6a']].flatMap(([x, z, c, cL]) => [
      { x: x - .005, y: .48, w: .01, d: .01, h: .08, z: z - .08, c: S.rope },
      { t: 'ell', x, y: .49, z: z - .3, rx: 4, ry: 4.4, c }, { t: 'ell', x, y: .49, z: z - .28, rx: 2.4, ry: 3, c: cL },
      { x: x - .06, y: .44, w: .12, d: .1, h: .03, z: z - .12, c: S.leafD }, { x: x - .005, y: .48, w: .01, d: .01, h: .1, z: z - .46, c: S.gold }])] },
  y_firefly_jar: { name: '반딧불 유리병', W: 1, D: 1, glow: true, parts: [
    { t: 'ell', x: .5, y: .5, z: 0, rx: 9, ry: 4.5, c: S.wd, flat: 1 }, { x: .2, y: .2, w: .6, d: .6, h: .16, c: S.wd }, { x: .2, y: .79, w: .6, d: .01, h: .16, c: S.wdD }, { x: .79, y: .2, w: .01, d: .6, h: .16, c: S.wdD }, { x: .2, y: .2, w: .6, d: .6, h: .02, z: .16, c: S.wdL },
    { x: .32, y: .32, w: .36, d: .36, h: .46, z: .18, c: '#24403e' }, { x: .32, y: .67, w: .36, d: .01, h: .46, z: .18, c: '#2e5450' }, { x: .67, y: .32, w: .01, d: .36, h: .46, z: .18, c: '#26484a' },
    { x: .33, y: .675, w: .03, d: .01, h: .4, z: .2, c: S.glassL }, { x: .675, y: .64, w: .01, d: .03, h: .36, z: .22, c: S.glass },
    { x: .32, y: .32, w: .36, d: .36, h: .03, z: .18, c: '#3a6a5a' }, { x: .35, y: .35, w: .3, d: .3, h: .02, z: .21, c: '#4a7a3a' },
    { x: .38, y: .38, w: .24, d: .24, h: .06, z: .64, c: S.glass }, { x: .4, y: .4, w: .2, d: .2, h: .08, z: .7, c: S.cork }, { x: .4, y: .4, w: .2, d: .2, h: .02, z: .78, c: '#c8a070' },
    { x: .36, y: .36, w: .28, d: .28, h: .02, z: .66, c: S.rope },
    ...[[.4, .3], [.54, .44], [.46, .56], [.6, .26], [.38, .5]].map(([x, z], i) => ({ x, y: .685, w: .07, d: .01, h: .06, z, c: i % 2 ? S.flyD : S.fly })),
    ...[[.44, .34], [.58, .52], [.5, .24]].map(([y, z], i) => ({ x: .685, y, w: .01, d: .07, h: .06, z, c: i % 2 ? S.fly : S.flyD })),
    { x: .5, y: .2, w: .03, d: .03, h: .03, z: .86, c: S.fly }, { x: .66, y: .3, w: .025, d: .025, h: .025, z: .96, c: S.flyD }] },
  y_out_stove: { name: '바깥 아궁이', W: 2, D: 1, glow: true, parts: [
    { t: 'ell', x: 1, y: .5, z: 0, rx: 22, ry: 8, c: '#8a7a60', flat: 1 },
    { x: .1, y: .14, w: 1.8, d: .74, h: .5, c: S.brick }, { x: .1, y: .86, w: 1.8, d: .02, h: .5, c: S.brickD }, { x: 1.88, y: .14, w: .02, d: .74, h: .5, c: S.brickD },
    ...[.12, .24, .36].flatMap(z => [0, 1, 2, 3, 4, 5].map(i => ({ x: .1 + i * .3 + (z === .24 ? .15 : 0), y: .87, w: .015, d: .01, h: .1, z, c: S.brickD }))),
    ...[.12, .24, .36].map(z => ({ x: .1, y: .87, w: 1.8, d: .01, h: .012, z, c: S.brickD })),
    { x: .08, y: .12, w: 1.84, d: .78, h: .05, z: .5, c: S.brickL },
    { x: .36, y: .87, w: .3, d: .02, h: .26, z: .06, c: '#2a1e1a' }, { x: 1.2, y: .87, w: .3, d: .02, h: .26, z: .06, c: '#2a1e1a' },
    { x: .4, y: .88, w: .22, d: .01, h: .1, z: .06, c: S.ember }, { x: .44, y: .88, w: .14, d: .01, h: .06, z: .08, c: S.flame }, { x: 1.24, y: .88, w: .22, d: .01, h: .1, z: .06, c: S.ember }, { x: 1.28, y: .88, w: .14, d: .01, h: .06, z: .08, c: S.flame },
    { t: 'ell', x: .52, y: .5, z: .55, rx: 7.5, ry: 3.8, c: S.ironD, flat: 1 }, { t: 'ell', x: .52, y: .5, z: .58, rx: 8.6, ry: 4.3, c: S.iron }, { t: 'ell', x: .52, y: .5, z: .66, rx: 7.4, ry: 3.7, c: S.ironL, flat: 1 }, { x: .44, y: .44, w: .16, d: .12, h: .06, z: .7, c: S.ironD },
    { t: 'ell', x: 1.36, y: .5, z: .55, rx: 6, ry: 3, c: S.ironD, flat: 1 }, { t: 'ell', x: 1.36, y: .5, z: .58, rx: 6.6, ry: 3.3, c: '#6a4a3a' }, { t: 'ell', x: 1.36, y: .5, z: .7, rx: 5.6, ry: 2.8, c: '#8a5e46', flat: 1 },
    { x: 1.66, y: .2, w: .2, d: .2, h: .9, z: .55, c: S.brick }, { x: 1.66, y: .39, w: .2, d: .01, h: .9, z: .55, c: S.brickD }, { x: 1.64, y: .18, w: .24, d: .24, h: .05, z: 1.45, c: S.brickL },
    { t: 'ell', x: 1.76, y: .3, z: 1.62, rx: 3, ry: 3, c: S.smoke }, { t: 'ell', x: 1.72, y: .26, z: 1.86, rx: 3.6, ry: 3.4, c: S.smokeL }, { t: 'ell', x: 1.8, y: .2, z: 2.1, rx: 2.6, ry: 2.4, c: S.smoke }] },
  y_obsidian_brazier: { name: '화산 유리 화로', W: 1, D: 1, glow: true, parts: [
    { t: 'ell', x: .5, y: .5, z: 0, rx: 10, ry: 5, c: '#3a3440', flat: 1 },
    { x: .24, y: .24, w: .1, d: .1, h: .4, c: S.obs }, { x: .66, y: .24, w: .1, d: .1, h: .4, c: S.obs }, { x: .24, y: .66, w: .1, d: .1, h: .4, c: S.obsL }, { x: .66, y: .66, w: .1, d: .1, h: .4, c: S.obsL },
    { t: 'ell', x: .5, y: .5, z: .36, rx: 9, ry: 4.5, c: S.obs }, { x: .22, y: .22, w: .56, d: .56, h: .24, z: .36, c: S.obs }, { x: .22, y: .77, w: .56, d: .01, h: .24, z: .36, c: S.obsL }, { x: .77, y: .22, w: .01, d: .56, h: .24, z: .36, c: S.obsL },
    ...[[.3, .2], [.46, .1], [.62, .16]].map(([x, h]) => ({ x, y: .775, w: .04, d: .01, h, z: .4, c: S.obsH })),
    { t: 'ell', x: .5, y: .5, z: .6, rx: 9.4, ry: 4.7, c: S.obsH }, { t: 'ell', x: .5, y: .5, z: .61, rx: 7.6, ry: 3.8, c: '#5a2020', flat: 1 },
    ...[[.4, .44], [.58, .5], [.48, .6]].map(([x, y]) => ({ t: 'ell', x, y, z: .62, rx: 2, ry: 1.2, c: S.ember, flat: 1 })),
    ...fire(.5, .5, .64, .9),
    { x: .2, y: .2, w: .04, d: .04, h: .1, z: .6, c: S.obsH }, { x: .76, y: .76, w: .04, d: .04, h: .12, z: .6, c: S.obsH }] },
  y_pool_lamp: { name: '물빛 고임등', W: 1, D: 1, glow: true, parts: [
    { t: 'ell', x: .5, y: .5, z: 0, rx: 9, ry: 4.5, c: S.st2 }, { x: .3, y: .3, w: .4, d: .4, h: .16, c: S.st }, { x: .3, y: .69, w: .4, d: .01, h: .16, c: S.st4 },
    { x: .44, y: .44, w: .12, d: .12, h: .7, z: .16, c: S.iron }, { x: .44, y: .55, w: .12, d: .01, h: .7, z: .16, c: S.ironL },
    { t: 'ell', x: .5, y: .5, z: .84, rx: 9, ry: 4.5, c: S.iron, flat: 1 }, { t: 'ell', x: .5, y: .5, z: .86, rx: 9.6, ry: 4.8, c: S.ironD }, { t: 'ell', x: .5, y: .5, z: .96, rx: 8, ry: 4, c: S.blueW, flat: 1 },
    { t: 'ell', x: .5, y: .5, z: .97, rx: 5.6, ry: 2.8, c: S.blueL, flat: 1 }, { t: 'ell', x: .5, y: .5, z: .98, rx: 2.4, ry: 1.2, c: S.blueH, flat: 1 },
    { t: 'ell', x: .5, y: .5, z: 1.06, rx: 2, ry: 2, c: S.blueH }, { t: 'ell', x: .38, y: .44, z: 1.2, rx: .9, ry: .9, c: S.blueL }, { t: 'ell', x: .62, y: .56, z: 1.3, rx: .8, ry: .8, c: S.blueH },
    ...[[.22, .5], [.78, .5], [.5, .26], [.5, .74]].map(([x, y]) => ({ x: x - .02, y: y - .02, w: .04, d: .04, h: .08, z: .9, c: S.ironL }))] },
  y_salt_lamp: { name: '소금 눈등', W: 1, D: 1, glow: true, parts: [
    { t: 'ell', x: .5, y: .5, z: 0, rx: 9, ry: 4.5, c: S.saltD }, { t: 'ell', x: .5, y: .5, z: .04, rx: 8, ry: 4, c: S.salt },
    { x: .26, y: .26, w: .48, d: .48, h: .22, z: .02, c: S.saltD }, { x: .26, y: .73, w: .48, d: .01, h: .22, z: .02, c: S.saltS }, { x: .73, y: .26, w: .01, d: .48, h: .22, z: .02, c: S.saltS },
    { x: .3, y: .3, w: .4, d: .4, h: .44, z: .24, c: '#f0e4c8' }, { x: .3, y: .69, w: .4, d: .01, h: .44, z: .24, c: '#f8ecc8' }, { x: .69, y: .3, w: .01, d: .4, h: .44, z: .24, c: '#e8d4a8' },
    { x: .38, y: .695, w: .24, d: .01, h: .26, z: .32, c: '#ffe890' }, { x: .43, y: .698, w: .14, d: .01, h: .16, z: .37, c: '#fff8d8' }, { x: .695, y: .38, w: .01, d: .24, h: .24, z: .33, c: '#f8d878' },
    { x: .26, y: .26, w: .48, d: .48, h: .06, z: .68, c: S.saltD }, { x: .3, y: .3, w: .4, d: .4, h: .08, z: .74, c: S.salt }, { x: .36, y: .36, w: .28, d: .28, h: .08, z: .82, c: S.salt }, { x: .44, y: .44, w: .12, d: .12, h: .08, z: .9, c: '#ffffff' },
    ...[[.22, .78, .2], [.78, .22, .16], [.18, .4, .12]].map(([x, y, h]) => ({ x: x - .03, y: y - .03, w: .06, d: .06, h, z: .02, c: S.salt })),
    { x: .24, y: .24, w: .02, d: .02, h: .02, z: .74, c: '#ffffff' }, { x: .7, y: .7, w: .03, d: .03, h: .02, z: .76, c: S.saltS }] },
};
