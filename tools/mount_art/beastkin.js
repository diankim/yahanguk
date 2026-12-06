import { put } from './paint.js';
import { beast } from './beast.js';

const base = { ln: '#16131f', leather: '#6e4428', leatherd: '#4a2c1a', seat: '#3c2a22', seath: '#6a4a36', gold: '#e8bf62', goldd: '#a67e38', whisker: '#d8d0c0' };
const coat = (hi, base_, sh, dk, fhi, fbase, fsh, fdk) => ({ hi, base: base_, sh, dk, fhi, fbase, fsh, fdk });
const embers = (g, P, f) => { for (const [x, y, k] of [[14, 40, 0], [10, 34, 3], [20, 44, 5], [6, 30, 6]]) { const t = (f + k) % 8; if (t < 5) put(g, x - t, y - t * 1.2, t < 2 ? '#ffb050' : t < 4 ? '#c86a3a' : '#7a6a66', 2.2); } };
const eyes = (g, P, f) => { if (f % 8 < 6) { put(g, 76, 27, '#ff3a4a', 2.3); put(g, 77, 27, '#ff8a8a', 2.3); } };

export const BEAST_KIN = {
  seal_haetae: ['홍인 해태', 2, { ...base, ...coat('#f0a070', '#d06a40', '#a84a2c', '#74301c', '#b85a36', '#9a482a', '#7c3820', '#562614'), curl: ['#ffd070', '#c8862c', '#7a3a1a'], hornT: ['#fff2b0', '#e8c060', '#b08830', '#7a5a1c'], muzzle: ['#f8c8a0', '#e8a070', '#b87048'], paw: ['#4a2a1c', '#2e1a10', '#1c100a'], nose: '#3a1a10', eye: '#2a1a14', cloth: '#b02a2a', clothh: '#d84a4a', clothd: '#7a1c1c', belly: '#f4c8a0' }, { kind: 'haetae', seats: 2 }],
  ash_wolf: ['재빛 늑대', 3, { ...base, ...coat('#b4aca6', '#8a827c', '#665f5a', '#47413d', '#7c746f', '#655e59', '#524c48', '#3a3532'), tailtip: '#d8d2cc', pale: '#d8d2cc', ear: '#c8a090', ruff: ['#c8c2bc', '#a49c96', '#8a827c'], paw: ['#3a3532', '#26221f', '#161412'], nose: '#1c1816', eye: '#e0a040', cloth: '#6a5c50', clothh: '#8a7a6c', clothd: '#4a4038', belly: '#c8c2bc' }, { kind: 'wolf', seats: 3, after: embers }],
  fm_red_moon_cult: ['혈월 흑표', 4, { ...base, ...coat('#4a4250', '#2e2934', '#211d26', '#16131a', '#2a2530', '#211d26', '#19161d', '#100e13'), rosette: '#16131a', ear: '#5a3a44', paw: ['#1c1820', '#121016', '#0a090c'], nose: '#5a2a34', eye: '#d0202e', whisker: '#8a8090', cloth: '#a8202c', clothh: '#d03a46', clothd: '#701420', wood: ['#5a4a52', '#3e3238', '#2c2428', '#1c1619'], gold: '#d8404a', goldd: '#8a2028', belly: '#3a3440' }, { kind: 'cat', seats: 4, after: eyes }],
};
export const beastKinFn = id => { const [, , P, o] = BEAST_KIN[id]; return f => beast(f, P, o); };
