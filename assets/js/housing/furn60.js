const Q = {
  wood: '#8a5e3a', woodD: '#5a3a22', woodL: '#b08458', teak: '#7a4a2a', teakD: '#4e2e18', rattan: '#c49a5c', rattanD: '#9a7440', rattanL: '#dcb878',
  teal: '#2f8a86', tealD: '#1f5e5c', tealL: '#6ab8b0', lime: '#ece6d8', limeD: '#cfc6b2', saffron: '#d98a2b', saffD: '#a8641c', earth: '#a5492f', earthD: '#7a3420',
  brass: '#c49a4a', brassD: '#8e6c2c', brassL: '#e2c070', pearl: '#ebe5da', shell: '#d8c6ac', shellD: '#b4a088', coral: '#eee3d2', coralP: '#e2a598',
  lotus: '#e3a1a8', lotusD: '#c27a84', leaf: '#4f7a3a', leafD: '#365a26', leafL: '#7aa456', palm: '#6f8a3c', ink: '#2a2a2e', paper: '#f1e8d4', paper2: '#e2d6bb',
  water: '#3d7f9c', waterL: '#7fc0d6', still: '#9fe0e0', stillD: '#5fb0b4', stone: '#8c8f86', stoneD: '#62655e', stoneL: '#b4b6ac', ash: '#7a7470',
  cloth: '#c84a3a', clothD: '#8e2e24', indigo: '#33467a', indigoL: '#5a70a8', cream: '#efe2c4', flame: '#ffd27a', flameW: '#fff0c0', ember: '#e8702a',
  kithul: '#3a2a1e', curd: '#f2ecd8', clay: '#a8704a', clayD: '#7a4c30', moss: '#6f8a5a', black: '#24242a', silk: '#7a3a5a', silkL: '#a8587e',
};
const legs4 = (x0, y0, x1, y1, h, c, s = .07, z = 0) => [
  { x: x0, y: y0, w: s, d: s, h, z, c }, { x: x1, y: y0, w: s, d: s, h, z, c }, { x: x0, y: y1, w: s, d: s, h, z, c }, { x: x1, y: y1, w: s, d: s, h, z, c }];
const flame = (x, y, z, s = 1) => [{ x: x - .03 * s, y: y - .03 * s, w: .06 * s, d: .06 * s, h: .08 * s, z, c: Q.flame }, { x: x - .015 * s, y: y - .015 * s, w: .03 * s, d: .03 * s, h: .06 * s, z: z + .04 * s, c: Q.flameW }];
const pot = (x, y, z, rx, c, rim) => [{ t: 'ell', x, y, z: z + .12, rx, ry: rx * .8, c }, { t: 'ell', x, y, z: z + .2, rx: rx * .7, ry: rx * .3, c: rim || c }];
const stripes = (x, y, w, d, z, n, cs, h = .01) => Array.from({ length: n }, (_, i) => ({ x: x + i * w / n, y, w: w / n, d, h, z, c: cs[i % cs.length] }));
const leafy = (x, y, z, r, cs) => [{ t: 'ell', x, y, z, rx: r, ry: r * .8, c: cs[0] }, { t: 'ell', x: x - .08, y: y + .06, z: z + .08, rx: r * .7, ry: r * .6, c: cs[1] }, { t: 'ell', x: x + .06, y: y - .05, z: z + .16, rx: r * .55, ry: r * .45, c: cs[2] || cs[0] }];

export const F60_FUR = {
  f6_moon_bench: { name: '반달 돌 걸상', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    { x: .18, y: .2, w: .22, d: .6, h: .3, c: Q.stoneD }, { x: 1.6, y: .2, w: .22, d: .6, h: .3, c: Q.stoneD },
    { x: .1, y: .16, w: 1.8, d: .68, h: .1, z: .3, c: Q.stone }, { x: .14, y: .2, w: 1.72, d: .6, h: .02, z: .4, c: Q.stoneL },
    ...Array.from({ length: 5 }, (_, i) => ({ x: .4 + i * .26, y: .74, w: .2, d: .1, h: .08, z: .32, c: i % 2 ? Q.teal : Q.stoneL })),
    { x: .9, y: .3, w: .2, d: .4, h: .01, z: .42, c: Q.lotus }] },
  f6_rattan_daybed: { name: '등나무 낮침상', grade: 3, W: 2, D: 1, layer: 'floor', cat: '침구', use: 'lie', nap: .34, pet: 'bed', parts: [
    ...legs4(.1, .12, 1.82, .8, .16, Q.rattanD, .08),
    { x: .08, y: .1, w: 1.84, d: .8, h: .12, z: .16, c: Q.rattan }, ...stripes(.1, .12, 1.8, .76, .28, 9, [Q.rattanL, Q.rattan]),
    { x: .14, y: .16, w: 1.72, d: .68, h: .06, z: .29, c: Q.cream }, { x: .14, y: .16, w: .36, d: .68, h: .1, z: .35, c: Q.cloth },
    { x: .08, y: .1, w: .1, d: .8, h: .42, z: .16, c: Q.rattanD }, { x: 1.82, y: .1, w: .1, d: .8, h: .3, z: .16, c: Q.rattanD }] },
  f6_cushion_heap: { name: '겹방석 더미', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', pet: 'bed', parts: [
    { x: .1, y: .1, w: .8, d: .8, h: .1, c: Q.indigo }, { x: .14, y: .14, w: .72, d: .72, h: .1, z: .1, c: Q.saffron }, { x: .18, y: .18, w: .64, d: .64, h: .1, z: .2, c: Q.cloth },
    { x: .44, y: .44, w: .12, d: .12, h: .02, z: .3, c: Q.brassL }, { x: .1, y: .1, w: .08, d: .08, h: .06, z: .04, c: Q.brass }, { x: .82, y: .82, w: .08, d: .08, h: .06, z: .04, c: Q.brass }] },
  f6_swing_seat: { name: '매단 등나무 그네 의자', grade: 3, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', sway: { from: .3 }, parts: [
    { x: .08, y: .08, w: .84, d: .84, h: .04, c: Q.woodD }, { x: .06, y: .44, w: .08, d: .08, h: 1.7, z: .04, c: Q.woodD }, { x: .86, y: .44, w: .08, d: .08, h: 1.7, z: .04, c: Q.woodD },
    { x: .06, y: .44, w: .88, d: .08, h: .08, z: 1.7, c: Q.wood }, { x: .46, y: .46, w: .04, d: .04, h: .9, z: .8, c: Q.rattanD },
    { t: 'ell', x: .5, y: .5, z: .44, rx: 11, ry: 6, c: Q.rattanD }, { t: 'ell', x: .5, y: .5, z: .5, rx: 9, ry: 5, c: Q.rattan },
    { x: .22, y: .3, w: .56, d: .1, h: .4, z: .46, c: Q.rattan }, { x: .26, y: .3, w: .48, d: .4, h: .04, z: .52, c: Q.teal }] },
  f6_palm_sofa: { name: '야자 섬유 낮은 긴의자', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    { x: .06, y: .1, w: 1.88, d: .8, h: .22, c: Q.teakD }, { x: .1, y: .14, w: 1.8, d: .72, h: .1, z: .22, c: Q.palm },
    { x: .1, y: .1, w: 1.8, d: .14, h: .36, z: .22, c: Q.teak }, { x: .06, y: .14, w: .12, d: .72, h: .2, z: .22, c: Q.teak }, { x: 1.82, y: .14, w: .12, d: .72, h: .2, z: .22, c: Q.teak },
    { x: .26, y: .26, w: .3, d: .1, h: .22, z: .32, c: Q.saffron }, { x: 1.44, y: .26, w: .3, d: .1, h: .22, z: .32, c: Q.teal }] },
  f6_lotus_stool: { name: '연꽃 걸상', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    { x: .34, y: .34, w: .32, d: .32, h: .26, c: Q.woodD }, { t: 'ell', x: .5, y: .5, z: .28, rx: 8, ry: 5, c: Q.lotusD },
    { t: 'ell', x: .5, y: .5, z: .34, rx: 6.5, ry: 4, c: Q.lotus }, { t: 'ell', x: .5, y: .5, z: .38, rx: 3, ry: 2, c: Q.saffron }] },
  f6_net_canopy: { name: '모기장 두른 침상', grade: 4, W: 2, D: 2, layer: 'floor', cat: '침구', use: 'lie', nap: .4, parts: [
    ...legs4(.08, .08, 1.84, 1.84, .26, Q.teakD, .1),
    { x: .06, y: .06, w: 1.88, d: 1.88, h: .12, z: .26, c: Q.teak }, { x: .12, y: .12, w: 1.76, d: 1.76, h: .06, z: .38, c: Q.curd },
    { x: .12, y: .12, w: 1.76, d: .5, h: .08, z: .44, c: Q.indigoL }, { x: .3, y: .7, w: 1.4, d: 1.1, h: .04, z: .44, c: Q.cloth },
    ...legs4(.06, .06, 1.86, 1.86, 1.4, Q.teakD, .06, .38),
    { x: .06, y: .06, w: 1.88, d: 1.88, h: .06, z: 1.78, c: Q.teak },
    { x: .08, y: .08, w: 1.84, d: 1.84, h: 1.3, z: .46, c: '#eef4f6', a: .22, o: 9 }] },
  f6_isle_hammock: { name: '갯솔 그물 그네침상', grade: 3, W: 2, D: 1, layer: 'floor', cat: '침구', use: 'lie', nap: .5, sway: { from: .35, to: .7 }, parts: [
    { x: .06, y: .42, w: .1, d: .1, h: 1.1, c: Q.woodD }, { x: 1.84, y: .42, w: .1, d: .1, h: 1.1, c: Q.woodD },
    { x: .2, y: .2, w: 1.6, d: .6, h: .06, z: .44, c: Q.shell }, ...stripes(.2, .22, 1.6, .56, .5, 8, [Q.coral, Q.shellD]),
    { x: .16, y: .46, w: .1, d: .06, h: .5, z: .5, c: Q.shellD }, { x: 1.74, y: .46, w: .1, d: .06, h: .5, z: .5, c: Q.shellD }] },
  f6_writing_chair: { name: '서안 딸린 교의', grade: 3, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', use: 'sit', parts: [
    ...legs4(.14, .14, .78, .78, .38, Q.teakD), { x: .12, y: .12, w: .76, d: .76, h: .06, z: .38, c: Q.teak }, { x: .16, y: .16, w: .68, d: .68, h: .02, z: .44, c: Q.indigo },
    { x: .12, y: .12, w: .76, d: .1, h: .6, z: .44, c: Q.teak }, { x: .12, y: .12, w: .08, d: .76, h: .3, z: .44, c: Q.teakD },
    { x: .8, y: .12, w: .14, d: .76, h: .04, z: .62, c: Q.woodL }, { x: .82, y: .4, w: .1, d: .14, h: .02, z: .66, c: Q.paper }] },

  f6_lamp_tree: { name: '일곱 등잔 나무', grade: 3, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, anim: { per: 5, glow: true }, parts: [
    { x: .28, y: .28, w: .44, d: .44, h: .08, c: Q.brassD }, { x: .46, y: .46, w: .08, d: .08, h: 1.4, z: .08, c: Q.brass },
    ...[[.2, .5, .6], [.8, .5, .7], [.5, .2, .8], [.5, .8, .9], [.25, .25, 1.05], [.75, .75, 1.15], [.5, .5, 1.48]].flatMap(([x, y, z]) => [
      { x: Math.min(x, .5) , y: .48, w: Math.abs(x - .5) + .02, d: .04, h: .03, z: z - .04, c: Q.brass }, { x: x - .06, y: y - .06, w: .12, d: .12, h: .04, z, c: Q.brassL }, ...flame(x, y, z + .04, .8)])] },
  f6_shell_lamp: { name: '짝조개 등', grade: 2, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, glowC: [255, 220, 190], parts: [
    { x: .32, y: .32, w: .36, d: .36, h: .06, c: Q.shellD }, { x: .46, y: .46, w: .08, d: .08, h: .7, z: .06, c: Q.woodD },
    { t: 'ell', x: .5, y: .5, z: .9, rx: 8, ry: 6, c: Q.shell }, { t: 'ell', x: .5, y: .5, z: .96, rx: 6, ry: 4, c: '#fff0dc' }, { t: 'ell', x: .5, y: .5, z: 1.02, rx: 8, ry: 3, c: Q.shellD }] },
  f6_pierced_brass: { name: '놋 구멍 등롱', grade: 3, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, glowC: [255, 200, 120], parts: [
    { x: .3, y: .3, w: .4, d: .4, h: .06, c: Q.brassD }, { x: .32, y: .32, w: .36, d: .36, h: .5, z: .06, c: Q.brass },
    ...Array.from({ length: 6 }, (_, i) => ({ x: .36 + (i % 3) * .1, y: .68, w: .04, d: .01, h: .06, z: .16 + Math.floor(i / 3) * .2, c: Q.flame })),
    ...Array.from({ length: 6 }, (_, i) => ({ x: .68, y: .36 + (i % 3) * .1, w: .01, d: .04, h: .06, z: .16 + Math.floor(i / 3) * .2, c: Q.flame })),
    { x: .34, y: .34, w: .32, d: .32, h: .14, z: .56, c: Q.brassD }, { x: .44, y: .44, w: .12, d: .12, h: .14, z: .7, c: Q.brass }, { x: .48, y: .48, w: .04, d: .04, h: .1, z: .84, c: Q.brassL }] },
  f6_paper_lotus: { name: '연꽃 종이등', grade: 1, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, glowC: [255, 190, 200], parts: [
    { x: .34, y: .34, w: .32, d: .32, h: .04, c: Q.woodD }, { t: 'ell', x: .5, y: .5, z: .16, rx: 10, ry: 6, c: Q.lotusD },
    { t: 'ell', x: .5, y: .5, z: .24, rx: 8, ry: 5, c: Q.lotus }, { t: 'ell', x: .5, y: .5, z: .32, rx: 5, ry: 3, c: '#fbd6da' }, ...flame(.5, .5, .32)] },
  f6_still_lamp: { name: '굳은 물빛 등', grade: 4, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, glowC: [150, 235, 235], anim: { per: 6, glow: true }, parts: [
    { x: .26, y: .26, w: .48, d: .48, h: .1, c: Q.stoneD }, { x: .3, y: .3, w: .4, d: .4, h: .04, z: .1, c: Q.stone },
    { x: .38, y: .38, w: .24, d: .24, h: .5, z: .14, c: Q.stillD }, { x: .42, y: .42, w: .16, d: .16, h: .54, z: .14, c: Q.still, an: [.02, 0, 0] },
    { x: .46, y: .46, w: .08, d: .08, h: .2, z: .68, c: '#e8ffff', an: [.04, 0, .3] }] },
  f6_candle_shelf: { name: '촛대 계단 선반', grade: 2, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, parts: [
    { x: .1, y: .1, w: .8, d: .3, h: 1.2, c: Q.woodD },
    ...[0, 1, 2].flatMap(i => [{ x: .1, y: .4, w: .8, d: .4 - i * .1, h: .05, z: .3 + i * .36, c: Q.wood }, ...flame(.25 + i * .25, .5, .35 + i * .36), { x: .21 + i * .25, y: .46, w: .08, d: .08, h: .04, z: .35 + i * .36, c: Q.cream }])] },
  f6_firefly_jar: { name: '반딧불 항아리', grade: 2, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, glowC: [200, 255, 140], anim: { per: 3, glow: true }, parts: [
    { t: 'ell', x: .5, y: .5, z: .26, rx: 8, ry: 7, c: '#9ab8a8' }, { t: 'ell', x: .5, y: .5, z: .3, rx: 6, ry: 5, c: '#c8e8d0' },
    { x: .44, y: .44, w: .12, d: .12, h: .08, z: .44, c: Q.woodD },
    { x: .44, y: .5, w: .03, d: .03, h: .03, z: .22, c: '#e8ff90', an: [.05, 0, 0] }, { x: .56, y: .44, w: .03, d: .03, h: .03, z: .3, c: '#e8ff90', an: [.05, 0, .5] }, { x: .5, y: .56, w: .03, d: .03, h: .03, z: .36, c: '#f4ffb0', an: [.04, 0, .25] }] },
  f6_low_stone_lamp: { name: '낮은 연못 석등', grade: 2, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, yard: true, parts: [
    { x: .2, y: .2, w: .6, d: .6, h: .12, c: Q.stoneD }, { x: .34, y: .34, w: .32, d: .32, h: .24, z: .12, c: Q.stone },
    { x: .26, y: .26, w: .48, d: .48, h: .16, z: .36, c: Q.stoneL }, { x: .34, y: .64, w: .32, d: .02, h: .08, z: .4, c: Q.flame },
    { x: .2, y: .2, w: .6, d: .6, h: .06, z: .52, c: Q.stone }, { x: .4, y: .4, w: .2, d: .2, h: .08, z: .58, c: Q.stoneD }] },

  f6_step_shelf: { name: '계단 꽃 선반', grade: 2, W: 1, D: 1, layer: 'floor', cat: '수납', parts: [
    { x: .1, y: .1, w: .1, d: .8, h: 1, c: Q.woodD }, { x: .8, y: .1, w: .1, d: .8, h: .4, c: Q.woodD },
    ...[0, 1, 2].map(i => ({ x: .1, y: .1 + i * .26, w: .8 - i * .2, d: .26, h: .05, z: .36 + i * .3, c: Q.wood })),
    ...pot(.6, .22, .41, 3.5, Q.clay), ...leafy(.6, .22, .66, 3.5, [Q.leaf, Q.leafL]), ...pot(.3, .5, .71, 3, Q.teal), { t: 'ell', x: .3, y: .5, z: .95, rx: 3, ry: 2, c: Q.lotus }] },
  f6_spice_cabinet: { name: '서랍 많은 향신료 장', grade: 3, W: 1, D: 1, layer: 'floor', cat: '수납', top: 1.06, parts: [
    { x: .1, y: .2, w: .8, d: .6, h: 1, c: Q.teak }, { x: .06, y: .16, w: .88, d: .68, h: .06, z: 1, c: Q.teakD },
    ...Array.from({ length: 12 }, (_, i) => ({ x: .14 + (i % 3) * .25, y: .8, w: .22, d: .01, h: .2, z: .1 + Math.floor(i / 3) * .23, c: [Q.saffron, Q.earth, Q.leaf, Q.wood][(i + Math.floor(i / 3)) % 4] })),
    ...Array.from({ length: 12 }, (_, i) => ({ x: .23 + (i % 3) * .25, y: .81, w: .04, d: .01, h: .03, z: .18 + Math.floor(i / 3) * .23, c: Q.brassL }))] },
  f6_lac_chest: { name: '칠 무늬 궤짝', grade: 2, W: 2, D: 1, layer: 'floor', cat: '수납', top: .52, parts: [
    { x: .1, y: .2, w: 1.8, d: .6, h: .46, c: Q.earthD }, { x: .08, y: .18, w: 1.84, d: .64, h: .06, z: .46, c: Q.earth },
    ...stripes(.14, .8, 1.72, .01, .1, 6, [Q.saffron, Q.ink]).map(p => ({ ...p, h: .3 })),
    { x: .9, y: .8, w: .2, d: .02, h: .12, z: .2, c: Q.brassL }, { x: .1, y: .8, w: .06, d: .02, h: .46, c: Q.brass }, { x: 1.84, y: .8, w: .06, d: .02, h: .46, c: Q.brass }] },
  f6_scroll_rack: { name: '두루마리 꽂이', grade: 1, W: 1, D: 1, layer: 'floor', cat: '수납', parts: [
    { x: .14, y: .3, w: .72, d: .4, h: .7, c: Q.woodD }, { x: .18, y: .34, w: .64, d: .36, h: .62, z: .04, c: Q.wood },
    ...Array.from({ length: 9 }, (_, i) => ({ x: .2 + (i % 3) * .2, y: .66, w: .14, d: .06, h: .14, z: .08 + Math.floor(i / 3) * .2, c: i % 2 ? Q.paper : Q.paper2 })),
    ...Array.from({ length: 9 }, (_, i) => ({ x: .24 + (i % 3) * .2, y: .72, w: .06, d: .01, h: .06, z: .12 + Math.floor(i / 3) * .2, c: [Q.cloth, Q.indigo, Q.saffron][i % 3] }))] },
  f6_basket_heap: { name: '야자 바구니 더미', grade: 1, W: 1, D: 1, layer: 'floor', cat: '수납', pet: 'bed', parts: [
    { t: 'ell', x: .38, y: .58, z: .1, rx: 9, ry: 6, c: Q.rattanD }, { t: 'ell', x: .38, y: .58, z: .18, rx: 8, ry: 5, c: Q.rattan },
    { t: 'ell', x: .62, y: .36, z: .12, rx: 7, ry: 5, c: Q.rattanD }, { t: 'ell', x: .62, y: .36, z: .2, rx: 6, ry: 4, c: Q.rattanL },
    { t: 'ell', x: .5, y: .5, z: .36, rx: 5, ry: 3.5, c: Q.rattan }, { t: 'ell', x: .5, y: .5, z: .42, rx: 3, ry: 2, c: Q.saffron }] },
  f6_tile_cupboard: { name: '청록 타일 찬장', grade: 3, W: 2, D: 1, layer: 'floor', cat: '수납', top: .9, parts: [
    { x: .1, y: .2, w: 1.8, d: .6, h: .84, c: Q.lime }, { x: .06, y: .16, w: 1.88, d: .68, h: .06, z: .84, c: Q.wood },
    ...Array.from({ length: 16 }, (_, i) => ({ x: .16 + (i % 8) * .21, y: .8, w: .19, d: .01, h: .18, z: .5 + Math.floor(i / 8) * .2, c: i % 2 ? Q.teal : Q.tealL })),
    { x: .16, y: .8, w: .82, d: .01, h: .38, z: .06, c: Q.teak }, { x: 1.02, y: .8, w: .82, d: .01, h: .38, z: .06, c: Q.teak },
    { x: .9, y: .81, w: .04, d: .01, h: .1, z: .2, c: Q.brassL }, { x: 1.06, y: .81, w: .04, d: .01, h: .1, z: .2, c: Q.brassL }] },
  f6_slate_stack: { name: '겹친 기록판 서가', grade: 4, W: 2, D: 1, layer: 'floor', cat: '수납', parts: [
    { x: .06, y: .2, w: .1, d: .6, h: 1.5, c: Q.stoneD }, { x: 1.84, y: .2, w: .1, d: .6, h: 1.5, c: Q.stoneD },
    ...[0, 1, 2, 3].map(i => ({ x: .06, y: .2, w: 1.88, d: .6, h: .05, z: .1 + i * .44, c: Q.clay })),
    ...Array.from({ length: 18 }, (_, i) => ({ x: .2 + (i % 6) * .27, y: .28 + (i % 2) * .08, w: .2, d: .36, h: .3 - (i % 3) * .05, z: .15 + Math.floor(i / 6) * .44, c: [Q.ash, Q.stone, Q.stoneL][i % 3] })),
    { x: .9, y: .7, w: .3, d: .02, h: .04, z: 1.4, c: Q.tealL }] },

  f6_brass_tray_table: { name: '놋 쟁반 탁자', grade: 2, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', top: .44, parts: [
    { x: .44, y: .2, w: .1, d: .6, h: .36, c: Q.teakD, o: 1 }, { x: .2, y: .44, w: .6, d: .1, h: .36, c: Q.teakD, o: 1.1 },
    { t: 'ell', x: .5, y: .5, z: .38, rx: 15, ry: 8.5, c: Q.brassD, o: 2 }, { t: 'ell', x: .5, y: .5, z: .42, rx: 14, ry: 8, c: Q.brass, o: 2.1 }, { t: 'ell', x: .5, y: .5, z: .43, rx: 9, ry: 5, c: Q.brassL, o: 2.2 }] },
  f6_long_desk: { name: '붓 놓는 긴 서안', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', top: .4, parts: [
    { x: .1, y: .2, w: .12, d: .6, h: .34, c: Q.teakD }, { x: 1.78, y: .2, w: .12, d: .6, h: .34, c: Q.teakD },
    { x: .04, y: .16, w: 1.92, d: .68, h: .06, z: .34, c: Q.teak }, { x: 0, y: .16, w: .08, d: .68, h: .06, z: .36, c: Q.teakD }, { x: 1.92, y: .16, w: .08, d: .68, h: .06, z: .36, c: Q.teakD }] },
  f6_tea_counter: { name: '차 내리는 대', grade: 3, W: 2, D: 1, layer: 'floor', cat: '부엌', top: .7, parts: [
    { x: .1, y: .2, w: 1.8, d: .6, h: .64, c: Q.lime }, ...stripes(.1, .8, 1.8, .01, .06, 9, [Q.teal, Q.tealL]).map(p => ({ ...p, h: .12 })),
    { x: .06, y: .16, w: 1.88, d: .68, h: .06, z: .64, c: Q.teak },
    { x: .2, y: .3, w: .3, d: .3, h: .16, z: .7, c: Q.brass, o: 3 }, { x: .3, y: .4, w: .1, d: .1, h: .1, z: .86, c: Q.brassD, o: 3 }, ...flame(.35, .45, .6, .7)] },
  f6_driftwood_table: { name: '유목 탁자', grade: 2, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', top: .42, yard: true, parts: [
    { x: .3, y: .36, w: .16, d: .16, h: .36, c: Q.ash }, { x: .56, y: .5, w: .14, d: .14, h: .36, c: Q.stone },
    { x: .1, y: .14, w: .82, d: .7, h: .06, z: .36, c: '#a89c8a' }, { x: .14, y: .2, w: .6, d: .1, h: .01, z: .42, c: '#c4b8a4' }] },
  f6_forkstone_table: { name: '갈래물 돌 탁자', grade: 4, W: 2, D: 2, layer: 'floor', cat: '좌석·탁자', top: .5, parts: [
    { x: .7, y: .7, w: .6, d: .6, h: .44, c: Q.stoneD }, { x: .1, y: .1, w: 1.8, d: 1.8, h: .08, z: .42, c: Q.stone },
    { x: .14, y: .9, w: 1.72, d: .04, h: .01, z: .5, c: Q.waterL }, { x: .9, y: .14, w: .04, d: 1.72, h: .01, z: .5, c: Q.waterL },
    { x: .14, y: .14, w: .3, d: .3, h: .01, z: .5, c: Q.stoneL }, { x: 1.56, y: 1.56, w: .3, d: .3, h: .01, z: .5, c: Q.stoneL }] },

  f6_s_teaset: { name: '키툴 찻잔 한 벌', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    { x: .2, y: .2, w: .6, d: .6, h: .02, c: Q.brass }, { x: .38, y: .38, w: .22, d: .22, h: .16, z: .02, c: Q.lime }, { x: .6, y: .44, w: .1, d: .04, h: .04, z: .1, c: Q.lime },
    { x: .24, y: .62, w: .1, d: .1, h: .06, z: .02, c: Q.teal }, { x: .64, y: .24, w: .1, d: .1, h: .06, z: .02, c: Q.teal }, { x: .26, y: .26, w: .08, d: .08, h: .04, z: .02, c: Q.kithul }] },
  f6_s_curd_pots: { name: '응유 단지 셋', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    ...[[.3, .3], [.66, .4], [.42, .66]].flatMap(([x, y]) => [{ t: 'ell', x, y, z: .08, rx: 4, ry: 3.2, c: Q.clay }, { t: 'ell', x, y, z: .14, rx: 3, ry: 1.6, c: Q.curd }])] },
  f6_s_conch: { name: '소라 장식', grade: 2, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    { x: .26, y: .36, w: .48, d: .3, h: .04, c: Q.woodD }, { t: 'ell', x: .5, y: .5, z: .12, rx: 6, ry: 4, c: Q.coral }, { t: 'ell', x: .42, y: .5, z: .18, rx: 4, ry: 3, c: Q.coralP }, { t: 'ell', x: .36, y: .5, z: .22, rx: 2, ry: 1.6, c: Q.coral }] },
  f6_s_offering_bowl: { name: '놋 꽃 공양 그릇', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    { t: 'ell', x: .5, y: .5, z: .06, rx: 7, ry: 4.5, c: Q.brassD }, { t: 'ell', x: .5, y: .5, z: .1, rx: 6, ry: 3.6, c: Q.brass },
    ...[[.4, .46, Q.lotus], [.56, .44, '#f4f0e4'], [.5, .58, Q.saffron], [.6, .56, Q.lotus]].map(([x, y, c]) => ({ t: 'ell', x, y, z: .14, rx: 2, ry: 1.4, c }))] },
  f6_s_water_clock: { name: '거꾸로 맺히는 물시계', grade: 4, W: 1, D: 1, layer: 'surface', cat: '장치', anim: { per: 6 }, parts: [
    { x: .3, y: .3, w: .4, d: .4, h: .04, c: Q.stoneD }, { x: .36, y: .36, w: .28, d: .28, h: .2, z: .04, c: Q.waterL }, { x: .38, y: .38, w: .24, d: .24, h: .1, z: .04, c: Q.water, an: [0, .06, 0] },
    { x: .36, y: .36, w: .28, d: .28, h: .04, z: .24, c: Q.stone }, { x: .48, y: .48, w: .04, d: .04, h: .04, z: .3, c: Q.still, an: [.08, 0, .2] }] },
  f6_s_book_pile: { name: '겹쳐 적힌 책 더미', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    { x: .2, y: .3, w: .5, d: .4, h: .06, c: Q.indigo }, { x: .24, y: .26, w: .48, d: .38, h: .05, z: .06, c: Q.cloth }, { x: .22, y: .32, w: .46, d: .36, h: .05, z: .11, c: Q.leafD },
    { x: .3, y: .3, w: .4, d: .3, h: .01, z: .16, c: Q.paper }, { x: .6, y: .62, w: .2, d: .14, h: .03, c: Q.paper2 }] },
  f6_s_incense: { name: '연기 오르는 향꽂이', grade: 1, W: 1, D: 1, layer: 'surface', cat: '소품', anim: { per: 4 }, parts: [
    { x: .36, y: .36, w: .28, d: .28, h: .06, c: Q.brassD }, { x: .48, y: .48, w: .03, d: .03, h: .26, z: .06, c: Q.earthD }, { x: .48, y: .48, w: .03, d: .03, h: .02, z: .32, c: Q.ember },
    { t: 'ell', x: .5, y: .48, z: .44, rx: 1.6, ry: 1.6, c: '#d8d4cc', an: [.06, 0, 0] }, { t: 'ell', x: .52, y: .46, z: .54, rx: 2, ry: 1.6, c: '#c8c4bc', an: [.08, 0, .4] }] },
  f6_s_pearl_box: { name: '짝 진주함', grade: 3, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    { x: .28, y: .34, w: .44, d: .32, h: .12, c: Q.teakD }, { x: .28, y: .34, w: .44, d: .04, h: .16, z: .12, c: Q.teak },
    { x: .32, y: .4, w: .36, d: .22, h: .02, z: .1, c: Q.silk }, { t: 'ell', x: .44, y: .5, z: .14, rx: 1.6, ry: 1.6, c: Q.pearl }, { t: 'ell', x: .54, y: .52, z: .14, rx: 1.6, ry: 1.6, c: Q.pearl }] },
  f6_s_spice_jars: { name: '향신료 유리병 줄', grade: 2, W: 1, D: 1, layer: 'surface', cat: '부엌', parts: [
    { x: .14, y: .42, w: .72, d: .2, h: .02, c: Q.wood }, ...[Q.saffron, Q.earth, Q.leafL, Q.kithul].map((c, i) => [
      { x: .16 + i * .17, y: .44, w: .14, d: .14, h: .14, z: .02, c: '#cfe0e0' }, { x: .18 + i * .17, y: .46, w: .1, d: .1, h: .08, z: .02, c }, { x: .18 + i * .17, y: .46, w: .1, d: .1, h: .03, z: .16, c: Q.woodD }]).flat()] },

  f6_clay_stove: { name: '흙 아궁이 화덕', grade: 2, W: 1, D: 1, layer: 'floor', cat: '부엌', glow: true, glowC: [255, 150, 70], anim: { per: 3, glow: true }, top: .46, parts: [
    { x: .1, y: .1, w: .8, d: .8, h: .4, c: Q.clay }, { x: .3, y: .88, w: .4, d: .02, h: .2, z: .06, c: Q.black }, { x: .36, y: .9, w: .28, d: .01, h: .1, z: .06, c: Q.ember, an: [0, .03, 0] },
    { x: .06, y: .06, w: .88, d: .88, h: .06, z: .4, c: Q.clayD }, { t: 'ell', x: .5, y: .5, z: .5, rx: 9, ry: 5, c: Q.black }] },
  f6_rice_pots: { name: '붉은 쌀 항아리', grade: 1, W: 1, D: 1, layer: 'floor', cat: '부엌', parts: [
    ...pot(.36, .38, 0, 7, Q.clayD, Q.earth), ...pot(.66, .64, 0, 5.5, Q.clay, '#a83a2a'), { x: .32, y: .34, w: .1, d: .1, h: .04, z: .26, c: Q.woodD }] },
  f6_curd_shelf: { name: '응유 식히는 시렁', grade: 2, W: 1, D: 1, layer: 'floor', cat: '부엌', parts: [
    ...legs4(.1, .2, .84, .74, .9, Q.woodD), ...[0, 1].map(i => ({ x: .1, y: .2, w: .8, d: .6, h: .04, z: .3 + i * .4, c: Q.rattan })),
    ...[[.3, .5, .34], [.6, .4, .34], [.4, .44, .74], [.66, .6, .74]].flatMap(([x, y, z]) => [{ t: 'ell', x, y, z: z + .08, rx: 3.6, ry: 2.8, c: Q.clay }, { t: 'ell', x, y, z: z + .13, rx: 2.6, ry: 1.4, c: Q.curd }])] },
  f6_coconut_grater: { name: '야자 긁는 걸상', grade: 1, W: 1, D: 1, layer: 'floor', cat: '부엌', use: 'sit', parts: [
    ...legs4(.2, .3, .74, .64, .22, Q.woodD), { x: .16, y: .26, w: .7, d: .48, h: .06, z: .22, c: Q.wood },
    { x: .8, y: .44, w: .14, d: .1, h: .1, z: .22, c: Q.stoneD }, { t: 'ell', x: .6, y: .9, z: .08, rx: 4, ry: 3, c: Q.teakD }, { t: 'ell', x: .6, y: .9, z: .12, rx: 3, ry: 1.6, c: Q.curd }] },

  f6_cat_tower: { name: '산호석 오름 기둥', grade: 2, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'perch', petKind: 'shadow', top: 1.1, parts: [
    { x: .12, y: .12, w: .76, d: .76, h: .08, c: Q.coral }, { x: .42, y: .42, w: .16, d: .16, h: 1.1, z: .08, c: Q.shellD },
    { x: .2, y: .2, w: .4, d: .4, h: .06, z: .5, c: Q.coral }, { x: .3, y: .3, w: .5, d: .5, h: .06, z: 1.04, c: Q.coral }, { x: .36, y: .36, w: .36, d: .36, h: .02, z: 1.1, c: Q.lotus }] },
  f6_pet_basket: { name: '흔들 동무 바구니', grade: 1, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'bed', petKind: 'beast', nap: .16, anim: { per: 4 }, parts: [
    { t: 'ell', x: .5, y: .5, z: .08, rx: 11, ry: 7, c: Q.rattanD, an: [.01, 0, 0] }, { t: 'ell', x: .5, y: .5, z: .14, rx: 10, ry: 6, c: Q.rattan, an: [.01, 0, 0] }, { t: 'ell', x: .5, y: .5, z: .16, rx: 8, ry: 4.6, c: Q.saffron, an: [.01, 0, 0] }] },
  f6_pet_bowl_lotus: { name: '연잎 물그릇', grade: 1, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'bowl', petKind: 'water', parts: [
    { t: 'ell', x: .5, y: .5, z: .04, rx: 9, ry: 5.5, c: Q.leafD }, { t: 'ell', x: .5, y: .5, z: .08, rx: 8, ry: 4.8, c: Q.leaf }, { t: 'ell', x: .5, y: .5, z: .09, rx: 5, ry: 3, c: Q.waterL }] },
  f6_pet_shell_toy: { name: '짝조개 굴림 장난감', grade: 1, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'toy', petKind: 'shell', parts: [
    { t: 'ell', x: .4, y: .5, z: .08, rx: 4, ry: 3, c: Q.shell }, { t: 'ell', x: .6, y: .5, z: .08, rx: 4, ry: 3, c: Q.shellD }, { x: .48, y: .46, w: .04, d: .08, h: .04, z: .06, c: Q.cloth }] },
  f6_pet_perch_palm: { name: '야자 횃대', grade: 2, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'perch', petKind: 'bird', top: .9, parts: [
    { x: .3, y: .3, w: .4, d: .4, h: .06, c: Q.woodD }, { x: .46, y: .46, w: .08, d: .08, h: .84, z: .06, c: Q.teak },
    { x: .16, y: .46, w: .68, d: .06, h: .06, z: .84, c: Q.teak }, ...leafy(.5, .5, 1.0, 5, [Q.palm, Q.leafL])] },
  f6_pet_mud_bath: { name: '갯벌 진흙 목욕통', grade: 3, W: 1, D: 1, layer: 'floor', cat: '동무 가구', pet: 'bed', petKind: 'wood', nap: .1, parts: [
    { x: .08, y: .08, w: .84, d: .84, h: .16, c: Q.woodD }, { x: .14, y: .14, w: .72, d: .72, h: .02, z: .14, c: '#6a5444' }, { t: 'ell', x: .4, y: .4, z: .17, rx: 2, ry: 1.2, c: '#8a7060' }] },

  f6_isle_wall: { name: '흰 산호 돌담 칸막이', grade: 2, W: 2, D: 1, layer: 'floor', cat: '칸막이', yard: true, parts: [
    ...Array.from({ length: 12 }, (_, i) => ({ x: .05 + (i % 6) * .32 + (Math.floor(i / 6) % 2) * .1, y: .4, w: .28, d: .22, h: .2, z: Math.floor(i / 6) * .2, c: [Q.coral, Q.shell, '#f4ece0'][i % 3] }))] },
  f6_tile_screen: { name: '청록 타일 투각 가리개', grade: 3, W: 2, D: 1, layer: 'floor', cat: '칸막이', parts: [
    { x: .04, y: .44, w: 1.92, d: .1, h: .1, c: Q.teakD }, { x: .04, y: .46, w: 1.92, d: .06, h: 1.2, z: .1, c: Q.lime },
    ...Array.from({ length: 12 }, (_, i) => ({ x: .14 + (i % 6) * .3, y: .52, w: .2, d: .01, h: .26, z: .2 + Math.floor(i / 6) * .4, c: i % 2 ? Q.teal : Q.tealD })),
    { x: .04, y: .44, w: 1.92, d: .1, h: .06, z: 1.3, c: Q.teak }] },
  f6_rattan_partition: { name: '등나무 발 칸막이', grade: 1, W: 2, D: 1, layer: 'floor', cat: '칸막이', parts: [
    { x: .04, y: .44, w: .08, d: .1, h: 1.2, c: Q.rattanD }, { x: 1.88, y: .44, w: .08, d: .1, h: 1.2, c: Q.rattanD },
    ...stripes(.12, .48, 1.76, .02, .1, 12, [Q.rattan, Q.rattanL]).map(p => ({ ...p, h: 1.04 })), { x: .04, y: .44, w: 1.92, d: .1, h: .06, z: 1.16, c: Q.rattanD }] },

  f6_pond_basin: { name: '돌 테 연꽃 수조', grade: 3, W: 1, D: 1, layer: 'floor', cat: '어항', tank: 2, parts: [
    { x: .08, y: .08, w: .84, d: .84, h: .16, c: Q.stoneD, o: -20 }, { x: .08, y: .08, w: .84, d: .84, h: .02, z: .16, c: Q.stone, o: -19 },
    { x: .14, y: .14, w: .72, d: .72, h: .03, z: .18, c: '#b8a888', o: -18 },
    { x: .24, y: .3, w: .03, d: .03, h: .36, z: .2, c: Q.leaf, o: -16 }, { x: .7, y: .64, w: .03, d: .03, h: .28, z: .2, c: Q.leafL, o: -16 },
    { t: 'ell', x: .46, y: .52, z: .36, rx: 3, ry: 1.4, c: '#f0903a', o: -15 },
    { x: .14, y: .14, w: .72, d: .72, h: .42, z: .2, c: '#3f8a9c', a: .3, o: -10 }, { x: .14, y: .14, w: .72, d: .72, h: .01, z: .62, c: '#9fd6e0', a: .5, o: -9 },
    { x: .1, y: .1, w: .8, d: .8, h: .46, z: .18, c: '#e0f4f0', a: .16, o: -8 },
    { x: .1, y: .1, w: .06, d: .06, h: .48, z: .18, c: Q.stone, o: -7 }, { x: .84, y: .1, w: .06, d: .06, h: .48, z: .18, c: Q.stone, o: -7 },
    { x: .1, y: .84, w: .06, d: .06, h: .48, z: .18, c: Q.stone, o: -7 }, { x: .84, y: .84, w: .06, d: .06, h: .48, z: .18, c: Q.stone, o: -7 },
    { x: .1, y: .1, w: .8, d: .06, h: .03, z: .66, c: Q.stoneL, o: 1 }, { x: .1, y: .84, w: .8, d: .06, h: .03, z: .66, c: Q.stoneL, o: 1 }, { x: .1, y: .1, w: .06, d: .8, h: .03, z: .66, c: Q.stoneL, o: 1 }, { x: .84, y: .1, w: .06, d: .8, h: .03, z: .66, c: Q.stoneL, o: 1 },
    { t: 'ell', x: .34, y: .36, z: .64, rx: 3.6, ry: 2, c: Q.leaf, flat: 1, o: 2 }, { t: 'ell', x: .36, y: .34, z: .67, rx: 1.6, ry: 1.2, c: Q.lotus, o: 2.1 }] },
  f6_tiered_fountain: { name: '세 겹 물 분수', grade: 4, W: 1, D: 1, layer: 'floor', cat: '장치', anim: { per: 2.5 }, yard: true, depth: true, parts: [
    { x: .06, y: .06, w: .88, d: .88, h: .2, c: Q.stone }, { x: .1, y: .1, w: .8, d: .8, h: .02, z: .18, c: Q.water },
    { x: .44, y: .44, w: .12, d: .12, h: .7, z: .2, c: Q.stoneL }, { x: .26, y: .26, w: .48, d: .48, h: .06, z: .5, c: Q.stone }, { x: .3, y: .3, w: .4, d: .4, h: .02, z: .54, c: Q.waterL },
    { x: .36, y: .36, w: .28, d: .28, h: .05, z: .8, c: Q.stone }, { x: .47, y: .47, w: .06, d: .06, h: .14, z: .86, c: Q.waterL, an: [0, .06, 0] }] },
  f6_wheel_toy: { name: '작은 물레 바퀴 장난감', grade: 2, W: 1, D: 1, layer: 'floor', cat: '장치', anim: { per: 2 }, parts: [
    { x: .2, y: .5, w: .6, d: .3, h: .12, c: Q.woodD }, { x: .24, y: .54, w: .52, d: .22, h: .02, z: .1, c: Q.water },
    { x: .26, y: .44, w: .06, d: .06, h: .5, c: Q.woodD }, { x: .68, y: .44, w: .06, d: .06, h: .5, c: Q.woodD },
    { t: 'ell', x: .5, y: .5, z: .42, rx: 8, ry: 8, c: Q.wood }, { t: 'ell', x: .5, y: .52, z: .42, rx: 6, ry: 6, c: Q.woodL }, { x: .46, y: .52, w: .08, d: .04, h: .08, z: .38, c: Q.teal, an: [.06, 0, 0] }] },
  f6_orchestrion: { name: '태엽 가야금 함', grade: 4, W: 1, D: 1, layer: 'floor', cat: '악기', anim: { per: 1.6 }, top: .62, parts: [
    ...legs4(.14, .2, .78, .72, .22, Q.teakD), { x: .1, y: .16, w: .8, d: .66, h: .36, z: .22, c: Q.teak },
    { x: .14, y: .2, w: .72, d: .58, h: .02, z: .58, c: Q.brassL }, ...Array.from({ length: 6 }, (_, i) => ({ x: .18 + i * .11, y: .24, w: .02, d: .5, h: .02, z: .6, c: Q.cream, an: [.01, 0, i / 6] })),
    { x: .86, y: .44, w: .08, d: .08, h: .08, z: .38, c: Q.brass }] },
  f6_hanging_garden: { name: '매단 꽃바구니 시렁', grade: 2, W: 1, D: 1, layer: 'floor', cat: '화분', sway: { from: .9 }, parts: [
    { x: .1, y: .44, w: .08, d: .08, h: 1.5, c: Q.woodD }, { x: .1, y: .46, w: .8, d: .06, h: .06, z: 1.44, c: Q.wood },
    { x: .66, y: .48, w: .02, d: .02, h: .4, z: 1.04, c: Q.rattanD }, ...pot(.66, .5, .86, 4, Q.rattan), ...leafy(.66, .5, 1.12, 4, [Q.leafL, Q.leaf, Q.lotus])] },
  f6_palm_pot: { name: '키툴 야자 화분', grade: 2, W: 1, D: 1, layer: 'floor', cat: '화분', yard: true, parts: [
    { t: 'ell', x: .5, y: .5, z: .14, rx: 8, ry: 6, c: Q.clay }, { x: .46, y: .46, w: .08, d: .08, h: .9, z: .2, c: Q.teak },
    ...[[-.3, 0], [.3, 0], [0, -.3], [0, .3], [-.22, .22], [.22, -.22]].map(([dx, dy]) => ({ x: .5 + dx * .9 - .12, y: .5 + dy * .9 - .05, w: .26, d: .1, h: .04, z: 1.08, c: Q.palm })),
    { t: 'ell', x: .5, y: .5, z: 1.12, rx: 5, ry: 3, c: Q.leafD }] },
  f6_betel_vine: { name: '구장 덩굴 기둥', grade: 1, W: 1, D: 1, layer: 'floor', cat: '화분', yard: true, parts: [
    { t: 'ell', x: .5, y: .5, z: .1, rx: 7, ry: 5, c: Q.clayD }, { x: .46, y: .46, w: .08, d: .08, h: 1.2, z: .12, c: Q.woodD },
    ...[.4, .62, .84, 1.06, 1.24].map((z, i) => ({ t: 'ell', x: .5 + (i % 2 ? .08 : -.08), y: .5, z, rx: 4, ry: 3, c: i % 2 ? Q.leaf : Q.leafL }))] },
  f6_cinnamon_bundle: { name: '계피 대롱 묶음 바구니', grade: 1, W: 1, D: 1, layer: 'floor', cat: '장식', parts: [
    { t: 'ell', x: .5, y: .5, z: .1, rx: 7, ry: 5, c: Q.rattanD },
    ...[[.42, .44], [.54, .46], [.48, .56], [.6, .56], [.4, .58]].map(([x, y], i) => ({ x, y, w: .06, d: .06, h: .5 + (i % 2) * .1, z: .1, c: i % 2 ? '#a8643a' : '#c07a48' })),
    { x: .38, y: .44, w: .26, d: .14, h: .04, z: .3, c: Q.cloth }] },
  f6_elephant_relief: { name: '코끼리 돋을새김 받침돌', grade: 3, W: 1, D: 1, layer: 'floor', cat: '장식', top: .5, parts: [
    { x: .08, y: .12, w: .84, d: .76, h: .44, c: Q.stone }, { x: .06, y: .1, w: .88, d: .8, h: .06, z: .44, c: Q.stoneL },
    { x: .2, y: .88, w: .3, d: .01, h: .2, z: .12, c: Q.stoneD }, { x: .5, y: .88, w: .1, d: .01, h: .14, z: .06, c: Q.stoneD }, { x: .24, y: .88, w: .06, d: .01, h: .1, z: .02, c: Q.stoneD }, { x: .42, y: .88, w: .06, d: .01, h: .1, z: .02, c: Q.stoneD },
    { x: .88, y: .3, w: .01, d: .3, h: .2, z: .12, c: Q.stoneD }] },
  f6_twin_pillar: { name: '두 땅 등 기둥', grade: 4, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, glowC: [255, 210, 160], parts: [
    { x: .2, y: .2, w: .6, d: .6, h: .1, c: Q.lime }, { x: .3, y: .3, w: .18, d: .4, h: 1.4, z: .1, c: Q.teal }, { x: .52, y: .3, w: .18, d: .4, h: 1.4, z: .1, c: Q.earth },
    { x: .24, y: .24, w: .52, d: .52, h: .08, z: 1.5, c: Q.brass }, { x: .36, y: .36, w: .28, d: .28, h: .2, z: 1.58, c: '#fff0d0' }, { x: .34, y: .34, w: .32, d: .32, h: .06, z: 1.78, c: Q.brassD }] },
  f6_mill_model: { name: '물레터 본뜬 모형', grade: 4, W: 2, D: 1, layer: 'floor', cat: '장식', anim: { per: 3 }, parts: [
    { x: .06, y: .14, w: 1.88, d: .72, h: .2, c: Q.teakD }, { x: .1, y: .18, w: 1.8, d: .64, h: .02, z: .2, c: Q.leafD },
    { x: .2, y: .5, w: 1.6, d: .14, h: .02, z: .21, c: Q.waterL }, { x: .3, y: .24, w: .6, d: .3, h: .3, z: .22, c: Q.lime }, { x: .26, y: .2, w: .68, d: .38, h: .06, z: .52, c: Q.earth },
    { t: 'ell', x: 1.3, y: .57, z: .4, rx: 8, ry: 8, c: Q.wood }, { t: 'ell', x: 1.3, y: .59, z: .4, rx: 6, ry: 6, c: Q.woodL }, { x: 1.26, y: .6, w: .08, d: .04, h: .08, z: .36, c: Q.teal, an: [.08, 0, 0] }] },
  f6_bell_pair: { name: '짝 울림 풍경', grade: 2, W: 1, D: 1, layer: 'floor', cat: '장식', sway: { from: .8 }, yard: true, parts: [
    { x: .44, y: .44, w: .08, d: .08, h: 1.3, c: Q.woodD }, { x: .2, y: .44, w: .6, d: .06, h: .06, z: 1.26, c: Q.wood },
    { x: .24, y: .46, w: .02, d: .02, h: .3, z: .96, c: Q.ink }, { x: .74, y: .46, w: .02, d: .02, h: .24, z: 1.02, c: Q.ink },
    { t: 'ell', x: .25, y: .47, z: .9, rx: 2.4, ry: 2, c: Q.brass }, { t: 'ell', x: .75, y: .47, z: .96, rx: 2.4, ry: 2, c: Q.shell }] },
  f6_cold_anvil: { name: '식은 쇠 모루 장식', grade: 3, W: 1, D: 1, layer: 'floor', cat: '장식', parts: [
    { x: .26, y: .3, w: .48, d: .4, h: .24, c: Q.woodD }, { x: .34, y: .38, w: .32, d: .24, h: .12, z: .24, c: Q.stoneD },
    { x: .18, y: .34, w: .66, d: .32, h: .12, z: .36, c: '#5a6070' }, { x: .12, y: .42, w: .14, d: .16, h: .08, z: .38, c: '#5a6070' }, { x: .3, y: .38, w: .5, d: .24, h: .01, z: .48, c: '#8ab0c0' }] },
  f6_ash_urn: { name: '재꽃 꽂은 항아리', grade: 2, W: 1, D: 1, layer: 'floor', cat: '도자', parts: [
    { t: 'ell', x: .5, y: .5, z: .3, rx: 8, ry: 7, c: Q.ash }, { t: 'ell', x: .5, y: .5, z: .44, rx: 5, ry: 2, c: '#5a5450' },
    ...[[.42, .5, .7], [.56, .48, .78], [.5, .56, .64]].flatMap(([x, y, z]) => [{ x: x - .01, y: y - .01, w: .02, d: .02, h: z - .4, z: .44, c: Q.leafD }, { t: 'ell', x, y, z, rx: 2.4, ry: 2, c: '#cfc8c4' }])] },
  f6_rewind_clock: { name: '되감기는 물시계 탑', grade: 4, W: 1, D: 1, layer: 'floor', cat: '장치', anim: { per: 8 }, parts: [
    { x: .2, y: .2, w: .6, d: .6, h: .1, c: Q.stoneD }, { x: .28, y: .28, w: .44, d: .44, h: .4, z: .1, c: Q.stone },
    { x: .32, y: .32, w: .36, d: .36, h: .4, z: .5, c: Q.waterL }, { x: .34, y: .34, w: .32, d: .32, h: .2, z: .5, c: Q.water, an: [0, .16, 0] },
    { x: .26, y: .26, w: .48, d: .48, h: .06, z: .9, c: Q.stoneL }, { x: .46, y: .46, w: .08, d: .08, h: .16, z: .96, c: Q.brass }, { x: .48, y: .7, w: .04, d: .01, h: .04, z: .3, c: Q.still, an: [.06, 0, .5] }] },

  f6_r_moonstone_rug: { name: '반달무늬 문간 깔개', grade: 2, W: 2, D: 1, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    { x: .06, y: .12, w: 1.88, d: .76, h: .02, c: Q.earthD }, { x: .12, y: .18, w: 1.76, d: .64, h: .01, z: .02, c: Q.earth },
    ...Array.from({ length: 5 }, (_, i) => ({ x: .3 + i * .3, y: .32 + Math.abs(i - 2) * .05, w: .2, d: .36 - Math.abs(i - 2) * .1, h: .01, z: .03, c: [Q.saffron, Q.cream, Q.teal][i % 3] }))] },
  f6_r_lotus_mat: { name: '연꽃 둥근 돗자리', grade: 1, W: 2, D: 2, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    { t: 'ell', x: 1, y: 1, z: .01, rx: 28, ry: 16, c: Q.rattanD, flat: 1 }, { t: 'ell', x: 1, y: 1, z: .02, rx: 25, ry: 14, c: Q.rattan, flat: 1 },
    { t: 'ell', x: 1, y: 1, z: .03, rx: 16, ry: 9, c: Q.lotus, flat: 1 }, { t: 'ell', x: 1, y: 1, z: .04, rx: 7, ry: 4, c: Q.saffron, flat: 1 }] },
  f6_r_kolam: { name: '흰 가루 문간 무늬', grade: 1, W: 1, D: 1, layer: 'rug', cat: '깔개', parts: [
    { x: .1, y: .1, w: .8, d: .8, h: .01, c: Q.earthD },
    ...[[.5, .2], [.2, .5], [.8, .5], [.5, .8], [.5, .5]].map(([x, y]) => ({ x: x - .06, y: y - .06, w: .12, d: .12, h: .01, z: .01, c: Q.lime })),
    { x: .2, y: .48, w: .6, d: .04, h: .01, z: .01, c: Q.lime }, { x: .48, y: .2, w: .04, d: .6, h: .01, z: .01, c: Q.lime }] },
  f6_r_isle_mat: { name: '짠 갈대 섬 돗자리', grade: 2, W: 2, D: 2, layer: 'rug', cat: '깔개', pet: 'bed', yard: true, parts: [
    { x: .06, y: .06, w: 1.88, d: 1.88, h: .02, c: Q.rattanD }, ...stripes(.1, .1, 1.8, 1.8, .02, 10, ['#b4a070', '#c8b484']),
    { x: .1, y: .3, w: 1.8, d: .06, h: .01, z: .03, c: Q.teal }, { x: .1, y: 1.64, w: 1.8, d: .06, h: .01, z: .03, c: Q.teal }] },
  f6_r_silk_runner: { name: '사리 비단 긴 깔개', grade: 3, W: 2, D: 1, layer: 'rug', cat: '깔개', parts: [
    { x: .04, y: .2, w: 1.92, d: .6, h: .02, c: Q.silk }, { x: .1, y: .26, w: 1.8, d: .48, h: .01, z: .02, c: Q.silkL },
    ...stripes(.04, .2, 1.92, .06, .03, 12, [Q.brassL, Q.silk]), ...stripes(.04, .74, 1.92, .06, .03, 12, [Q.brassL, Q.silk])] },
  f6_r_still_pool: { name: '굳은 물빛 바닥판', grade: 4, W: 2, D: 2, layer: 'rug', cat: '깔개', parts: [
    { x: .06, y: .06, w: 1.88, d: 1.88, h: .02, c: Q.stoneD }, { x: .16, y: .16, w: 1.68, d: 1.68, h: .01, z: .02, c: Q.stillD },
    { x: .3, y: .5, w: 1.2, d: .06, h: .01, z: .03, c: Q.still }, { x: .5, y: 1.1, w: .9, d: .06, h: .01, z: .03, c: Q.still }, { x: .9, y: .3, w: .06, d: 1.3, h: .01, z: .03, c: '#c8f4f4' }] },
  f6_r_tiger_hide: { name: '줄무늬 털 깔개', grade: 3, W: 2, D: 1, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    { x: .14, y: .16, w: 1.72, d: .68, h: .02, c: Q.saffron }, { x: .04, y: .3, w: .14, d: .4, h: .02, c: Q.saffron }, { x: 1.82, y: .36, w: .16, d: .28, h: .02, c: Q.saffD },
    ...Array.from({ length: 7 }, (_, i) => ({ x: .3 + i * .21, y: .2, w: .06, d: .6, h: .01, z: .02, c: Q.ink }))] },
};

export const F60_WALL = {
  f6_w_sconce: { name: '놋 벽 등잔', grade: 1, kind: 'deco', cat: '조명', glow: true, glowAt: [.5, .35], w: .7, h: 26, rects: [
    [.25, 4, .2, 14, Q.brassD], [.1, 2, .5, 3, Q.brass], [.15, 5, .4, 2, Q.brassL], [.3, 7, .1, 4, Q.flame], [.32, 9, .06, 2, Q.flameW], [.28, 18, .14, 3, Q.brass]] },
  f6_w_tile_panel: { name: '청록 타일 벽판', grade: 2, kind: 'deco', cat: '장식', w: 1.4, h: 30, rects: [
    [0, 0, 1.4, 30, Q.lime], ...Array.from({ length: 16 }, (_, i) => [.1 + (i % 4) * .31, 2 + Math.floor(i / 4) * 7, .28, 6, (i + Math.floor(i / 4)) % 2 ? Q.teal : Q.tealL]), [.6, 12, .2, 6, Q.saffron]] },
  f6_w_elephant_frieze: { name: '코끼리 행렬 벽띠', grade: 3, kind: 'deco', cat: '장식', w: 2.4, h: 14, rects: [
    [0, 0, 2.4, 14, Q.stone], [0, 12, 2.4, 2, Q.stoneL], [0, 0, 2.4, 2, Q.stoneD],
    ...[0, 1, 2, 3].flatMap(i => [[.15 + i * .58, 3, .36, 6, Q.stoneD], [.12 + i * .58, 3, .06, 4, Q.stoneD], [.47 + i * .58, 5, .08, 5, Q.stoneD], [.2 + i * .58, 9, .2, 1, Q.stoneL]])] },
  f6_w_saree_hanging: { name: '사리 비단 벽걸이', grade: 2, kind: 'deco', cat: '족자', w: 1, h: 36, rects: [
    [-.06, 34, 1.12, 2, Q.teakD], [0, 4, 1, 30, Q.silk], [.08, 6, .84, 26, Q.silkL], [0, 4, 1, 3, Q.brassL], [0, 30, 1, 2, Q.brassL],
    [.3, 14, .4, 8, Q.saffron], [.4, 16, .2, 4, Q.lotus], [.1, 0, .06, 4, Q.brass], [.84, 0, .06, 4, Q.brass], [.47, 0, .06, 4, Q.brass]] },
  f6_w_shell_garland: { name: '조개 꿴 벽 줄', grade: 1, kind: 'deco', cat: '장식', w: 1.6, h: 12, rects: [
    [0, 10, 1.6, 1, Q.rattanD], ...Array.from({ length: 7 }, (_, i) => [.08 + i * .22, 10 - (i % 2 ? 5 : 3), .12, 3, i % 2 ? Q.shell : Q.coralP]), ...Array.from({ length: 7 }, (_, i) => [.13 + i * .22, 8 - (i % 2 ? 2 : 0), .02, 2, Q.rattanD])] },
  f6_w_wall_shelf: { name: '벽 걸이 쪽선반', grade: 1, kind: 'deco', cat: '수납', w: 1.4, h: 18, rects: [
    [0, 2, 1.4, 2, Q.teak], [.05, 0, .1, 4, Q.teakD], [1.25, 0, .1, 4, Q.teakD],
    [.15, 4, .2, 8, Q.clay], [.18, 11, .14, 2, Q.clayD], [.5, 4, .3, 6, Q.indigo], [.52, 10, .26, 1, Q.cloth], [.95, 4, .26, 10, Q.teal], [1.0, 14, .16, 2, Q.tealD]] },
  f6_w_mirror_round: { name: '놋테 둥근 거울', grade: 3, kind: 'deco', cat: '장식', w: 1, h: 30, rects: [
    [.3, 0, .4, 2, Q.brassD], [.12, 4, .76, 24, Q.brass], [.2, 6, .6, 20, Q.brassL], [.26, 8, .48, 16, '#b8d4da'], [.32, 18, .1, 4, '#e8f4f6'], [.46, 28, .08, 2, Q.brassD]] },
  f6_w_rope_lamp: { name: '줄에 꿴 종이등', grade: 2, kind: 'deco', cat: '조명', glow: true, glowAt: [.5, .5], w: 2, h: 20, rects: [
    [0, 18, 2, 1, Q.ink], ...[0, 1, 2, 3, 4].flatMap(i => [[.12 + i * .38, 8 + (i % 2) * 3, .2, 8, [Q.lotus, '#f4e0a0', Q.tealL][i % 3]], [.18 + i * .38, 10 + (i % 2) * 3, .08, 4, Q.flameW], [.21 + i * .38, 16 + (i % 2) * 2, .02, 2, Q.ink]])] },
  f6_w_isle_window: { name: '갯바람 덧문 창', grade: 2, kind: 'window', cat: '창문', w: 1.6, h: 32, pane: { kind: 'glass', view: 'window', col: '#8cc7ea', box: [3, 3, 20, 26] }, rects: [
    [0, 0, 1.6, 2, Q.woodD], [0, 30, 1.6, 2, Q.woodD], [0, 0, .1, 32, Q.woodD], [1.5, 0, .1, 32, Q.woodD], [.75, 2, .1, 28, Q.wood],
    [-.4, 2, .4, 28, Q.tealD], [1.6, 2, .4, 28, Q.tealD], ...[0, 1, 2, 3, 4, 5].flatMap(i => [[-.36, 4 + i * 4.4, .32, 1, Q.teal], [1.64, 4 + i * 4.4, .32, 1, Q.teal]])] },
  f6_w_clock_plate: { name: '해 멈춘 마을 해시계판', grade: 3, kind: 'deco', cat: '장치', w: 1.2, h: 28, rects: [
    [.04, 2, 1.12, 24, Q.stoneD], [.1, 4, 1, 20, Q.stone], ...Array.from({ length: 8 }, (_, i) => [.58 + Math.cos(i / 8 * 6.283) * .36, 13 + Math.sin(i / 8 * 6.283) * 8, .04, 1, Q.ink]),
    [.58, 13, .3, 1, Q.brass], [.58, 13, .04, 6, Q.brass], [.56, 12, .08, 2, Q.brassL]] },
  f6_w_record_slate: { name: '두 손 기록판 액자', grade: 4, kind: 'deco', cat: '액자', w: 1.2, h: 26, rects: [
    [0, 0, 1.2, 26, Q.teakD], [.08, 2, 1.04, 22, Q.ash], ...Array.from({ length: 6 }, (_, i) => [.16, 4 + i * 3.4, .5 + (i % 2) * .2, 1, Q.ink]), ...Array.from({ length: 5 }, (_, i) => [.4, 5 + i * 3.8, .6 - (i % 2) * .2, 1, '#e8e0d0'])] },
  f6_w_palace_tile: { name: '겹친 궁 기와 장식', grade: 4, kind: 'deco', cat: '장식', w: 1.6, h: 16, rects: [
    [0, 0, 1.6, 4, Q.stoneD], ...Array.from({ length: 8 }, (_, i) => [i * .2, 4, .18, 6, Q.ash]), ...Array.from({ length: 8 }, (_, i) => [.04 + i * .2, 9, .14, 5, Q.brassL]), [0, 14, 1.6, 2, Q.brass]] },
};

export const F60_PAPER = {
  f6_lime_teal: { name: '흰 회벽에 청록 띠', grade: 2, c: '#e6e0d2', l: '#f0ebdf', pat: 'stripe' },
  f6_saffron_plaster: { name: '사프란 흙벽', grade: 2, c: '#c88a4a', l: '#d8a060', pat: 'plaster' },
  f6_isle_coral: { name: '흰 산호 돌벽', grade: 3, c: '#e4dccb', l: '#f0e8da', pat: 'stone' },
  f6_indigo_lattice: { name: '쪽빛 살창 벽지', grade: 3, c: '#2e3e6a', l: '#44588a', pat: 'lattice' },
  f6_still_wave: { name: '굳은 물결 벽지', grade: 4, c: '#2f6870', l: '#6fb0b4', pat: 'wave' },
};
export const F60_GROUND = {
  f6_teal_tile: { name: '청록 무늬 타일', grade: 2, a: '#3f8a86', b: '#e6e0d2', pat: 'check' },
  f6_red_clay: { name: '붉은 흙 다짐 바닥', grade: 1, a: '#a5492f', b: '#94402a', pat: 'stone' },
  f6_teak_plank: { name: '티크 널마루', grade: 2, a: '#7a4a2a', b: '#6a3e22', pat: 'plank' },
  f6_isle_sand: { name: '섬 모래 다짐', grade: 1, a: '#d8c8a4', b: '#c8b894', pat: 'mat' },
  f6_moon_stone: { name: '반달 돌 깐 바닥', grade: 3, a: '#9a9890', b: '#86847c', pat: 'cobble' },
};
