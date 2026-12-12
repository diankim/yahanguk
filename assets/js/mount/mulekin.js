import { put, rect, line } from './paint.js';
import { mule, PAL_MULE } from './mule.js';

const pal = o => ({ ...PAL_MULE, ...o });
const coat = (hi, base, sh, dk, fhi, fbase, fsh, fdk) => ({ hi, base, sh, dk, fhi, fbase, fsh, fdk });

const lanternNeck = (g, P, f, sw) => {
  const x = 66 + Math.round(sw * 0.6), y = 28;
  line(g, [[64, 23], [x, y]], P.rope, 1.9);
  rect(g, x - 2, y, 5, 1, P.woodd, 1.91); rect(g, x - 2, y + 1, 5, 4, f % 4 < 2 ? '#ffe9a0' : '#ffd060', 1.91); rect(g, x - 2, y + 5, 5, 1, P.woodd, 1.91);
  put(g, x - 2, y + 2, P.woodd, 1.92); put(g, x + 2, y + 2, P.woodd, 1.92); put(g, x, y + 6, P.gold, 1.91);
};
const webs = (g, P, f) => { for (const [x, y, k] of [[50, 64, 0], [20, 64, 4], [48, 65, 2], [18, 65, 6]]) { const t = (f + k) % 8; if (t < 4) { put(g, x - t, y - 1, P.splash, 2.2); put(g, x + 2 + t, y - 1 - (t % 2), P.splash, 2.2); put(g, x + 1, y - 2 - t, P.splash2, 2.2); } } };
const flag = (g, P, f, sw) => {
  const tx = 54, ty = 0;
  line(g, [[tx, ty], [tx, ty - 7]], P.woodd, 1.9);
  const w = Math.round(sw);
  for (let r = 0; r < 4; r++) line(g, [[tx + 1, ty - 6 + r], [tx + 6 + (r % 2 ? w : 0), ty - 6 + r + (r > 1 ? w * 0.5 : 0)]], r % 2 ? P.flag2 : P.flag, 1.9);
};

export const MULE_KIN = {
  hn_fin_pony: ['물갈퀴 망아지', 1, pal({ ...coat('#9fd8d0', '#6eb0aa', '#4e8a86', '#346462', '#62a29c', '#4c8682', '#3c6c69', '#2a4e4c'), mane: ['#e8f6ff', '#b8dcf0', '#88b8d8', '#5a86aa'], pale: '#e4f4f2', paled: '#bfe0dc', stripe: '#4e8a86', hoof: ['#7ab8c8', '#4a8aa0', '#2c5c70'], splash: '#dff4ff', splash2: '#a8d8f0', cloth: ['#f0d08a', '#d8a84e', '#a8782c', '#78521a'] }), { ears: 'pony', mane: 'long', tail: 'long', stripe: false, decor: webs }],
  lantern_donkey: ['등롱 나귀', 2, pal({ cloth: ['#7aa0c8', '#4e74a0', '#36567e', '#243c5a'] }), { two: true, decor: lanternNeck }],
  hn_flag_goat: ['깃발 털염소', 2, pal({ ...coat('#f4efe4', '#ddd3c0', '#b8ab94', '#8c7f6a', '#cfc4b0', '#b3a690', '#968a76', '#766c5c'), mane: ['#fbf8f0', '#e2d8c4', '#c2b49a', '#9a8c74'], beard: ['#ffffff', '#e6dccc', '#c4b8a2'], horn: ['#a89880', '#7c6c58', '#5a4c3c', '#3c3228'], pale: '#fbf8f0', paled: '#e2d8c4', hoof: ['#5a4e44', '#3a322b', '#241f1b'], flag: '#d8404a', flag2: '#f0c040', cloth: ['#e86a50', '#c04a36', '#902f22', '#5e1c14'] }), { ears: 'goat', mane: 'shag', tail: 'goat', stripe: false, two: true, decor: flag }],
};
export const muleKinFn = id => { const [, , P, o] = MULE_KIN[id]; return f => mule(f, P, o); };
