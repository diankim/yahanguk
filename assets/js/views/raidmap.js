import { esc, icon } from '../core.js';
import { JOB_PATHS } from '../jobicon.js';
import { RAID_MAP } from '../rules.js';

const C = 150, R0 = 60, R1 = 142, CENTER = { 1: -90, 2: 0, 3: 90, 4: 180 };
const rad = a => a * Math.PI / 180;
const pt = (r, a) => `${(C + r * Math.cos(rad(a))).toFixed(1)} ${(C + r * Math.sin(rad(a))).toFixed(1)}`;
function sector(z) {
  const a0 = CENTER[z] - 43, a1 = CENTER[z] + 43;
  return `M${pt(R1, a0)} A${R1} ${R1} 0 0 1 ${pt(R1, a1)} L${pt(R0, a1)} A${R0} ${R0} 0 0 0 ${pt(R0, a0)} Z`;
}
const rot = (z, dx, dy) => { let x = dx, y = dy; for (let i = 1; i < z; i++) [x, y] = [-y, x]; return [C + x, C + y]; };
const fx = n => n.toFixed(1);
const SQ = { o: 142, i: 56, g: 5 };
function trap(z) {
  const { o, i, g } = SQ, pts = [[-o + g, -o], [o - g, -o], [i - g * 0.4, -i - g], [-i + g * 0.4, -i - g]];
  return 'M' + pts.map(([x, y]) => rot(z, x, y).map(fx).join(' ')).join(' L') + ' Z';
}
const sqAt = (z, u, d) => rot(z, u, -SQ.o + d);
const adjacent = (a, b) => [1, 3].includes((b - a + 4) % 4);
export const pair = (z, wave) => [1, 2, 3, 4].filter(x => (wave === 1) === [z, z % 4 + 1].includes(x));

export function ringSvg(map, members, playing, bossName = RAID_MAP.boss, shape = 'ring') {
  const sq = shape === 'square';
  if (!map) return '';
  const me = map.me, zones = map.zones || {}, names = map.names || ['북', '동', '남', '서'];
  const cls = { 1: [], 2: [], 3: [], 4: [] }, tag = { 1: [], 2: [], 3: [], 4: [] };
  if (map.swing) { cls[map.swing.z].push('sw'); tag[map.swing.z].push(RAID_MAP.swing(map.swing.secs, map.swing.mul)); }
  if (map.tide) {
    const first = map.tide.s === 'tell';
    pair(map.tide.z, 1).forEach(z => { cls[z].push(first ? 'w1' : 'w0'); if (first) tag[z].push(RAID_MAP.wave1(map.tide.secs)); });
    pair(map.tide.z, 2).forEach(z => { cls[z].push(first ? 'w2' : 'w1'); tag[z].push(RAID_MAP.wave2(first ? null : map.tide.secs)); });
  }
  if (map.weight) { cls[map.weight.z].push('wt'); tag[map.weight.z].push(RAID_MAP.weight); }
  if (map.brand) { cls[map.brand.z].push('br'); tag[map.brand.z].push(RAID_MAP.brand(map.brand.secs)); }
  const by = { 1: [], 2: [], 3: [], 4: [] };
  for (const m of members || []) { const z = zones[m.id]; if (z && !m.left) by[z].push(m); }
  let tokens = '';
  for (const z of [1, 2, 3, 4]) {
    by[z].sort((a, b) => (b.me ? 1 : 0) - (a.me ? 1 : 0)).slice(0, 15).forEach((m, i) => {
      const ring = Math.floor(i / 5), k = i % 5, r = 90 + ring * 19, a = CENTER[z] + (k - 2) * (15 - ring * 2);
      const [x, y] = sq ? sqAt(z, (k - 2) * (24 - ring * 3), 26 + ring * 22) : pt(r, a).split(' ').map(Number), path = JOB_PATHS[m.job] || '';
      tokens += `<g class="rr-tok jb-${esc(m.job || '')} ${m.me ? 'me' : ''} ${m.out || m.away || m.resting ? 'out' : ''}" transform="translate(${x} ${y})"><title>${esc(m.name)}</title><circle r="9.5"></circle>${path ? `<path d="${path}" transform="translate(-6.6 -6.6) scale(.55)"></path>` : ''}</g>`;
    });
  }
  const zoneEl = z => {
    const go = playing && me && adjacent(me, z);
    const [lx, ly] = sq ? sqAt(z, 0, 10) : pt(R1 - 12, CENTER[z]).split(' ').map(Number);
    const [tx, ty] = sq ? sqAt(z, 0, 76) : pt(R0 + 11, CENTER[z]).split(' ').map(Number);
    return `<g class="rr-zone ${cls[z].join(' ')} ${z === me ? 'mine' : ''} ${go ? 'go' : ''}" ${go ? `data-zone="${z}" role="button" aria-label="${esc(RAID_MAP.move(names[z - 1]))}"` : ''}>
      <path d="${sq ? trap(z) : sector(z)}"></path>
      <text class="rr-name" x="${lx}" y="${ly}">${esc(names[z - 1])}</text>
      ${tag[z].length ? `<text class="rr-mark" x="${tx}" y="${ty}">!</text>` : ''}
      ${go ? `<title>${esc(RAID_MAP.move(names[z - 1]))}</title>` : ''}</g>`;
  };
  const lines = new Map();
  for (const z of [1, 2, 3, 4]) for (const t of tag[z]) lines.set(t, [...(lines.get(t) || []), z]);
  const kind = t => t.startsWith(RAID_MAP.weight) ? 'wt' : t.startsWith(RAID_MAP.brand('').split(' ')[0]) ? 'br' : cls[lines.get(t)[0]].find(c => c !== 'wt' && c !== 'br') || 'sw';
  const legend = [...lines].map(([t, zs]) => `<span class="rr-tg ${kind(t)}"><b>${esc(zs.map(z => names[z - 1]).join('·'))}</b> ${esc(t)}</span>`).join('');
  const boss = sq ? `<rect class="rr-boss" x="${C - 48}" y="${C - 48}" width="96" height="96" rx="6"></rect>${[[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([a, b]) => `<path class="rr-chain" d="M${C + a * 48} ${C + b * 48} L${C + a * 142} ${C + b * 142}"></path>`).join('')}` : `<circle class="rr-wave" cx="${C}" cy="${C}" r="${R1 + 4}"></circle><circle class="rr-boss" cx="${C}" cy="${C}" r="${R0 - 8}"></circle>`;
  return `<svg class="rr-svg ${sq ? 'sq' : 'rd'}" viewBox="-4 -4 308 308" role="img" aria-label="${esc(RAID_MAP.label)}">
    ${[1, 2, 3, 4].map(zoneEl).join('')}
    ${boss}
    ${icon('oni', 34).replace('<svg ', `<svg x="${C - 17}" y="${C - 28}" `).replace('class="ico"', 'class="ico rr-oni"')}<text class="rr-bname" x="${C}" y="${C + 22}">${esc(bossName)}</text>
    ${tokens}</svg>${legend ? `<p class="rr-tags">${legend}</p>` : playing ? `<p class="rr-hint muted small">${esc(RAID_MAP.hint)}</p>` : ''}`;
}
