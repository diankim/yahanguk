import { esc } from './core.js';
export const glyph = (d, sz = 13) => `<svg class="wfx-g" width="${sz}" height="${sz}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${d}"/></svg>`;
export const fxBadge = (cls, g, n, tip) => `<span class="wfx ${cls}" data-tip="${esc(tip)}" tabindex="0" aria-label="${esc(String(tip).split(/[\n·—]/)[0].trim())}">${g}${n != null ? `<i>${n}</i>` : ''}</span>`;
