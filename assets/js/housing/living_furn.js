const L = {
  wood: '#a37b55', dark: '#5c4434', deep: '#4a372b', pine: '#c4a27c', pineL: '#d4b896', lac: '#b4806a', lacD: '#946654', gold: '#b89a68', brass: '#a08660',
  paper: '#f0ebe1', ink: '#3a3836', ind: '#66717c', ind2: '#848e98', red: '#b4806a', jade: '#93a48e', jade2: '#adbca8', cream: '#ece5d8', white: '#f2efe8',
  silkR: '#c7957a', silkRL: '#d8b09a', silkB: '#8a958c', silkBL: '#a8b1a8', silkG: '#93a48e', silkY: '#c8aa6c', moss: '#8a9070',
  cloth: '#e6ddcd', clothL: '#f0ebe1', clothB: '#b0a796', clothBL: '#e2dacb', rice: '#f6f2e6', soup: '#c8a06a', kimchi: '#c0583e', greens: '#6f8f4a',
  meat: '#8a4a2e', fish: '#d8c8a0', egg: '#f0c850', tea: '#7a5a2a', black: '#2e2e30', stone: '#4a4846', stoneW: '#f2f0ea', glass: '#c4d2d8', glassD: '#98aab2',
  blk: '#3a3836', blkL: '#4c4946', nacre: '#c8bfae', nacre2: '#d6cdbd', nacre3: '#bdb4a4', odong: '#d4b88f', odongL: '#e2cba7', odongD: '#b4956c',
  p1: '#c7957a', p2: '#cdb07a', p3: '#8f9aa3', p4: '#9fae98', p5: '#dcc6b4', p6: '#ece6da', teal: '#7d8f7f', tealL: '#9fae9c',
  sun: '#e6dbc6', sunL: '#f0e8d8', mat: '#cfc2a4', matD: '#ad9e80',
};

const legs = (x0, y0, x1, y1, h, c, s = .07, z = 0) => [
  { x: x0, y: y0, w: s, d: s, h, z, c }, { x: x1, y: y0, w: s, d: s, h, z, c },
  { x: x0, y: y1, w: s, d: s, h, z, c }, { x: x1, y: y1, w: s, d: s, h, z, c }];
const bowl = (x, y, z, fill, rim = L.white) => [
  { x: x - .07, y: y - .07, w: .14, d: .14, h: .06, z, c: rim },
  { t: 'ell', x, y, z: z + .065, rx: 3, ry: 1.6, c: fill }];
const plate = (x, y, z, fill) => [
  { x: x - .1, y: y - .08, w: .2, d: .16, h: .025, z, c: L.white },
  { x: x - .07, y: y - .05, w: .14, d: .1, h: .03, z: z + .025, c: fill }];
const cup = (x, y, z, c = L.jade2) => [{ x: x - .04, y: y - .04, w: .08, d: .08, h: .06, z, c }];
const spoons = (x, y, z) => [{ x, y, w: .02, d: .16, h: .01, z, c: L.brass }, { x: x + .04, y, w: .02, d: .16, h: .01, z, c: L.brass }];

const SOBAN = (z = 0) => [
  ...legs(.16, .16, .76, .76, .3, L.dark, .08, z),
  { x: .14, y: .14, w: .72, d: .72, h: .06, z: z + .26, c: L.wood },
  { x: .08, y: .08, w: .84, d: .84, h: .08, z: z + .32, c: L.pine },
  { x: .08, y: .08, w: .84, d: .84, h: .02, z: z + .4, c: '#b98a56' }];

const LONGT = [
  ...legs(.12, .14, 1.8, .78, .36, L.blk, .08),
  { x: .12, y: .14, w: 1.76, d: .06, h: .06, z: .28, c: L.blk }, { x: .12, y: .78, w: 1.76, d: .06, h: .06, z: .28, c: L.blk },
  { x: .06, y: .08, w: 1.88, d: .84, h: .07, z: .36, c: L.blk },
  { x: .06, y: .08, w: 1.88, d: .84, h: .02, z: .43, c: L.blkL },
  { x: .06, y: .08, w: 1.88, d: .03, h: .01, z: .45, c: L.gold }, { x: .06, y: .89, w: 1.88, d: .03, h: .01, z: .45, c: L.gold },
  { x: .2, y: .4, w: .14, d: .14, h: .01, z: .45, c: L.nacre }, { x: 1.66, y: .4, w: .14, d: .14, h: .01, z: .45, c: L.nacre2 },
  { x: .9, y: .42, w: .2, d: .1, h: .01, z: .45, c: L.nacre3 }];
const LONG_CLOTH = [
  { x: .04, y: .06, w: 1.92, d: .88, h: .02, z: .45, c: L.clothBL },
  { x: .04, y: .06, w: 1.92, d: .04, h: .14, z: .33, c: L.clothBL }, { x: .04, y: .9, w: 1.92, d: .04, h: .14, z: .33, c: L.clothBL },
  { x: .04, y: .06, w: .04, d: .88, h: .14, z: .33, c: L.clothBL }, { x: 1.92, y: .06, w: .04, d: .88, h: .14, z: .33, c: L.clothBL },
  { x: .04, y: .3, w: 1.92, d: .05, h: .01, z: .47, c: L.white }, { x: .04, y: .65, w: 1.92, d: .05, h: .01, z: .47, c: L.white }, { x: .04, y: .9, w: 1.92, d: .04, h: .02, z: .33, c: L.clothB },
  { x: .04, y: .06, w: 1.92, d: .04, h: .02, z: .33, c: L.clothB }];

const DURI = [
  ...legs(.36, .36, 1.56, 1.56, .36, L.lacD, .08),
  { x: .36, y: .36, w: 1.28, d: 1.28, h: .06, z: .3, c: L.lacD },
  { x: .38, y: .14, w: 1.24, d: 1.72, h: .06, z: .35, c: L.lacD }, { x: .14, y: .38, w: 1.72, d: 1.24, h: .06, z: .35, c: L.lacD },
  { x: .24, y: .24, w: 1.52, d: 1.52, h: .06, z: .35, c: L.lacD },
  { x: .38, y: .14, w: 1.24, d: 1.72, h: .02, z: .41, c: L.lac }, { x: .14, y: .38, w: 1.72, d: 1.24, h: .02, z: .41, c: L.lac },
  { x: .24, y: .24, w: 1.52, d: 1.52, h: .02, z: .41, c: L.lac },
  { x: .7, y: .7, w: .6, d: .6, h: .01, z: .43, c: L.gold }, { x: .78, y: .78, w: .44, d: .44, h: .01, z: .435, c: L.lac }];
const DURI_CLOTH = [
  { x: .32, y: .1, w: 1.36, d: 1.8, h: .02, z: .43, c: L.p6 }, { x: .1, y: .32, w: 1.8, d: 1.36, h: .02, z: .43, c: L.p6 },
  { x: .2, y: .2, w: 1.6, d: 1.6, h: .02, z: .43, c: L.p6 },
  { x: .1, y: .32, w: .04, d: 1.36, h: .12, z: .32, c: L.p3 }, { x: 1.86, y: .32, w: .04, d: 1.36, h: .12, z: .32, c: L.p1 },
  { x: .32, y: .1, w: 1.36, d: .04, h: .12, z: .32, c: L.p4 }, { x: .32, y: 1.86, w: 1.36, d: .04, h: .12, z: .32, c: L.p2 },
  { x: 0.20, y: 0.20, w: .4, d: .4, h: .01, z: .45, c: L.p1 },
  { x: 0.20, y: 0.60, w: .4, d: .4, h: .01, z: .45, c: L.p2 },
  { x: 0.20, y: 1.00, w: .4, d: .4, h: .01, z: .45, c: L.p3 },
  { x: 0.20, y: 1.40, w: .4, d: .4, h: .01, z: .45, c: L.p4 },
  { x: 0.60, y: 0.20, w: .4, d: .4, h: .01, z: .45, c: L.p5 },
  { x: 0.60, y: 0.60, w: .4, d: .4, h: .01, z: .45, c: L.p6 },
  { x: 0.60, y: 1.00, w: .4, d: .4, h: .01, z: .45, c: L.teal },
  { x: 0.60, y: 1.40, w: .4, d: .4, h: .01, z: .45, c: L.p2 },
  { x: 1.00, y: 0.20, w: .4, d: .4, h: .01, z: .45, c: L.p5 },
  { x: 1.00, y: 0.60, w: .4, d: .4, h: .01, z: .45, c: L.p3 },
  { x: 1.00, y: 1.00, w: .4, d: .4, h: .01, z: .45, c: L.p6 },
  { x: 1.00, y: 1.40, w: .4, d: .4, h: .01, z: .45, c: L.p1 },
  { x: 1.40, y: 0.20, w: .4, d: .4, h: .01, z: .45, c: L.p4 },
  { x: 1.40, y: 0.60, w: .4, d: .4, h: .01, z: .45, c: L.p6 },
  { x: 1.40, y: 1.00, w: .4, d: .4, h: .01, z: .45, c: L.p1 },
  { x: 1.40, y: 1.40, w: .4, d: .4, h: .01, z: .45, c: L.p3 }];

export const LV_FUR = {
  lv_jangchim: { name: '장침과 사방침', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', pet: 'bed', parts: [
    { x: .1, y: .14, w: .8, d: .22, h: .2, c: L.silkB },
    { x: .1, y: .14, w: .06, d: .22, h: .2, c: L.silkY }, { x: .84, y: .14, w: .06, d: .22, h: .2, c: L.silkY },
    { x: .46, y: .14, w: .08, d: .22, h: .21, c: L.silkBL },
    { x: .22, y: .46, w: .5, d: .44, h: .22, c: L.silkR },
    { x: .26, y: .5, w: .42, d: .36, h: .02, z: .22, c: L.silkRL },
    { x: .42, y: .63, w: .1, d: .1, h: .02, z: .24, c: L.silkY }] },
  lv_long_bench: { name: '대청 긴 평상', grade: 1, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', top: .34, parts: [
    ...legs(.1, .12, 1.82, .8, .26, L.odongD, .08),
    { x: .06, y: .08, w: 1.88, d: .84, h: .06, z: .26, c: L.odongD },
    { x: .06, y: .08, w: 1.88, d: .14, h: .02, z: .32, c: L.odong }, { x: .06, y: .26, w: 1.88, d: .14, h: .02, z: .32, c: L.odongL },
    { x: .06, y: .44, w: 1.88, d: .14, h: .02, z: .32, c: L.odong }, { x: .06, y: .62, w: 1.88, d: .14, h: .02, z: .32, c: L.odongL },
    { x: .06, y: .8, w: 1.88, d: .12, h: .02, z: .32, c: L.odong },
    { x: .2, y: .2, w: .6, d: .6, h: .06, z: .34, c: L.teal }, { x: .26, y: .26, w: .48, d: .48, h: .01, z: .4, c: L.tealL },
    { x: 1.2, y: .2, w: .6, d: .6, h: .06, z: .34, c: L.p1 }, { x: 1.26, y: .26, w: .48, d: .48, h: .01, z: .4, c: L.p5 }] },
  lv_baduk: { name: '바둑판과 돌통', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', parts: [
    ...legs(.2, .2, .7, .7, .08, L.dark, .1),
    { x: .16, y: .16, w: .68, d: .68, h: .22, z: .08, c: '#c4a27c' },
    { x: .16, y: .16, w: .68, d: .68, h: .01, z: .3, c: '#d4b896' },
    ...[.26, .38, .5, .62, .74].map(v => ({ x: .2, y: v, w: .6, d: .012, h: .005, z: .31, c: L.deep })),
    ...[.26, .38, .5, .62, .74].map(v => ({ x: v, y: .2, w: .012, d: .6, h: .005, z: .31, c: L.deep })),
    { t: 'ell', x: .38, y: .5, z: .325, rx: 1.4, ry: .8, c: L.black }, { t: 'ell', x: .5, y: .38, z: .325, rx: 1.4, ry: .8, c: L.stoneW },
    { t: 'ell', x: .62, y: .62, z: .325, rx: 1.4, ry: .8, c: L.black }, { t: 'ell', x: .5, y: .62, z: .325, rx: 1.4, ry: .8, c: L.stoneW },
    { x: .02, y: .82, w: .14, d: .14, h: .1, c: L.dark }, { t: 'ell', x: .09, y: .89, z: .1, rx: 2.4, ry: 1.2, c: L.black },
    { x: .84, y: .02, w: .14, d: .14, h: .1, c: L.dark }, { t: 'ell', x: .91, y: .09, z: .1, rx: 2.4, ry: 1.2, c: L.stoneW }] },
  lv_yut: { name: '윷판 깔개', grade: 1, W: 1, D: 1, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    { x: .06, y: .06, w: .88, d: .88, h: .03, c: L.mat },
    { x: .06, y: .06, w: .88, d: .05, h: .01, z: .03, c: L.lac }, { x: .06, y: .89, w: .88, d: .05, h: .01, z: .03, c: L.lac },
    { x: .06, y: .06, w: .05, d: .88, h: .01, z: .03, c: L.lac }, { x: .89, y: .06, w: .05, d: .88, h: .01, z: .03, c: L.lac },
    ...[.18, .32, .46, .6, .74].flatMap(v => [{ x: v, y: .18, w: .05, d: .05, h: .01, z: .03, c: L.ink }, { x: v, y: .76, w: .05, d: .05, h: .01, z: .03, c: L.ink },
      { x: .18, y: v, w: .05, d: .05, h: .01, z: .03, c: L.ink }, { x: .76, y: v, w: .05, d: .05, h: .01, z: .03, c: L.ink }]),
    { x: .46, y: .46, w: .07, d: .07, h: .01, z: .03, c: L.lac },
    { x: .3, y: .44, w: .26, d: .04, h: .03, z: .03, c: L.cream }, { x: .34, y: .5, w: .26, d: .04, h: .03, z: .03, c: L.cream },
    { x: .52, y: .36, w: .04, d: .24, h: .03, z: .03, c: L.cream }, { x: .44, y: .56, w: .26, d: .04, h: .03, z: .03, c: L.pine }] },
  lv_tea: { name: '찻상과 다관', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', parts: [
    ...legs(.18, .2, .76, .74, .22, L.dark, .07),
    { x: .14, y: .16, w: .72, d: .66, h: .06, z: .22, c: L.lac },
    { x: .14, y: .16, w: .72, d: .66, h: .015, z: .28, c: L.lacD },
    { t: 'ell', x: .42, y: .44, z: .36, rx: 4, ry: 3, c: L.jade },
    { x: .4, y: .42, w: .05, d: .05, h: .05, z: .44, c: L.jade2 },
    { x: .26, y: .44, w: .1, d: .04, h: .04, z: .36, c: L.jade },
    { x: .5, y: .38, w: .04, d: .14, h: .03, z: .42, c: L.deep },
    ...cup(.66, .32, .295), ...cup(.66, .58, .295), ...cup(.42, .7, .295)] },
  lv_soban_meal: { name: '밥상 차린 소반', grade: 1, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', parts: [
    ...SOBAN(),
    ...bowl(.32, .62, .42, L.rice), ...bowl(.56, .62, .42, L.soup),
    ...plate(.3, .32, .42, L.kimchi), ...plate(.56, .3, .42, L.greens),
    ...bowl(.76, .46, .42, L.fish, L.cream), ...spoons(.76, .62, .42)] },
  lv_longtable: { name: '대청 긴 탁자', grade: 1, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', top: .44, parts: [...LONGT] },

  lv_boryo: { name: '보료와 안석', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', pet: 'bed', parts: [
    { x: .06, y: .14, w: 1.88, d: .8, h: .1, c: L.silkR },
    { x: .1, y: .18, w: 1.8, d: .72, h: .02, z: .1, c: L.silkRL },
    { x: .06, y: .14, w: 1.88, d: .04, h: .1, c: L.silkY }, { x: .06, y: .9, w: 1.88, d: .04, h: .1, c: L.silkY },
    { x: .3, y: .02, w: 1.4, d: .2, h: .46, c: L.silkB },
    { x: .36, y: .06, w: 1.28, d: .12, h: .02, z: .46, c: L.silkBL },
    { x: .9, y: .04, w: .2, d: .16, h: .18, z: .18, c: L.silkY },
    { x: .08, y: .2, w: .2, d: .62, h: .26, z: .1, c: L.silkB }, { x: 1.72, y: .2, w: .2, d: .62, h: .26, z: .1, c: L.silkB },
    { x: .08, y: .2, w: .2, d: .06, h: .26, z: .1, c: L.silkY }, { x: 1.72, y: .2, w: .2, d: .06, h: .26, z: .1, c: L.silkY }] },
  lv_gyoui: { name: '등받이 교의', grade: 2, W: 1, D: 1, layer: 'floor', cat: '좌석·탁자', parts: [
    ...legs(.22, .26, .72, .72, .4, L.blk, .07),
    { x: .2, y: .24, w: .6, d: .56, h: .06, z: .4, c: L.blkL },
    { x: .24, y: .28, w: .52, d: .48, h: .05, z: .46, c: L.silkR },
    { x: .22, y: .2, w: .07, d: .07, h: .62, z: .4, c: L.blk }, { x: .71, y: .2, w: .07, d: .07, h: .62, z: .4, c: L.blk },
    { x: .2, y: .2, w: .6, d: .07, h: .08, z: .98, c: L.blkL },
    { x: .44, y: .21, w: .12, d: .05, h: .5, z: .48, c: L.nacre },
    { x: .2, y: .26, w: .06, d: .5, h: .05, z: .66, c: L.blkL }, { x: .74, y: .26, w: .06, d: .5, h: .05, z: .66, c: L.blkL },
    { x: .2, y: .72, w: .06, d: .06, h: .22, z: .46, c: L.blk }, { x: .74, y: .72, w: .06, d: .06, h: .22, z: .46, c: L.blk }] },
  lv_mungap: { name: '문갑', grade: 2, W: 2, D: 1, layer: 'floor', cat: '수납', top: .56, parts: [
    { x: .06, y: .28, w: 1.88, d: .58, h: .06, c: L.deep },
    { x: .06, y: .28, w: 1.88, d: .58, h: .44, z: .06, c: L.blk },
    { x: .06, y: .28, w: 1.88, d: .58, h: .06, z: .5, c: L.blkL },
    { x: .3, y: .4, w: .2, d: .3, h: .01, z: .56, c: L.nacre }, { x: 1.3, y: .44, w: .26, d: .2, h: .01, z: .56, c: L.nacre2 },
    ...[.12, .58, 1.04, 1.5].flatMap(x => [
      { x, y: .84, w: .38, d: .02, h: .17, z: .1, c: L.blkL }, { x, y: .84, w: .38, d: .02, h: .17, z: .3, c: L.blkL },
      { x: x + .08, y: .85, w: .08, d: .02, h: .06, z: .38, c: L.nacre }, { x: x + .24, y: .85, w: .06, d: .02, h: .05, z: .16, c: L.nacre3 },
      { x: x + .16, y: .86, w: .06, d: .02, h: .03, z: .17, c: L.brass }, { x: x + .16, y: .86, w: .06, d: .02, h: .03, z: .37, c: L.brass }])] },
  lv_shelf: { name: '장식 선반', grade: 2, W: 1, D: 1, layer: 'floor', cat: '수납', top: 1.24, parts: [
    { x: .14, y: .3, w: .06, d: .5, h: 1.24, c: L.teal }, { x: .8, y: .3, w: .06, d: .5, h: 1.24, c: L.teal },
    { x: .14, y: .3, w: .72, d: .5, h: .05, z: .02, c: L.tealL }, { x: .14, y: .3, w: .72, d: .5, h: .05, z: .42, c: L.tealL },
    { x: .14, y: .3, w: .72, d: .5, h: .05, z: .82, c: L.tealL }, { x: .14, y: .3, w: .72, d: .5, h: .05, z: 1.2, c: L.teal },
    { t: 'ell', x: .36, y: .54, z: .62, rx: 3, ry: 4, c: L.jade2 }, { x: .58, y: .4, w: .16, d: .2, h: .12, z: .47, c: L.white },
    { x: .26, y: .42, w: .2, d: .26, h: .06, z: .87, c: L.ind }, { x: .26, y: .42, w: .2, d: .26, h: .06, z: .93, c: L.lac },
    { t: 'ell', x: .64, y: .55, z: 1, rx: 3, ry: 3, c: L.onggi || '#5e3a22' },
    { x: .3, y: .44, w: .14, d: .14, h: .1, z: .07, c: L.brass }, { x: .56, y: .42, w: .2, d: .24, h: .16, z: .07, c: L.cream }] },
  lv_geomungo: { name: '거문고', grade: 2, W: 2, D: 1, layer: 'floor', cat: '악기', parts: [
    ...legs(.2, .3, 1.7, .62, .14, L.dark, .08),
    { x: .1, y: .26, w: 1.8, d: .44, h: .08, z: .14, c: L.deep },
    { x: .12, y: .28, w: 1.76, d: .4, h: .04, z: .22, c: L.wood },
    ...[.33, .39, .45, .51, .57, .63].map(y => ({ x: .2, y, w: 1.58, d: .012, h: .01, z: .27, c: L.cream })),
    ...[.5, .72, .94, 1.16].map(x => ({ x, y: .34, w: .05, d: .26, h: .04, z: .26, c: L.pineL })),
    { x: 1.76, y: .3, w: .1, d: .36, h: .04, z: .26, c: L.lacD },
    { x: 1.4, y: .76, w: .34, d: .04, h: .02, c: L.deep }] },
  lv_embroider: { name: '수놓는 틀', grade: 2, W: 1, D: 1, layer: 'floor', cat: '소품', parts: [
    { x: .14, y: .5, w: .72, d: .08, h: .06, c: L.dark },
    { x: .2, y: .52, w: .06, d: .04, h: .5, z: .06, c: L.dark }, { x: .74, y: .52, w: .06, d: .04, h: .5, z: .06, c: L.dark },
    { x: .18, y: .5, w: .64, d: .08, h: .06, z: .34, c: L.wood }, { x: .18, y: .5, w: .64, d: .08, h: .06, z: .78, c: L.wood },
    { x: .22, y: .53, w: .56, d: .02, h: .38, z: .4, c: L.clothL },
    { t: 'ell', x: .42, y: .55, z: .64, rx: 3, ry: 3, c: L.silkR }, { t: 'ell', x: .58, y: .55, z: .54, rx: 2, ry: 2, c: L.silkY },
    { x: .44, y: .55, w: .14, d: .01, h: .02, z: .5, c: L.silkG }, { x: .5, y: .55, w: .02, d: .01, h: .1, z: .5, c: L.silkG },
    { x: .66, y: .2, w: .24, d: .2, h: .1, c: L.lac }, { x: .7, y: .24, w: .06, d: .06, h: .04, z: .1, c: L.silkB },
    { x: .78, y: .26, w: .06, d: .06, h: .04, z: .1, c: L.silkY }] },
  lv_longtable_cloth: { name: '식탁보 깐 긴 탁자', grade: 2, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', top: .47, parts: [...LONGT, ...LONG_CLOTH] },
  lv_duriban: { name: '대청 둥근 두리반', grade: 2, W: 2, D: 2, layer: 'floor', cat: '좌석·탁자', top: .43, parts: [...DURI] },
  lv_sunrug: { name: '들창 볕 깔개', grade: 2, W: 2, D: 1, layer: 'rug', cat: '깔개', pet: 'bed', parts: [
    { x: .06, y: .08, w: 1.88, d: .84, h: .03, c: L.sun },
    { x: .14, y: .16, w: 1.72, d: .68, h: .01, z: .03, c: L.sunL },
    ...[.3, .7, 1.1, 1.5].map(x => ({ x, y: .16, w: .03, d: .68, h: .01, z: .04, c: L.sun })),
    { x: .14, y: .48, w: 1.72, d: .03, h: .01, z: .04, c: L.sun },
    { x: .06, y: .08, w: 1.88, d: .04, h: .01, z: .03, c: L.pine }, { x: .06, y: .88, w: 1.88, d: .04, h: .01, z: .03, c: L.pine }] },

  lv_sabang: { name: '사방탁자', grade: 3, W: 1, D: 1, layer: 'floor', cat: '수납', top: 1.46, parts: [
    { x: .18, y: .22, w: .06, d: .06, h: 1.46, c: L.odongD }, { x: .76, y: .22, w: .06, d: .06, h: 1.46, c: L.odongD },
    { x: .18, y: .74, w: .06, d: .06, h: 1.46, c: L.odongD }, { x: .76, y: .74, w: .06, d: .06, h: 1.46, c: L.odongD },
    { x: .18, y: .22, w: .64, d: .58, h: .2, z: .04, c: L.odong },
    { x: .38, y: .79, w: .24, d: .02, h: .03, z: .13, c: L.brass },
    { x: .18, y: .22, w: .64, d: .58, h: .04, z: .54, c: L.odongL }, { x: .18, y: .22, w: .64, d: .58, h: .04, z: .94, c: L.odongL },
    { x: .18, y: .22, w: .64, d: .58, h: .06, z: 1.4, c: L.odong },
    { x: .3, y: .36, w: .18, d: .3, h: .1, z: .58, c: L.ind }, { x: .3, y: .36, w: .18, d: .3, h: .08, z: .68, c: L.paper },
    { t: 'ell', x: .64, y: .5, z: .72, rx: 3, ry: 4, c: L.white }, { x: .6, y: .48, w: .06, d: .06, h: .02, z: .86, c: L.ind2 },
    { x: .32, y: .4, w: .14, d: .14, h: .14, z: .98, c: L.jade2 }, { x: .56, y: .38, w: .2, d: .26, h: .04, z: .98, c: L.lac }] },
  lv_clock: { name: '대청 괘종', grade: 3, W: 1, D: 1, layer: 'floor', cat: '장치', parts: [
    { x: .24, y: .3, w: .52, d: .44, h: .1, c: L.blk },
    { x: .28, y: .34, w: .44, d: .36, h: .9, z: .1, c: L.blk },
    { x: .34, y: .69, w: .32, d: .02, h: .52, z: .18, c: L.glassD },
    { x: .49, y: .7, w: .02, d: .02, h: .34, z: .34, c: L.brass },
    { x: .45, y: .7, w: .1, d: .02, h: .08, z: .28, c: L.gold },
    { x: .24, y: .3, w: .52, d: .44, h: .4, z: 1, c: L.blkL },
    { x: .3, y: .73, w: .4, d: .02, h: .32, z: 1.04, c: L.gold },
    { x: .33, y: .74, w: .34, d: .02, h: .26, z: 1.07, c: L.cream },
    { x: .49, y: .755, w: .03, d: .01, h: .12, z: 1.19, c: L.ink }, { x: .5, y: .755, w: .12, d: .01, h: .03, z: 1.19, c: L.ink },
    { x: .22, y: .28, w: .56, d: .48, h: .06, z: 1.4, c: L.blk }, { x: .42, y: .44, w: .16, d: .16, h: .08, z: 1.46, c: L.gold }] },
  lv_mirror: { name: '거울 경대', grade: 3, W: 1, D: 1, layer: 'floor', cat: '수납', parts: [
    { x: .2, y: .4, w: .6, d: .44, h: .26, c: L.lac },
    { x: .2, y: .4, w: .6, d: .44, h: .04, z: .26, c: L.lacD },
    { x: .24, y: .83, w: .25, d: .02, h: .1, z: .08, c: L.lacD }, { x: .51, y: .83, w: .25, d: .02, h: .1, z: .08, c: L.lacD },
    { x: .34, y: .85, w: .05, d: .01, h: .03, z: .12, c: L.gold }, { x: .61, y: .85, w: .05, d: .01, h: .03, z: .12, c: L.gold },
    { x: .26, y: .42, w: .06, d: .06, h: .56, z: .3, c: L.lacD }, { x: .68, y: .42, w: .06, d: .06, h: .56, z: .3, c: L.lacD },
    { x: .3, y: .44, w: .4, d: .04, h: .48, z: .36, c: L.gold },
    { x: .33, y: .45, w: .34, d: .03, h: .42, z: .39, c: L.glass }, { x: .36, y: .46, w: .08, d: .02, h: .2, z: .52, c: '#e8f2f6' },
    { x: .28, y: .42, w: .44, d: .06, h: .06, z: .84, c: L.lacD },
    { x: .58, y: .62, w: .1, d: .1, h: .06, z: .3, c: L.jade2 }, { x: .3, y: .62, w: .16, d: .06, h: .03, z: .3, c: L.cream }] },
  lv_sabangdeung: { name: '대청 사방등', grade: 3, W: 1, D: 1, layer: 'floor', cat: '조명', glow: true, parts: [
    { x: .26, y: .26, w: .48, d: .48, h: .06, c: L.deep },
    { x: .44, y: .44, w: .12, d: .12, h: .6, z: .06, c: L.teal },
    { x: .26, y: .26, w: .48, d: .48, h: .04, z: .66, c: L.teal },
    ...legs(.27, .27, .67, .67, .5, L.lac, .06, .7),
    { x: .3, y: .3, w: .4, d: .4, h: .44, z: .72, c: '#f4e4c4' },
    { x: .3, y: .48, w: .4, d: .02, h: .44, z: .72, c: L.lac }, { x: .48, y: .3, w: .02, d: .4, h: .44, z: .72, c: L.lac },
    { x: .22, y: .22, w: .56, d: .56, h: .06, z: 1.2, c: L.teal },
    { x: .4, y: .4, w: .2, d: .2, h: .08, z: 1.26, c: L.gold },
    { x: .22, y: .22, w: .04, d: .04, h: .1, z: 1.12, c: L.red }, { x: .74, y: .74, w: .04, d: .04, h: .1, z: 1.12, c: L.red }] },
  lv_duriban_cloth: { name: '상보 깐 두리반', grade: 3, W: 2, D: 2, layer: 'floor', cat: '좌석·탁자', top: .46, parts: [...DURI, ...DURI_CLOTH] },
  lv_duriban_feast: { name: '한 상 차린 두리반', grade: 3, W: 2, D: 2, layer: 'floor', cat: '좌석·탁자', parts: [
    ...DURI, ...DURI_CLOTH,
    ...bowl(.6, 1.0, .46, L.rice), ...bowl(1.4, 1.0, .46, L.rice), ...bowl(1.0, .6, .46, L.rice), ...bowl(1.0, 1.4, .46, L.rice),
    { x: .86, y: .86, w: .28, d: .28, h: .12, z: .46, c: L.stone }, { t: 'ell', x: 1, y: 1, z: .59, rx: 6, ry: 3, c: L.kimchi },
    { x: .96, y: .92, w: .08, d: .06, h: .03, z: .6, c: L.greens },
    ...plate(.5, .52, .46, L.meat), ...plate(1.5, .52, .46, L.fish), ...plate(.5, 1.48, .46, L.greens), ...plate(1.5, 1.48, .46, L.egg),
    ...plate(1.0, .26, .46, L.kimchi), ...plate(1.0, 1.74, .46, L.greens),
    ...bowl(.3, 1.0, .46, L.soup), ...bowl(1.7, 1.0, .46, L.soup)] },
  lv_longtable_feast: { name: '잔치 차린 긴 탁자', grade: 3, W: 2, D: 1, layer: 'floor', cat: '좌석·탁자', parts: [
    ...LONGT, ...LONG_CLOTH,
    { x: .82, y: .3, w: .36, d: .36, h: .1, z: .47, c: L.brass }, { x: .86, y: .34, w: .28, d: .28, h: .14, z: .57, c: '#e8c8b8' },
    { x: .9, y: .38, w: .2, d: .2, h: .1, z: .71, c: L.white }, { x: .96, y: .44, w: .08, d: .08, h: .05, z: .81, c: L.lac },
    ...plate(.3, .3, .47, L.meat), ...plate(.3, .68, .47, L.fish), ...plate(1.66, .3, .47, L.egg), ...plate(1.66, .68, .47, L.greens),
    ...bowl(.56, .3, .47, L.rice), ...bowl(.56, .7, .47, L.soup), ...bowl(1.42, .3, .47, L.rice), ...bowl(1.42, .7, .47, L.soup),
    ...cup(.12, .5, .47, L.white), ...cup(1.88, .5, .47, L.white), { x: 1.24, y: .46, w: .08, d: .08, h: .16, z: .47, c: L.jade }] },
};
for (const f of Object.values(LV_FUR)) f.parts = f.parts.map(p => !p.t && p.h <= .015 && p.z > .02 ? { ...p, flat: 1 } : p);
