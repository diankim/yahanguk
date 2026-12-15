import { esc, icon } from '../core.js';
import { memTok } from './fightui.js';
import { SEA_BOSS as T } from '../rules.js';
import { TEL_DEFS, telWave, telChev } from './telfx.js';
import { GAMEDATA as GD } from '../gamedata.js';

const due = h => Number(h.left) <= 0;
const num = h => due(h) ? '!' : String(h.left);
const fx = n => Number(n).toFixed(1);
const nameOf = (s, id) => (s.members || []).find(m => m.id === id)?.name || '';
const C = T.common;

const hasMech = (s, k) => { const B = GD.boss?.[s.boss] || {}, seq = (s.mode === 'story' ? B.story?.board?.seq : B.board?.seq) || []; return !seq.length || seq.some(e => (e.m || []).includes(k)); };
export const mbOn = s => s?.board?.engine === 'mb' || ['cheonhyeong', 'sugyeja'].includes(s?.boss);
export const seaOn = s => s?.boss === 'dohaesu' || s?.boss === 'ttangul' || mbOn(s);
const memOf = (s, id) => (s.members || []).find(m => m.id === id);
export const seaFell = (s, id) => seaOn(s) && !!(memOf(s, id)?.fell ?? (s.board?.fell || []).includes(id));
export const seaDue = s => (s.board?.hz || []).some(h => h.k !== 'whirl' && h.type !== 'engulf' && due(h));

let seen = { key: '', at: 0 };
function moved(s) {
  const f = s.fight || {}, key = `${f.id}:${f.round}`, ms = (s.members || []).filter(m => m.pushed && m.pos != null);
  if (seen.key !== key) seen = { key, at: Date.now() };
  return {
    trails: ms.filter(m => m.prev != null).map(m => ({ id: m.id, from: Number(m.prev), to: Number(m.pos), fell: !!m.fell })),
    fresh: new Set(Date.now() - seen.at < 3000 ? ms.filter(m => m.fell).map(m => Number(m.pos)) : []),
  };
}

export const seaMoves = s => s.board?.moves || [];

function trailSvg(t, at) {
  const [x1, y1] = at(t.from), [x2, y2] = at(t.to), a = Math.atan2(y2 - y1, x2 - x1), d = Math.hypot(x2 - x1, y2 - y1);
  if (d < 4) return '';
  const ex = x2 - 13 * Math.cos(a), ey = y2 - 13 * Math.sin(a);
  return `<g class="sea-trail ${t.fell ? 'fell' : ''}"><line x1="${fx(x1)}" y1="${fx(y1)}" x2="${fx(ex)}" y2="${fx(ey)}"/><path d="M${fx(ex + 7 * Math.cos(a))} ${fx(ey + 7 * Math.sin(a))} L${fx(ex - 6 * Math.cos(a - .6))} ${fx(ey - 6 * Math.sin(a - .6))} L${fx(ex - 6 * Math.cos(a + .6))} ${fx(ey - 6 * Math.sin(a + .6))}Z"/></g>`;
}
function tag(x, y, h, cls = '', r = 10) { return `<g class="hx-tag ${cls} ${r < 10 ? 'sm' : ''} ${due(h) ? 'due' : ''}"><circle cx="${fx(x)}" cy="${fx(y)}" r="${r}"/><text x="${fx(x)}" y="${fx(y + r / 2)}">${num(h)}</text></g>`; }
function tokens(s, at, extra) {
  const who = {}, ms = s.members || [];
  for (const m of ms) if (m.pos != null && !m.out && !seaFell(s, m.id)) (who[m.pos] = who[m.pos] || []).push(m);
  let g = '';
  for (const m of ms) {
    if (!seaFell(s, m.id) || m.pos == null) continue;
    const busy = !!who[m.pos], [cx, cy] = at(Number(m.pos)), x = busy ? cx + 13 : cx, y = busy ? cy + 12 : cy, r = busy ? 6 : 10, k = r / 2;
    g += `<g class="sea-ghost"><circle cx="${fx(x)}" cy="${fx(y)}" r="${r}"/><path d="M${fx(x - k)} ${fx(y - k)}L${fx(x + k)} ${fx(y + k)}M${fx(x + k)} ${fx(y - k)}L${fx(x - k)} ${fx(y + k)}"/><title>${esc(m.name)} · ${esc(C.fellLong)}</title></g>`;
  }
  for (const [c, list] of Object.entries(who)) {
    const [x, y] = at(Number(c));
    list.slice(0, 4).forEach((m, i) => {
      const many = list.length > 1, dx = many ? (i % 2 ? 10 : -10) : 0, dy = many ? (i > 1 ? 9 : -7) : -2, r = list.length > 2 ? 9.5 : 11;
      g += `<g data-mid="${esc(m.id)}" class="hx-tok jb-${esc(m.job || '')} ${m.id === s.me ? 'me' : ''} ${m.resting ? 'rest' : ''}"><circle cx="${fx(x + dx)}" cy="${fx(y + dy)}" r="${r}"/>${memTok(m, x + dx, y + dy, Math.round(r * 1.45))}<title>${esc(m.name)}</title></g>${extra(m, x + dx, y + dy)}`;
    });
  }
  return g;
}
function hint(s, live, moveTo, lines) {
  const b = s.board || {}, cut = b.cut, enr = Number(s.fight?.enrage || 0);
  const cutTxt = cut?.next != null && cut.i < 3 ? C.cut([75, 50, 25][cut.i], Math.max(0, cut.next - (s.fight?.round || 0))) : '';
  const top = [b.phase_name ? `<b>${esc(b.phase_name)}</b>` : '', ...lines, cutTxt ? esc(cutTxt) : '', enr ? `<b class="bad">${esc(C.cutLate(enr))}</b>` : ''].filter(Boolean).join(' · ');
  return `<p class="mk-hint muted small">${top}</p>${live ? `<p class="mk-hint muted small">${esc(moveTo ? C.stepTo(moveTo) : C.step)}</p>` : ''}`;
}

const DH_G = 64, DH_X = 14, DH_Y = 30;
const dhAt = c => [DH_X + ((c - 1) % 4) * (DH_G + 4) + DH_G / 2, DH_Y + Math.floor((c - 1) / 4) * (DH_G + 4) + DH_G / 2];
const DH_ANG = { E: 0, S: Math.PI / 2, W: Math.PI, N: -Math.PI / 2 };
const DH_ARROW = { E: '→', S: '↓', W: '←', N: '↑' };

function dhBoard(s, live, moveTo) {
  const b = s.board || {}, hz = b.hz || [], rift = new Set((b.rift || [6, 7, 10, 11]).map(Number)), head = Number(b.head), here = b.my_pos, dest = live ? moveTo : null;
  const moves = new Set(live ? seaMoves(s) : []), mm = moved(s), freshCells = mm.fresh;
  const flow = hz.find(h => h.k === 'surge') || hz.find(h => h.k === 'current'), breath = hz.find(h => h.k === 'breath'), headH = hz.find(h => h.k === 'head');
  const wave = flow && breath ? (Number(breath.left) <= Number(flow.left) ? breath : flow) : flow || breath;
  let cells = '', marks = '';
  for (let c = 1; c <= 16; c++) {
    const [x, y] = dhAt(c), r = rift.has(c), pushed = wave && due(wave) && !r;
    const cls = ['dh-cell', r ? 'rift' : 'sea', c === head ? 'head' : '', pushed ? 'sea-push due' : '', moves.has(c) ? 'mk-step' : '', c === dest ? 'dest' : '', c === here ? 'here' : '', freshCells.has(c) ? 'sea-fell-new' : ''].filter(Boolean).join(' ');
    const label = `${c}번 칸 · ${r ? T.dohaesu.cell.rift : c === head ? T.dohaesu.cell.head : T.dohaesu.cell.sea}${moves.has(c) ? ' · 눌러서 옮겨 서기' : ''}`;
    cells += `<rect class="${cls}" ${pushed ? 'data-push="water"' : ''} x="${fx(x - DH_G / 2)}" y="${fx(y - DH_G / 2)}" width="${DH_G}" height="${DH_G}" rx="6" ${moves.has(c) || (live && c === here) ? `data-mk-step="${c}"` : ''}><title>${esc(label)}</title></rect>`;
    if (!r) cells += `<text class="hx-no" x="${fx(x - DH_G / 2 + 8)}" y="${fx(y - DH_G / 2 + 12)}">${c}</text>`;
    if (c === head) cells += `${icon('oni', 18).replace('<svg ', `<svg x="${fx(x - 9)}" y="${fx(y - 12)}" `).replace('class="ico"', 'class="ico boss-oni"')}<text class="dh-head-t" x="${fx(x)}" y="${fx(y + DH_G / 2 - 6)}">${esc(T.dohaesu.hz.head)}</text>`;
    if (wave && wave === flow && !r) marks += telWave(x, y, DH_ANG[flow.dir] ?? 0, due(flow));
    if (wave && wave === breath && !r) { const [cx, cy] = dhAt(6); marks += telWave(x, y, Math.atan2(cy + DH_G / 2 + 2 - y, cx + DH_G / 2 + 2 - x), due(breath)); }
  }
  const [rx, ry] = dhAt(6), mid = [rx + DH_G / 2 + 2, ry + DH_G / 2 + 2];
  cells += `<g class="dh-rift ${breath ? 'spin' : ''} ${breath && due(breath) ? 'due' : ''}"><path d="M${fx(mid[0] - 50)} ${fx(mid[1] - 8)} q20 -18 34 -4 t30 -10 t20 14 M${fx(mid[0] - 46)} ${fx(mid[1] + 14)} q18 10 36 0 t32 6"/><circle class="eye" cx="${fx(mid[0])}" cy="${fx(mid[1])}" r="22"/><text x="${fx(mid[0])}" y="${fx(mid[1] + 5)}">${breath ? num(breath) : esc(T.dohaesu.boss.name)}</text></g>`;
  for (const h of hz) {
    if (h.k === 'spray') for (const c of h.cells || []) { const [x, y] = dhAt(Number(c)); marks += `<circle class="dh-spray ${due(h) ? 'due' : ''}" cx="${fx(x)}" cy="${fx(y)}" r="24"/>${tag(x + 20, y - 20, h, 'tide')}`; }
    if (h.k === 'whirl') { const [x, y] = dhAt(Number(h.c)); marks += `<g class="dh-whirl"><circle cx="${fx(x)}" cy="${fx(y)}" r="18"/><path d="M${fx(x)} ${fx(y)} m-10 0 a10 10 0 1 1 10 10 a6 6 0 1 1 -6 -6"/><text x="${fx(x + 19)}" y="${fx(y - 15)}">${esc(String(h.life ?? ''))}</text><title>${esc(T.dohaesu.hz.whirl)}</title></g>`; }
    if (h.k === 'tentacle' && (h.cells || []).length === 2) {
      const [x1, y1] = dhAt(Number(h.cells[0])), [x2, y2] = dhAt(Number(h.cells[1]));
      marks += `<g class="dh-tent ${due(h) ? 'due' : ''}"><line x1="${fx(x1)}" y1="${fx(y1)}" x2="${fx(x2)}" y2="${fx(y2)}"/></g>${tag(x1 + (x2 - x1) * .3, y1 + (y2 - y1) * .3 - 10, h)}`;
    }
  }
  if (headH) { const [x, y] = dhAt(head); marks += `<circle class="dh-headring ${due(headH) ? 'due' : ''}" cx="${fx(x)}" cy="${fx(y)}" r="28"/>${tag(x + 22, y - 22, headH, 'burst')}`; }
  const rw = b.ug?.wm?.k === 'rift4' ? b.ug.wm : null;
  if (rw?.order) for (const [c, n] of Object.entries(rw.order)) { const [x, y] = dhAt(Number(c)); marks += `<g class="wm-n"><circle cx="${fx(x - 18)}" cy="${fx(y + 18)}" r="11"/><text x="${fx(x - 18)}" y="${fx(y + 23)}">${n}</text></g>`; }
  if (b.stun > 0) { const [x, y] = dhAt(head); marks += `<text class="dh-stun" x="${fx(x)}" y="${fx(y - 18)}">${esc(String(b.stun))}</text>`; }
  const top = flow ? `<text class="dh-flow ${flow.k} ${due(flow) ? 'due' : ''}" x="150" y="18">${esc(T.dohaesu.hz[flow.k])} ${DH_ARROW[flow.dir] || ''} ${num(flow)}</text>` : '';
  const wet = b.wet || {}, wmax = Number(b.wet_max || 3);
  const toks = tokens(s, dhAt, (m, x, y) => { const n = Math.min(wmax, Number(wet[m.id] || 0)); return n ? `<g class="dh-wet">${Array.from({ length: n }, (_, i) => `<circle cx="${fx(x - 5 + i * 5)}" cy="${fx(y + 15)}" r="2.4"/>`).join('')}</g>` : ''; });
  let destMark = '';
  if (dest) { const [x, y] = dhAt(dest); destMark = `<rect class="hx-destmark" x="${fx(x - DH_G / 2 + 5)}" y="${fx(y - DH_G / 2 + 5)}" width="${DH_G - 10}" height="${DH_G - 10}" rx="5"/>`; }
  const tent = hz.find(h => h.k === 'tentacle' && (h.cells || []).length === 2 && [h.a, h.b].includes(s.me));
  const lines = [b.mine != null && Number(b.mine) > 0 ? `<b class="${Number(b.mine) >= wmax ? 'bad' : ''}" data-tip="${esc(T.dohaesu.wetTip)}">${esc(T.dohaesu.wet(b.mine))}</b>` : '',
    tent ? esc(T.dohaesu.tent(Math.abs((tent.cells[0] - 1) % 4 - (tent.cells[1] - 1) % 4) + Math.abs(Math.floor((tent.cells[0] - 1) / 4) - Math.floor((tent.cells[1] - 1) / 4)))) : '',
    b.stun > 0 ? esc(T.dohaesu.stun(b.stun)) : '', breath ? `<b class="bad">${esc(T.dohaesu.gim.breath)}</b>` : '',
    rw ? `<b class="wm-name">「${esc(rw.name || '')}」</b> ${Number(rw.step || 0)}/${rw.steps || 4}${rw.due ? ' · !' : ''}` : ''];
  return `<div class="sea-wrap"><svg class="sea-map dh-map" viewBox="0 0 300 310" role="img" aria-label="${esc(T.dohaesu.boss.place)}">${TEL_DEFS}${top}${cells}${marks}${mm.trails.map(t => trailSvg(t, dhAt)).join('')}${toks}${destMark}</svg>
    ${hint(s, live, moveTo, lines)}</div>`;
}

const DU_S = 27, DU_CX = 150, DU_CY = 140;
const DU_D = [[1, 0], [1, -1], [0, -1], [-1, 0], [-1, 1], [0, 1]];
const duQR = (b, c) => (b.cells || [])[c - 1] || [0, 0];
const duRing = (b, c) => { const [q, r] = duQR(b, c); return Math.max(Math.abs(q), Math.abs(r), Math.abs(q + r)); };
function duOpen(b, c) {
  if (c == null || Number(c) === Number(b.center || 10)) return false;
  if (b.gone && duRing(b, c) === 2) return false;
  return !(String(c) in (b.holes || {}));
}
const hexPts = (x, y, r = DU_S - 1.5) => Array.from({ length: 6 }, (_, i) => { const t = Math.PI / 180 * (60 * i - 30); return `${fx(x + r * Math.cos(t))},${fx(y + r * Math.sin(t))}`; }).join(' ');
const DU_SLOT = { tr: [13, -15], tl: [-13, -15], r: [19, 3], l: [-19, 3] }, DU_SLOT_ORDER = ['tr', 'tl', 'r', 'l'];
const duAngD = d => { const [q, r] = DU_D[((d % 6) + 6) % 6]; return Math.atan2(1.5 * r, Math.sqrt(3) * (q + r / 2)); };

function duBoard(s, live, moveTo) {
  const b = s.board || {}, hz = b.hz || [], here = b.my_pos, dest = live ? moveTo : null, center = Number(b.center || 10), round = Number(b.round ?? s.fight?.round ?? 0);
  const at = c => { const [q, r] = duQR(b, c); return [DU_CX + DU_S * Math.sqrt(3) * (q + r / 2), DU_CY + DU_S * 1.5 * r]; };
  const outAng = c => { const [x, y] = at(c); return Math.atan2(y - DU_CY, x - DU_CX); };
  const moves = new Set(live ? seaMoves(s) : []), mm = moved(s), freshCells = mm.fresh;
  const holes = b.holes || {}, cracked = new Set((b.cracked || []).map(Number)), wedges = new Set((b.wedges || []).map(Number)), pulls = b.pulls || {};
  const zone = new Map(), add = (c, k) => zone.set(Number(c), [...(zone.get(Number(c)) || []), k]);
  const pushCell = new Set();
  for (const h of hz) {
    if (['slide', 'weight', 'boulder', 'shave'].includes(h.k)) for (const c of h.cells || []) add(c, `du-${h.k}${due(h) ? ' due' : ''}`);
    if (due(h) && ['slide', 'boulder', 'fist'].includes(h.k)) for (const c of h.cells || []) pushCell.add(Number(c));
  }
  const tilt = hz.find(h => h.k === 'tilt');
  const crowd = {};
  for (const m of s.members || []) if (m.pos != null && !m.out && !seaFell(s, m.id)) crowd[m.pos] = (crowd[m.pos] || 0) + 1;
  const occ = new Set(Object.keys(crowd).map(Number)), packed = new Set([...occ, ...(s.members || []).filter(m => m.pos != null && seaFell(s, m.id)).map(m => Number(m.pos))]);
  const used = new Map([...wedges].filter(c => !packed.has(c)).map(c => [c, new Set(['tl'])]));
  let cells = '', marks = '', tags = '';
  const put = (c, h, cls = '') => {
    const u = used.get(c) || new Set(), k = DU_SLOT_ORDER.find(z => !u.has(z)) || 'tr', [x, y] = at(c), [dx, dy] = DU_SLOT[k], w = (crowd[c] || 0) > 2 ? 1.3 : 1;
    u.add(k); used.set(c, u);
    tags += tag(x + dx * w, y + dy * w, h, cls, 8.5);
  };
  for (let c = 1; c <= (b.cells || []).length; c++) {
    if (c === center) continue;
    const [x, y] = at(c), hk = holes[String(c)], pit = (b.gone && duRing(b, c) === 2) || Number(hk) > 50, hole = hk != null && !pit;
    const push = !pit && !hole && (pushCell.has(c) || (tilt && due(tilt)));
    const cls = ['du-cell', duRing(b, c) === 1 ? 'inner' : 'outer', pit ? 'pit' : hole ? 'hole' : '', ...(pit || hole ? [] : zone.get(c) || []), push ? 'sea-push due' : '', moves.has(c) ? 'mk-step' : '', c === dest ? 'dest' : '', c === here ? 'here' : '', freshCells.has(c) ? 'sea-fell-new' : ''].filter(Boolean).join(' ');
    const label = `${c}번 칸 · ${pit ? T.ttangul.cell.pit : hole ? T.ttangul.cell.hole(hk) : cracked.has(c) ? T.ttangul.cell.cracked : duRing(b, c) === 1 ? T.ttangul.cell.inner : T.ttangul.cell.outer}${wedges.has(c) ? ` · ${T.ttangul.cell.wedge}` : ''}${moves.has(c) ? ' · 눌러서 옮겨 서기' : ''}`;
    cells += `<polygon class="${cls}" ${push ? 'data-push="ground"' : ''} points="${hexPts(x, y)}" ${moves.has(c) || (live && c === here) ? `data-mk-step="${c}"` : ''}><title>${esc(label)}</title></polygon>`;
    if (pit || hole) cells += `<text class="du-hole-t" x="${fx(x)}" y="${fx(y + 4)}">${pit ? '' : esc(String(hk))}</text>`;
    else {
      cells += `<text class="hx-no" x="${fx(x - 13)}" y="${fx(y + 15)}">${c}</text>`;
      if (cracked.has(c)) cells += `<path class="du-crack" d="M${fx(x - 13)} ${fx(y - 6)} l7 4 l4 -6 l6 8 l7 -3"/>`;
      const [wx, wy, ww] = packed.has(c) ? [x - 18, y + 3, 4] : [x - 13, y - 3, 6];
      if (wedges.has(c)) cells += `<g class="du-wedge"><path d="M${fx(wx - ww)} ${fx(wy)} L${fx(wx)} ${fx(wy - ww * 2)} L${fx(wx + ww)} ${fx(wy)}Z"/><title>${esc(T.ttangul.cell.wedge)}</title></g>`;
    }
    if (push) marks += telChev(x, y, tilt && due(tilt) ? duAngD(tilt.dir) : (hz.find(h => due(h) && h.k === 'boulder' && (h.cells || []).includes(c)) ? duAngD(hz.find(h => due(h) && h.k === 'boulder' && (h.cells || []).includes(c)).dir) : outAng(c)), true);
  }
  for (const k of hasMech(s, 'pull') ? Object.keys(pulls) : []) {
    const c = Number(k), [x, y0] = at(c), until = Number(pulls[k] || 0), stopped = until > round, act = hz.find(h => h.k === 'pull' && Number(h.c) === c);
    if (!duOpen(b, c)) continue;
    const r = packed.has(c) ? 5 : 8, y = packed.has(c) ? y0 + 15 : y0 + 11;
    marks += `<g class="du-pull ${act ? 'on' : ''} ${stopped ? 'stopped' : ''} ${act && due(act) ? 'due' : ''}"><circle cx="${fx(x)}" cy="${fx(y)}" r="${r}"/><path d="M${fx(x - r + 2)} ${fx(y)}H${fx(x + r - 2)}M${fx(x)} ${fx(y - r + 2)}V${fx(y + r - 2)}"/><title>${esc(stopped ? T.ttangul.cell.stopped(until - round) : T.ttangul.cell.pull)}</title></g>`;
    if (act) put(c, act, 'burst');
    else if (stopped) { const [dx, dy] = DU_SLOT.r; marks += `<text class="du-stop-t" x="${fx(x + dx)}" y="${fx(y0 + dy + 4)}">${esc(String(until - round))}</text>`; }
  }
  for (const h of hz) {
    if (h.k === 'slide' && h.cells?.length) put(Number(h.cells[0]), h);
    if (h.k === 'weight') for (const c of h.cells || []) { const [x, y] = at(Number(c)); marks += `<polygon class="du-weight-mark ${due(h) ? 'due' : ''}" points="${hexPts(x, y, DU_S - 7)}"/>`; put(Number(c), h, 'burst'); }
    if (h.k === 'boulder' && h.cells?.length) {
      const [x1, y1] = at(Number(h.cells[0])), [x2, y2] = at(Number(h.cells[h.cells.length - 1]));
      marks += `<g class="du-boulder ${due(h) ? 'due' : ''}"><line x1="${fx(x1)}" y1="${fx(y1)}" x2="${fx(x2)}" y2="${fx(y2)}"/></g>`;
      if (!due(h)) for (const c of h.cells) { const [x, y] = at(Number(c)); marks += telChev(x, y, duAngD(h.dir), false); }
      put(Number(h.cells[0]), h);
    }
    if (h.k === 'fist' && h.cells?.length) { const [x, y] = at(Number(h.cells[0])); marks += `<circle class="du-fist ${due(h) ? 'due' : ''}" cx="${fx(x)}" cy="${fx(y)}" r="20"/>`; put(Number(h.cells[0]), h); }
  }
  const pw = b.ug?.wm?.k === 'pulls' ? b.ug.wm : null;
  for (const x of pw?.mine || []) { const [px, py] = at(Number(x.c)); marks += `<g class="wm-n"><circle cx="${fx(px + 14)}" cy="${fx(py - 14)}" r="9"/><text x="${fx(px + 14)}" y="${fx(py - 10)}">${x.n}</text></g>`; }
  const shave = hz.find(h => h.k === 'shave');
  const core = `<g class="du-core ${tilt ? 'due' : ''}"><polygon points="${hexPts(DU_CX, DU_CY, DU_S - 2)}"/>${shave ? `<text x="${DU_CX}" y="${DU_CY + 4}">${num(shave)}</text>` : `${icon('oni', 18).replace('<svg ', `<svg x="${DU_CX - 9}" y="${DU_CY - 17}" `).replace('class="ico"', 'class="ico boss-oni"')}<text class="du-bn" x="${DU_CX}" y="${DU_CY + 12}">${esc(T.ttangul.boss.name)}</text>`}</g>`;
  const carry = b.carry || {};
  const toks = tokens(s, at, (m, x, y) => Number(carry[m.id] || 0) > 0 ? `<path class="du-carry" d="M${fx(x + 8)} ${fx(y + 10)} L${fx(x + 12.5)} ${fx(y + 2)} L${fx(x + 17)} ${fx(y + 10)}Z"/>` : '');
  let destMark = '';
  if (dest) { const [x, y] = at(dest); destMark = `<polygon class="hx-destmark" points="${hexPts(x, y, DU_S - 6)}"/>`; }
  const lines = [Number(b.mine || 0) > 0 ? `<b>${esc(T.ttangul.gim.carry)}</b>` : '', pushCell.size || (tilt && due(tilt)) ? esc(T.ttangul.gim.brace) : '', Number(b.final || 0) > 0 || tilt ? `<b class="bad">${esc(T.ttangul.gim.final(Number(b.final || 0) + (tilt ? 1 : 0)))}</b>` : '',
    shave ? `<b class="bad">${esc(T.ttangul.hz.shave)} ${num(shave)}</b>` : '',
    pw ? `<b class="wm-name">「${esc(pw.name || '')}」</b>${(pw.mine || []).length ? ` · ${pw.mine.map(x => `${x.n}번째 ${x.c}번 칸`).join(', ')}` : ''}${pw.brace ? ` · <b class="bad">${esc(T.ttangul.gim.final(Number(pw.final || 0)))}</b>` : ''}` : ''];
  return `<div class="sea-wrap"><svg class="sea-map du-map" viewBox="28 26 244 228" role="img" aria-label="${esc(T.ttangul.boss.place)}">${TEL_DEFS}${cells}${marks}${core}${mm.trails.map(t => trailSvg(t, at)).join('')}${toks}${tags}${destMark}</svg>
    ${hint(s, live, moveTo, lines)}</div>`;
}

const MB_G = 46, MB_P = 4, MB_X = 8, MB_Y = 26, MB_SIDE = 18;
const MBT = s => T[s.board?.ug?.act_boss || s.boss] || T.cheonhyeong;
const MB_LOW = '(min-width: 900px), (max-width: 640px)', MB_PHONE = '(max-width: 640px)', MB_SUBK = 0.6;
function mbGeo(s, wide) {
  const g = s.board?.grid || {}, w = Number(g.w || 5), h = Number(g.h || 5), sub = g.sub, base = Number(sub?.base || 100), S = MB_G + MB_P;
  const side = !!(wide && sub && Number(sub.h) <= h);
  const subY = side ? MB_Y + (h - Number(sub.h)) * S : MB_Y + h * S + 26, subX = side ? MB_X + w * S + MB_SIDE : MB_X + (w - Number(sub?.w || 0)) * S;
  const at = c => {
    c = Number(c);
    if (sub && c > base) { const k = c - base - 1, sw = Number(sub.w); return [subX + (k % sw) * S + MB_G / 2, subY + Math.floor(k / sw) * S + MB_G / 2]; }
    return [MB_X + ((c - 1) % w) * S + MB_G / 2, MB_Y + Math.floor((c - 1) / w) * S + MB_G / 2];
  };
  const W = side ? subX + Number(sub.w) * S - MB_P + MB_X : MB_X * 2 + w * S - MB_P, H = (sub && !side ? subY + Number(sub.h) * S : MB_Y + h * S) - MB_P + 6;
  const cells = [...Array(w * h).keys()].map(i => i + 1).concat(sub ? [...Array(Number(sub.w) * Number(sub.h)).keys()].map(i => base + i + 1) : []);
  return { w, h, sub, base, at, W, H, cells, subY, subX, S, side };
}
const mbAng = (dir, x, y, at) => {
  if (dir === 'E') return 0; if (dir === 'W') return Math.PI; if (dir === 'N') return -Math.PI / 2; if (dir === 'S') return Math.PI / 2;
  const m = /^([TA])(\d+)$/.exec(dir || ''); if (!m) return 0;
  const [cx, cy] = at(Number(m[2])), a = Math.atan2(cy - y, cx - x);
  return m[1] === 'T' ? a : a + Math.PI;
};
const mbInside = s => Object.entries(s.board?.inside || {}).map(([id, v]) => ({ id, ...v, m: memOf(s, id) })).filter(x => x.m);
function mbBoard(s, live, moveTo) {
  const mq = q => live && typeof matchMedia === 'function' && matchMedia(q).matches;
  const b = s.board || {}, G = mbGeo(s, mq(MB_LOW)), split = G.side && mq(MB_PHONE), g = b.grid || {}, tg = g.tags || {}, TB = MBT(s), C1 = TB.cell || {}, hz = b.hz || [], here = b.my_pos, dest = live ? moveTo : null;
  const set = a => new Set((a || []).map(Number));
  const block = set(g.block), body = set(tg.body), side = set(tg.side), ring = set(tg.ring), dry = set(tg.dry), wall = set(tg.wall), boss = set(tg.boss);
  const gone = set(b.gone), heave = set(b.heave), stop = set(b.stop), gates = set(b.gate), moves = new Set(live ? seaMoves(s) : []), mm = moved(s), round = Number(s.fight?.round || 0);
  const mark = new Set(Object.entries(b.mark || {}).filter(([, r]) => Number(r) >= round).map(([c]) => Number(c)));
  const pointCells = new Map(), zoneCells = new Map(), pushCells = new Map();
  for (const h of hz) {
    if (h.type === 'point') for (const c of h.cells || []) pointCells.set(Number(c), [...(pointCells.get(Number(c)) || []), h]);
    if (h.type === 'zone' || h.type === 'line') for (const c of h.cells || []) zoneCells.set(Number(c), h);
    if (h.type === 'gone') for (const c of h.cells || []) zoneCells.set(Number(c), h);
  }
  let cells = '', marks = '', tags = '';
  const isFloor = c => !block.has(c) && !body.has(c) && !wall.has(c) && !gone.has(c) && !boss.has(c);
  for (const c of G.cells) {
    const [x, y] = G.at(c), sub = G.sub && c > G.base;
    const kind = block.has(c) ? (boss.has(c) ? 'boss' : 'block') : body.has(c) ? 'body' : wall.has(c) ? 'wall' : gone.has(c) ? 'gone' : sub ? (gates.has(c) ? 'gate' : 'beyond') : dry.has(c) ? 'dry' : side.has(c) ? 'side' : ring.has(c) ? 'ring' : 'floor';
    if (kind === 'block') continue;
    const z = zoneCells.get(c), pt = pointCells.get(c);
    const cls = ['mb-cell', `mb-${kind}`, z && isFloor(c) ? `mb-zone${due(z) ? ' due' : ''}` : '', pt ? `mb-point${pt.some(due) ? ' due' : ''}` : '', heave.has(c) ? 'mb-heave' : '', moves.has(c) ? 'mk-step' : '', c === dest ? 'dest' : '', c === here ? 'here' : '', mm.fresh.has(c) ? 'sea-fell-new' : ''].filter(Boolean).join(' ');
    const lbl = [`${sub ? `${C1.beyond || ''} ` : ''}${c > G.base ? c - G.base : c}번 칸`, C1[kind] || '', heave.has(c) ? C1.heave : '', stop.has(c) ? C1.stop : '', mark.has(c) ? C1.mark : '', moves.has(c) ? '눌러서 옮겨 서기' : ''].filter(Boolean).join(' · ');
    cells += `<rect class="${cls}" x="${fx(x - MB_G / 2)}" y="${fx(y - MB_G / 2)}" width="${MB_G}" height="${MB_G}" rx="5" ${moves.has(c) || (live && c === here) ? `data-mk-step="${c}"` : ''}><title>${esc(lbl)}</title></rect>`;
    if (isFloor(c) || kind === 'gate') cells += `<text class="hx-no" x="${fx(x - MB_G / 2 + 7)}" y="${fx(y - MB_G / 2 + 11)}">${c > G.base ? c - G.base : c}</text>`;
    if (heave.has(c)) cells += `<path class="du-crack" d="M${fx(x - 12)} ${fx(y + 6)} l6 -4 l4 5 l6 -7 l7 3"/>`;
    if (stop.has(c)) cells += `<rect class="mb-stop" x="${fx(x - 15)}" y="${fx(y + 8)}" width="30" height="6" rx="1"/>`;
    if (mark.has(c)) cells += `<path class="mb-mark" d="M${fx(x + 10)} ${fx(y - 18)} l4 8 l-8 0 z"/>`;
    if (gates.has(c)) cells += `<path class="mb-gate-t" d="M${fx(x - 8)} ${fx(y - 12)} q8 12 0 24 M${fx(x + 2)} ${fx(y - 12)} q8 12 0 24"/>`;
  }
  const bc = [...(body.size ? body : boss)].map(c => G.at(c));
  if (bc.length) {
    const xs = bc.map(p => p[0]), ys = bc.map(p => p[1]), x0 = Math.min(...xs) - MB_G / 2 + 2, y0 = Math.min(...ys) - MB_G / 2 + 2, x1 = Math.max(...xs) + MB_G / 2 - 2, y1 = Math.max(...ys) + MB_G / 2 - 2;
    const breath = hz.find(h => h.type === 'sweep' && /^T/.test(h.dir || '')), sw = hz.find(h => h.type === 'sweep');
    marks += `<g class="mb-boss ${s.board?.ug?.act_boss || s.boss} ${breath ? 'breath' : ''} ${sw && due(sw) ? 'due' : ''}"><rect x="${fx(x0)}" y="${fx(y0)}" width="${fx(x1 - x0)}" height="${fx(y1 - y0)}" rx="${body.size ? 18 : 10}"/><text x="${fx((x0 + x1) / 2)}" y="${fx((y0 + y1) / 2 + 4)}">${esc(TB.boss.name)}</text></g>`;
  }
  if (G.sub) {
    const wx = Math.max(...[...wall].map(c => G.at(c)[0])) + MB_G / 2;
    const lx = G.subX - MB_SIDE / 2;
    marks += `<text class="mb-sublabel" x="${fx(G.subX)}" y="${fx(G.subY - 9)}">${esc(C1.beyond || '')}</text>${G.side ? `<line class="mb-wallline" x1="${fx(lx)}" y1="${fx(G.subY - 4)}" x2="${fx(lx)}" y2="${fx(G.subY + Number(G.sub.h) * G.S - MB_P)}"/>` : `<line class="mb-wallline" x1="${fx(G.subX - 6)}" y1="${fx(G.subY - 4)}" x2="${fx(wx)}" y2="${fx(G.subY - 4)}"/>`}`;
  }
  for (const h of hz) {
    if (h.type === 'sweep') {
      const ang0 = G.at(G.cells[0]);
      for (const c of G.cells) {
        if (!isFloor(c) || (G.sub && c > G.base) || (h.dir === 'E' && dry.has(c))) continue;
        const [x, y] = G.at(c), a = mbAng(h.dir, x, y, G.at);
        marks += h.dir === 'E' || h.dir === 'W' ? telWave(x, y, a, due(h)) : telChev(x, y, a, due(h));
      }
      void ang0;
    }
    if (h.type === 'zone' || h.type === 'line') for (const c of h.cells || []) { const [x, y] = G.at(c); tags += tag(x + 15, y - 15, h, h.type === 'line' ? '' : 'burst', 8.5); }
    if (h.type === 'line' && h.cells?.length) { const xs = h.cells.map(c => G.at(c)), [x0, y0] = xs[0], [x1] = xs[xs.length - 1]; marks += `<g class="du-boulder ${due(h) ? 'due' : ''}"><line x1="${fx(x0)}" y1="${fx(y0)}" x2="${fx(x1)}" y2="${fx(y0)}"/></g>`; }
    if (h.type === 'point') for (const c of h.cells || []) { const [x, y] = G.at(c); marks += `<circle class="mb-ring ${due(h) ? 'due' : ''}" cx="${fx(x)}" cy="${fx(y)}" r="19"/>`; tags += tag(x + 16, y - 16, h, 'burst', 8.5); if (h.no) tags += `<g class="wm-n"><circle cx="${fx(x - 16)}" cy="${fx(y + 16)}" r="8"/><text x="${fx(x - 16)}" y="${fx(y + 20)}">${h.no}</text></g>`; }
    if (h.type === 'gone') for (const c of h.cells || []) { const [x, y] = G.at(c); tags += tag(x + 15, y - 15, h, '', 8.5); }
    if (h.type === 'pair' && (h.cells || []).length === 2) { const [x1, y1] = G.at(h.cells[0]), [x2, y2] = G.at(h.cells[1]); marks += `<g class="hx-chain ${due(h) ? 'due' : ''}"><line x1="${fx(x1)}" y1="${fx(y1)}" x2="${fx(x2)}" y2="${fx(y2)}"/></g>`; tags += tag((x1 + x2) / 2, (y1 + y2) / 2, h, '', 8.5); }
    if (h.type === 'tank') for (const c of h.cells || []) { const [x, y] = G.at(c); marks += `<circle class="du-fist ${due(h) ? 'due' : ''}" cx="${fx(x)}" cy="${fx(y)}" r="20"/>`; tags += tag(x + 16, y - 16, h, 'burst', 8.5); }
    if (h.type === 'check') for (const c of dry) { const [x, y] = G.at(c); marks += `<circle class="mb-ring ${due(h) ? 'due' : ''}" cx="${fx(x)}" cy="${fx(y)}" r="19"/>`; tags += tag(x + 16, y - 16, h, 'tide', 8.5); }
  }
  const anch = (b.anch || []).map(id => memOf(s, id)).filter(m => m?.pos != null);
  for (let i = 0; i < anch.length; i++) for (let j = i + 1; j < anch.length; j++) {
    const a = Number(anch[i].pos), c = Number(anch[j].pos), [x1, y1] = G.at(a), [x2, y2] = G.at(c);
    if (Math.abs(x1 - x2) + Math.abs(y1 - y2) <= G.S + 1) marks += `<g class="mb-anch"><line x1="${fx(x1)}" y1="${fx(y1)}" x2="${fx(x2)}" y2="${fx(y2)}"/></g>`;
  }
  const sw = hz.filter(h => h.type === 'sweep').sort((a, z) => a.left - z.left)[0];
  const mainW = MB_X * 2 + G.w * G.S - MB_P;
  const top = sw ? `<text class="dh-flow ${due(sw) ? 'due' : ''}" x="${fx((split ? mainW : G.W) / 2)}" y="17">${esc(b.mech_names?.[sw.key] || TB.hz?.[sw.key] || '')} ${num(sw)}</text>` : '';
  const stacks = b.stacks || {}, pin = new Set(b.pin || []);
  const toks = tokens(s, G.at, (m, x, y) => {
    const n = Math.min(Number(b.stack_max || 3), Number(stacks[m.id] || 0));
    return (n ? `<g class="dh-wet mb-stack">${Array.from({ length: n }, (_, i) => `<circle cx="${fx(x - 5 + i * 5)}" cy="${fx(y + 15)}" r="2.4"/>`).join('')}</g>` : '') + (pin.has(m.id) ? `<circle class="mb-pin" cx="${fx(x)}" cy="${fx(y)}" r="14"/>` : '');
  });
  let destMark = '';
  if (dest) { const [x, y] = G.at(dest); destMark = `<rect class="hx-destmark" x="${fx(x - MB_G / 2 + 5)}" y="${fx(y - MB_G / 2 + 5)}" width="${MB_G - 10}" height="${MB_G - 10}" rx="4"/>`; }
  const ins = mbInside(s), gm = TB.gim || {}, mim = Object.entries(b.mimic || {}).filter(([, v]) => (v || []).length);
  const lines = [
    ins.length ? `<b class="bad">${esc(gm.inside || '')}: ${ins.map(x => `${esc(x.m.name)}${x.left != null ? ` ${x.left}` : ''}`).join(', ')}</b>` : '',
    b.ob != null && Number(b.ob) < 1 ? `<span data-tip="${esc(gm.ob || '')}">${esc((gm.ob || '').split(' · ')[0])} ×${Number(b.ob)}</span>` : '',
    mim.length ? esc(`${gm.mimic || '흉내'} ${mim.map(([k, v]) => `${k} ${v.length}`).join(', ')}`) : '',
    b.wipe && b.wipe !== 'done' && gm.wipe ? `<b class="wm-name">「${esc(gm.wipe)}」</b>` : ''];
  const beyond = split && here != null && Number(here) > G.base;
  const inner = `${TEL_DEFS}${split && !beyond ? '' : top}${cells}${marks}${mm.trails.map(t => trailSvg(t, G.at)).join('')}${toks}${tags}${destMark}`;
  if (split) {
    const sx = G.subX - MB_SIDE, sy = G.subY - 22, sw2 = Number(G.sub.w) * G.S - MB_P + MB_SIDE + 4, sh = Number(G.sub.h) * G.S - MB_P + 26;
    const mainSvg = `<svg class="sea-map mb-map mb-main ${s.boss} side${beyond ? ' small' : ''}" style="flex-grow:${fx(mainW * (beyond ? MB_SUBK : 1))}" viewBox="0 ${beyond ? 0 : MB_Y - 4} ${fx(mainW)} ${fx(beyond ? G.H : G.H - MB_Y + 4)}" role="img" aria-label="${esc(TB.boss.place)}">${inner}</svg>`;
    const subSvg = `<svg class="sea-map mb-map mb-sub ${s.boss} side${beyond ? ' big' : ''}" style="flex-grow:${fx(sw2 * (beyond ? 1 : MB_SUBK))}" viewBox="${fx(sx)} ${fx(sy)} ${fx(sw2)} ${fx(sh)}" role="img" aria-label="${esc(C1.beyond || '')}">${inner}</svg>`;
    const sweep = sw && !beyond ? `<b class="mb-sweep ${due(sw) ? 'due' : ''}">${esc(b.mech_names?.[sw.key] || TB.hz?.[sw.key] || '')} ${num(sw)}</b>` : '';
    const SS = TB.subState || {}, inN = (s.members || []).filter(m => m.pos != null && Number(m.pos) > G.base).length;
    const subHz = hz.filter(h => (h.cells || []).some(c => Number(c) > G.base));
    const st = [inN ? `<span class="bad">${esc(SS.in?.(inN) || '')}</span>` : '', ...subHz.map(h => `<span class="${due(h) ? 'due' : 'hz'}">${esc(SS.hz?.(b.mech_names?.[h.key] || TB.hz?.[h.key] || '', num(h)) || '')}</span>`)].filter(Boolean);
    const subCol = `<div class="mb-subcol" style="flex-grow:${fx(sw2 * MB_SUBK)}"><p class="mb-subst">${st.length ? st.join('') : `<span>${esc(SS.empty || '')}</span>`}</p>${subSvg.replace(/ style="flex-grow:[^"]*"/, '')}</div>`;
    return `<div class="sea-wrap mb-wrap side split${beyond ? ' beyond' : ''}"><div class="mb-split">${sweep}${beyond ? subSvg + mainSvg : mainSvg + subCol}</div>
    ${hint(s, live, moveTo, lines)}</div>`;
  }
  return `<div class="sea-wrap mb-wrap${G.side ? ' side' : ''}" style="--mb-ar:${fx(G.W / G.H)}"><svg class="sea-map mb-map ${s.boss}${G.side ? ' side' : ''}" viewBox="0 0 ${fx(G.W)} ${fx(G.H)}" role="img" aria-label="${esc(TB.boss.place)}">${inner}</svg>
    ${hint(s, live, moveTo, lines)}</div>`;
}

export const seaBoard = (s, live, moveTo) => mbOn(s) ? mbBoard(s, live, moveTo) : s.boss === 'dohaesu' ? dhBoard(s, live, moveTo) : duBoard(s, live, moveTo);

export function seaGim(s, me, a, moveTo) {
  if (!seaOn(s) || me.out || seaFell(s, me.id)) return '';
  const b = s.board || {}, at = moveTo || b.my_pos;
  if (mbOn(s)) return mbGim(s, me, a, at);
  if (s.boss === 'dohaesu') {
    const G = T.dohaesu.gim, head = Number(b.head), ok = Number(at) === head || (b.ug?.wm?.k === 'rift4' && [1, 4, 13, 16].includes(Number(at)));
    return `<div class="gw-gim sea-gim"><span class="gw-gim-h" title="${esc(C.gimTip(G.head))}">${icon('bell', 13)}<b>${esc(G.head)}</b></span>
      <button class="btn ${a?.a === 'guide' ? 'on' : ''}" data-gw="guide" ${ok ? '' : 'disabled'} title="${esc(ok ? G.guide(at) : G.off(head))}">${icon('flag', 16)}<span>${esc(T.dohaesu.act.guide)}${ok ? ` · ${at}번 칸` : ''}</span></button>
    </div>`;
  }
  if (!hasMech(s, 'pull')) return '';
  const G = T.ttangul.gim, has = Number(b.mine || 0) > 0, onPull = at != null && String(at) in (b.pulls || {});
  const ok = has && onPull;
  return `<div class="gw-gim sea-gim"><span class="gw-gim-h" title="${esc(C.gimTip(G.head))}">${icon('bell', 13)}<b>${esc(G.head)}</b></span>
    <button class="btn ${a?.a === 'stop' ? 'on' : ''}" data-gw="stop" ${ok ? '' : 'disabled'} title="${esc(!has ? G.noWedge : !onPull ? G.noPull : G.stop(at))}">${icon('close', 16)}<span>${esc(T.ttangul.act.stop)}${ok ? ` · ${at}번 칸` : ''}</span></button>
  </div>`;
}

function mbGim(s, me, a, at) {
  const b = s.board || {}, TB = MBT(s), G = TB.gim || {}, btn = b.btn || {}, tg = b.grid?.tags || {}, here = Number(at);
  if (b.inside?.[me.id] && me.pos == null) return '';
  const onPoint = (b.hz || []).some(h => h.type === 'point' && (h.cells || []).map(Number).includes(here));
  const onSide = (tg.side || []).map(Number).includes(here), ins = mbInside(s).filter(x => x.m.pos == null && x.id !== me.id);
  const out = [];
  if (btn.press) out.push(`<button class="btn ${a?.a === 'press' ? 'on' : ''}" data-gw="press" ${onPoint ? '' : 'disabled'} title="${esc(onPoint ? G.press : G.pressOff)}">${icon('spark', 16)}<span>${esc(btn.press)}${onPoint ? ` · ${here > 100 ? here - 100 : here}번 칸` : ''}</span></button>`);
  if (btn.call) for (const x of ins.length ? ins : [null]) out.push(`<button class="btn ${a?.a === 'call' && (!x || a.t === x.id) ? 'on' : ''}" data-gw="call" ${x ? `data-t="${esc(x.id)}"` : ''} ${x && onSide ? '' : 'disabled'} title="${esc(!x ? G.callOff : onSide ? G.call(x.m.name) : G.callOff)}">${icon('bell', 16)}<span>${esc(btn.call)}${x ? ` → ${esc(x.m.name)}` : ''}</span></button>`);
  if (btn.hold) out.push(`<button class="btn ${a?.a === 'hold' ? 'on' : ''}" data-gw="hold" title="${esc(G.hold)}">${icon('hand', 16)}<span>${esc(btn.hold)}</span></button>`);
  return `<div class="gw-gim sea-gim"><span class="gw-gim-h" title="${esc(C.gimTip(G.head))}">${icon('bell', 13)}<b>${esc(G.head)}</b></span>${out.join('')}</div>`;
}

export function seaMemTag(s, m) {
  if (!seaOn(s)) return '';
  if (seaFell(s, m.id)) return `<b class="bad">${esc(C.fell)}</b>`;
  if (mbOn(s)) {
    const b = s.board || {}, G = MBT(s).gim || {}, ins = b.inside?.[m.id], st = Number(b.stacks?.[m.id] || 0);
    return [ins ? `<b class="bad">${esc(G.inside)}${ins.left != null ? ` ${ins.left}라운드` : ''}</b>` : m.pos != null ? `${m.pos > 100 ? m.pos - 100 : m.pos}번 칸` : '',
      st > 0 && G.stack ? `<b class="warn">${esc(G.stack(st))}</b>` : '', (b.pin || []).includes(m.id) ? `<b class="warn">${esc(G.pin)}</b>` : '',
      (b.anch || []).includes(m.id) && G.anch ? esc(G.anch) : ''].filter(Boolean).join(' · ');
  }
  const out = [m.pos != null ? `${m.pos}번 칸` : ''];
  if (s.boss === 'dohaesu' && Number(m.val || 0) > 0) out.push(`<b class="${Number(m.val) >= Number(s.board?.wet_max || 3) ? 'warn' : ''}">${esc(T.dohaesu.wet(m.val))}</b>`);
  if (s.boss === 'ttangul' && Number(m.val || 0) > 0) out.push(`<b>${esc(T.ttangul.gim.carry)}</b>`);
  return out.filter(Boolean).join(' · ');
}

export const seaState = (s, m) => seaFell(s, m.id) ? C.fellLong : mbOn(s) && s.board?.inside?.[m.id] && m.pos == null ? `${MBT(s).gim?.inside || ''}에 갇힘` : null;
