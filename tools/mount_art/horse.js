import { canvas, blob, tube, rect, line, put, outline, OUT } from './paint.js';

export const HORSE_PAL = {
  body: ['#7a7290', '#534c68', '#3a3550', '#25213a'],
  far: ['#3e3953', '#2e2a40', '#231f33', '#1a1726'],
  muzzle: ['#8e86a6', '#6a6284', '#4d4664', '#332e48'],
  mane: ['#9c7ae0', '#6a50b0', '#43347c', '#271e4e'],
  hoof: ['#5a4c44', '#3a302a', '#261f1b'],
  cloth: { a: '#b23a40', b: '#86262e', c: '#5e1a22', g: '#f0c870', gd: '#b8893e' },
  seat: ['#e2685e', '#bc4646', '#922f36', '#64202a'],
  eye: '#140f18', shine: '#ffffff', bridle: '#e0b85a',
};

const SWING = [[3, -3], [1, -1], [-3, 3], [-1, 1]];

function leg(g, top, swing, ramp, hoof, z, thick) {
  const [x, y] = top, knee = [x + swing * 0.4, y + 11], foot = [x + swing, y + 22];
  tube(g, [[x, y, thick], [knee[0], knee[1], thick * 0.62], [foot[0], foot[1] - 2, thick * 0.55]], ramp, z, -0.05);
  rect(g, Math.round(foot[0] - 2), Math.round(foot[1] - 2), 5, 3, hoof[1], z + 0.1);
  put(g, foot[0] - 1, foot[1] - 2, hoof[0], z + 0.2);
  rect(g, Math.round(foot[0] - 2), Math.round(foot[1]), 5, 1, hoof[2], z + 0.1);
}

export function horse(frame = 0, P = HORSE_PAL) {
  const g = canvas(96, 64), f = frame % 4, [sf, sb] = SWING[f];
  const legC = (top, sw, ramp, z, th) => {
    const [x, y] = top, foot = [x + sw, y + 15];
    tube(g, [[x, y, th], [x + sw * 0.5, y + 8, th * 0.7], [foot[0], foot[1] - 2, th * 0.62]], ramp, z, -0.05);
    rect(g, Math.round(foot[0] - 2), Math.round(foot[1] - 2), 6, 3, P.hoof[1], z + 0.1);
    put(g, foot[0] - 1, foot[1] - 2, P.hoof[0], z + 0.2); put(g, foot[0], foot[1] - 2, P.hoof[0], z + 0.2);
    rect(g, Math.round(foot[0] - 2), Math.round(foot[1] + 1), 6, 1, P.hoof[2], z + 0.1);
  };
  legC([62, 40], -sf * 0.8, P.far, -2, 4.6);
  legC([26, 40], -sb * 0.8, P.far, -2, 5);
  for (let i = 0; i < 6; i++) blob(g, 13 - i * 1.4, 32 + i * 4.2, 5.6 - i * 0.35, 4.6, P.mane, -1, 0.1);
  for (let i = 0; i < 5; i++) line(g, [[12 - i, 30 + i * 3], [8 - i, 44 + i * 2], [6 - (i % 2), 56]], P.mane[2 + (i % 2)], -0.9);
  blob(g, 26, 35, 13, 11.5, P.body, 0);
  blob(g, 42, 36, 18, 11, P.body, 0.1);
  blob(g, 58, 34, 11, 11.5, P.body, 0.2);
  tube(g, [[60, 29, 9], [64, 20, 7.5]], P.body, 0.4);
  blob(g, 70, 15, 12, 9.5, P.body, 0.6);
  blob(g, 80, 20, 6.5, 5.2, P.muzzle, 0.8);
  tube(g, [[64, 8, 2.4], [62, 2, 1.2]], P.body, 0.7); tube(g, [[70, 7, 2.4], [70, 1, 1.2]], P.body, 0.7);
  put(g, 63, 5, P.muzzle[1], 0.75); put(g, 70, 4, P.muzzle[1], 0.75);
  legC([25, 45], sb, P.body, 2, 5);
  legC([59, 45], sf, P.body, 2, 4.6);
  for (let i = 0; i < 7; i++) blob(g, 63 - i * 1.6, 6 + i * 3.4, 4.4 - i * 0.2, 3.4, P.mane, 1.2, 0.15);
  blob(g, 69, 8, 4.2, 3, P.mane, 1.25, 0.2); blob(g, 73, 9, 3, 2.4, P.mane, 1.26, 0.2);
  rect(g, 72, 13, 3, 4, P.eye, 1.4); put(g, 72, 13, P.shine, 1.5); put(g, 73, 13, P.shine, 1.5); put(g, 74, 16, '#5a4e86', 1.5);
  put(g, 71, 12, P.body[3], 1.4); put(g, 75, 12, P.body[3], 1.4);
  blob(g, 77, 18, 2, 1.2, '#c56a8a,#c56a8a,#a8506e,#a8506e'.split(','), 1.35);
  put(g, 84, 19, P.eye, 1.4); put(g, 84, 20, P.muzzle[3], 1.4);
  line(g, [[81, 23], [83, 23]], P.muzzle[3], 1.4);
  line(g, [[66, 11], [76, 18], [82, 18]], P.bridle, 1.36); line(g, [[76, 18], [74, 24]], P.bridle, 1.36);
  line(g, [[74, 24], [62, 23], [54, 23]], '#9a7840', 1.36);
  const top = x => { for (let y = 0; y < g.h; y++) { const i = y * g.w + x; if (g.c[i] && g.z[i] >= 0 && g.z[i] < 1) return y; } return 99; };
  for (let x = 30; x <= 55; x++) {
    const t0 = top(x);
    for (let y = t0; y <= t0 + 10; y++) {
      const edge = x === 30 || x === 55 || y === t0 + 10, band = y === t0 + 8;
      const diam = Math.abs(((x - 30) % 6) - 3) + Math.abs(((y - t0) % 6) - 3) === 3;
      let col = edge ? P.cloth.g : band ? P.cloth.gd : diam ? P.cloth.gd : P.cloth.a;
      if (col === P.cloth.a && (x > 47 || y > t0 + 5)) col = P.cloth.b;
      if (col === P.cloth.a && y === t0) col = '#d0545a';
      put(g, x, y, col, 1);
    }
  }
  for (const x of [33, 43]) { put(g, x, top(x) + 11, P.cloth.g, 1.1); put(g, x, top(x) + 12, P.cloth.gd, 1.1); }
  blob(g, 35, 25, 7, 3, P.seat, 1.2); blob(g, 52, 24, 7, 3, P.seat, 1.2);
  line(g, [[30, 25], [30, 21]], P.cloth.gd, 1.25); line(g, [[56, 24], [56, 20]], P.cloth.gd, 1.25);
  outline(g);
  return { g, seats: [[35, 25], [52, 24]], bob: f % 2 };
}
