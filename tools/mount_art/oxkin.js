import { put, line, rect } from './paint.js';
import { buffalo, PAL_BUF } from './buffalo.js';
import { yak, PAL_YAK } from './yak.js';

const coat = (hi, base, sh, dk, fhi, fbase, fsh, fdk) => ({ hi, base, sh, dk, fhi, fbase, fsh, fdk });

const paper = (g, P, f) => {
  for (const [a, b] of [[[30, 20], [34, 40]], [[56, 18], [60, 42]], [[78, 16], [82, 40]], [[20, 24], [22, 38]], [[92, 20], [98, 34]]]) line(g, [a, b], P.fold, 0.22);
};
const scraps = (g, P, f) => { for (const [x, y, k] of [[14, 10, 0], [30, 2, 3], [8, 26, 5], [22, 14, 6]]) { const t = (f + k) % 8, xx = x - t * 1.5, yy = y + Math.round(Math.sin((t + k) * 0.9) * 2), w = (t + k) % 2; rect(g, xx, yy, 3 - w, 2 + w, '#ffffff', 2.1); put(g, xx + 1, yy + 1, P.fold, 2.11); put(g, xx + 2 - w, yy + 1 + w, P.dk, 2.11); } };
const hump = (g, P, f, sw) => { for (let i = 0; i < 12; i++) { const x = 66 + i * 2.2, y = 12 + Math.abs(i - 5) * 0.6; line(g, [[x, y], [x - 1 + Math.round(sw * 0.4), y + 7 + (i % 3)]], P.shag[i % 3], 0.8); } };
const snow = (g, P, f) => { for (const [x, y, k] of [[20, 10, 0], [50, 4, 2], [86, 8, 4], [10, 30, 6], [104, 20, 1], [70, 16, 5]]) { const t = (f + k) % 8; put(g, x - t, y + t * 1.5, '#ffffff', 2.2); } for (const [x, y] of [[28, 30], [44, 29], [62, 28], [80, 27]]) put(g, x, y, '#ffffff', 1.4); };

export const OX_KIN = {
  leaf_ox: ['낱장 황소', 2, buffalo, { ...PAL_BUF, ...coat('#ffffff', '#f2eee4', '#dcd6c8', '#b8b0a0', '#e6e0d4', '#d4cebf', '#bfb8a8', '#a09888'), fold: '#9a9284', muzzle: '#e8e2d6', muzzled: '#cfc8b8', mud: '#c8c0b0', horn: ['#ffffff', '#ece6da', '#cfc7b6', '#a8a090'], hoof: ['#cfc8b8', '#aaa294', '#8a8274'], cloth: ['#4a4a52', '#33333a', '#24242a', '#18181c'], seatT: ['#5a5a62', '#44444c', '#33333a', '#24242a'], gold: '#c8302e', goldd: '#8a1e1c', rope: '#6a6a72', roped: '#44444c', red: '#c8302e' }, { tack: 'cloth2', decor: paper, after: scraps }],
  rb_mount_bulssi: ['흑요 들소', 4, buffalo, { ...PAL_BUF, ...coat('#5a4c48', '#3a302e', '#2a2221', '#1a1514', '#342b29', '#272020', '#1e1818', '#141010'), shag: ['#7a5e48', '#5a4434', '#3e2e22'], muzzle: '#4a3e3a', muzzled: '#2e2624', mud: '#6a4a3a', horn: ['#8a7c9a', '#3a3044', '#241e2c', '#141018'], cloth: ['#e0703c', '#b04c24', '#803418', '#56220e'], wood: ['#8a7a70', '#5e524a', '#423a34', '#2a2420'], gold: '#ffb050', goldd: '#a8682a' }, { tack: 'bench', decor: hump }],
  fm_north_league: ['설원 야크', 4, yak, { ...PAL_YAK, ...coat('#f4f2ee', '#d4d0c8', '#aaa59a', '#7e786e', '#bcb7ad', '#a29d93', '#8a857b', '#6c675f'), fur: ['#ffffff', '#dcd8d0', '#b4aea4', '#8a847a'], muzzle: '#5a544c', nose: '#2a2622', cloth: ['#5a7ab0', '#3e5c90', '#2c446c', '#1e2e4a'], wood: ['#a89078', '#7c6650', '#5a4838', '#3c3024'], gold: '#e8e0d0', goldd: '#a8a090', tassel: '#ffffff' }, { decor: snow }],
};
export const oxKinFn = id => { const [, , fn, P, o] = OX_KIN[id]; return f => fn(f, P, o); };
