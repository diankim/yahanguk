import { put, line } from './paint.js';
import { bird } from './bird.js';

const inkDrip = (g, P, f) => { for (const [x, y, k] of [[14, 40, 0], [30, 42, 3], [22, 44, 5]]) { const t = (f + k) % 8; if (t < 5) { put(g, x - t * 2, y + t * 0.5, '#3a3a40', 2.2); put(g, x - t * 2 + 1, y + t * 0.5, '#6a6a72', 2.2); } } };
const stars = (g, P, f) => { for (const [x, y, k] of [[30, 28, 0], [38, 26, 2], [46, 29, 4], [52, 27, 6], [34, 32, 1], [44, 33, 5], [26, 31, 3]]) put(g, x, y, (f + k) % 6 < 3 ? '#fff6c0' : '#c8d0ff', 0.6); };
const lotus = (g, P, f) => { for (const [x, y] of [[30, 30], [40, 31], [50, 30]]) { put(g, x, y, '#e8a0b8', 0.6); put(g, x + 1, y, '#f8c8d8', 0.6); put(g, x, y + 1, '#c87898', 0.6); put(g, x + 1, y + 1, '#e8a0b8', 0.6); } };

export const BIRD_KIN = {
  ink_crane: ['먹 그림 학', 2, { hi: '#ffffff', base: '#eceae4', sh: '#cfccc2', dk: '#a8a498', neck: ['#4a4a52', '#2e2e34', '#1c1c20'], headT: ['#ffffff', '#eceae4', '#eceae4', '#cfccc2'], tail: ['#2a2a30', '#18181c', '#3e3e46'], wing: ['#f4f2ec', '#d8d4ca', '#b4b0a4', '#4a4a52'], prim: ['#1c1c20', '#3a3a40'], beak: ['#5a5650', '#3a3632'], crown: '#c8302e', eye: '#18181c', leg: ['#5a5a62', '#2e2e34', '#18181c'], thigh: ['#f4f2ec', '#d8d4ca', '#b4b0a4', '#8a867c'], cloth: ['#7a7a82', '#5a5a62', '#44444c', '#2e2e34'], gold: '#c8302e' }, { seats: 2, after: inkDrip }],
  fm_mandate_court: ['별무리 학', 4, { hi: '#f2f4fa', base: '#d6dae6', sh: '#aeb4c6', dk: '#80889e', neck: ['#2c3460', '#1c2244', '#12162e'], headT: ['#f2f4fa', '#d6dae6', '#d6dae6', '#aeb4c6'], tail: ['#1c2244', '#12162e', '#2c3460'], wing: ['#3a4478', '#2c3460', '#1e244a', '#141834'], prim: ['#0e1024', '#1c2244'], beak: ['#d8c890', '#a8985a'], crown: '#e8404a', eye: '#12162e', leg: ['#4a4e5e', '#262a36', '#161820'], thigh: ['#3a4478', '#2c3460', '#1e244a', '#141834'], clothh: '#6a78b8', cloth: '#3e4a8c', clothd: '#283266', seat: '#2a3050', seath: '#4a5480', leather: '#3a3e4e', leatherd: '#262a36', gold: '#f0d890', goldd: '#a8985a', wood: ['#6a6080', '#4a4260', '#342e46', '#221e30'] }, { seats: 4, decor: stars }],
  hn_lotus_goose: ['연밥 큰 거위', 3, { hi: '#ffffff', base: '#f0ece2', sh: '#d4cebe', dk: '#aaa290', neck: ['#ffffff', '#f0ece2', '#d4cebe'], wing: ['#f6f2e8', '#e0dacc', '#c4bca8', '#9a927e'], beak: ['#ffb040', '#e8842a', '#b8601c', '#8a4410'], eye: '#1c1c20', leg: ['#ffa040', '#e8842a', '#a85818'], cloth: ['#8cc8a0', '#5aa078', '#3e7a58', '#285a3e'], gold: '#e8a0b8' }, { kind: 'goose', seats: 3, decor: lotus }],
};
export const birdKinFn = id => { const [, , P, o] = BIRD_KIN[id]; return f => bird(f, P, o); };
