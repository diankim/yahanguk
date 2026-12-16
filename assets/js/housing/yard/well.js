const S = { st: '#a8a296', st2: '#8a857a', st3: '#c4beb0', st4: '#6e6a62', wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', rope: '#c8ae78', gold: '#e0b44a', goldL: '#f6dc8a', teal: '#3aa8a8', dry: '#3a3026', mud: '#4a3e30' };
const WATER = [['#3a3026', '#4a3e30', null], ['#2e3e44', '#3e5a62', null], ['#2e4e5e', '#4f8fae', '#9fd2e6'], ['#2a5a6a', '#4fb0c8', '#b8eef6'], ['#2a6a78', '#6ad8e8', '#e8fcff']];
const LAMP = [null, '#8a6a3a', '#c89a4a', '#f0c860', '#fff0b0'];
const RELIC = {
  bell: [{ x: .02, y: .02, w: .16, d: .16, h: .18, c: '#b88a3a' }, { x: .08, y: .08, w: .04, d: .04, h: .06, z: .18, c: '#8a6a2a' }],
  gauge: [{ x: .08, y: .06, w: .04, d: .04, h: .34, c: '#8a6a4a' }, { x: .06, y: .04, w: .08, d: .08, h: .03, z: .2, c: '#3aa8a8' }],
  bucket: [{ x: .02, y: .02, w: .16, d: .16, h: .14, c: '#9a6a40' }, { x: .02, y: .02, w: .16, d: .16, h: .02, z: .07, c: '#5a5a62' }],
  tile: [{ x: .01, y: .07, w: .18, d: .04, h: .18, c: '#3aa8a8' }, { x: .05, y: .065, w: .1, d: .01, h: .1, z: .04, c: '#f2ece0' }],
  lamp: [{ x: .03, y: .05, w: .14, d: .1, h: .06, c: '#c9a24a' }, { x: .08, y: .08, w: .04, d: .04, h: .06, z: .06, c: '#ffd25e' }],
  rope: [{ t: 'ell', x: .1, y: .1, z: 0, rx: 3.4, ry: 1.8, c: '#c8ae78' }, { t: 'ell', x: .1, y: .1, z: .06, rx: 2.6, ry: 1.4, c: '#a8925e' }],
  coin: [{ t: 'ell', x: .1, y: .1, z: .01, rx: 2.4, ry: 1.3, c: '#e0b44a' }, { t: 'ell', x: .1, y: .1, z: .02, rx: .8, ry: .5, c: '#5a4a2a', flat: 1 }],
  seal: [{ x: .05, y: .05, w: .1, d: .1, h: .14, c: '#c8483a' }, { x: .04, y: .04, w: .12, d: .12, h: .04, z: .14, c: '#9a3226' }],
  shell: [{ t: 'ell', x: .1, y: .1, z: .04, rx: 2.6, ry: 2, c: '#efe2c4' }, { t: 'ell', x: .09, y: .09, z: .08, rx: 1.2, ry: 1, c: '#c8b48a' }],
  map: [{ x: .02, y: .08, w: .16, d: .04, h: .04, c: '#a07a4a' }, { x: .04, y: .08, w: .12, d: .04, h: .02, z: .04, c: '#3aa8a8' }],
  flute: [{ x: .0, y: .09, w: .2, d: .03, h: .03, c: '#9cb05a' }, { x: .06, y: .09, w: .02, d: .03, h: .01, z: .03, c: '#2a2a22' }],
  stone: [{ t: 'ell', x: .1, y: .1, z: .03, rx: 2.4, ry: 1.8, c: '#7a7a84' }, { t: 'ell', x: .08, y: .08, z: .05, rx: 1, ry: .7, c: '#9a9aa6' }],
};
const SLOTS = [];
for (const z of [.26, .78, 1.3]) for (const x of [.14, .58, 1.02, 1.46]) SLOTS.push([x, z]);

function shelfParts(relics) {
  const out = [{ t: 'ell', x: 1, y: .3, z: 0, rx: 26, ry: 8, c: S.st2, flat: 1, o: -9 },
    { x: .06, y: .1, w: 1.88, d: .4, h: .2, c: S.wdD, o: 0 },
    { x: .06, y: .1, w: .08, d: .4, h: 1.82, c: S.wd, o: .1 }, { x: 1.86, y: .1, w: .08, d: .4, h: 1.82, c: S.wd, o: 1.95 },
    { x: .06, y: .1, w: 1.88, d: .04, h: 1.82, c: S.wdD, o: .05 }];
  for (const z of [.24, .76, 1.28]) out.push({ x: .14, y: .14, w: 1.72, d: .34, h: .02, z, c: S.wdL, o: .3 + z });
  out.push({ x: .02, y: .08, w: 1.96, d: .44, h: .1, z: 1.82, c: S.wdD, o: 2 }, { x: .04, y: .1, w: 1.92, d: .4, h: .03, z: 1.92, c: S.gold, o: 2.1 });
  (relics || []).slice(0, 12).forEach((k, i) => {
    const [x, z] = SLOTS[i], parts = RELIC[k] || RELIC.stone;
    parts.forEach((p, j) => out.push({ ...p, x: x + p.x, y: .22 + p.y, z: z + .02 + (p.z || 0), o: .5 + z + i * .01 + j * .001 }));
  });
  return out;
}

function wellParts(stage) {
  const s = Math.max(0, Math.min(4, stage | 0)), [deep, mid, hi] = WATER[s], lamp = LAMP[s];
  const out = [{ t: 'ell', x: 1, y: 1, z: 0, rx: 26, ry: 13, c: S.st4 }, { x: .36, y: .36, w: 1.28, d: 1.28, h: .5, c: S.st },
    { t: 'ell', x: 1, y: 1, z: .5, rx: 22, ry: 11, c: S.st3 }, { t: 'ell', x: 1, y: 1, z: .52, rx: 16, ry: 8, c: '#1e1a16', flat: 1 },
    { t: 'ell', x: 1, y: 1, z: .53, rx: 6 + s * 2.4, ry: 3 + s * 1.2, c: deep, flat: 1 }];
  if (s) out.push({ t: 'ell', x: .96, y: .98, z: .54, rx: 3 + s * 1.6, ry: 1.4 + s * .6, c: mid, flat: 1 });
  if (hi) out.push({ t: 'ell', x: .88, y: .92, z: .55, rx: 1.4 + s * .5, ry: .7, c: hi, flat: 1 });
  out.push({ x: .06, y: .92, w: .12, d: .12, h: 1.5, z: .5, c: S.wdD, o: 3 }, { x: 1.76, y: .92, w: .12, d: .12, h: 1.5, z: .5, c: S.wdD, o: 3.4 },
    { x: .02, y: .95, w: 1.9, d: .06, h: .08, z: 1.5, c: S.wd, o: 3.5 },
    { x: .98, y: .96, w: .02, d: .02, h: .5, z: 1.0, c: S.rope, o: 3.1 }, { x: .9, y: .9, w: .2, d: .16, h: .16, z: .86, c: S.wdL, o: 3.2 }, { x: .9, y: .9, w: .2, d: .16, h: .02, z: 1.02, c: S.wd, o: 3.21 });
  out.push({ x: 1.74, y: .88, w: .16, d: .2, h: .04, z: 1.58, c: S.wdD, o: 3.6 }, { x: 1.76, y: .92, w: .12, d: .12, h: .22, z: 1.62, c: lamp || '#4a3e30', o: 3.61 },
    { x: 1.74, y: .9, w: .16, d: .16, h: .04, z: 1.84, c: S.wdD, o: 3.62 });
  if (s >= 3) out.push({ x: 1.79, y: .95, w: .06, d: .06, h: .1, z: 1.68, c: '#ffffff', o: 3.615 });
  for (let i = 0; i < s; i++) out.push({ x: .42 + i * .3, y: 1.62, w: .1, d: .04, h: .04, z: .42, c: S.teal });
  return out;
}

export const WELL_YARD = {
  y_well_relic: { name: '우물 유물 진열장', W: 2, D: 1, top: 0, parts: shelfParts([]), wellParts: w => shelfParts(w?.relics), glow: w => (w?.relics || []).length >= 12, glowC: [110, 230, 220] },
  y_my_well: { name: '내 마당 우물', W: 2, D: 2, top: 0, parts: wellParts(0), wellParts: w => wellParts(w?.stage), glow: w => (w?.stage || 0) >= 3, glowC: [120, 220, 240] },
};
