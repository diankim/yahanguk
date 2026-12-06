import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, FRAMES } from './horse2.js';

const TAU = Math.PI * 2;

export function wheel(g, cx, cy, r, frame, P, z, rimC = P.rim) {
  const ph = frame * TAU / FRAMES / 2;
  for (let a = 0; a < 360; a += 2) {
    const t = a * Math.PI / 180;
    put(g, cx + r * Math.cos(t), cy + r * Math.sin(t), rimC[0], z);
    put(g, cx + (r - 1) * Math.cos(t), cy + (r - 1) * Math.sin(t), rimC[1], z);
  }
  for (let k = 0; k < 6; k++) { const t = ph + k * TAU / 6; line(g, [[cx, cy], [cx + (r - 2) * Math.cos(t), cy + (r - 2) * Math.sin(t)]], P.spoke, z - 0.01); }
  rect(g, cx - 1, cy - 1, 3, 3, P.hub, z + 0.01);
}

function bed(g, P, x0, x1, y) {
  fillShaded(g, [[x0, y], [x1, y], [x1 + 1, y + 9], [x0 + 1, y + 9]], 1, P.plank);
  for (let yy = y + 3; yy < y + 9; yy += 3) line(g, [[x0 + 1, yy], [x1, yy]], P.plank[3], 1.01);
  for (let x = x0 + 8; x < x1; x += 12) line(g, [[x, y + 1], [x, y + 8]], P.plank[3], 1.01);
}

export function cartBody(frame, P, o) {
  const W = o.kind === 'hand' ? 80 : (o.w || 64), g = canvas(W, 84, 0), kind = o.kind || 'wagon';
  const y = o.bedY || 58, x0 = 4, x1 = W - 6;
  let seats = [];
  if (kind === 'hand') {
    wheel(g, 25, 77, 6, frame, P, -1, P.rimFar || P.rim);
    fillShaded(g, [[12, 67], [38, 67], [39, 75], [13, 75]], 1, P.plank);
    line(g, [[13, 71], [38, 71]], P.plank[3], 1.01); line(g, [[25, 68], [25, 74]], P.plank[3], 1.01);
    for (const [x, yy, w, h, c] of [[14, 62, 7, 5], [22, 60, 7, 7], [30, 63, 7, 4], [18, 57, 6, 5]]) { fillShaded(g, [[x, yy], [x + w, yy], [x + w, yy + h], [x, yy + h]], 0.5, P.sackT); line(g, [[x + 1, yy + 1], [x + w - 1, yy + 1]], P.rope || P.plank[3], 0.51); }
    line(g, [[12, 67], [10, 64]], P.plank[2], 1.1); line(g, [[38, 67], [40, 64]], P.plank[2], 1.1);
    line(g, [[38, 66], [69, 77]], P.plank[2], 4.5); line(g, [[38, 67], [69, 78]], P.plank[3], 4.5);
    rect(g, 68, 76, 2, 3, P.plank[3], 4.51);
    line(g, [[38, 70], [69, 80]], P.plank[1], 6.6); line(g, [[38, 71], [69, 81]], P.plank[3], 6.6);
    rect(g, 68, 79, 2, 3, P.plank[0], 6.61);
    line(g, [[16, 75], [15, 82]], P.plank[3], 0.9);
    wheel(g, 27, 77, 6, frame, P, 2);
    outline(g);
    return { g, seats: [{ x: 63, y: 83, row: 0, stand: true, k: 4 }], ground: 83 };
  }
  if (kind !== 'sled') wheel(g, 16, 72, 10, frame, P, -2, P.rimFar || P.rim);
  if (kind !== 'sled') wheel(g, x1 - 12, 72, 10, frame + 2, P, -2, P.rimFar || P.rim);
  if (kind === 'coach') {
    const top = y - 30;
    fillShaded(g, [[x0, top + 4], [x1, top + 4], [x1, y], [x0, y]], 0, P.back);
    for (let x = x0 + 6; x < x1; x += 10) line(g, [[x, top + 6], [x, y - 2]], P.back[3], 0.01);
  }
  if (kind === 'cover') {
    const top = y - 26;
    const arch = [[x0 + 2, y], [x0 + 2, top + 8], [x0 + 10, top + 1], [x1 - 10, top + 1], [x1 - 2, top + 8], [x1 - 2, y]];
    fillShaded(g, arch, 0, P.canvasT);
    for (let x = x0 + 9; x < x1 - 4; x += 9) line(g, [[x, top + 3], [x, y - 1]], P.canvasT[3], 0.01);
  }
  if (kind === 'sled') {
    line(g, [[x0 - 2, 78], [x1 + 4, 78], [x1 + 8, 74], [x1 + 8, 70]], P.runner[0], 2); line(g, [[x0 - 2, 79], [x1 + 4, 79], [x1 + 9, 74]], P.runner[1], 2);
    for (const x of [x0 + 6, (x0 + x1) / 2, x1 - 4]) line(g, [[x, y + 9], [x, 77]], P.plank[2], 1.9);
  }
  bed(g, P, x0, x1, y);
  if (o.trim) line(g, [[x0, y + 1], [x1, y + 1]], P.gold, 1.05);
  const n = o.seats || 4;
  if (n === 3) {
    seats = [{ x: x0 + 12, y, row: 0 }, { x: x0 + 26, y, row: 0 }, { x: x0 + 40, y, row: 0 }];
  } else {
    fillShaded(g, [[x0 + 4, y - 7], [x1 - 2, y - 7], [x1 - 2, y], [x0 + 4, y]], 0.5, [P.plank[1], P.plank[2], P.plank[2], P.plank[3]]);
    line(g, [[x0 + 4, y - 7], [x1 - 2, y - 7]], P.cushion[0], 0.51); line(g, [[x0 + 4, y - 6], [x1 - 2, y - 6]], P.cushion[1], 0.51);
    for (let x = x0 + 12; x < x1 - 2; x += 12) line(g, [[x, y - 5], [x, y - 1]], P.plank[3], 0.52);
    seats = [{ x: x0 + 19, y: y - 7, row: 1 }, { x: x0 + 35, y: y - 7, row: 1 }, { x: x0 + 13, y, row: 0 }, { x: x0 + 29, y, row: 0 }];
  }
  for (const s of seats) if (s.row === 0) fillShaded(g, [[s.x - 6, s.y], [s.x + 6, s.y], [s.x + 6, s.y - 2], [s.x - 6, s.y - 2]], 1.2, P.cushion);
  if (kind === 'coach') {
    const top = y - 30;
    fillShaded(g, [[x0 - 3, top + 4], [x0 + 2, top - 1], [x1 - 2, top - 1], [x1 + 3, top + 4]], 7, P.roof);
    line(g, [[x0 - 3, top + 4], [x1 + 3, top + 4]], P.gold, 7.01);
    for (const x of [x0, x0 + 22, x1 - 1]) rect(g, x - 1, top + 4, 2, y - top - 4, P.frame, 6.6);
    fillShaded(g, [[x0, y - 4], [x1, y - 4], [x1, y + 1], [x0, y + 1]], 6.6, P.panel);
    line(g, [[x0, y - 4], [x1, y - 4]], P.gold, 6.61);
    if (o.lanterns) for (const lx of [x0 - 3, x1 + 2]) { line(g, [[lx, top + 5], [lx, top + 9]], P.gold, 7.2); rect(g, lx - 2, top + 10, 5, 2, '#c03040', 7.2); rect(g, lx - 2, top + 12, 5, 3, '#3a5fb0', 7.2); rect(g, lx - 1, top + 11, 3, 3, frame % 4 < 2 ? '#fff2b0' : '#ffd870', 7.21); }
  } else if (kind === 'cover') {
    const top = y - 26;
    for (const x of [x0 + 2, x1 - 2]) line(g, [[x, y], [x, top + 8], [x + (x < 30 ? 8 : -8), top + 1]], P.hoop, 6.6);
    line(g, [[x0 + 10, top + 1], [x1 - 10, top + 1]], P.hoop, 6.6);
    line(g, [[x0, y - 2], [x1, y - 2]], P.plank[1], 6.6); line(g, [[x0, y - 1], [x1, y - 1]], P.plank[2], 6.6);
  } else {
    for (const x of [x0, x1]) rect(g, x - 1, y - 6, 2, 7, P.plank[2], 6.6);
    line(g, [[x0, y - 2], [x1, y - 2]], P.plank[1], 6.6); line(g, [[x0, y - 1], [x1, y - 1]], P.plank[2], 6.6);
    if (n === 4) { line(g, [[x0 + 4, y - 9], [x1 - 2, y - 9]], P.plank[1], 5.6); }
  }
  if (o.fur) for (let x = x0 + 2; x < x1; x += 2) put(g, x, y - 3 + (x % 3 === 0 ? 0 : 1), P.fur[(x >> 1) % 3], 6.7);
  if (kind !== 'sled') { wheel(g, 18, 74, 10, frame, P, 8); wheel(g, x1 - 10, 74, 10, frame + 2, P, 8); }
  outline(g);
  return { g, seats, ground: kind === 'sled' ? 80 : 84, front: [x1 + 2, y + 3], hitch: P.hitch };
}

export function compose(cart, pullers, gap = 0) {
  const groundOf = q => { for (let y = q.g.h - 1; y >= 0; y--) for (let x = 0; x < q.g.w; x++) if (q.g.c[y * q.g.w + x]) return y; return q.g.h - 1; };
  const cg = groundOf(cart);
  const pw = Math.max(0, ...pullers.map(p => p.dx + p.q.g.w));
  const W = cart.g.w + gap + pw, H = cart.g.h + 4;
  const g = canvas(W, H, 0);
  const blit = (q, dx, dy, dz) => { for (let i = 0; i < q.g.c.length; i++) { const c = q.g.c[i]; if (!c) continue; const x = (i % q.g.w) + dx, y = Math.floor(i / q.g.w) + dy; if (x < 0 || y < 0 || x >= W || y >= H) continue; const j = y * W + x; const z = q.g.z[i] + dz; if (!g.c[j] || z >= g.z[j]) { g.c[j] = c; g.z[j] = z; } } };
  const base = 4 + cg;
  const at = pullers.map(p => ({ p, x: cart.g.w + gap + p.dx, y: base - groundOf(p.q) + (p.dy || 0) }));
  for (const a of [...at].sort((a, b) => a.p.dz - b.p.dz)) blit(a.p.q, a.x, a.y, a.p.dz);
  blit(cart, 0, 4, 0);
  const H_ = cart.hitch || {}, F = cart.front ? [cart.front[0], cart.front[1] + 4] : null;
  const strap = (x, y, far) => { const c = far ? (H_.strapFar || '#3a2414') : (H_.strap || '#5a3a20'); const z = far ? 4.5 : 9.5; line(g, [[x, y - 5], [x + 1, y + 5]], c, z); line(g, [[x + 1, y - 5], [x + 2, y + 5]], c, z); put(g, x + 1, y, H_.buckle || '#e8bf62', z + 0.01); };
  if (F) {
    const cols = at.filter(a => a.p.collar).map(a => ({ ...a, cx: a.x + a.p.collar[0], cy: a.y + a.p.collar[1] }));
    const chain = cols.filter(a => a.p.chain);
    if (chain.length) {
      const near = chain.filter(a => !a.p.far).sort((a, b) => a.cx - b.cx), far = chain.filter(a => a.p.far).sort((a, b) => a.cx - b.cx);
      const run = (list, z, c) => { let prev = F; for (const a of list) { line(g, [prev, [a.cx, a.cy]], c, z); line(g, [[prev[0], prev[1] + 1], [a.cx, a.cy + 1]], c, z); prev = [a.cx, a.cy]; } };
      run(far, 4.5, H_.ropeFar || '#7a2030'); run(near, 9.4, H_.rope || '#c03040');
      for (const a of chain) strap(a.cx, a.cy, a.p.far);
    } else {
      for (const a of cols) {
        if (a.p.far) { line(g, [F, [a.cx, a.cy]], H_.strapFar || '#3a2414', 4.4); strap(a.cx, a.cy, true); continue; }
        const shaftC = H_.shaft || ['#a0703e', '#56381e'];
        line(g, [[F[0], F[1] - 1], [a.cx + 2, a.cy - 1]], shaftC[0], 9.4); line(g, [[F[0], F[1]], [a.cx + 2, a.cy]], shaftC[1], 9.4);
        line(g, [[F[0], F[1] + 3], [a.cx + 2, a.cy + 4]], shaftC[0], 9.3); line(g, [[F[0], F[1] + 4], [a.cx + 2, a.cy + 5]], shaftC[1], 9.3);
        strap(a.cx, a.cy, false);
        line(g, [[a.cx + 2, a.cy - 4], [a.cx + 8, a.cy - 6]], H_.strap || '#5a3a20', 9.5);
      }
    }
  }
  return { g, seats: cart.seats.map(s => ({ ...s, y: s.y + 4 })), ...(pullers.length ? { kh: 3, kr: 2 } : {}) };
}

export function mini(kind, frame, P, k = 1) {
  const S = pts => pts.map(([x, y]) => [x * k, y * k]), X = v => v * k;
  const g = canvas(Math.ceil((kind === 'peacock' ? 30 : 27) * k), Math.ceil(26 * k), 0), ph = frame % 2, T = P;
  const legs = (pairs, y0, y1, c) => { for (const [x, o2] of pairs) { const xx = X(x), dx = (o2 ? 1 : -1) * k; line(g, [[xx, X(y0)], [xx + dx, X(y1)]], c, 0.05); line(g, [[xx + 1, X(y0)], [xx + 1 + dx, X(y1)]], c, 0.05); } };
  if (kind === 'dog') {
    fillShaded(g, S([[3, 12], [16, 11], [19, 9], [22, 9], [25, 12], [22, 14], [18, 15], [16, 18], [4, 18]]), 0, T);
    fillShaded(g, S([[19, 9], [20, 5], [22, 8]]), 0.1, T); put(g, X(23), X(11), '#1c1c20', 0.2); rect(g, X(25) - 1, X(12) - 1, 2, 2, '#1c1c20', 0.2);
    line(g, S([[3, 12], [0, 8 + ph]]), T[1], 0.1); line(g, S([[3, 13], [1, 9 + ph]]), T[0], 0.1);
    legs([[6, ph], [8, 1 - ph], [15, 1 - ph], [17, ph]], 18, 23, T[2]);
    line(g, S([[4, 15], [16, 15]]), P.harness, 0.3); line(g, S([[4, 16], [16, 16]]), P.harness, 0.3);
  } else if (kind === 'raccoon') {
    fillShaded(g, S([[4, 11], [16, 10], [20, 8], [24, 10], [25.5, 13], [21, 15], [18, 18], [5, 18]]), 0, T);
    for (let i = 0; i < 5; i++) fillShaded(g, S([[i * 0.8, 7 + i], [2 + i * 0.8, 7 + i], [2 + i * 0.8, 9 + i], [i * 0.8, 9 + i]]), -0.1, i % 2 ? [T[3], T[3], T[3], T[3]] : [T[0], T[1], T[1], T[2]]);
    fillShaded(g, S([[18.5, 10], [23, 10], [23, 12], [18.5, 12]]), 0.2, ['#1c1820', '#1c1820', '#1c1820', '#1c1820']); put(g, X(21), X(10.5), '#f0e6d0', 0.21); put(g, X(21) + 1, X(10.5), '#f0e6d0', 0.21);
    rect(g, X(25) - 1, X(12) - 1, 2, 2, '#1c1820', 0.2); fillShaded(g, S([[19, 8], [20, 5], [22, 8]]), 0.1, T);
    legs([[7, ph], [9, 1 - ph], [16, 1 - ph], [18, ph]], 18, 22, T[3]);
    line(g, S([[5, 14], [17, 14]]), P.harness, 0.3); line(g, S([[5, 15], [17, 15]]), P.harness, 0.3);
  } else {
    for (let i = 0; i < 9; i++) { const a = Math.PI * (0.5 + i * 0.06); const ex = 9 + 12 * Math.cos(a), ey = 14 - 13 * Math.sin(a); line(g, S([[9, 14], [ex, ey]]), P.tail[i % 3], -0.5); line(g, S([[9, 14.5], [ex + 0.5, ey + 0.5]]), P.tail[(i + 1) % 3], -0.5); rect(g, X(ex) - 1, X(ey) - 1, 2, 2, P.eyeSpot, -0.4); put(g, X(ex), X(ey), '#2a4aa0', -0.39); }
    fillShaded(g, S([[8, 12], [16, 11], [20, 13], [18, 17], [10, 18]]), 0, T);
    for (const [ax, ay, bx, by, c] of [[18, 12, 21, 6, 1], [19, 12, 22, 6, 0], [21, 6, 22, 3, 1]]) { line(g, S([[ax, ay], [bx, by]]), T[c], 0.1); line(g, S([[ax + 0.6, ay], [bx + 0.6, by]]), T[c], 0.1); }
    fillShaded(g, S([[21, 2], [24, 2], [24, 4], [21, 4]]), 0.12, T); put(g, X(24.5), X(3), P.beak, 0.13); put(g, X(24.5) + 1, X(3), P.beak, 0.13); put(g, X(22.5), X(2.5), '#1c1c20', 0.14);
    for (const q of [0, 1, 2]) put(g, X(21 + q), X(0.5), P.tail[q], 0.15);
    legs([[12, ph], [15, 1 - ph]], 18, 23, P.leg);
    line(g, S([[10, 15], [18, 15]]), P.harness, 0.3);
  }
  outline(g);
  return { g };
}
