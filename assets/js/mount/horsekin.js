import { put, rect, line } from './paint.js';
import { horse2, PAL2 } from './horse2.js';
import { deer } from './deer.js';

const pal = (o) => ({ ...PAL2, ...o });
const coat = (hi, base, sh, dk, fhi, fbase, fsh, fdk) => ({ hi, base, sh, dk, fhi, fbase, fsh, fdk });

const WHITE = coat('#fbf7ee', '#e4ddd0', '#c3baa9', '#9a917f', '#d8d0c1', '#bcb3a2', '#a1988a', '#7f776a');
const BLACK = coat('#4e4a5c', '#2f2c3a', '#211f2a', '#16141c', '#2c2936', '#211f2a', '#18161f', '#100f15');

const tassel = (g, P, f, sw) => {
  for (const [x, y] of [[74, 15], [70, 6]]) { line(g, [[x, y], [x - 1 + Math.round(sw * 0.6), y + 4]], P.cloth, 1.25); put(g, x - 1 + Math.round(sw * 0.6), y + 5, P.clothd, 1.25); put(g, x, y, P.gold, 1.26); }
};
const lantern = (g, P, f, sw) => {
  const x = 61 + Math.round(sw * 0.5), y = -6;
  line(g, [[60, -8], [x, y]], P.goldd, 1.8);
  rect(g, x - 2, y, 5, 2, P.cloth, 1.81); rect(g, x - 2, y + 2, 5, 3, '#3a5fb0', 1.81); rect(g, x - 1, y + 1, 3, 3, f % 4 < 2 ? '#fff2b0' : '#ffd870', 1.82);
  put(g, x, y + 5, P.gold, 1.81); put(g, x, y + 6, P.cloth, 1.81);
};
const sparks = (g, P, f) => { for (const [x, y, k] of [[58, -2, 0], [50, 4, 3], [62, 2, 5], [5, 40, 2], [9, 30, 6]]) { const t = (f + k) % 8; if (t < 5) put(g, x - t * 0.5, y - t, P.flame[t % 3], 1.9); } };
const mist = (g, P, f) => {
  for (const [x, y, L, k] of [[20, 55, 12, 0], [46, 57, 14, 3], [70, 56, 10, 5], [8, 59, 9, 2], [34, 60, 16, 6], [58, 60, 11, 1], [26, 44, 8, 4]]) {
    const xx = x - ((f + k) % 8) * 1.5;
    line(g, [[xx + 1, y], [xx + L - 1, y]], P.mist, 2.2); line(g, [[xx, y + 1], [xx + L, y + 1]], P.mist2, 2.2);
    put(g, xx + L + 1, y + 1, P.mist3, 2.2); put(g, xx - 1, y + 1, P.mist3, 2.2);
  }
};

const jingle = (g, P, f) => {
  line(g, [[55, 14], [58.5, 18], [61.5, 20.5]], P.cloth, 1.7); line(g, [[55, 15], [58, 19], [61, 21.5]], P.clothd, 1.7);
  const sw = (f % 4 < 2) ? 0 : 1;
  for (const [x, y] of [[57, 17], [60.5 + sw * 0.5, 21]]) { rect(g, x - 1, y, 3, 3, P.gold, 1.8); put(g, x - 1, y, P.bellh, 1.81); put(g, x + 1, y + 2, P.goldd, 1.81); put(g, x, y + 3, P.goldd, 1.81); }
  for (const [x, y, k] of [[30, -4, 0], [46, -9, 3], [70, -12, 5], [12, 6, 2], [84, 2, 6], [38, 10, 4]]) { const t = (f + k) % 8; put(g, x - Math.round(t * 0.4), y + t * 2, P.snow, 2.1); }
};

export const HORSE_KIN = {
  tn_white_horse: ['비무 장원 백마', 2, pal({ ...WHITE, mane: ['#ffffff', '#e6e2da', '#c9c2b4', '#a59d8c'], muzzle: '#d8c8bc', cloth: '#c8343c', clothd: '#8a2028', clothh: '#e8606a' }), { decor: tassel }],
  first_night_horse: ['첫 밤 흑마', 2, pal({ ...BLACK, mane: ['#4c5c9c', '#33406e', '#232c4e', '#151a30'], muzzle: '#3a3646', cloth: '#2c3a6c', clothd: '#1c2650', clothh: '#4a5c9c', gold: '#d8e0f0', goldd: '#8a94b0' }), { mane: 'stars' }],
  fm_night_office: ['등롱 백마', 4, pal({ ...WHITE, mane: ['#ffffff', '#e6e2da', '#c9c2b4', '#a59d8c'], muzzle: '#d8c8bc', cloth: '#2c4a8c', clothd: '#1c3266', clothh: '#4e6eb0', seat: '#6a4a36', seath: '#8a6a4a' }), { seat4: true, decor: lantern }],
  fm_southern_remnant: ['불갈기 말', 4, pal({ ...coat('#d8784c', '#a84a2c', '#7c3420', '#52200f', '#94452a', '#76351f', '#5c2816', '#3e1a0e'), flame: ['#fff2a0', '#ffb040', '#e8602a', '#a02818'], muzzle: '#c08060', cloth: '#3a2a26', clothd: '#241a18', clothh: '#5a4038', gold: '#ff9a40', goldd: '#b05a20' }), { seat4: true, mane: 'flame', decor: sparks }],
  nm_bell_deer: ['방울 눈사슴', 2, pal({ ...coat('#c89468', '#9c6a44', '#764c30', '#52331f', '#8e6040', '#744c32', '#5c3a26', '#42291a'), nose: '#e8303a', antler: ['#f0e2c4', '#c8b48c'], tailw: '#fbf4ea', muzzle: '#e8d2b8', spot: '#f6ead8', cloth: '#c8303a', clothd: '#8c1e26', clothh: '#ea6a6e', gold: '#f2c84a', goldd: '#a8801e', bellh: '#fff4c0', snow: '#ffffff' }), { deer: true, ears: 'antler', spots: true, decor: jingle }],
  mist_deer: ['안개 사슴', 2, pal({ ...coat('#e2e8ee', '#b8c4d0', '#909eae', '#6a788a', '#a8b4c2', '#8e9aa8', '#76828f', '#5a6572'), antler: ['#f2f0e8', '#cfccc0'], tailw: '#ffffff', muzzle: '#d8dee6', mist: '#f4f8fc', mist2: '#dfe7ef', mist3: '#c8d2dc', spot: '#eef2f6', cloth: '#7e98b0', clothd: '#5c7690', clothh: '#a8bcd0', gold: '#e8eef4', goldd: '#a8b8c8' }), { deer: true, ears: 'antler', spots: true, decor: (g, P, f) => mist(g, P, f) }],
  moon_elk: ['월광록', 4, pal({ ...coat('#f4f6fb', '#ccd4e4', '#a2aec6', '#7a88a4', '#b8c2d6', '#9ca8c0', '#8490aa', '#66728c'), antler: ['#f8f4dc', '#d8d0a8'], antlerGlow: '#fff8c0', tailw: '#ffffff', muzzle: '#e0e6f0', cloth: '#3c4a7c', clothd: '#28325a', clothh: '#5c6ca0', gold: '#f0e0a0', goldd: '#a8985a' }), { deer: true, ears: 'antler', seat4: true }],
  rb_mount_jaebit: ['흑단 뿔 사슴', 4, pal({ ...BLACK, nose: '#0c0b10', antler: ['#3a3640', '#26232c'], antlerGlow: '#d8dce6', tailw: '#5a5666', muzzle: '#3e3a48', cloth: '#4a5a4a', clothd: '#2e3a30', clothh: '#6a7c68', gold: '#c8ccd4', goldd: '#7c8088' }), { deer: true, ears: 'antler', seat4: true }],
  gr_cloud_horse: ['구름 갈기 산말', 3, pal({ ...coat('#e8e8ec', '#b8bcc6', '#8e94a2', '#646a78', '#a8acb6', '#8e929e', '#747a86', '#525866'), mane: ['#ffffff', '#e8eef6', '#c4ccda', '#98a2b4'], muzzle: '#8e8a90', cloth: '#a82a2a', clothd: '#6e1a1a', clothh: '#d85a4a', gold: '#e8c060', goldd: '#a67e38' }), { decor: tassel }],
};

export const kinFn = id => { const [, , P, o] = HORSE_KIN[id]; return f => (o.deer ? deer : horse2)(f, P, o); };
