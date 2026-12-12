import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, FRAMES } from './horse2.js';

export function boat(frame = 0, P, o = {}) {
  const W = o.w || 96, g = canvas(W, 76, 14), p = (frame % FRAMES) / FRAMES, sw = Math.sin(p * Math.PI * 2);
  const deck = 48, keel = 58, bow = W - 4, st = 4;
  if (o.sail) {
    line(g, [[W * 0.52, deck], [W * 0.52, -10]], P.mast, -0.5); line(g, [[W * 0.52 + 1, deck], [W * 0.52 + 1, -10]], P.mastd, -0.5);
    const sx = W * 0.52 + 2, b = Math.round(sw);
    const sail = [[sx, -8], [sx + 18 + b, -4], [sx + 20 + b, 14], [sx + 16 + b, 32], [sx, 34]];
    fillShaded(g, sail, -0.6, P.sailT);
    for (let y = -4; y < 34; y += 5) line(g, [[sx, y], [sx + 18 + b, y + 1]], P.sailT[3], -0.59);
    for (let x = sx + 4; x < sx + 18; x += 4) line(g, [[x, -6], [x + b * 0.5, 32]], P.sailT[2], -0.58);
    line(g, [[sx, -9], [sx + 20 + b, -5]], P.mastd, -0.57);
  }
  if (o.roof) {
    const top = deck - 30;
    fillShaded(g, [[12, top + 4], [W - 22, top + 4], [W - 22, deck], [12, deck]], 0, P.back);
    for (let x = 18; x < W - 22; x += 10) line(g, [[x, top + 6], [x, deck - 2]], P.back[3], 0.01);
  }
  if (o.seats === 4) {
    fillShaded(g, [[16, deck - 7], [W - 26, deck - 7], [W - 26, deck], [16, deck]], 0.5, [P.hull[1], P.hull[2], P.hull[2], P.hull[3]]);
    line(g, [[16, deck - 7], [W - 26, deck - 7]], P.cushion[0], 0.51);
  }
  const hull = [[st, deck - 3], [16, deck], [bow - 14, deck], [bow - 4, deck - 5], [bow, deck - 9], [bow - 1, deck - 5], [bow - 8, keel - 2], [bow - 18, keel], [18, keel], [st + 4, deck + 4]];
  fillShaded(g, hull, 6.5, P.hull);
  line(g, [[st + 2, deck - 2], [16, deck + 1], [bow - 14, deck + 1], [bow - 1, deck - 8]], P.rim, 6.51);
  for (let y = deck + 4; y < keel - 1; y += 3) line(g, [[st + 6 + (y - deck) * 0.6, y], [bow - 8 - (y - deck) * 0.9, y]], P.hull[3], 6.52);
  if (o.wave) { for (let i = 0; i < 5; i++) { const x = bow - 6 - i * 3, y = keel - 3 + (i % 2); put(g, x, y, '#ffffff', 6.6); put(g, x + 1, y - 1, P.foam, 6.6); } }
  if (o.eye) { rect(g, bow - 9, deck + 1, 3, 3, '#ffffff', 6.6); rect(g, bow - 8, deck + 2, 2, 2, '#1c1820', 6.61); }
  const n = o.seats || 2;
  const xs = n === 3 ? [24, 40, 56] : n === 4 ? [26, 44] : [30, 48];
  let seats = xs.map(x => ({ x, y: deck + 2, row: 0 }));
  if (n === 4) seats = [...xs.map(x => ({ x: x + 6, y: deck - 4, row: 1 })), ...seats];
  if (o.roof) {
    const top = deck - 30;
    fillShaded(g, [[6, top + 4], [14, top - 2], [W - 28, top - 2], [W - 16, top + 4]], 7, P.roof);
    line(g, [[6, top + 4], [W - 16, top + 4]], P.gold, 7.01); put(g, 5, top + 3, P.gold, 7.02); put(g, W - 15, top + 3, P.gold, 7.02);
    for (const x of [12, (W - 10) / 2, W - 22]) rect(g, x - 1, top + 4, 2, deck - top - 4, P.post, 6.6);
    if (o.lamps) for (const x of [10, W - 19]) { rect(g, x - 1, top + 6, 3, 4, frame % 4 < 2 ? '#ffe9a0' : '#ffd060', 7.1); put(g, x, top + 5, P.gold, 7.1); }
  }
  if (o.pole) line(g, [[bow - 20, deck - 22], [bow - 30 + Math.round(sw * 2), keel + 10]], P.mast, 6.7);
  outline(g);
  if (o.mist) for (const [x, y, k] of [[10, 59, 0], [40, 58, 3], [70, 59, 5], [24, 57, 6]]) { const t = (frame + k) % 8; line(g, [[x - t, y], [x - t + 9, y]], P.mistC, 9); line(g, [[x - t + 2, y - 1], [x - t + 6, y - 1]], P.mistC2 || P.mistC, 9); }
  const wy = keel + 2;
  for (let x = 0; x < W; x++) {
    const ph = (x + frame * 2) % 12;
    put(g, x, wy - (ph < 3 ? 1 : 0), ph < 6 ? P.water[0] : P.water[1], 8);
    put(g, x, wy + 1, P.water[1], 8); put(g, x, wy + 2, P.water[2], 8);
    if ((x + frame * 3) % 17 === 0) put(g, x, wy + 3, P.water[0], 8);
  }
  for (let i = 0; i < 4; i++) { const t = (frame + i * 2) % 8; put(g, st - t * 2, wy - 1 + (i % 2), P.water[0], 8.1); }
  seats = seats.map(q => ({ ...q, y: q.y + g.oy }));
  for (const s of seats) { const y = Math.round(s.y) - 3; for (let x = s.x - 6; x <= s.x + 6; x++) { const i = y * g.w + x; if (g.c[i] && g.z[i] >= 6.5) g.z[i] = s.row ? 5.5 : 6.5; } }
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(p * Math.PI * 2)) };
}
