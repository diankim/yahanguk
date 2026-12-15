import { turtle, elephant, camel } from './big.js';

const coat = (hi, base, sh, dk, fhi, fbase, fsh, fdk) => ({ hi, base, sh, dk, fhi, fbase, fsh, fdk });
const tack = { leather: '#6e4428', leatherd: '#4a2c1a', seat: '#3c2a22', seath: '#6a4a36', gold: '#e8bf62', goldd: '#a67e38', rope: '#8a5a32', roped: '#5c3a1e' };

export const BIG_KIN = {
  lotus_turtle: ['연화 거북', 3, turtle, { ...tack, ...coat('#9ac0a0', '#6e9a7a', '#4e7a5c', '#345a42', '#5e8a6a', '#4c7658', '#3c6048', '#2a4634'), shell: ['#9a8a5c', '#7a6a3e', '#5a4c2a', '#3c3018'], rim: ['#c8b888', '#a8986a', '#887850', '#5e5236'], lotus: ['#ffd8e8', '#f0a0c0', '#c86890'], stem: '#5e9a6a', foot: ['#3c5a46', '#263c2e'], nail: '#d8d0b0', eye: '#1c2420', drop: '#a8d8f0', mat: ['#b8e0c0', '#8cc8a0', '#5aa078', '#3e7a58'] }],
  rb_mount_haeoreum: ['해돋이 코끼리', 4, elephant, { ...tack, ...coat('#a8a0a4', '#827a80', '#625b62', '#443e46', '#766e74', '#625a60', '#4e484e', '#383238'), ear: ['#9a8a94', '#7a6a76', '#56485a'], tusk: ['#fff8e8', '#d8cfb8'], foot: ['#4a444a', '#2e2a30'], nail: '#e8e0d0', eye: '#1c1820', headdress: ['#ffd070', '#e8a040', '#b87020', '#7a4810'], lotus: ['#ffe8f0', '#f8a8c8', '#d06890'], cloth: ['#f8b860', '#e88a30', '#b8601c', '#7e3e10'], wood: ['#c88a50', '#9a6434', '#6e4422', '#4a2c14'], goldd: '#b8801c' }],
  redmoon_camel: ['적월 쌍봉낙타', 4, camel, { ...tack, ...coat('#e0b888', '#c0946a', '#9a744e', '#705234', '#ae8662', '#94704e', '#7a5c3e', '#5a422a'), lip: '#8a6a4e', eye: '#2a1c14', shag: '#7a5a3a', foot: ['#5a4434', '#3a2c22'], clothh: '#d8505a', cloth: '#a82a36', clothd: '#701824', wood: ['#a07050', '#7a5236', '#583a24', '#3a2616'], gold: '#e8c060' }],
  rb_date_camel: ['대추야자 낙타', 4, camel, { ...tack, ...coat('#f0d0a0', '#d4aa76', '#b08656', '#84623c', '#c49c6e', '#aa8458', '#8c6a44', '#684c30'), lip: '#9a7a58', eye: '#2a1c14', shag: '#8a6a44', foot: ['#6a5040', '#4a3828'], clothh: '#3aa8b0', cloth: '#1e7a86', clothd: '#12505a', wood: ['#b88458', '#8e6040', '#664428', '#442c18'], gold: '#f0c860' }],
};
export const bigKinFn = id => { const [, , fn, P] = BIG_KIN[id]; return f => fn(f, P); };
