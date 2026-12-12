import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, walk, foreleg, hindleg, lip } from './horse2.js';

export const PAL_MULE = {
  hi: '#b3a490', base: '#86776a', sh: '#62574d', dk: '#443b34', ln: '#221c18',
  fhi: '#7f7264', fbase: '#5e544a', fsh: '#4a4139', fdk: '#332c26',
  mane: ['#5a4c40', '#3e342c', '#2a231e', '#1c1714'],
  hoof: ['#5a4e44', '#3a322b', '#241f1b'],
  pale: '#d4c6b0', paled: '#b5a690', stripe: '#4a4038',
  wood: '#a27448', woodd: '#6e4a2c', woodh: '#c89664',
  sack: ['#c9b48a', '#a8935f', '#7e6c42', '#5a4c2e'], rope: '#e0cf9c',
  cloth: ['#5c8fae', '#3e6d8c', '#2c5470', '#1e3c52'], gold: '#e8bf62',
};

const D = (pts, dx = 0, dy = 2) => pts.map(([x, y]) => [x + dx, y + dy]);

export function mule(frame = 0, P = PAL_MULE, o = {}) {
  const g = canvas(82, 70, 6), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  foreleg(g, 51, 40, W.ff, -2, FT, P);
  hindleg(g, 21, 40, W.hf, -2, FT, P);
  if (o.tail === 'long') for (let i = 0; i < 6; i++) line(g, D([[13, 23 + i], [9 - i * 0.4 + sw * 0.6, 31 + i * 2], [7 - (i % 3) + sw * 1.6, 41 + i * 2], [8 - (i % 2) * 2 + sw * 2.6, 50 + (i % 3)]]), P.mane[[1, 2, 1, 3, 2, 1][i]], -1);
  else if (o.tail === 'goat') { fillShaded(g, D([[13, 22], [9 + sw * 0.5, 19], [8 + sw * 0.8, 21], [12, 26]]), -1, [P.hi, P.base, P.sh, P.dk]); }
  else { line(g, D([[13, 25], [10 + sw * 0.5, 32], [8 + sw * 1.2, 40], [7 + sw * 2, 46]]), P.dk, -1);
  for (let i = 0; i < 4; i++) line(g, D([[7 + sw * 2, 45], [5 + i + sw * 2.4, 51 + (i % 2)]]), P.mane[i % 3], -0.9); }
  const body = D([[46, 20], [38, 22.5], [29, 22.5], [22, 20.5], [16, 21.5], [12.5, 25], [11, 31], [12.5, 36], [16.5, 39.5], [24, 41.5], [34, 42], [44, 41.5], [50, 40], [53.5, 36.5], [55.5, 31], [57.5, 26], [60.5, 22.5], [63.5, 22], [67, 25.5], [70.5, 27.5], [74, 27], [76.5, 23.5], [76, 18.5], [73, 12.5], [68, 7.5], [63.5, 7], [58, 10], [53, 14], [49, 17.5]]);
  fillShaded(g, body, 0, NT);
  const head = D([[63.5, 7], [68, 7.5], [73, 12.5], [76, 18.5], [76.5, 23.5], [74, 27], [70.5, 27.5], [67, 25.5], [63.5, 22], [61.5, 16]]);
  fillShaded(g, head, 0.3, NT, -0.1);
  for (const [x, y] of D([[72, 22], [73, 22], [74, 22], [71, 23], [72, 23], [73, 23], [74, 23], [75, 23], [71, 24], [72, 24], [73, 24], [74, 24], [75, 24], [72, 25], [73, 25], [74, 25], [70, 26], [71, 26]])) put(g, x, y, P.pale, 0.35);
  for (const [x, y] of D([[74, 25], [75, 25], [73, 26]])) put(g, x, y, P.paled, 0.36);
  for (const [x, y] of D([[30, 41], [36, 41], [42, 40], [25, 40], [33, 40], [39, 40]])) put(g, x, y, P.paled, 0.2);
  put(g, 75, 20 + 2, P.ln, 0.5); put(g, 75, 21 + 2, P.dk, 0.5);
  line(g, D([[67, 13], [69, 13]]), P.ln, 0.5); put(g, 68, 14 + 2, P.dk, 0.5); line(g, D([[66, 12], [67, 12]]), P.dk, 0.5);
  line(g, D([[64, 17], [66, 21], [69, 24]]), P.dk, 0.4);
  if (o.ears === 'pony') {
    fillShaded(g, D([[61.5, 8], [60.5, 3], [62.5, 4], [64, 8]]), -0.2, FT); fillShaded(g, D([[65, 7.5], [65, 2], [67, 3.5], [67.5, 7.5]]), 0.45, NT, -0.15);
  } else if (o.ears === 'goat') {
    fillShaded(g, D([[62, 10], [57, 11], [56, 13], [61, 12.5]]), 0.25, FT);
    const hn = D([[64, 8], [62, 2], [58, -2], [54, -2], [52, 1], [55, 0], [58, 1], [61, 5], [62, 9]]);
    fillShaded(g, hn, 0.5, P.horn); fillShaded(g, D([[66.5, 8], [65, 2], [62, -1], [60, 0], [63, 3], [64.5, 8.5]]), 0.48, [P.horn[1], P.horn[2], P.horn[2], P.horn[3]]);
    for (const [x, y] of D([[60, 1], [57, -1], [55, -1]])) put(g, x, y, P.horn[2], 0.51);
    for (let i = 0; i < 5; i++) line(g, D([[72 + i * 0.6, 26], [71 + i * 0.5 + Math.round(sw * 0.5), 31 + (i % 2)]]), P.beard[i % 3], 0.6);
  } else {
    const earF = D([[60.5, 9], [57, 1], [58.5, -1], [61, 2], [63.5, 8]]), earN = D([[64, 8], [63.5, 0], [65, -1.5], [67, 1], [66.5, 7.5]]);
    fillShaded(g, earF, -0.2, FT); fillShaded(g, earN, 0.45, NT, -0.15);
    line(g, D([[65, 1], [65.5, 6]]), P.paled, 0.46);
  }
  if (o.mane === 'long') { for (let i = 0; i < 9; i++) { const t = i / 8, x = 64 - t * 14, y = 7 + t * 12; line(g, D([[x + 1, y - 1], [x - 3, y + 3 + (i % 2)], [x - 4 - (i % 3) + Math.round(sw * 0.8 * ((i + 1) % 2)), y + 7 + (i % 2)]]), P.mane[[0, 1, 2, 1, 0, 2, 1, 3, 2][i]], 1); } line(g, D([[66, 6], [69, 9], [70, 12]]), P.mane[1], 1.01); }
  else if (o.mane === 'shag') { for (let i = 0; i < 10; i++) { const x = 18 + i * 3.4, y = 20 + (i % 3); line(g, D([[x, y + 8], [x - 1 + Math.round(sw * 0.4), y + 15 + (i % 2)]]), P.mane[i % 3], 0.7); } }
  else if (o.mane !== 'none') for (let i = 0; i < 8; i++) { const t = i / 7, x = 63 - t * 13, y = 7 - 0 + t * 12; line(g, D([[x, y + 1], [x - 1, y - 2]]), P.mane[i % 2], 1); put(g, ...D([[x - 1, y - 2]])[0], P.mane[3], 1.01); }
  if (o.stripe !== false) line(g, D([[48, 19], [40, 21], [30, 21], [20, 20]]), P.stripe, 0.15);
  line(g, D([[50, 23], [53, 28], [54, 34]]), P.sh, 0.2); line(g, D([[51, 24], [53, 29]]), P.hi, 0.21);
  line(g, D([[18, 23], [22, 29], [22, 36]]), P.sh, 0.2);
  foreleg(g, 49, 41, W.fn, 2, NT, P);
  hindleg(g, 19, 41, W.hn, 2, NT, P);
  let seats;
  if (o.bare) seats = [];
  else if (o.two) seats = two(g, P);
  else {
  line(g, D([[65, 9], [72, 15], [75, 18]]), P.woodd, 1.1); line(g, D([[72, 15], [71, 24], [74, 25]]), P.woodd, 1.1); put(g, ...D([[72, 15]])[0], P.gold, 1.2);
  line(g, D([[74, 21], [66, 26], [56, 26]]), P.rope, 1.15);
  const pad = D([[26, 21.5], [44, 20], [46, 29], [25, 30]]);
  fillShaded(g, pad, 1.3, P.cloth);
  line(g, D([[25, 29], [46, 28]]), P.cloth[3], 1.31);
  for (let x = 27; x < 45; x += 3) put(g, ...D([[x, 25]])[0], P.cloth[0], 1.32);
  const sackR = D([[38, 24], [45, 23], [47, 30], [45, 35], [38, 35], [36, 30]]);
  fillShaded(g, sackR, 1.6, P.sack);
  line(g, D([[37, 27], [46, 26]]), P.rope, 1.61); line(g, D([[41, 35], [42, 37]]), P.sack[2], 1.61);
  const sackL = D([[22, 25], [29, 24], [30, 31], [28, 35], [22, 35], [20, 30]]);
  fillShaded(g, sackL, 1.55, P.sack);
  line(g, D([[21, 28], [30, 27]]), P.rope, 1.56);
  line(g, D([[29, 19], [31, 23]]), P.woodd, 1.7); line(g, D([[40, 18], [38, 23]]), P.woodd, 1.7);
  const cush = D([[28, 18], [34, 19.5], [40, 18], [41, 16], [38, 17], [34, 17.5], [30, 16.5], [28, 15.5]]);
  fillShaded(g, cush, 1.8, [P.woodh, P.wood, P.wood, P.woodd]);
  put(g, ...D([[28, 14]])[0], P.woodh, 1.81); put(g, ...D([[41, 15]])[0], P.woodh, 1.81);
  line(g, D([[33, 22], [33, 32]]), P.woodd, 1.42); rect(g, 31, 34, 4, 2, P.gold, 1.43);
  line(g, D([[22, 21], [17, 28]]), P.woodd, 1.2);
    seats = [{ x: 34, y: 19, row: 0 }];
  }
  o.decor?.(g, P, frame, sw);
  outline(g);
  seats = seats.map(q => ({ ...q, y: q.y + g.oy }));
  lip(g, seats, 1.7);
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4)) };
}

function two(g, P) {
  line(g, D([[65, 9], [72, 15], [75, 18]]), P.woodd, 1.1); line(g, D([[72, 15], [71, 24], [74, 25]]), P.woodd, 1.1); put(g, ...D([[72, 15]])[0], P.gold, 1.2);
  line(g, D([[74, 21], [66, 26], [56, 26]]), P.rope, 1.15);
  fillShaded(g, D([[22, 21], [48, 19.5], [50, 30], [21, 31]]), 1.3, P.cloth);
  line(g, D([[21, 30], [50, 29]]), P.cloth[3], 1.31); line(g, D([[21, 29], [50, 28]]), P.gold, 1.31);
  for (let x = 24; x < 48; x += 4) { put(g, ...D([[x, 24]])[0], P.cloth[0], 1.32); put(g, ...D([[x + 1, 25]])[0], P.cloth[0], 1.32); }
  fillShaded(g, D([[24, 18], [36, 19.6], [46, 18], [47, 15.5], [44, 16.8], [36, 17.4], [27, 16.5], [24, 15]]), 1.8, [P.woodh, P.wood, P.wood, P.woodd]);
  line(g, D([[30, 21], [30, 32]]), P.woodd, 1.42); line(g, D([[42, 20], [42, 31]]), P.woodd, 1.42);
  return [{ x: 30, y: 19, row: 0 }, { x: 42, y: 18, row: 0 }];
}
