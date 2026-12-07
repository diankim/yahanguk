import { sceneParts } from '../../assets/js/scenery.js';

let seq = 0;
export const SPEED = { sky: 0.12, far: 0.3, far2: 0.55, mid: 0.9, near: 1.4 };

export function scrollScene(theme, phase, weather, realm) {
  const { L, sk, TILE_X, TILE_W, SPAN } = sceneParts(theme, phase, weather, realm);
  const layers = {
    sky: sk.out,
    far: `<path class="ln-far" d="${L.far}"/>` + (L.snow ? `<path class="ln-snow" d="${L.snow}"/>` : ''),
    far2: L.far2 ? `<path class="ln-far2" d="${L.far2}"/>` : '',
    mid: (L.mid ? `<path class="ln-mid" d="${L.mid}"/>` : '') + (L.line ? `<g class="ln-line">${L.line}</g>` : ''),
    near: (L.near ? `<path class="ln-near" d="${L.near}"/>` : '') + (L.gold ? `<g class="ln-gold">${L.gold}</g>` : ''),
  };
  const step = TILE_W - 2, n = Math.ceil((SPAN - 640 + TILE_W) / TILE_W) + 3, id = `ss${++seq}`;
  const masks = Array.from({ length: n }, (_, i) => `<mask id="${id}-${i}" maskUnits="userSpaceOnUse" x="${TILE_X - i * step}" y="0" width="${TILE_W}" height="150"><rect x="${TILE_X - i * step}" y="0" width="${TILE_W}" height="150" fill="#fff"/></mask>`).join('');
  const tiles = body => Array.from({ length: n }, (_, i) => `<g mask="url(#${id}-${i})"><g transform="translate(${-i * step} 0)${i % 2 ? ` translate(${TILE_X + 640} 0) scale(-1 1)` : ''}">${body}</g></g>`).join('');
  const groups = Object.entries(layers).filter(([, b]) => b).map(([k, b]) => `<g data-ly="${k}">${tiles(b)}</g>`).join('');
  const svg = `<svg class="scene-art" viewBox="${640 - SPAN} 0 ${SPAN} 150" preserveAspectRatio="xMaxYMax slice" aria-hidden="true"><defs>${masks}</defs>${sk.orb}${groups}<rect class="ln-near" x="${640 - SPAN}" y="145" width="${SPAN}" height="5"/></svg>`;
  const P = 2 * step;
  const move = (root, dist) => root.querySelectorAll('[data-ly]').forEach(g => {
    const v = (P - (dist * SPEED[g.dataset.ly]) % P) % P;
    g.setAttribute('transform', `translate(${v.toFixed(2)} 0)`);
  });
  return { svg, move };
}
