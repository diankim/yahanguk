import { cartBody, compose, mini } from './cart.js';
import { horse2, PAL2 } from './horse2.js';
import { mule, PAL_MULE } from './mule.js';
import { buffalo, PAL_BUF } from './buffalo.js';

const wood = { plank: ['#c8945c', '#a0703e', '#7c5230', '#56381e'], rim: ['#4a3a2c', '#6a5640'], rimFar: ['#3a2e24', '#52432f'], spoke: '#7c5230', hub: '#3a2e24', cushion: ['#d8b070', '#b88c4a', '#8a6630', '#5e441c'], gold: '#e8bf62', sack: '#c9b48a', frame: '#56381e', hoop: '#7c5230' };
const ramp = (arr, extra) => Object.assign(arr, extra);
const coat = (hi, base, sh, dk, fhi, fbase, fsh, fdk) => ({ hi, base, sh, dk, fhi, fbase, fsh, fdk });
const HORSE_BAY = { ...PAL2, ...coat('#c48a5a', '#9a6238', '#744626', '#4e2e18', '#8a5632', '#704428', '#58361e', '#3e2414'), mane: ['#4a3426', '#33241a', '#221810', '#140e08'], muzzle: '#7a5038' };
const HORSE_BLACK = { ...PAL2, ...coat('#4e4a5c', '#2f2c3a', '#211f2a', '#16141c', '#2c2936', '#211f2a', '#18161f', '#100f15'), mane: ['#3a3646', '#24222c', '#16141c', '#0c0b10'], muzzle: '#3a3646' };
const HORSE_WHITE = { ...PAL2, ...coat('#fbf7ee', '#e4ddd0', '#c3baa9', '#9a917f', '#d8d0c1', '#bcb3a2', '#a1988a', '#7f776a'), mane: ['#ffffff', '#e6e2da', '#c9c2b4', '#a59d8c'], muzzle: '#d8c8bc' };

const COL = { horse: [57, 44], mule: [51, 42], buffalo: [85, 46] };
const one = (fn, P, o, dz = 0) => f => ({ q: fn(f, P, { ...o, bare: true }), dx: 0, dz, collar: COL[fn === horse2 ? 'horse' : fn === mule ? 'mule' : 'buffalo'] });
const build = (cartO, P, pullers, gap = -10) => f => {
  const cart = cartBody(f, P, cartO);
  const ps = pullers.map(mk => mk(f));
  return compose(cart, ps, gap);
};

export const CART_KIN = {
  starter_cart: ['낡은 손수레', 1, f => { const c = cartBody(f, { ...wood, plank: ['#a89a84', '#867864', '#665a4a', '#463e34'], sackT: ['#d8c49a', '#b8a070', '#8a7448', '#5e4e2e'], rope: '#6a5236' }, { kind: 'hand' }); return compose(c, [], 0); }],
  hn_ash_mule: ['잿빛 노새 수레', 3, build({ seats: 3 }, { ...wood, plank: ['#9a9088', '#787068', '#5a544e', '#3e3a36'], cushion: ['#c8a070', '#a07850', '#785838', '#544028'] }, [one(mule, { ...PAL_MULE, ...coat('#a8a4a0', '#86827e', '#66625e', '#46423f', '#7c7874', '#64605c', '#504c48', '#3a3734'), pale: '#c8c4c0', paled: '#a8a4a0' }, {})])],
  rb_mount_dalmaji: ['공작 수레', 4, build({ kind: 'coach', trim: true }, { ...wood, back: ['#3a4a9a', '#2c3a80', '#202c66', '#16204a'], roof: ['#4a5cb0', '#2c3a80', '#202c66', '#16204a'], panel: ['#3a4a9a', '#2c3a80', '#202c66', '#16204a'], frame: '#c8a040', rim: ['#c8a040', '#e8c860'], hub: '#e8c860' }, [f => ({ q: mini('peacock', f, ramp(['#4ac0b0', '#2a8aa0', '#1c6680', '#124460'], { tail: ['#3aa070', '#2a7a58', '#5ac088'], eyeSpot: '#e8c040', beak: '#d8c8a0', leg: '#7a6a5a', harness: '#e8c060' }), 1.7), dx: 0, dz: 0, collar: [29, 25] }), f => ({ q: mini('peacock', f + 1, ramp(['#3aa8a0', '#22788c', '#185a70', '#103c54'], { tail: ['#2e8a60', '#22684c', '#4aa878'], eyeSpot: '#d8b030', beak: '#c8b890', leg: '#6a5a4a', harness: '#c8a040' }), 1.7), dx: 14, dy: -3, dz: -3, collar: [29, 25], far: true })], -4)],
  fm_black_lotus: ['그림자 너구리 수레', 4, build({ w: 58 }, { ...wood, plank: ['#5a5060', '#443c4a', '#322c38', '#221e26'], cushion: ['#7a5a8a', '#5a4068', '#40304c', '#2a2032'] }, [f => ({ q: mini('raccoon', f, ramp(['#9a9088', '#706860', '#4e4842', '#34302c'], { harness: '#7a5a8a' }), 1.9), dx: 0, dz: 0, collar: [34, 27] })], -4)],
  hn_gold_coach: ['금테 마차', 4, build({ kind: 'coach', trim: true }, { ...wood, back: ['#8a3a2a', '#6a2a1e', '#4e1e16', '#34140e'], roof: ['#a84a32', '#7a3022', '#5a2218', '#3a160e'], panel: ['#8a3a2a', '#6a2a1e', '#4e1e16', '#34140e'], frame: '#e8c060', rim: ['#e8c060', '#ffe08a'], rimFar: ['#a88838', '#c8a850'], hub: '#ffe08a' }, [one(horse2, HORSE_BAY, {})])],
  ink_cart: ['먹빛 쌍마 수레', 4, build({ kind: 'cover' }, { ...wood, plank: ['#4a4650', '#36323c', '#26242c', '#18161c'], canvasT: ['#5a5a66', '#44444e', '#33333c', '#24242a'], hoop: '#18161c', cushion: ['#5a5a66', '#44444e', '#33333c', '#24242a'] }, [one(horse2, HORSE_BLACK, {}), f => ({ q: horse2(f + 4, { ...HORSE_BLACK, ...coat('#3e3a4a', '#26232e', '#1a1822', '#100f15', '#22202a', '#1a1822', '#131118', '#0b0a0e') }, { bare: true }), dx: -6, dy: -3, dz: -4, collar: [57, 44], far: true })])],
  buffalo_cart: ['물소 달구지', 4, build({}, wood, [one(buffalo, PAL_BUF, {})], -14)],
  snow_sled: ['설원 개썰매', 4, build({ kind: 'sled', fur: true }, { ...wood, plank: ['#b8c8d8', '#8aa0b8', '#64788e', '#445466'], runner: ['#6a7a8a', '#3e4a56'], cushion: ['#e8e4dc', '#c8c2b6', '#a49c8c', '#7a7466'], fur: ['#ffffff', '#e8e4dc', '#c8c2b6'] }, [0, 1, 2].flatMap(i => [f => ({ q: mini('dog', f + i, ramp(['#e8e6e2', '#b8b4ae', '#8a8680', '#5a5652'], { harness: '#c03040' }), 1.3), dx: i * 30, dz: 0, collar: [23, 19], chain: true }), f => ({ q: mini('dog', f + i + 1, ramp(['#8a8680', '#5a5652', '#3e3b38', '#28262a'], { harness: '#902030' }), 1.3), dx: i * 30 + 5, dy: -3, dz: -3, collar: [23, 19], chain: true, far: true })]), -2)],
  ember_bison: ['잔불 들소 수레', 4, build({}, { ...wood, plank: ['#8a6a5a', '#6a4e40', '#4e382e', '#34241c'], cushion: ['#e8804a', '#c05a2a', '#8a3c18', '#5a240c'] }, [one(buffalo, { ...PAL_BUF, ...coat('#8a6a58', '#5e4638', '#46322a', '#2e201a', '#54402f', '#443226', '#36281e', '#241a14'), horn: ['#ffd070', '#ff8a30', '#c84a18', '#7a2a0c'], muzzle: '#6a5040', muzzled: '#4a382c', mud: '#e87040' }, {})], -14)],
  lantern_coach: ['청사 쌍두마차', 4, build({ kind: 'coach', lanterns: true, trim: true }, { ...wood, back: ['#2c4a8c', '#1c3a70', '#142c56', '#0c1e3c'], roof: ['#c03040', '#902030', '#6a1820', '#481014'], panel: ['#2c4a8c', '#1c3a70', '#142c56', '#0c1e3c'], frame: '#c03040' }, [one(horse2, HORSE_WHITE, {}), f => ({ q: horse2(f + 4, { ...HORSE_WHITE, ...coat('#e4ddd0', '#c3baa9', '#a1988a', '#7f776a', '#bcb3a2', '#a1988a', '#8a8274', '#6a6358') }, { bare: true }), dx: -6, dy: -3, dz: -4, collar: [57, 44], far: true })])],
  bu_karez_cart: ['물길 당나귀 수레', 3, build({ seats: 3 }, { ...wood, plank: ['#d8b48a', '#b48e64', '#8c6a46', '#644a30'], cushion: ['#a86a9a', '#864e7a', '#62385a', '#42243c'] }, [one(mule, { ...PAL_MULE, ...coat('#b8a48c', '#96826a', '#74624e', '#524436', '#8a7864', '#706050', '#584a3e', '#40362c'), pale: '#e0d4c4', paled: '#c0b4a2' }, {})])],
};
export const cartKinFn = id => CART_KIN[id][2];
