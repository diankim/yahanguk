import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, gait, FRAMES, lip, bench4 } from './horse2.js';

function leg(g, x, y, [sx, lift], z, P, long) {
  const c0 = P.leg[z > 0 ? 0 : 1], c1 = P.leg[z > 0 ? 1 : 2];
  if (!long) {
    const L = 17, a = [x + sx * 0.6 - 1, y + L * 0.5 - lift * 0.6], f = [x + sx * 0.9, y + L - lift * 1.4];
    line(g, [[x, y], a, f], c0, z); line(g, [[x + 1, y], [a[0] + 1, a[1]], [f[0] + 1, f[1]]], c1, z);
    const fx = Math.round(f[0]), fy = Math.round(f[1]) + 1;
    fillShaded(g, [[fx - 2, fy - 1], [fx + 5, fy - 1], [fx + 6, fy + 1], [fx - 2, fy + 1]], z + 0.01, [P.leg[0], P.leg[0], P.leg[1], P.leg[2]]);
    return;
  }
  const L = 22, u = Math.min(1, lift / 3);
  const F = [x + sx * 0.9 + u * 1.5, y + L - u * 7];
  const J = [(x + F[0]) / 2 - 1.5 - u * 4, y + L * 0.5 - u * 5];
  fillShaded(g, [[x - 2, y - 2], [x + 3, y - 2], [J[0] + 1, J[1] - 3], [J[0] - 1, J[1] - 3]], z, P.thigh);
  line(g, [[x, y], J], c0, z); line(g, [J, F], c0, z);
  put(g, J[0], J[1], c1, z + 0.01); put(g, J[0] - 1, J[1], c1, z + 0.01);
  const fx = Math.round(F[0]), fy = Math.round(F[1]);
  if (u > 0.3) { line(g, [[fx, fy], [fx + 2, fy + 3]], c1, z + 0.01); line(g, [[fx, fy], [fx, fy + 3]], c1, z + 0.01); line(g, [[fx, fy], [fx - 1, fy + 2]], c1, z + 0.01); }
  else { line(g, [[fx, fy + 1], [fx + 5, fy + 1]], c1, z + 0.01); line(g, [[fx, fy + 1], [fx + 3, fy]], c0, z + 0.01); line(g, [[fx, fy + 1], [fx - 3, fy + 1]], c1, z + 0.01); }
}

export function bird(frame = 0, P, o = {}) {
  const goose = o.kind === 'goose';
  const g = canvas(100, 80, 12), p = (frame % FRAMES) / FRAMES, sw = Math.sin(p * Math.PI * 2);
  const NT = [P.hi, P.base, P.sh, P.dk];
  const hip = goose ? [40, 41] : [42, 37];
  leg(g, hip[0] - 4, hip[1], gait(p, 0.5), -2, P, !goose);
  if (goose) { fillShaded(g, [[18, 24], [10 + sw * 0.4, 20], [8 + sw * 0.6, 24], [16, 30]], -1, NT); }
  else for (let i = 0; i < 5; i++) line(g, [[20, 25 + i], [13 + sw * 0.5, 30 + i * 1.6], [10 + sw * 0.8 - (i % 2), 36 + i * 1.4]], P.tail[i % 3], -1);
  const body = goose
    ? [[60, 21], [48, 19.5], [36, 19.5], [26, 21], [18, 24], [15, 29], [17, 35], [24, 40], [34, 43], [46, 43], [56, 41], [63, 37], [67, 31], [66, 25]]
    : [[60, 21], [48, 19.5], [36, 19.5], [26, 21], [19, 24], [16.5, 29], [19, 34], [26, 38], [36, 40], [48, 40], [57, 38], [63, 34], [66, 29], [65, 24]];
  fillShaded(g, body, 0, NT);
  const nk = goose ? [[62, 26], [67, 20], [70, 12], [71, 6], [74, 3]] : [[62, 26], [68, 18], [69, 10], [68, 3], [72, -3], [77, -4]];
  for (let i = 0; i < nk.length - 1; i++) {
    const [ax, ay] = nk[i], [bx, by] = nk[i + 1], n = Math.ceil(Math.hypot(bx - ax, by - ay)) * 2;
    for (let k = 0; k <= n; k++) { const t = k / n, x = ax + (bx - ax) * t, y = ay + (by - ay) * t, w = goose ? 3.2 - i * 0.3 : 2.4 - i * 0.25;
      for (let dx = -w; dx <= w; dx++) put(g, x + dx, y, dx < -w * 0.3 ? P.neck[0] : dx < w * 0.4 ? P.neck[1] : P.neck[2], 0.1); }
  }
  const hx = goose ? 75 : 77, hy = goose ? 2 : -4;
  fillShaded(g, [[hx - 4, hy], [hx - 1, hy - 3], [hx + 3, hy - 2.5], [hx + 5, hy], [hx + 4, hy + 2.5], [hx - 2, hy + 3]], 0.3, P.headT || [P.neck[0], P.neck[1], P.neck[1], P.neck[2]]);
  if (goose) { fillShaded(g, [[hx + 4, hy - 1], [hx + 11, hy + 1], [hx + 11, hy + 2.5], [hx + 4, hy + 2.5]], 0.35, P.beak); rect(g, hx + 3, hy - 3, 3, 2, P.beak[1], 0.36); }
  else { line(g, [[hx + 4, hy], [hx + 15, hy + 2]], P.beak[0], 0.35); line(g, [[hx + 4, hy + 1], [hx + 15, hy + 2]], P.beak[1], 0.35); rect(g, hx - 1, hy - 3, 3, 2, P.crown, 0.4); }
  put(g, hx + 1, hy, P.eye, 0.5); put(g, hx + 2, hy, P.eye, 0.5);
  if (o.neckband) for (let y = 4; y < 16; y++) put(g, 68 + (y > 10 ? 0 : -0.5), y, P.neckband, 0.15);
  const wing = goose
    ? [[26, 24], [44, 22.5], [58, 26], [56, 32], [44, 36], [30, 36], [20, 33]]
    : [[24, 24], [44, 22.5], [58, 26], [55, 31], [42, 35], [28, 35], [16, 34], [12, 36], [18, 30]];
  fillShaded(g, wing, 0.5, P.wing);
  for (let i = 0; i < 5; i++) line(g, [[30 + i * 6, 27 + (i % 2)], [26 + i * 6, 34]], P.wing[3], 0.51);
  if (!goose) { line(g, [[12, 36], [24, 34], [38, 35]], P.prim[0], 0.52); line(g, [[14, 35], [28, 33.5]], P.prim[1], 0.52); }
  leg(g, hip[0], hip[1] + 1, gait(p, 0), 2, P, !goose);
  let seats;
  if (o.seats === 4) seats = bench4(g, P);
  else {
    const n = o.seats || 2, xs = n === 3 ? [30, 42, 54] : [35, 47], C = P.cloth;
    fillShaded(g, [[xs[0] - 7, 21.5], [xs[n - 1] + 7, 20], [xs[n - 1] + 8, 27], [xs[0] - 8, 28]], 1.3, C);
    line(g, [[xs[0] - 8, 27], [xs[n - 1] + 8, 26]], P.gold, 1.31);
    seats = xs.map((x, i) => ({ x, y: 20.5 - i * 0.5, row: 0 }));
    for (const s of seats) fillShaded(g, [[s.x - 5, s.y + 1], [s.x + 5, s.y + 0.4], [s.x + 5, s.y - 1.6], [s.x - 5, s.y - 1]], 1.4, P.seatT || [C[0], C[1], C[2], C[3]]);
  }
  o.decor?.(g, P, frame, sw);
  outline(g);
  o.after?.(g, P, frame, sw);
  seats = seats.map(q => ({ ...q, y: q.y + g.oy }));
  lip(g, seats);
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(p * Math.PI * 4)) };
}
