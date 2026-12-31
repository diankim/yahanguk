import { esc, icon } from '../core.js';
import { memTok } from './fightui.js';
import { JOB_PATHS } from '../jobicon.js';
import { RAID_MAP } from '../rules.js';
import { TEL_DEFS, telWave, telChev } from './telfx.js';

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
  const sec = { 1: null, 2: null, 3: null, 4: null }, fxs = { 1: '', 2: '', 3: '', 4: '' };
  const mid = (z, d = 0) => sq ? sqAt(z, 0, 46 + d) : pt((R0 + R1) / 2 + d, CENTER[z]).split(' ').map(Number);
  const tan = (z, k) => { const [x, y] = mid(z), a = rad(CENTER[z] + 90); return [x + Math.cos(a) * k, y + Math.sin(a) * k]; };
  const big = (x, y, inner, k = 1.7) => `<g transform="translate(${fx(x)} ${fx(y)}) scale(${k})">${inner}</g>`;
  const setSec = (z, v) => { if (v != null && (sec[z] == null || v < sec[z])) sec[z] = v; };
  if (map.swing) { const z = map.swing.z, due = map.swing.secs <= 2; cls[z].push('sw'); tag[z].push(RAID_MAP.swing(map.swing.secs, map.swing.mul)); setSec(z, map.swing.secs);
    fxs[z] += `<g class="rr-fx sw">${[-16, 16].map(d => big(...mid(z, d), telChev(0, 0, rad(CENTER[z]), due), 1.5)).join('')}</g>`; }
  if (map.tide) {
    const first = map.tide.s === 'tell', due = map.tide.secs <= 1.5;
    pair(map.tide.z, 1).forEach(z => { cls[z].push(first ? 'w1' : 'w0'); if (first) { tag[z].push(RAID_MAP.wave1(map.tide.secs)); setSec(z, map.tide.secs);
      fxs[z] += `<g class="rr-fx w">${[-14, 14].map(d => big(...mid(z, d), telWave(0, 0, rad(CENTER[z] + 90), due), 2.1)).join('')}</g>`; } });
    pair(map.tide.z, 2).forEach(z => { cls[z].push(first ? 'w2' : 'wb'); tag[z].push(RAID_MAP.wave2(first ? null : map.tide.secs)); if (!first) { setSec(z, map.tide.secs);
      fxs[z] += `<g class="rr-fx w back">${[-14, 14].map(d => big(...mid(z, d), telWave(0, 0, rad(CENTER[z] - 90), due), 2.1)).join('')}</g>`; } });
  }
  if (map.weight) { const z = map.weight.z; cls[z].push('wt'); tag[z].push(RAID_MAP.weight);
    fxs[z] += `<g class="rr-fx wt">${big(...tan(z, -26), telChev(0, 0, rad(CENTER[z] + 90), false), 1.4)}${big(...tan(z, 26), telChev(0, 0, rad(CENTER[z] - 90), false), 1.4)}</g>`; }
  if (map.brand) { const z = map.brand.z; cls[z].push('br'); tag[z].push(RAID_MAP.brand(map.brand.secs)); setSec(z, map.brand.secs);
    const [x, y] = mid(z); fxs[z] += `<g class="rr-fx br ${map.brand.secs <= 2 ? 'due' : ''}"><circle class="rip" cx="${fx(x)}" cy="${fx(y)}" r="30"></circle><circle class="rip r2" cx="${fx(x)}" cy="${fx(y)}" r="30"></circle></g>`; }
  const by = { 1: [], 2: [], 3: [], 4: [] };
  for (const m of members || []) { const z = zones[m.id]; if (z && !m.left) by[z].push(m); }
  let tokens = '';
  for (const z of [1, 2, 3, 4]) {
    by[z].sort((a, b) => (b.me ? 1 : 0) - (a.me ? 1 : 0)).slice(0, 15).forEach((m, i) => {
      const ring = Math.floor(i / 5), k = i % 5, r = 97 + ring * 23, a = CENTER[z] + (k - 2) * (1490 / r);
      const [x, y] = sq ? sqAt(z, (k - 2) * 26, 24 + ring * 24) : pt(r, a).split(' ').map(Number), path = JOB_PATHS[m.job] || '';
      tokens += `<g transform="translate(${x} ${y})"><g class="rr-tok jb-${esc(m.job || '')} ${m.me ? 'me' : ''} ${m.out || m.away || m.resting ? 'out' : ''}"><title>${esc(m.name)}</title><circle r="9.5"></circle>${path ? `<path d="${path}" transform="translate(-6.6 -6.6) scale(.55)"></path>` : ''}</g></g>`;
    });
  }
  const zoneEl = z => {
    const go = playing && me && adjacent(me, z);
    const [lx, ly] = sq ? sqAt(z, 100, 9) : pt(R1 - 9, CENTER[z] + 38).split(' ').map(Number);
    const [tx, ty] = sq ? sqAt(z, 0, 80) : pt(R0 + 9, CENTER[z] - 30).split(' ').map(Number);
    return `<g class="rr-zone ${cls[z].join(' ')} ${z === me ? 'mine' : ''} ${go ? 'go' : ''}" ${go ? `data-zone="${z}" role="button" aria-label="${esc(RAID_MAP.move(names[z - 1]))}"` : ''}>
      <path d="${sq ? trap(z) : sector(z)}"></path>
      <text class="rr-name" x="${lx}" y="${ly}">${esc(names[z - 1])}</text>
      ${sec[z] != null ? `<text class="rr-sec ${sec[z] <= 2 ? 'due' : ''}" x="${tx}" y="${ty}">${Math.ceil(sec[z])}</text>` : ''}
      ${tag[z].length ? `<title>${esc(tag[z].join(' · '))}</title>` : ''}
      ${go && !tag[z].length ? `<title>${esc(RAID_MAP.move(names[z - 1]))}</title>` : ''}</g>`;
  };
  const boss = sq ? `<rect class="rr-boss" x="${C - 48}" y="${C - 48}" width="96" height="96" rx="6"></rect>${[[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([a, b]) => `<path class="rr-chain" d="M${C + a * 48} ${C + b * 48} L${C + a * 142} ${C + b * 142}"></path>`).join('')}` : `<circle class="rr-wave" cx="${C}" cy="${C}" r="${R1 + 4}"></circle><circle class="rr-boss" cx="${C}" cy="${C}" r="${R0 - 8}"></circle>`;
  return `<svg class="rr-svg ${sq ? 'sq' : 'rd'}" viewBox="-4 -4 308 308" role="img" aria-label="${esc(RAID_MAP.label)}">${TEL_DEFS}
    ${[1, 2, 3, 4].map(zoneEl).join('')}
    ${boss}
    ${icon('oni', 34).replace('<svg ', `<svg x="${C - 17}" y="${C - 28}" `).replace('class="ico"', 'class="ico rr-oni"')}<text class="rr-bname" x="${C}" y="${C + 22}">${esc(bossName)}</text>
    ${[1, 2, 3, 4].map(z => fxs[z]).join('')}${tokens}</svg>${playing ? `<p class="rr-hint muted small">${esc(RAID_MAP.hint)}</p>` : ''}`;
}

export function finalBoard(r, members, bossName) {
  const ms = (members || []).filter(m => !m.left).slice(0, 4), n = ms.length || 1;
  const slots = ms.map((m, i) => [Math.round(150 + (i - (n - 1) / 2) * 62), 232]);
  const charge = !!r.charge, cdue = charge && r.charge.secs != null && r.charge.secs <= 2.5;
  const swing = /휘두를/.test(r.intent || ''), aoe = /광역|쓸어|모두/.test(r.intent || '');
  let fx = '';
  if (charge) fx += `<g class="gwb-fx vortex ${cdue ? 'due' : ''}"><circle class="rip in" cx="150" cy="78" r="66"/><circle class="rip in r2" cx="150" cy="78" r="66"/></g>`;
  if (swing || aoe) fx += `<g class="gwb-fx sw">${[90, 150, 210].map(x => `<g transform="translate(${x} 163) scale(1.6)">${telChev(0, 0, Math.PI / 2, swing)}</g>`).join('')}</g>`;
  ms.forEach((m, i) => { if ((m.buffs || []).some(k => k === 'bound' || k === 'chain')) fx += `<path class="hx-chain due" d="M150 125 L${slots[i][0]} ${slots[i][1]}"/>`; });
  const toks = ms.map((m, i) => { const [x, y] = slots[i]; return `<g data-mid="${esc(m.id)}" class="gw-tok jb-${esc(m.job || '')} ${m.me ? 'me' : ''} ${m.out || m.away || m.resting ? 'rest' : ''}"><circle cx="${x}" cy="${y}" r="13"/>${memTok(m, x, y, 19)}<title>${esc(m.name)}</title></g>`; }).join('');
  return `<svg class="rr-svg gw-map fin-map ${charge ? 'gim' : ''} ${cdue ? 'due' : ''}" viewBox="0 0 300 300" role="img" aria-label="${esc(bossName)}">${TEL_DEFS}
    <rect class="gwb-cell boss" x="6" y="6" width="288" height="144" rx="10"/><rect class="gwb-cell party" x="6" y="178" width="288" height="116" rx="10"/>
    <circle class="gwb-core" cx="150" cy="78" r="46"/>${icon('oni', 36).replace('<svg ', '<svg x="132" y="52" ').replace('class="ico"', 'class="ico boss-oni"')}<text class="gwb-name" x="150" y="110">${esc(bossName)}</text>
    ${fx}${toks}</svg>`;
}
