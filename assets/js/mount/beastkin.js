import { put } from './paint.js';
import { beast } from './beast.js';

const base = { ln: '#16131f', leather: '#6e4428', leatherd: '#4a2c1a', seat: '#3c2a22', seath: '#6a4a36', gold: '#e8bf62', goldd: '#a67e38', whisker: '#8a8090' };
const coat = (hi, base_, sh, dk, fhi, fbase, fsh, fdk) => ({ hi, base: base_, sh, dk, fhi, fbase, fsh, fdk });
const embers = (g, P, f) => { for (const [x, y, k] of [[12, 46, 0], [9, 40, 3], [15, 50, 5]]) { const t = (f + k) % 8; if (t < 5) put(g, x - t, y - t * 1.3, t < 2 ? '#ffb050' : t < 4 ? '#c86a3a' : '#7a6a66', 2.2); } };

export const BEAST_KIN = {
  seal_haetae: ['홍인 해태', 2, { ...base, ...coat('#f2eee6', '#d4cec2', '#b0a99c', '#8a8378', '#c4beb2', '#aca598', '#958e82', '#78726a'), carve: '#6a645a', curl: ['#f6f2ea', '#d4cec2', '#a8a194', '#6a645a'], tooth: '#ffffff', toothd: '#d8d4cc', eye: '#2a2622', hornT: ['#f6f2ea', '#d4cec2', '#a8a194', '#7a746a'], paw: ['#b0a99c', '#8a8378', '#6a645a'], cloth: '#b02a2a', clothh: '#d84a4a', clothd: '#7a1c1c' }, { kind: 'haetae' }],
  ash_wolf: ['재빛 늑대', 3, { ...base, ...coat('#b8aa98', '#94877a', '#74685c', '#524840', '#8a7e70', '#72675a', '#5c5248', '#443c34'), saddle: ['#4a4038', '#2e2722'], cream: '#efe8dc', creamd: '#d4c8b6', tan: '#c49a6c', tip: ['#3a332e', '#1c1816'], paw: ['#d8ccba', '#a89a86', '#3a332e'], nose: '#1c1816', eye: '#d8a040', cloth: '#6a5c50', clothh: '#8a7a6c', clothd: '#4a4038' }, { kind: 'wolf', after: embers }],
  fm_red_moon_cult: ['혈월 흑표', 4, { ...base, ...coat('#4a4656', '#2c2934', '#1f1c25', '#141219', '#2a2731', '#211e27', '#19171e', '#100e13'), sheen: '#5e5a6c', rosette: '#18161d', ear: '#5a3a44', paw: ['#2a2731', '#1c1a21', '#0e0d11'], nose: '#3a2228', eye: '#e02a3a', whisker: '#6a6474', cloth: '#a8202c', clothh: '#d03a46', clothd: '#701420', wood: ['#5a4a52', '#3e3238', '#2c2428', '#1c1619'], gold: '#d8404a', goldd: '#8a2028' }, { kind: 'cat' }],
};
export const beastKinFn = id => { const [, , P, o] = BEAST_KIN[id]; return f => beast(f, P, o); };
