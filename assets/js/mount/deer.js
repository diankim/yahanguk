import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, limb, walk, lip, antlers, bench4 } from './horse2.js';

function hoofS(g, x, y, z, P) { rect(g, x - 1, y - 1, 3, 2, P.hoof[1], z); put(g, x - 1, y - 1, P.hoof[0], z + 0.01); rect(g, x - 1, y + 1, 4, 1, P.hoof[2], z); }
function fore(g, x, y, [sx, lift], z, T, P) {
  const k = [x + sx * 0.3, y + 9 - lift * 0.5], f = [x + sx, y + 16 - lift], h = [x + sx + 0.5, y + 18 - lift];
  limb(g, [[x, y, 5], [k[0], k[1], 3.4], [f[0], f[1], 2.2], [h[0], h[1], 2.6]], z, T);
  hoofS(g, Math.round(h[0]), Math.round(h[1] + 1), z + 0.05, P);
}
function hind(g, x, y, [sx, lift], z, T, P) {
  const k = [x - 3 + sx * 0.4, y + 8 - lift * 0.5], f = [x - 1 + sx, y + 16 - lift], h = [x - 0.5 + sx, y + 18 - lift];
  limb(g, [[x, y, 7], [k[0], k[1], 3.2], [f[0], f[1], 2.2], [h[0], h[1], 2.6]], z, T);
  hoofS(g, Math.round(h[0]), Math.round(h[1] + 1), z + 0.05, P);
}

export function deer(frame = 0, P, o = {}) {
  const g = canvas(92, 76, 12), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  fore(g, 54, 37, W.ff, -2, FT, P);
  hind(g, 21, 36, W.hf, -2, FT, P);
  const tail = [[15, 23], [11.5 + sw * 0.4, 24], [11 + sw * 0.6, 28], [14, 27]];
  fillShaded(g, tail, -0.5, [P.tailw, P.tailw, P.hi, P.base]);
  const torso = [[52, 21], [42, 23], [32, 23], [24, 21], [18, 21.5], [14, 24], [12.5, 29], [13.5, 33.5], [16.5, 37], [23, 39], [32, 38], [42, 38.5], [50, 39], [55, 37], [57.5, 32], [58, 26.5], [56, 22]];
  fillShaded(g, torso, 0, NT);
  const neck = [[51, 21.5], [56, 22], [58, 26.5], [60.5, 22], [62.5, 16], [65, 11], [66, 8], [63, 6.5], [60, 9], [56.5, 13.5], [53.5, 17.5]];
  fillShaded(g, neck, 0.1, NT, -0.05);
  const head = [[63, 7], [65.5, 4.8], [69, 4.2], [72.5, 6], [76, 8.4], [79, 10.4], [79.6, 12.6], [77.5, 13.8], [73, 13.6], [69, 12.6], [66, 11.6], [63.5, 9.6]];
  fillShaded(g, head, 0.3, NT, -0.1);
  const earF = [[64.5, 6], [60, 2.5], [60.5, 1.2], [63, 2], [66, 4.8]], earN = [[67, 4.8], [64.5, 0], [65.5, -1], [68.5, 2], [69, 4.4]];
  fillShaded(g, earF, 0.25, FT); fillShaded(g, earN, 0.5, NT, -0.1); line(g, [[66.5, 0.5], [68, 3]], P.tailw, 0.51);
  if (o.ears === 'antler') antlers(g, P, frame);
  for (const [x, y] of [[78, 11], [79, 11], [79, 12], [78, 12]]) put(g, x, y, P.nose || P.ln, 0.5);
  line(g, [[74, 13], [77, 13]], P.dk, 0.5);
  line(g, [[70, 7], [72, 7]], P.ln, 0.55); put(g, 71, 8, P.dk, 0.55); put(g, 69, 6, P.dk, 0.55);
  for (const [x, y] of [[73, 12], [74, 12], [75, 12], [76, 12], [72, 11], [77, 13]]) put(g, x, y, P.tailw, 0.45);
  line(g, [[61, 13], [59, 18], [58, 23]], P.tailw, 0.2); line(g, [[62, 13], [60, 18]], P.tailw, 0.2);
  line(g, [[20, 37], [48, 37.5]], P.tailw, 0.2); line(g, [[24, 38], [46, 38]], P.tailw, 0.2);
  line(g, [[52, 24], [55, 29], [55, 34]], P.sh, 0.2); line(g, [[53, 24], [55, 28]], P.hi, 0.21);
  line(g, [[19, 23], [22, 28], [22, 34]], P.sh, 0.2); line(g, [[18, 25], [20, 29]], P.hi, 0.21);
  if (o.spots) for (const [x, y] of [[28, 25], [34, 24], [40, 25.5], [46, 24], [31, 28], [37, 27.5], [43, 28], [25, 27]]) put(g, x, y, P.spot, 0.25);
  fore(g, 52, 38, W.fn, 2, NT, P);
  hind(g, 19, 37, W.hn, 2, NT, P);
  line(g, [[66, 6], [72, 11], [79, 12]], P.leather, 1.1); line(g, [[72, 11], [71, 13]], P.leather, 1.1); put(g, 72, 11, P.gold, 1.2);
  line(g, [[78, 12], [68, 16], [60, 22], [52, 23]], P.leatherd, 1.15);
  let seats;
  if (o.seat4) seats = bench4(g, P);
  else {
    fillShaded(g, [[27, 22.5], [51, 20.8], [52.5, 31], [26, 32]], 1.3, [P.clothh, P.cloth, P.cloth, P.clothd]);
    line(g, [[26, 30], [52.5, 29]], P.gold, 1.31); line(g, [[26, 31], [52.5, 30]], P.goldd, 1.31);
    for (let x = 30; x < 51; x += 5) { put(g, x, 26, P.gold, 1.32); put(g, x + 1, 25, P.gold, 1.32); put(g, x - 1, 25, P.gold, 1.32); }
    for (const x of [30, 38, 46]) { line(g, [[x, 32], [x, 33]], P.gold, 1.32); put(g, x, 34, P.goldd, 1.32); }
    fillShaded(g, [[29, 21], [36, 22], [44, 21.5], [50, 19.8], [51, 17.5], [49, 18.8], [44, 20], [36, 20.5], [30, 19], [28, 18]], 1.4, [P.seath, P.seat, P.seat, P.leatherd]);
    line(g, [[35, 22], [35, 33]], P.leatherd, 1.42); line(g, [[47, 21], [47, 32]], P.leatherd, 1.42);
    seats = [{ x: 35, y: 20, row: 0 }, { x: 47, y: 19, row: 0 }];
  }
  o.decor?.(g, P, frame, sw);
  outline(g);
  seats = seats.map(q => ({ ...q, y: q.y + g.oy }));
  lip(g, seats);
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4)) };
}
