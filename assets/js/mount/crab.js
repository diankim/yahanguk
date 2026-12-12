import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, limb, lip, FRAMES } from './horse2.js';

const GROUND = 55;

function step(p, off) {
  const t = ((p + off) % 1 + 1) % 1;
  if (t < 0.5) return [2 - 4 * (t / 0.5), 0];
  const u = (t - 0.5) / 0.5;
  return [-2 + 4 * u, 3 * Math.sin(Math.PI * u)];
}
function leg(g, x, y, dir, reach, [sx, lift], z, T, P) {
  const kx = x + dir * reach * 0.55 + sx * 0.4, ky = y - 4 - lift * 0.4;
  const tx = x + dir * reach + sx, ty = GROUND - lift;
  limb(g, [[x, y, 3.6], [kx, ky, 3.2]], z, T);
  limb(g, [[kx, ky, 3.2], [tx - dir * 1.5, ty - 3, 2.4], [tx, ty, 1.4]], z + 0.01, T);
  put(g, kx, ky, P.joint, z + 0.02);
  put(g, tx, ty, P.tip, z + 0.03);
}
function claw(g, x, y, open, z, P, k, S = P.claw) {
  limb(g, [[x, y, 5 * k], [x + 6 * k, y - 3 * k, 4.4 * k], [x + 10 * k, y - 7 * k, 4.6 * k]], z, S);
  const cx = x + 13 * k, cy = y - 9 * k;
  fillShaded(g, [[cx - 5 * k, cy - 2 * k], [cx - 1 * k, cy - 6 * k], [cx + 5 * k, cy - 6 * k], [cx + 8 * k, cy - 3 * k], [cx + 8 * k, cy + 2 * k], [cx + 3 * k, cy + 5 * k], [cx - 3 * k, cy + 4 * k]], z + 0.02, S);
  fillShaded(g, [[cx + 5 * k, cy - 6 * k], [cx + 11 * k, cy - 8 * k - open], [cx + 15 * k, cy - 6 * k - open], [cx + 13 * k, cy - 4 * k - open * 0.5], [cx + 7 * k, cy - 2 * k]], z + 0.03, S);
  fillShaded(g, [[cx + 7 * k, cy + 0 * k], [cx + 13 * k, cy + 0 * k + open * 0.4], [cx + 12 * k, cy + 3 * k + open * 0.4], [cx + 5 * k, cy + 3 * k]], z + 0.03, S);
  for (const [dx, dy, c] of [[-2, -2, 0], [1, -4, 1], [3, -1, 0], [-1, 2, 1], [5, -3, 0], [10, -6, 1]]) put(g, cx + dx * k, cy + dy * k, P.crust[c], z + 0.04);
}

export function crab(frame = 0, P, o = {}) {
  const g = canvas(116, 72, 10), p = (frame % FRAMES) / FRAMES, sw = Math.sin(p * Math.PI * 2), cw = Math.sin(p * Math.PI * 2 + 1);
  const BT = P.body, LT = P.leg, LF = P.legf;
  for (const [x, dir, reach, off] of [[56, 1, 12, 0.25], [64, 1, 15, 0.75], [44, -1, 12, 0.5], [36, -1, 15, 0]]) leg(g, x, 40, dir, reach, step(p, off), -2, LF, P);
  const body = [[56, 34], [70, 30], [82, 30], [90, 33], [94, 38], [92, 44], [84, 47], [70, 47], [58, 45], [54, 40]];
  fillShaded(g, body, 0, BT);
  for (const x of [72, 78, 84]) line(g, [[x, 32], [x - 1, 45]], BT[2], 0.01);
  line(g, [[60, 44], [90, 43]], BT[3], 0.02);
  const sa = Math.round(sw);
  for (const [bx, h, z] of [[86, 9, -0.2], [90, 8, 0.3]]) {
    line(g, [[bx, 32], [bx + 1, 32 - h * 0.5], [bx + 1 + sa * 0.3, 32 - h]], P.stalk, z);
    rect(g, Math.round(bx + sa * 0.3), 32 - h - 2, 3, 3, P.eye, z + 0.01); put(g, bx + 1 + sa * 0.3, 32 - h - 2, '#ffffff', z + 0.02);
  }
  line(g, [[91, 31], [97, 22 + sa], [103, 16 + sa * 2], [109, 13 + sa * 2]], P.feeler, 0.35);
  line(g, [[93, 33], [101, 26 - sa], [108, 23 - sa], [112, 24 - sa]], P.feeler, 0.35);
  claw(g, 82, 34, Math.round(cw + 1), -0.5, P, 0.72, P.clawf);
  const shell = [[10, 38], [9, 30], [12, 22], [18, 15], [27, 10], [38, 7], [50, 7.5], [60, 10], [67, 15], [71, 22], [72, 30], [70, 38], [66, 44], [56, 48], [40, 49], [24, 48], [14, 44]];
  fillShaded(g, shell, 1, P.coral);
  const spiral = [[30, 30], [33, 26], [38, 25], [42, 28], [42, 33], [37, 37], [30, 37], [24, 32], [24, 24], [30, 17], [40, 14], [50, 16], [58, 22], [61, 31], [58, 40], [48, 45]];
  line(g, spiral, P.coral[3], 1.05);
  line(g, spiral.map(([x, y]) => [x + 1, y - 1]).slice(4), P.coral[0], 1.04);
  for (const [x, y, k] of [[20, 26, 0], [26, 40, 1], [34, 20, 0], [46, 21, 1], [52, 33, 0], [64, 26, 1], [16, 36, 1], [44, 41, 0], [56, 13, 1], [66, 35, 0]]) { put(g, x, y, P.pore[k], 1.06); if (k) put(g, x + 1, y, P.pore[0], 1.06); }
  const glow = (frame % 4) < 2 ? P.thread[0] : P.thread[1];
  const th = [[12, 34], [22, 39], [36, 42], [52, 41], [64, 36], [70, 28]];
  line(g, th, P.thread[2], 1.08); line(g, th.map(([x, y]) => [x, y - 1]), glow, 1.09);
  const th2 = [[16, 20], [28, 24], [42, 26], [56, 24], [66, 18]];
  line(g, th2, P.thread[2], 1.08); line(g, th2.map(([x, y]) => [x, y - 1]), glow, 1.09);
  const spire = [[6, 30], [3, 25], [4, 19], [9, 15], [16, 14], [20, 20], [18, 28], [12, 33]];
  fillShaded(g, spire, 0.95, P.coral);
  line(g, [[5, 24], [10, 20], [16, 19], [18, 24]], P.coral[3], 0.96); line(g, [[8, 18], [12, 16], [16, 17]], P.coral[2], 0.96);
  for (const [bx, by, h, s] of [[22, 11, 10, -1], [30, 8, 9, 1], [60, 10, 7, 1]]) {
    const ty = by - h;
    limb(g, [[bx, by + 1, 2.6], [bx + s, by - h * 0.5, 2.2], [bx - s, ty, 1.8]], 1.1, P.branch);
    limb(g, [[bx + s, by - h * 0.45, 2], [bx + s * 4, by - h * 0.7, 1.6]], 1.1, P.branch);
    put(g, bx - s, ty, P.branch[0], 1.11); put(g, bx + s * 4, by - h * 0.7, P.branch[0], 1.11);
  }
  for (const [x, dir, reach, off] of [[60, 1, 13, 0.75], [68, 1, 16, 0.25], [40, -1, 13, 0], [30, -1, 16, 0.5]]) leg(g, x, 44, dir, reach, step(p, off), 2, LT, P);
  claw(g, 88, 44, Math.round(sw + 1), 2.5, P, 1);
  const seats = [{ x: 30, y: 9.5, row: 0 }, { x: 47, y: 8, row: 0 }];
  fillShaded(g, [[22, 12], [56, 9], [57, 12.5], [22, 15.5]], 1.4, P.mat);
  for (let x = 24; x < 56; x += 4) put(g, x, 13.5 - (x - 22) * 0.09, P.mat[0], 1.41);
  for (const x of [26, 52]) { line(g, [[x, 13.5 - (x - 22) * 0.09], [x + 1, 20], [x, 26]], P.rope, 1.42); rect(g, x - 1, 26, 3, 2, P.ropek, 1.42); put(g, x, 28, P.thread[1], 1.43); }
  for (let i = 0; i < 4; i++) { const t = (frame + i * 2) % 8; if (t < 5) put(g, 3 - t, GROUND - 1 - (i % 2), P.sand, 3); }
  outline(g);
  const out = seats.map(q => ({ ...q, y: q.y + g.oy }));
  lip(g, out);
  return { g, seats: out, bob: Math.round(0.5 - 0.5 * Math.cos(p * Math.PI * 4)) };
}
