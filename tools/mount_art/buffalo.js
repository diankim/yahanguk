import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, limb, hoof, walk, lip } from './horse2.js';

export const PAL_BUF = {
  hi: '#8d929e', base: '#5f6472', sh: '#454a58', dk: '#2f3341', ln: '#16181f',
  fhi: '#5c606c', fbase: '#454955', fsh: '#363a45', fdk: '#262933',
  hoof: ['#4a4440', '#2e2a27', '#1c1a18'],
  horn: ['#e6dcc4', '#bfb399', '#8f8670', '#5e5848'],
  muzzle: '#7b7e88', muzzled: '#5a5d66', mud: '#6e5c46',
  reed: ['#e4cf8e', '#c4a95e', '#94783c', '#634e24'], reedh: '#f2e2aa',
  rope: '#8a5a32', roped: '#5c3a1e', red: '#b03a32', gold: '#e8bf62', tuft: ['#efe2b6', '#d2c08a', '#a69260'],
};

function leg(g, x, y, [sx, lift], z, T, P, back) {
  const k = back ? [x - 2 + sx * 0.4, y + 7 - lift * 0.5] : [x + sx * 0.3, y + 7 - lift * 0.5];
  const f = [x + sx, y + 12 - lift], h = [x + sx + 0.5, y + 14 - lift];
  limb(g, [[x, y, back ? 10 : 8.5], [k[0], k[1], 6], [f[0], f[1], 4.6], [h[0], h[1], 5]], z, T);
  hoof(g, Math.round(h[0]), Math.round(h[1] + 1), z + 0.05, P);
  rect(g, Math.round(h[0]) - 2, Math.round(h[1] + 1), 6, 1, P.hoof[2], z + 0.06);
}

export function buffalo(frame = 0, P = PAL_BUF) {
  const g = canvas(114, 62), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  const stride = ([a, b]) => [a * 0.8, b * 0.8];
  leg(g, 80, 40, stride(W.ff), -2, FT, P, false);
  leg(g, 26, 40, stride(W.hf), -2, FT, P, true);
  line(g, [[15, 24], [12 + sw * 0.5, 31], [11 + sw * 1.2, 39], [11 + sw * 2, 44]], P.dk, -1);
  for (let i = 0; i < 4; i++) line(g, [[11 + sw * 2, 43], [9 + i + sw * 2.3, 48 + (i % 2)]], P.mane ? P.mane[0] : P.ln, -0.9);
  const horns2 = [[90, 18], [86, 14], [83, 10], [82, 6], [84, 7], [86, 11], [90, 14], [93, 17]];
  fillShaded(g, horns2, -0.5, [P.horn[1], P.horn[2], P.horn[2], P.horn[3]]);
  const body = [[76, 13], [66, 15.5], [52, 17], [38, 17], [26, 16], [19, 18], [14.5, 23], [13, 30], [14.5, 36], [19, 40.5], [28, 43], [42, 44], [58, 44], [72, 44], [82, 43], [88, 40], [91, 35], [94, 31], [98, 30], [103, 33], [107, 36], [108.5, 33], [107, 28], [104, 23], [100, 19], [94, 16.5], [88, 15], [82, 13]];
  fillShaded(g, body, 0, NT);
  const head = [[94, 16.5], [100, 19], [104, 23], [107, 28], [108.5, 33], [107, 36], [103, 37], [99, 35], [96, 31], [93, 25], [92, 19]];
  fillShaded(g, head, 0.3, NT, -0.12);
  for (let y = 30; y <= 36; y++) for (let x = 102; x <= 108; x++) { const i = y * g.w + x; if (g.c[i] && g.z[i] >= 0.3) put(g, x, y, y > 33 ? P.muzzled : P.muzzle, 0.35); }
  put(g, 106, 31, P.ln, 0.5); put(g, 107, 32, P.ln, 0.5); line(g, [[103, 35], [106, 35]], P.ln, 0.5);
  line(g, [[98, 23], [100, 23]], P.ln, 0.5); put(g, 99, 24, P.dk, 0.5); put(g, 97, 22, P.dk, 0.5);
  const ear = [[91, 21], [86, 22], [84, 24], [88, 25], [92, 24]];
  fillShaded(g, ear, 0.45, NT, -0.1);
  const horn = [[92, 19], [91, 15], [88, 11.5], [86, 8], [86, 4.5], [88, 3], [88.5, 6.5], [90.5, 10], [94, 13.5], [96, 16.5], [95, 19]];
  fillShaded(g, horn, 0.5, P.horn);
  line(g, [[87, 5], [88, 8], [90, 11]], P.horn[0], 0.51); line(g, [[92, 17], [90, 13]], P.horn[3], 0.51);
  for (const [x, y] of [[88, 9], [90, 12], [92, 14.5]]) { put(g, x - 1, y, P.horn[2], 0.52); put(g, x, y, P.horn[2], 0.52); }
  line(g, [[92, 22], [96, 28], [99, 33]], P.dk, 0.4);
  for (let i = 0; i < 6; i++) { const x = 30 + i * 9; line(g, [[x, 41], [x + 2, 43]], P.mud, 0.3); }
  line(g, [[78, 20], [82, 28], [83, 36]], P.sh, 0.2); line(g, [[79, 21], [82, 27]], P.hi, 0.21);
  line(g, [[22, 20], [27, 27], [28, 35]], P.sh, 0.2); line(g, [[21, 22], [25, 27]], P.hi, 0.21);
  line(g, [[36, 39], [70, 40]], P.dk, 0.2);
  leg(g, 76, 41, stride(W.fn), 2, NT, P, false);
  leg(g, 23, 41, stride(W.hn), 2, NT, P, true);
  const mat = [[26, 17], [77, 14], [80, 30], [24, 33]];
  fillShaded(g, mat, 1.3, P.reed);
  for (let x = 27; x < 79; x += 2) line(g, [[x, 16 - (x - 26) * 0.06], [x + (x % 4 ? 0.5 : -0.5), 31 - (x - 26) * 0.04]], (x % 4) ? P.reed[2] : P.reedh, 1.31);
  for (let y = 20; y < 31; y += 4) line(g, [[26, y + 1], [79, y - 2]], P.reed[3], 1.32);
  for (let x = 25; x < 80; x += 3) line(g, [[x, 32 - (x - 24) * 0.05], [x + (x % 2), 35 - (x - 24) * 0.05]], P.tuft[x % 3], 1.33);
  line(g, [[24, 33], [80, 30]], P.red, 1.34);
  const seats = [{ x: 37, y: 16, row: 0 }, { x: 51, y: 15.5, row: 0 }, { x: 65, y: 14.5, row: 0 }];
  for (const s of seats) {
    const cush = [[s.x - 5, s.y + 1], [s.x + 5, s.y + 0.5], [s.x + 5, s.y - 1.5], [s.x - 5, s.y - 1]];
    fillShaded(g, cush, 1.5, [P.reedh, P.reed[0], P.reed[1], P.reed[2]]);
    put(g, s.x - 5, s.y - 2, P.reed[1], 1.51); put(g, s.x + 5, s.y - 2.5, P.reed[1], 1.51);
  }
  line(g, [[44, 15], [45, 38]], P.rope, 1.6); line(g, [[45, 15], [46, 38]], P.roped, 1.6);
  line(g, [[58, 14], [59, 38]], P.rope, 1.6); line(g, [[59, 14], [60, 38]], P.roped, 1.6);
  line(g, [[96, 18], [96, 36], [90, 38]], P.rope, 1.2); put(g, 96, 30, P.gold, 1.25); put(g, 95, 31, P.gold, 1.25);
  line(g, [[104, 30], [96, 34], [82, 32], [77, 26]], P.roped, 1.15);
  for (let i = 0; i < 3; i++) put(g, 88 + i, 38 + (i % 2), P.red, 1.21);
  outline(g);
  lip(g, seats, 1.5);
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4)) };
}
