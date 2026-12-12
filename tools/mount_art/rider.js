import { avatarPixels, AW, AH } from '../../assets/js/housing/avatarsprite.js';
const OUT = '#1a120e';
export function riderPixels(look, frame) {
  const a = avatarPixels(look, frame), k = 0.62, W = Math.round(AW * k), H = Math.round(AH * k), px = new Array(W * H).fill(null);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const sx = Math.min(AW - 1, Math.floor((x + 0.5) / k)), sy = Math.min(AH - 1, Math.floor((y + 0.5) / k));
    const c = a[sy * AW + sx]; px[y * W + x] = c === OUT ? null : c;
  }
  const out = px.slice();
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (!px[y * W + x] && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => { const X = x + dx, Y = y + dy; return X >= 0 && Y >= 0 && X < W && Y < H && px[Y * W + X]; })) out[y * W + x] = OUT;
  const legC = [a[29 * AW + 12], a[30 * AW + 11], a[28 * AW + 13]].find(c => c && c !== OUT) || '#3c3550';
  const shirt = a[24 * AW + 9] && a[24 * AW + 9] !== OUT ? a[24 * AW + 9] : '#7a8a6a';
  const skin = look.skin_c ? '#' + look.skin_c : a[16 * AW + 9] || '#f3d2b4';
  return { W, H, px: out, legC, shirt, skin };
}
