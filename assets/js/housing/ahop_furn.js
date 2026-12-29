const K = {
  stone: '#8c8f86', stoneD: '#62655e', stoneL: '#b4b6ac', white: '#e9e6dc', whiteD: '#c4c0b2', gold: '#c8a454',
  wood: '#7a5636', woodD: '#4e3622', woodL: '#a07a52', teal: '#2f8a86', tealD: '#1f5e5c', tealL: '#5fb8b0', water: '#3d7f9c', waterL: '#7fc0d6',
  paper: '#efe6cf', lac: '#2a2a30',
};
const ring = (cx, cz, r, n, x, w, c, o) => Array.from({ length: n }, (_, i) => { const a = i / n * Math.PI * 2;
  return { x, y: cx + Math.cos(a) * r - .03, w, d: .06, h: .06, z: cz + Math.sin(a) * r - .03, c, o: o + Math.cos(a) * .3 }; });

export const AH_FUR = {
  ah_wheel: { name: '물레터 물바퀴', grade: 3, W: 2, D: 2, layer: 'floor', cat: '물건', parts: [
    { x: .15, y: .9, w: 1.7, d: .7, h: .08, c: K.stoneD, o: -8 }, { x: .2, y: .95, w: 1.6, d: .6, h: .02, z: .08, c: K.water, o: -7 },
    { x: .5, y: 1.1, w: .4, d: .2, h: .01, z: .1, c: K.waterL, o: -6 }, { x: 1.1, y: 1.3, w: .3, d: .14, h: .01, z: .1, c: K.waterL, o: -6 },
    { x: .55, y: .86, w: .1, d: .1, h: .8, c: K.woodD }, { x: 1.25, y: .86, w: .1, d: .1, h: .8, c: K.woodD }, { x: .55, y: .9, w: .8, d: .06, h: .06, z: .76, c: K.wood },
    ...ring(1.0, .7, .5, 24, .7, .06, K.woodD, 2.5), ...ring(1.0, .7, .5, 24, 1.12, .06, K.wood, 3.5),
    ...Array.from({ length: 8 }, (_, i) => { const a = i / 8 * Math.PI * 2; return { x: .72, y: 1.0 + Math.cos(a) * .46 - .05, w: .46, d: .1, h: .1, z: .7 + Math.sin(a) * .46 - .05, c: i % 2 ? K.woodL : K.wood, o: 3 + Math.cos(a) * .3 }; }),
    { x: .88, y: .96, w: .14, d: .08, h: .08, z: .66, c: K.teal, o: 4 }] },
  ah_dagoba: { name: '흰 종탑 소품', grade: 2, W: 1, D: 1, layer: 'surface', cat: '소품', parts: [
    { x: .24, y: .24, w: .52, d: .52, h: .06, c: K.whiteD }, { x: .28, y: .28, w: .44, d: .44, h: .05, z: .06, c: K.white },
    { t: 'ell', x: .5, y: .5, z: .2, rx: 4.6, ry: 3.2, c: K.white }, { t: 'ell', x: .5, y: .5, z: .28, rx: 3.6, ry: 2.6, c: K.white },
    { x: .44, y: .44, w: .12, d: .12, h: .06, z: .34, c: K.whiteD }, { x: .47, y: .47, w: .06, d: .06, h: .2, z: .4, c: K.white },
    { x: .48, y: .48, w: .04, d: .04, h: .04, z: .6, c: K.gold }] },
  ah_moonstone: { name: '반달 돌 디딤', grade: 2, W: 2, D: 1, layer: 'rug', cat: '깔개', parts: [
    { x: .1, y: .2, w: 1.8, d: .7, h: .02, c: K.stoneD },
    ...Array.from({ length: 9 }, (_, i) => ({ x: .16 + i * .19, y: .26 + Math.abs(i - 4) * .05, w: .16, d: .58 - Math.abs(i - 4) * .1, h: .02, z: .02, c: i % 2 ? K.stone : K.stoneL })),
    { x: .7, y: .5, w: .6, d: .14, h: .01, z: .04, c: K.tealL }, { x: .85, y: .62, w: .3, d: .08, h: .01, z: .04, c: K.gold }] },
  ah_bench: { name: '두 세계 작업대', grade: 4, W: 2, D: 1, layer: 'floor', cat: '탁자', top: .6, parts: [
    { x: .1, y: .14, w: .1, d: .1, h: .56, c: K.woodD }, { x: 1.8, y: .14, w: .1, d: .1, h: .56, c: K.woodD },
    { x: .1, y: .76, w: .1, d: .1, h: .56, c: K.woodD }, { x: 1.8, y: .76, w: .1, d: .1, h: .56, c: K.woodD },
    { x: .2, y: .2, w: .7, d: .6, h: .34, z: .1, c: K.paper }, { x: .2, y: .78, w: .7, d: .02, h: .34, z: .1, c: K.woodL },
    { x: .5, y: .8, w: .1, d: .02, h: .04, z: .26, c: K.gold },
    { x: .06, y: .1, w: 1.88, d: .8, h: .06, z: .56, c: K.wood },
    ...Array.from({ length: 6 }, (_, i) => ({ x: .1 + i * .3, y: .14, w: .28, d: .72, h: .02, z: .62, c: i % 2 ? K.teal : K.tealL })),
    { x: 1.2, y: .3, w: .3, d: .2, h: .06, z: .64, c: K.lac }, { x: .4, y: .4, w: .4, d: .3, h: .01, z: .64, c: K.paper }] },
};
