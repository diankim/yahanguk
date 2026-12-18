import { esc, icon } from '../core.js';
import { WELL } from '../rules.js';

const R = WELL.rules;

export const TOOL_ICON = {
  haze: 'M4 10q4-3 8 0t8 0M4 15q4-3 8 0t8 0M6 20h12',
  ebb: 'M12 4v12M7 11l5 5 5-5M5 20h14',
  spring: 'M12 3c-3 5-6 8-6 11a6 6 0 0012 0c0-3-3-6-6-11zM9 15a3 3 0 003 3',
  clearw: 'M4 14q4-4 8 0t8 0M4 18q4-4 8 0t8 0M12 3v6M9 6l3 3 3-3',
  fan: 'M12 20L4 8a10 10 0 0116 0zM12 20V9M12 20L8 8.5M12 20l4-11.5',
  bell: 'M7 16v-5a5 5 0 0110 0v5l2 2H5zM10 20a2 2 0 004 0M12 4v2',
  cake: 'M4 13h16v6H4zM6 13c0-3 2.5-5 6-5s6 2 6 5M8 16h.01M12 16h.01M16 16h.01',
  echo: 'M8 17a4 4 0 110-8 4 4 0 010 8zM14 8a6 6 0 010 10M17.5 5a10 10 0 010 16',
  lamp: 'M5 19h14c-1-4-4-6-7-6s-6 2-7 6zM12 10V5M8 10.5l-2-2M16 10.5l2-2',
  rope: 'M12 6a6 6 0 100 12 6 6 0 000-12zM12 9.5a2.5 2.5 0 100 5M18 12h3l-1 3',
  morph: 'M6 9c0 6 3 11 6 11s6-5 6-11c-4-2-8-2-12 0zM6 9L4 4l5 3M18 9l2-5-5 3M9 13h2M13 13h2',
  stake: 'M12 3v13M12 16l-2 5h4zM8 7h8M9 3h6',
  water: 'M9 3s5 5.5 5 9a5 5 0 01-10 0c0-3.5 5-9 5-9zM15 16h6M18.5 16v3M20.5 16v2',
  breath: 'M4 10h9a3 3 0 10-3-3M4 14h12a3 3 0 11-3 3M4 18h5',
  double: 'M9 3h9v14H9zM6 6v15h9M12 8h3M12 12h3',
  mirror: 'M12 3a5 6 0 100 12 5 6 0 000-12zM12 15v4M8 21h8M10 7l3-1.5',
  thread: 'M5 5a2 2 0 104 0 2 2 0 00-4 0zM7 7c0 6 10 2 10 8s-8 4-8 6M17 15h.01',
  channel: 'M3 8c3-3 6 3 9 0s6-3 9 0M3 14c3-3 6 3 9 0M16 12l4 4-4 4',
  feather: 'M20 4C10 4 5 10 5 19M5 19l-2 2M20 4c0 8-6 12-12 12M10 13l4-4',
  incense: 'M12 21v-9M9 21h6M12 9c-2-2 2-3 0-6M15.5 9c-1-1 1-2 0-4',
};
export const toolIcon = (k, size = 22) => `<svg class="ico wr-ti" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${TOOL_ICON[k] || 'M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z'}"/></svg>`;

const useTag = t => WELL.tool(t.k ?? t).use === 'floor' ? (t.used ? '이 층에 씀' : '층마다') : '한 번';
const toolTip = t => { const d = WELL.tool(t.k ?? t); return `${d.name}\n${d.desc || ''}\n${d.use === 'floor' ? '층마다 한 번 씁니다' : '한 번 쓰면 사라집니다'}`; };

export function handGroups(hand) {
  const g = new Map();
  for (const t of hand || []) { const k = t.k ?? t; if (g.has(k)) g.get(k).n++; else g.set(k, { t, n: 1 }); }
  return [...g.values()];
}

export function toolCard(t, key, opts = {}) {
  const k = t.k ?? t, d = WELL.tool(k);
  const tag = opts.still ? 'span' : 'button';
  return `<${tag} ${opts.still ? '' : 'type="button"'} class="wr-tool ${opts.on ? 'on' : ''} ${opts.still ? 'still' : ''} ${t.used ? 'used' : ''}" ${opts.still ? '' : `data-${key}="${esc(k)}"`} ${opts.off && !opts.still ? 'disabled' : ''} title="${esc(toolTip(t))}" aria-label="${esc(d.name)}">
    ${toolIcon(k)}<b>${esc(d.name)}</b>${opts.noUse ? '' : `<small>${opts.tag || useTag(t)}</small>`}<i class="wr-tq" data-tip="${esc(toolTip(t))}">?</i>${opts.n > 1 ? `<em class="wr-tn">×${opts.n}</em>` : ''}</${tag}>`;
}

export const boundOf = cur => (cur || []).find(c => c.k === 'bound') || null;
export const boundLine = b => `<p class="wr-bound">손이 묶여 도구를 쓸 수 없습니다${b.left ? ` · ${b.left}층 남음` : ''}</p>`;

export function handHtml(me, s, opts = {}) {
  const hand = handGroups(me.hand), slots = R.slots || 5, aura = me.aura || 0, max = R.aura?.max || 5;
  const burnable = (s.mechs || []).filter(m => !m.off && m.name !== '???');
  const cells = [];
  const bd = boundOf(me.cur);
  for (let i = 0; i < slots; i++) cells.push(hand[i] ? toolCard(hand[i].t, 'use', { n: hand[i].n, ...(bd ? { off: true } : {}) }) : '<span class="wr-tool empty" aria-hidden="true"></span>');
  return `<div class="wr-hand ${bd ? 'bound' : ''}">${bd ? boundLine(bd) : ''}
    <div class="wr-hand-row">${cells.join('')}</div>
    <div class="wr-aura"><span class="wr-aura-l" data-tip="${esc(`우물 기운 ${aura}겹\n${WELL.aura}`)}">${opts.flame}</span><span class="wr-pips" data-tip="${esc(`우물 기운 ${aura}겹\n${WELL.aura}`)}">${Array.from({ length: max }, (_, i) => `<i class="${i < aura ? 'on' : ''} ${i < (R.aura?.burn || 3) ? 'burn' : ''}"></i>`).join('')}</span><b>${aura}</b>
      ${me.can_burn && burnable.length ? `<button type="button" class="wr-burn" id="wl-burn" title="${esc(`기운 ${R.aura.burn}겹을 태워 이 층 수법 하나를 끕니다`)}">${opts.flame}<span>태우기</span></button>` : ''}</div></div>`;
}

const P = (x, y, w, h) => `left:${x / 4}%;top:${y / 2.5}%;width:${w / 4}%;height:${h / 2.5}%`;
const live = attrs => /\bdisabled\b/.test(attrs) || /tabindex="-1"/.test(attrs) ? attrs : attrs.replace(/data-tip=/g, 'title=');
const obj = (cls, [x, y, w, h], inner, attrs = '', vb = '0 0 40 40', extra = '') =>
  `<button type="button" class="wr-o ${cls}" style="${P(x, y, w, h)}" ${live(attrs)}><svg viewBox="${vb}" preserveAspectRatio="xMidYMax meet" aria-hidden="true">${inner}</svg>${extra}</button>`;
const hot = () => '<i class="wr-hot" aria-hidden="true"></i>';

const ROOM = `<polygon class="wr-ceil" points="0,0 400,0 275,55 125,55"/>
  <polygon class="wr-wall" points="0,0 125,55 125,165 0,250"/>
  <polygon class="wr-wall" points="400,0 275,55 275,165 400,250"/>
  <polygon class="wr-back" points="125,55 275,55 275,165 125,165"/>
  <polygon class="wr-floor" points="0,250 400,250 275,165 125,165"/>
  <g class="wr-seam"><path d="M125 85h150M125 115h150M125 140h150M160 55v30M215 55v30M245 85v30M180 85v30M150 115v25M230 115v25M200 140v25"/>
  <path d="M0 60L125 95M0 130L125 125M0 195L125 150M400 60L275 95M400 130L275 125M400 195L275 150"/>
  <path d="M60 250L170 165M140 250L190 165M260 250L210 165M340 250L230 165M40 222h320M80 196h240M105 178h190"/></g>
  <path class="wr-edge" d="M0 0L125 55M400 0L275 55M0 250L125 165M400 250L275 165"/>
  <ellipse class="wr-hole" cx="200" cy="14" rx="44" ry="9"/>`;

const DOOR = {
  closed: '<path class="wr-arch" d="M4 40V16a16 16 0 0132 0v24z"/><path class="wr-dark" d="M8 40V17a12 12 0 0124 0v23z"/><path class="wr-stair" d="M11 37h18M13 33h14M15 29h10"/><g class="wr-leaf l"><path d="M8 40V17a12 12 0 0112-12v35z"/><path class="wr-studs" d="M14 22h.01M14 30h.01"/></g><g class="wr-leaf r"><path d="M32 40V17a12 12 0 00-12-12v35z"/><path class="wr-studs" d="M26 22h.01M26 30h.01"/></g>',
  open: '<path class="wr-arch" d="M4 40V16a16 16 0 0132 0v24z"/><path class="wr-dark" d="M8 40V17a12 12 0 0124 0v23z"/><path class="wr-stair" d="M10 36h20M12 32h16M14 28h12"/>',
};
const doorSvg = (open, extra = '') => `<g class="wr-door-in ${open ? 'is-open' : ''}">${DOOR.closed}${extra}</g>`;
const LOCK = '<g class="wr-lock"><rect x="15" y="21" width="10" height="9" rx="1.5"/><path d="M17 21v-3a3 3 0 016 0v3"/></g>';

const ART = {
  jar: '<path class="wr-pot" d="M13 6h14l-2 5c6 3 8 9 7 16-1 7-6 11-12 11S9 34 8 27c-1-7 1-13 7-16z"/><path class="wr-line" d="M14 11h12M10 24h20"/>',
  crack: '<path class="wr-gap" d="M20 4l-4 10 6 6-5 9 3 7"/><path class="wr-line" d="M16 14l-7 2M22 20l8-3"/>',
  pebbles: '<ellipse class="wr-rock" cx="13" cy="33" rx="9" ry="5"/><ellipse class="wr-rock" cx="27" cy="34" rx="8" ry="4.5"/><ellipse class="wr-rock" cx="20" cy="26" rx="7" ry="4.5"/>',
  slab: '<path class="wr-rock" d="M6 34l4-10h20l4 10z"/><path class="wr-line" d="M12 28h16"/>',
  niche: '<path class="wr-gap" d="M10 34V18a10 10 0 0120 0v16z"/><ellipse class="wr-rock" cx="20" cy="31" rx="6" ry="3"/>',
  bucket: '<path class="wr-pot" d="M9 16h22l-3 20H12z"/><path class="wr-line" d="M9 16c0-9 22-9 22 0M10 23h20M11 30h18"/>',
  chest: '<g class="wr-chest-body"><rect class="wr-wood" x="4" y="18" width="32" height="18" rx="1.5"/><path class="wr-line" d="M4 26h32M18 18v18M22 18v18"/><rect class="wr-latch" x="17.5" y="22" width="5" height="6" rx="1"/></g><g class="wr-lid"><path class="wr-wood" d="M4 18v-5a6 6 0 016-6h20a6 6 0 016 6v5z"/><path class="wr-line" d="M18 7v11M22 7v11"/></g>',
  mimic: '<g class="wr-chest-body"><rect class="wr-wood" x="4" y="18" width="32" height="18" rx="1.5"/><path class="wr-teeth" d="M5 18l3 5 3-5 3 5 3-5 3 5 3-5 3 5 3-5 3 5 3-5"/></g><g class="wr-lid"><path class="wr-wood" d="M4 18v-5a6 6 0 016-6h20a6 6 0 016 6v5z"/><circle class="wr-eye" cx="14" cy="12" r="2.4"/><circle class="wr-eye" cx="26" cy="12" r="2.4"/></g>',
  restone: '<path class="wr-glow" d="M5 37c2-10 7-20 15-20s13 10 15 20z"/><path class="wr-rock" d="M9 37c1-8 5-16 11-16s10 8 11 16z"/><path class="wr-line" d="M15 30l4-3 4 3 3-2"/>',
  stone: '<ellipse class="wr-rock" cx="20" cy="27" rx="19" ry="11"/><ellipse class="wr-top" cx="20" cy="23" rx="17" ry="9"/>',
  whirl: '<ellipse class="wr-pool" cx="20" cy="22" rx="19" ry="10"/><g class="wr-spin"><path d="M20 22a3 2 0 113-1.5 7 4.5 0 01-9 2.5 11 7 0 0118-3"/></g>',
  monster: '<path class="wr-mon" d="M8 40c0-12 3-20 6-24-2-3-2-7 0-9 2 2 3 4 4 5h4c1-1 2-3 4-5 2 2 2 6 0 9 3 4 6 12 6 24z"/><circle class="wr-meye" cx="17" cy="19" r="1.5"/><circle class="wr-meye" cx="23" cy="19" r="1.5"/>',
  call: '<path class="wr-bub" d="M6 8h28v18H16l-7 6v-6H6z"/><path class="wr-line" d="M12 15h16M12 20h10"/>',
  gate: '<rect class="wr-rock" x="6" y="4" width="28" height="34" rx="2"/><path class="wr-gap" d="M10 10h20v24H10z"/><path class="wr-line" d="M10 16h20M10 22h20M10 28h20"/><rect class="wr-latch" x="16" y="0" width="8" height="6" rx="1"/>',
  tablet: '<path class="wr-rock" d="M7 38V9a13 6 0 0126 0v29z"/><path class="wr-line" d="M12 14h16M12 19h14M12 24h16M12 29h12"/>',
  plate: '<ellipse class="wr-rock" cx="20" cy="28" rx="19" ry="8"/><ellipse class="wr-top" cx="20" cy="25" rx="17" ry="6"/>',
  lever: '<rect class="wr-rock" x="14" y="24" width="12" height="12" rx="2"/><path class="wr-line" d="M20 26L28 8"/><circle class="wr-latch" cx="28" cy="8" r="3.4"/>',
  press: '<rect class="wr-rock" x="10" y="22" width="20" height="16" rx="2"/><circle class="wr-latch" cx="20" cy="18" r="6"/>',
  pool: '<ellipse class="wr-pool" cx="20" cy="24" rx="19" ry="12"/><ellipse class="wr-shine" cx="20" cy="22" rx="12" ry="6"/>',
  bridge: '<path class="wr-pool" d="M0 30q10-6 20 0t20 0v10H0z"/><ellipse class="wr-rock" cx="6" cy="27" rx="5" ry="3"/><ellipse class="wr-rock" cx="17" cy="25" rx="5" ry="3"/><ellipse class="wr-rock" cx="28" cy="27" rx="5" ry="3"/><ellipse class="wr-rock" cx="38" cy="25" rx="4" ry="3"/>',
};
const DIR = { left: '←', right: '→', up: '↑', down: '↓' };
export const dirText = d => DIR[d] || '?';

function mechDeco(s) {
  const on = new Map((s.mechs || []).map(m => [m.k, m]));
  const g = (k, inner, front) => on.has(k) && (!!front === (k === 'fog')) ? `<g class="wr-m wr-m-${k} ${on.get(k).off ? 'off' : ''}">${inner}</g>` : '';
  const back = [
    g('drought', '<path d="M60 240l30-18 10 10 25-20M300 238l-25-14-12 9-20-17M170 205l15 8 12-6 18 9"/>'),
    g('collapse', '<path class="wr-cr" d="M150 0l10 18-6 12 10 14M250 0l-8 14 9 10-5 18"/><g class="wr-fall"><rect x="160" y="20" width="7" height="6"/><rect x="232" y="10" width="6" height="5"/><rect x="198" y="30" width="5" height="5"/></g>'),
    g('shadow', '<path d="M40 210c0-40 10-75 22-90-6-10-4-22 4-26 8 4 10 16 4 26 12 15 22 50 22 90z"/>'),
    g('stagnant', '<ellipse cx="110" cy="208" rx="52" ry="14"/><path class="wr-shine" d="M80 204h18M120 212h22"/>'),
    g('tide', '<path d="M0 250V222c25-6 45 6 70 0s45 6 70 0 45 6 70 0 45 6 70 0 45 6 70 0 45 6 50 0V250z"/>'),
    g('fast', '<g class="wr-wave"><path d="M120 188q15-8 30 0t30 0t30 0t30 0t30 0"/><path d="M70 214q18-9 36 0t36 0t36 0t36 0t36 0t36 0"/><path d="M30 238q20-10 40 0t40 0t40 0t40 0t40 0t40 0t40 0t40 0"/></g>'),
    g('poison', '<g class="wr-puff"><circle cx="90" cy="210" r="10"/><circle cx="300" cy="215" r="12"/><circle cx="200" cy="200" r="8"/><circle cx="150" cy="225" r="9"/></g>'),
    g('suffocate', '<g class="wr-bubs"><circle cx="110" cy="230" r="4"/><circle cx="200" cy="236" r="3"/><circle cx="290" cy="228" r="5"/><circle cx="160" cy="240" r="3.5"/><circle cx="250" cy="242" r="3"/></g>'),
    g('echo', '<g class="wr-echo"><circle cx="250" cy="100" r="10"/><circle cx="250" cy="100" r="10"/><circle cx="250" cy="100" r="10"/></g>'),
    g('revive', '<path d="M320 226l30-6M326 214l18 14M312 232h26M335 222a4 3 0 108 0 4 3 0 00-8 0M300 236q8-10 16 0"/>'),
    g('reverse', '<g class="wr-rise"><path d="M140 200q-4 6 0 9t0-9"/><path d="M260 210q-4 6 0 9t0-9"/><path d="M200 225q-4 6 0 9t0-9"/></g>'),
  ].join('');
  const front = g('fog', '<g class="wr-mist"><rect x="-60" y="120" width="300" height="34" rx="17"/><rect x="160" y="160" width="320" height="40" rx="20"/><rect x="-20" y="196" width="280" height="38" rx="19"/></g>', true);
  return { back, front };
}

function nextTag(nx) {
  if (!nx) return '';
  const kind = nx.boss ? '우두머리 방' : nx.rest ? '쉬는 방' : '';
  const ms = (nx.mechs || []).join(' · ');
  const full = `다음 ${nx.floor}층${kind ? ` · ${kind}` : ''}\n수법 · ${ms || '없음'}${nx.alt ? `\n어려운 길 · ${nx.alt.join(' · ')}` : ''}`;
  return `<span class="wr-next" data-tip="${esc(full)}">${nx.floor}층${kind ? ` · ${kind}` : ''}${ms ? ` · ${esc(ms)}` : ''}</span>`;
}

export function roomKey(s, ui) {
  const me = s.me || {};
  return JSON.stringify([s.run_id, s.floor, s.phase, s.boss, s.rest, s.mechs, s.tangles, s.next, s.trap && { ...s.trap, ends: 0, picked: 0 }, s.lock && { ...s.lock, ends: 0 }, s.mimic, s.pz, me.cur, s.pick, s.chest, s.fx, s.lure,
    s.fight && [s.fight.id, s.fight.hp, s.fight.max_hp, s.fight.mine, s.fight.monster], me.offer, me.swapped, (me.box || []).length, (s.boxes || []).map(b => `${b.t}${b.open ? 1 : 0}${b.known}${b.peeked ? 1 : 0}`).join(), s.box_on, ui.lead, ui.open, ui.menu]);
}

export function roomHtml(s, ui) {
  const me = s.me || {}, ph = s.phase, lead = ui.lead, nx = s.next;
  const deco = mechDeco(s);
  const objs = [];
  const big = s.boss, dr = big ? [160, 66, 80, 99] : [174, 84, 52, 81];
  const canDown = ph === 'chest' || ph === 'rest';
  if (nx?.alt && (ph === 'chest' || ph === 'rest')) {
    objs.push(obj('wr-door easy', [134, 84, 52, 81], doorSvg(false), `data-wr="down" data-tip="${esc(`쉬운 길 · ${(nx.mechs || []).join(' · ') || '수법 없음'}`)}"`));
    objs.push(obj('wr-door hard', [214, 84, 52, 81], doorSvg(false), `data-wr="hard" data-tip="${esc(`어려운 길 · ${nx.alt.join(' · ')}\n넘기면 우물 기운 한 겹`)}"`));
  } else if (ph === 'pick') {
    const gs = s.pick || [], gw = 360 / Math.max(1, gs.length);
    objs.push(`<span class="wr-door-bg" style="${P(...dr)}"><svg viewBox="0 0 40 40" preserveAspectRatio="none" aria-hidden="true">${doorSvg(false)}</svg></span>`);
    gs.forEach((g, i) => {
      const x = 20 + i * gw + (gw - 70) / 2;
      objs.push(obj('wr-guard', [x, 120, 70, 86], ART.monster, `data-wr="guard" data-i="${g.i}" data-tip="${esc(`${g.name} · ${g.kname || ''}`)}"`, undefined, hot()));
      objs.push(`<span class="wr-gname" style="${P(x - 20, 208, 110, 34)}"><b>${esc(g.name)}</b><small>${esc(g.cue || g.kname || '')}</small></span>`);
    });
  } else if (ph === 'fight') {
    const f = s.fight || {}, blur = (s.mechs || []).some(m => m.k === 'blur' && !m.off);
    objs.push(`<span class="wr-door-bg" style="${P(...dr)}"><svg viewBox="0 0 40 40" preserveAspectRatio="none" aria-hidden="true">${DOOR.open}</svg></span>`);
    objs.push(obj('wr-mon-o', [dr[0] - 22, dr[1] - 4, dr[2] + 44, dr[3] + 4], ART.monster, `data-wr="fight" ${f.mine ? '' : 'disabled'} data-tip="${esc(`${blur ? '???' : f.monster || '파수꾼'}${f.mine ? '\n누르면 싸움으로' : '\n함께 내려간 이들이 싸우는 중'}`)}"`));
    const pct = f.max_hp ? Math.max(0, Math.min(100, f.hp / f.max_hp * 100)) : 100;
    objs.push(`<span class="wr-hp" style="${P(dr[0] - 10, dr[1] + dr[3] + 3, dr[2] + 20, 9)}"><i style="width:${pct}%"></i></span>`);
    objs.push(`<span class="wr-mname ${blur ? 'blur' : ''}" style="${P(dr[0] - 60, dr[1] - 22, dr[2] + 120, 16)}"><b>${esc(blur ? '???' : f.monster || '파수꾼')}</b></span>`);
    if (blur) objs.push(obj('wr-call', [dr[0] + dr[2] + 26, 92, 52, 52], ART.call, 'id="wl-call" data-tip="이름 부르기"'));
  } else {
    const locked = ph === 'lock', open = canDown, pzd = PZ_DOOR[ph];
    const tip = ph === 'gather' ? (lead ? '지금 내려가기' : '길잡이가 출발을 정합니다') : locked ? `잠긴 문 · 누르면 부수기(문지기와 싸움 · 문지기 공격 +${(s.num || R.num)?.gate_atk ?? 20}%)` : pzd ? `${pzd}` : open ? '내려가기' : '이 층을 넘기면 열립니다';
    const act = ph === 'gather' ? (lead ? 'go' : '') : locked ? 'force' : pzd ? 'pzdoor' : open ? 'down' : '';
    objs.push(obj(`wr-door ${big ? 'boss' : ''} ${act ? 'live' : ''}`, dr, doorSvg(false, locked ? LOCK : ''), `${act ? `data-wr="${act}"` : 'disabled'} data-tip="${esc(tip)}"`));
  }
  if (s.trap && (ph === 'trap' || ph === 'chest')) {
    const t = s.trap || {}, n = t.n || (s.num || R.num)?.trap_cells || 5, lit = t.lit || [], w = 360 / n, on = ph === 'trap';
    for (let i = 1; i <= n; i++) {
      const x = 20 + (i - 1) * w, isLit = lit.includes(i), mine = t.mine === i, hint = t.hint === i;
      objs.push(obj(`wr-step ${mine ? 'mine' : ''} ${isLit ? 'trap' : ''} ${hint ? 'hint' : ''}`, [x + (w - Math.min(w - 6, 47)) / 2, 197, Math.min(w - 6, 47), 47],
        `${ART.stone}${hint ? '<path class="wr-hcrack" d="M12 22l6 3 4-4 7 4"/>' : ''}<text x="20" y="27" class="wr-num">${i}</text>`,
        `data-cell="${i}" ${!on || t.mine || isLit ? 'disabled' : ''} data-tip="${esc(isLit ? `${i}번 돌 · 덫이었다` : hint ? `${i}번 돌 · 아래가 비어 있는 듯하다` : mine ? `${i}번 돌을 딛었다` : `${i}번 돌 딛기`)}"`, '0 12 40 28', hot()));
    }
  }
  if (ph === 'lock') {
    const l = s.lock || {}, tries = l.tries || 0, max = l.max || 6;
    const spots = [['jar', [20, 160, 54, 76]], ['crack', [36, 68, 50, 54]], ['pebbles', [92, 196, 54, 48]], ['slab', [176, 202, 50, 44]], ['niche', [312, 70, 50, 54]], ['bucket', [318, 168, 56, 70]]].slice(0, max);
    const dug = i => Array.isArray(l.spots) ? l.spots.includes(i) : i < tries;
    spots.forEach(([a, box], i) => objs.push(obj(`wr-search wr-s-${a} ${dug(i) ? 'done' : ''}`, box, ART[a], `data-wr="key" data-i="${i}" ${tries >= max || dug(i) ? 'disabled' : ''} data-tip="${esc(dug(i) ? '이미 뒤졌다' : `뒤져 열쇠 조각 찾기 · 헛짚으면 체력 −${(s.num || R.num)?.key_dmg ?? 10}`)}"`, undefined, hot())));
  }
  if (s.pz && ph === s.pz.k) objs.push(...pzObjs(s, ui));
  if (ph === 'mimic') {
    const m = s.mimic || {};
    objs.push(obj(`wr-chest mimic ${m.known === true ? 'bad' : m.known === false ? 'safe' : 'odd'}`, [280, 168, 86, 72], m.known === true ? ART.mimic : ART.chest,
      `data-wr="mimic" data-tip="${esc(m.known === true ? '흉내 상자다!' : m.known === false ? '그냥 상자다' : '수상한 상자')}"`, undefined, hot()));
  }
  const tier = s.chest?.tier || '';
  if (ph === 'chest' && s.chest && !s.chest.open) {
    objs.push(obj(`wr-chest tier-${esc(tier)} glow`, [280, 168, 86, 72], ART.chest, `data-wr="tchest" data-tip="${esc(s.chest.name)}"`, undefined, hot()));
  }
  const bxs = s.boxes || [], lastOpen = bxs.find(b => b.open && b.last) || [...bxs].reverse().find(b => b.open);
  const slots = boxSlots(s.floor);
  bxs.forEach((b, i) => {
    const box = BOX_AT[slots[i % 4]];
    if (b.open) {
      if (me.offer && b === lastOpen) objs.push(obj(`wr-chest tier-${esc(b.t)} ${ui.open ? 'open' : 'glow'}`, box, ART.chest, `data-wr="chest" data-tip="${esc(ui.open ? b.name : `${b.name} · 챙길 것 고르기`)}"`));
      else objs.push(obj(`wr-chest tier-${esc(b.t)} open spent`, box, ART.chest, `disabled data-tip="${esc(`${b.name} · 열었음`)}"`));
      return;
    }
    const cls = b.known === true ? 'bad' : b.known === false ? 'safe' : '';
    objs.push(obj(`wr-chest tier-${esc(b.t)} ${cls}`, box, b.known === true ? ART.mimic : ART.chest,
      `data-wr="wbox" data-i="${b.i}" ${s.box_on ? '' : 'disabled'} data-tip="${esc(`${b.name}${b.known === true ? ' · 흉내 상자다!' : b.known === false ? ' · 그냥 상자다' : ''}${s.box_on ? '' : '\n파수꾼을 고르기 전이나 층을 넘긴 뒤에 열 수 있습니다'}`)}"`, undefined, hot()));
  });
  if (ph === 'rest') {
    objs.push(obj('wr-rest', [34, 164, 74, 76], ART.restone, `data-tip="${esc(WELL.restTip())}" tabindex="-1"`));
    if (!me.swapped && (me.box || []).length) objs.push(obj(`wr-chest box ${ui.open ? 'open' : 'glow'}`, [280, 168, 86, 72], ART.chest, `data-wr="box" data-tip="도구함 · 손의 도구 하나와 바꾸기"`));
  }
  if (nx?.slide && (ph === 'chest' || ph === 'rest')) objs.push(obj('wr-whirl', [150, 192, 100, 50], ART.whirl, `data-wr="slide" data-tip="${esc(`물결 타고 한 층 더`)}"`));
  if (nx?.rush > 0 && (ph === 'chest' || ph === 'rest')) objs.push(obj('wr-whirl wr-rush', [36, 196, 100, 46], ART.whirl, `data-wr="rush" data-tip="${esc(WELL.rushTip(nx.rush))}"`));
  const chips = [...(s.fx || []).map(f => `<span class="wr-chip fx ${f.good ? 'good' : 'bad'} ${f.off ? 'off' : ''}" data-tip="${esc(`층 효과 · ${f.name}\n${f.desc}${f.off ? '\n지움' : ''}`)}">${esc(f.name)}</span>`),
    ...(s.lure ? [`<span class="wr-chip curse" data-tip="${esc(WELL.lureTip(s.lure))}">${esc(WELL.lureLine(s.lure))}</span>`] : []),
    ...(s.mechs || []).map(m => `<span class="wr-chip ${m.off ? 'off' : ''} ${m.week ? 'week' : ''}" data-tip="${esc([m.desc, m.off ? '꺼짐' : '', m.week ? '이번 주 물살 · 징표 +1' : ''].filter(Boolean).join('\n'))}">${esc(m.name)}</span>`),
    ...(s.tangles || []).map(t => `<span class="wr-chip tangle" data-tip="${esc(`얽힘 · ${t.name}\n${t.desc}`)}">${esc(t.name)}</span>`)].join('');
  const curs = '';
  const pop = popHtml(s, ui);
  return `<div class="wr-room ${big ? 'boss' : ''} ${s.rest ? 'rest' : ''} ph-${esc(ph || '')}">
    <svg class="wr-bg" viewBox="0 0 400 250" preserveAspectRatio="none" aria-hidden="true">${ROOM}${deco.back}</svg>
    ${objs.join('')}
    ${deco.front ? `<svg class="wr-fg" viewBox="0 0 400 250" preserveAspectRatio="none" aria-hidden="true">${deco.front}</svg>` : ''}
    <div class="wr-chips">${chips}${curs}</div>
    ${(ph === 'chest' || ph === 'rest') && nx ? `<div class="wr-plaque">${nextTag(nx)}</div>` : ''}
    ${pop}${ui.menu || ''}</div>`;
}

const BOX_AT = [[127, 163, 26, 22], [247, 163, 26, 22], [72, 216, 36, 30], [292, 216, 36, 30]];
const boxSlots = f => [0, 1, 2, 3].map(i => { let h = Math.imul(((f || 1) * 4 + i) ^ 0x9e3779b9, 2654435761); h ^= h >>> 15; h = Math.imul(h, 2246822519); return [i, (h ^ (h >>> 13)) >>> 0]; }).sort((a, b) => a[1] - b[1]).map(x => x[0]);
const PZ_DOOR = { sluice: '물을 헤엄쳐 지나가기 · 모두 우물 기운 한 겹을 잃음', tablet: '돌판을 두고 돌아 지나가기 · 다음 층 수법 하나 더', plates: '문 부수기 · 문지기와 싸움', dark: '문 밀어젖히기 · 문지기와 싸움', mirror: '돌아가기 · 길을 잃어 같은 깊이를 한 번 더 지남' };

function pzObjs(s, ui) {
  const z = s.pz, me = s.me || {}, o = [], cur = new Set((me.cur || []).map(c => c.k)), stuck = cur.has('toad') || cur.has('heavy');
  if (z.k === 'sluice') {
    const gn = z.gates || 3, gl = Math.ceil(gn / 2), gw = gn > 4 ? 38 : 46, gs = gn > 4 ? 44 : 70;
    const boxes = Array.from({ length: gn }, (_, i) => i < gl ? [20 + i * gs, 108, gw, 84] : [380 - gw - (gn - 1 - i) * gs, 108, gw, 84]);
    boxes.forEach((b, i) => {
      const n = i + 1, ord = z.order ? z.order.indexOf(n) + 1 : 0, heard = z.heard === n;
      o.push(obj(`wr-gate ${heard ? 'hint' : ''} ${ord && ord <= z.step ? 'done' : ''}`, b, `${ART.gate}${ord ? `<text x="20" y="27" class="wr-num">${ord}</text>` : heard ? '<text x="20" y="27" class="wr-num">?</text>' : ''}`,
        `data-wr="sluice" data-n="${n}" data-tip="${esc(`${n}번 수문${heard ? ' · 이 뒤에서 물이 운다' : ''}${ord ? ` · ${ord}째` : ''}`)}"`, undefined, hot()));
    });
    o.push(`<span class="wr-level" style="${P(0, 250 - (z.rise || 0) * 22, 400, (z.rise || 0) * 22)}"></span>`);
  }
  if (z.k === 'tablet') o.push(obj('wr-tablet', [40, 100, 80, 110], ART.tablet, `data-wr="tablet" data-tip="${esc(`이름 새긴 돌판\n${(z.names || []).map((n, i) => `${(z.gone || []).includes(i + 1) ? '×' : '·'} ${n}`).join('  ')}`)}"`, undefined, hot()));
  if (z.k === 'plates') {
    const w = [0, 0], ids = z.on || {}, mem = s.members || [];
    for (const m of mem) { const p = ids[m.id]; if (p) w[p - 1] += (m.cur || []).some(c => c.k === 'heavy') ? 2 : 1; }
    [[60, 192, 100, 44], [240, 192, 100, 44]].forEach((b, i) => {
      const cur = w[i] + (z.lay?.[i] || 0), need = z.need?.[i] || 0, who = mem.filter(m => ids[m.id] === i + 1).map(m => m.name).join('·');
      o.push(obj(`wr-plate ${cur === need ? 'ok' : ''} ${ids[me.id] === i + 1 ? 'mine' : ''}`, b, `${ART.plate}<text x="20" y="28" class="wr-num">${cur}/${need}</text>`,
        `data-wr="plate" data-n="${i + 1}" data-tip="${esc(`${i + 1}번 발판 · 무게 ${cur}/${need}${who ? `\n선 사람 · ${who}` : ''}`)}"`, undefined, hot()));
    });
    o.push(obj('wr-press', [348, 124, 40, 56], ART.press, `data-wr="press" ${stuck ? 'disabled' : ''} data-tip="단추 누르기 · 무게가 틀리면 서 있던 사람이 작아짐"`, undefined, hot()));
  }
  if (z.k === 'bridge') {
    const d = z.done || {};
    o.push(obj(`wr-bridge ${d[me.id] ? 'done' : ''}`, [70, 180, 260, 64], ART.bridge, `data-wr="bridge" data-tip="${esc(`흐르는 다리 · 건넌 사람 ${Object.keys(d).length}/${(s.members || []).filter(m => m.entered && !m.out).length}${z.lit ? '\n길 찾는 실이 이어져 있다' : ''}${z.tied ? '\n서로 줄로 묶었다' : ''}`)}"`, '0 0 40 40', hot()));
  }
  if (z.k === 'dark') {
    const info = z.info || {}, pulled = z.pulled || [];
    for (let i = 1; i <= (z.n || 5); i++) {
      const v = info[i], done = pulled.includes(i);
      const ln = z.n || 5, lsp = Math.min(62, 340 / ln), lw = Math.min(48, lsp - 6);
      o.push(obj(`wr-lever ${v || ''} ${done ? 'done' : ''}`, [Math.round(200 - (ln * lsp - (lsp - lw)) / 2 + (i - 1) * lsp), 178, Math.round(lw), 60], `${ART.lever}<text x="20" y="40" class="wr-num">${v === 'trap' ? '!' : v === 'right' ? '★' : v === 'safe' ? '○' : ''}</text>`,
        `data-wr="lever" data-n="${i}" ${done ? 'disabled' : ''} data-tip="${esc(`${i}번 손잡이${v === 'trap' ? ' · 덫' : v === 'right' ? ' · 문을 여는 손잡이' : v === 'safe' ? ' · 덫은 아님' : ''}${done ? ' · 당겼음' : ''}`)}"`, undefined, hot()));
    }
  }
  if (z.k === 'mirror') {
    const shown = (z.shown || []).map((d, i) => `<tspan class="${i < z.step ? 'done' : ''}">${dirText(d)}</tspan>`).join(' ');
    o.push(obj('wr-mirror', [130, 176, 140, 66], `${ART.pool}<text x="20" y="27" class="wr-num wr-dirs">${shown}</text>`,
      `data-wr="mirror" data-tip="${esc(`물거울 속 그림자의 걸음 · ${(z.shown || []).map(dirText).join(' ')}\n좌우를 바꿔 디딥니다${z.ans ? `\n바른 걸음 · ${z.ans.map(dirText).join(' ')}` : ''}\n${z.step}/${(z.shown || []).length}걸음`)}"`, undefined, hot()));
  }
  return o;
}

export function stackFull(hand, t) {
  const k = t.k ?? t, n = (hand || []).filter(h => (h.k ?? h) === k).length, max = R.stack || 3;
  return n >= max ? { off: true, noUse: false, tag: `${max}개 가득` } : {};
}

function popHtml(s, ui) {
  const me = s.me || {};
  if (!ui.open) return '';
  if ((s.phase === 'chest' || s.phase === 'pick') && me.offer) {
    const full = handGroups(me.hand).length >= R.slots;
    return `<div class="wr-pop"><p>하나 고르기${full ? ' · 손이 차면 하나를 버림' : ''}</p><div class="wr-pop-row">${me.offer.map(t => toolCard(t, 'offer', stackFull(me.hand, t))).join('')}</div>
      <button type="button" class="btn small" id="wl-pass">고르지 않기</button></div>`;
  }
  if (s.phase === 'rest' && !me.swapped && (me.box || []).length) {
    return `<div class="wr-pop"><p>도구함에서 바꿀 것 고르기</p><div class="wr-pop-row scroll">${me.box.map(t => toolCard(t, 'take', { noUse: true, ...stackFull(me.hand, t) })).join('')}</div>
      <button type="button" class="btn small" id="wl-shut">닫기</button></div>`;
  }
  return '';
}

export function menuHtml(anchorBox, items) {
  return `<div class="wr-menu" style="left:${anchorBox.x}%;top:${anchorBox.y}%">${items.map(it => `<button type="button" class="btn small ${it.primary ? 'primary' : ''}" data-wrm="${esc(it.k)}" ${it.off ? 'disabled' : ''} ${it.tip ? `data-tip="${esc(it.tip)}"` : ''}>${it.label}</button>`).join('')}</div>`;
}

const KE = (a, b, y, r = 1.5) => `<circle class="wr-meye" cx="${a}" cy="${y}" r="${r}"/><circle class="wr-meye" cx="${b}" cy="${y}" r="${r}"/>`;
export const KIND_ART = {
  ghost: `<path class="wr-mon" d="M10 38c0-14 2-26 10-28 8 2 10 14 10 28l-3-3-2 3-3-3-2 3-3-3-2 3-3-3z" opacity=".85"/><path class="wr-mon" d="M10 30c-4 0-6-3-6-5 2 1 4 1 6 0z" opacity=".6"/>${KE(17, 23, 20, 1.6)}`,
  venom: `<path class="wr-mon" d="M6 40c0-6 5-10 14-10s14 4 14 10z"/><path class="wr-mon" d="M12 31c-1-7 3-12 8-12s9 5 8 12z"/><path class="wr-mon" d="M6 34l-4-2M34 34l4-2M8 38l-5 1M32 38l5 1" stroke-width="1.6" stroke="currentColor"/>${KE(17, 23, 24, 1.3)}<circle class="wr-meye" cx="20" cy="27" r=".9"/>`,
  wood: `<path class="wr-mon" d="M14 40c1-8 0-14-3-20-3-5-1-10 3-12 1 4 3 5 5 4 0-3 2-5 4-6 1 3 2 5 4 5 3-2 5 0 5 4-2 4-4 9-4 14 0 4 1 8 2 11z"/><path class="wr-mon" d="M11 22c-3-1-6 0-8 2 3 0 5 1 7 3zM29 22c3-2 6-2 8 0-3 1-5 2-7 4z"/>${KE(17, 23, 22, 1.4)}`,
  mirror: `<path class="wr-mon" d="M12 40l2-10c-4-3-6-8-6-13 0-7 5-12 12-12s12 5 12 12c0 5-2 10-6 13l2 10z"/><ellipse class="kd-g" cx="20" cy="17" rx="7" ry="8"/>${KE(17, 23, 17, 1.4)}`,
  breaker: `<path class="wr-mon" d="M7 40c0-9 3-15 7-18-2-4-1-9 2-12l2 4 2-6 2 6 2-4c3 3 4 8 2 12 4 3 7 9 7 18z"/><path class="kd-s" d="M14 28l4 3-2 4 5 2M26 27l-3 4 3 3"/>${KE(17, 23, 20, 1.5)}`,
  shadow: `<path class="wr-mon" d="M4 40c3-3 5-8 6-14 1-8 4-14 10-15 6 1 9 7 10 15 1 6 3 11 6 14-4-1-6-3-8-3-2 0-3 3-8 3s-6-3-8-3-4 2-8 3z" opacity=".9"/>${KE(16, 24, 19, 1.3)}<path class="wr-meye" d="M14 22l4 1M26 22l-4 1" stroke-width=".6"/>`,
  swarm: `${[[10, 30, 4], [20, 26, 5], [30, 31, 4], [15, 36, 3.5], [27, 37, 3.5], [21, 35, 3]].map(([x, y, r]) => `<ellipse class="wr-mon" cx="${x}" cy="${y}" rx="${r}" ry="${r * .8}"/><circle class="wr-meye" cx="${x - r * .35}" cy="${y - r * .2}" r=".8"/><circle class="wr-meye" cx="${x + r * .35}" cy="${y - r * .2}" r=".8"/>`).join('')}`,
  shell: `<path class="wr-mon" d="M4 40c0-12 7-20 16-20s16 8 16 20z"/><path class="kd-s" d="M8 34c3-6 7-9 12-9s9 3 12 9M12 40c2-5 5-7 8-7s6 2 8 7"/><path class="wr-mon" d="M7 30c-3-3-5-6-4-9 3 0 5 3 6 6zM33 30c3-3 5-6 4-9-3 0-5 3-6 6z"/>${KE(16, 24, 25, 1.3)}`,
  giant: `<path class="wr-mon" d="M5 40l2-14c-2-2-3-5-2-8 2-1 5 0 7 1 1-4 4-8 8-8s7 4 8 8c2-1 5-2 7-1 1 3 0 6-2 8l2 14h-9l-1-6h-10l-1 6z"/><path class="kd-s" d="M15 25h10"/>${KE(16.5, 23.5, 19, 1.7)}`,
  bird: `<path class="wr-mon" d="M14 23L3 9l4 1-1-4 4 3 0-4 4 5 1-2 2 9z"/><path class="wr-mon" d="M26 23L37 9l-4 1 1-4-4 3 0-4-4 5-1-2-2 9z"/><path class="wr-mon" d="M17 39l-2 1h10l-2-1 4-1c0-3-1-6-3-8 2-2 3-5 3-8 0-4-3-7-7-7s-7 3-7 7c0 3 1 6 3 8-2 2-3 5-3 8z"/><path class="kd-g" d="M18.5 20.5h3L20 24z"/>${KE(17.5, 22.5, 19, 1.2)}`,
  sky: `<path class="wr-mon" d="M8 40c0-8 3-13 7-15-2-3-2-6 0-9 2 1 4 2 5 2s3-1 5-2c2 3 2 6 0 9 4 2 7 7 7 15z"/><path class="kd-g" d="M20 4l-3 7h4l-3 6 7-9h-4l2-4z"/><circle class="kd-g" cx="9" cy="10" r="1.2"/><circle class="kd-g" cx="32" cy="13" r="1"/>${KE(17, 23, 22, 1.4)}`,
  ward: `<path class="wr-mon" d="M9 40l1-14c-1-6 3-14 10-14s11 8 10 14l1 14z"/><path class="kd-s" d="M8 22c4 2 8 3 12 3s8-1 12-3"/><path class="kd-g" d="M13 24l-1 5h3zM20 25l-1 5h3zM27 24l-1 5h3z"/>${KE(17, 23, 19, 1.4)}`,
  water: `<path class="wr-mon" d="M8 40c-2-8 0-15 5-20 1-6 4-10 7-10s6 4 7 10c5 5 7 12 5 20"/><path class="wr-mon" d="M12 28c-3-1-6 0-8 3 3 0 5 0 7 1zM28 28c3-1 6 0 8 3-3 0-5 0-7 1z"/><path class="kd-w" d="M2 39c3-2 5-2 8 0s5 2 8 0 5-2 8 0 5 2 8 0 4-2 4-1"/>${KE(17, 23, 19, 1.5)}`,
};

export const monsterPic = (kind, cls = '') => `<svg class="${cls}" viewBox="0 4 40 36" aria-hidden="true">${KIND_ART[kind] || ART.monster}</svg>`;

export const WELL_TOP = `<svg class="wr-top" viewBox="0 0 200 150" aria-hidden="true">
  <ellipse class="wr-rim-out" cx="100" cy="92" rx="80" ry="44"/><ellipse class="wr-rim" cx="100" cy="88" rx="70" ry="38"/>
  <ellipse class="wr-pit" cx="100" cy="88" rx="50" ry="26"/><g class="wr-ripple"><ellipse cx="100" cy="92" rx="12" ry="5"/><ellipse cx="100" cy="92" rx="12" ry="5"/></g>
  <path class="wr-seam" d="M32 80l12 4M56 58l6 8M100 50v10M144 58l-6 8M168 80l-12 4M40 112l14-6M160 112l-14-6M100 126v-10"/>
  <path class="wr-post" d="M44 92V20M156 92V20M38 22h124"/><path class="wr-ropeline" d="M100 22v50"/>
  <g class="wr-bucket"><path d="M88 70h24l-3 16H91z"/><path d="M88 70c0-8 24-8 24 0"/></g></svg>`;

const seenKey = id => `yh-wl-seen:${id}`;
export function seen(id, k) { try { return JSON.parse(sessionStorage.getItem(seenKey(id)) || '[]').includes(k); } catch { return false; } }
export function markSeen(id, k) { try { const a = JSON.parse(sessionStorage.getItem(seenKey(id)) || '[]'); if (!a.includes(k)) { a.push(k); sessionStorage.setItem(seenKey(id), JSON.stringify(a.slice(-80))); } } catch { } }

export function crumbleStone(b) {
  const box = document.createElement('span'); box.className = 'wr-rubble';
  for (let i = 0; i < 7; i++) {
    const p = document.createElement('i');
    p.style.cssText = `--x:${10 + Math.random() * 80}%;--dx:${(Math.random() - .5) * 30}px;--dy:${40 + Math.random() * 40}px;--r:${(Math.random() - .5) * 220}deg;--d:${Math.random() * 180}ms`;
    box.append(p);
  }
  b.append(box); b.classList.add('wr-fall');
}

export function buffChips(me, floor) {
  const R = WELL.rules || {}, T = R.tools || {}, o = [];
  for (const k of ['blade', 'armor']) if (me[k] > 0) o.push(`<span class="wr-chip buff" data-tip="${esc(`${WELL.temperLine(k, me[k])} · ${WELL.temperFx(k, me[k])}\n${WELL.temper}`)}">${esc(WELL.temperLine(k, me[k]).replace(/\/\d+$/, ''))}</span>`);
  for (const [k, until] of Object.entries(me.buf || {})) { const left = +until - (+floor || 0) + 1; if (left > 0 && T[k]) o.push(`<span class="wr-chip buff" data-tip="${esc(`${T[k].name} · ${left}층 남음\n${T[k].desc || ''}`)}">${esc(T[k].name)} ${left}</span>`); }
  for (const [k, on] of Object.entries(me.arm || {})) if (on && T[k]) o.push(`<span class="wr-chip buff" data-tip="${esc(`${T[k].name} · 준비됨\n${T[k].desc || ''}`)}">${esc(T[k].name)}</span>`);
  return o.join('');
}

const FX_GLYPH = {
  toad: 'M5 15c0-4 3-6 7-6s7 2 7 6-3 5-7 5-7-1-7-5zM6.5 9a2.2 2.2 0 1 0 4.4 0 2.2 2.2 0 1 0-4.4 0M13.1 9a2.2 2.2 0 1 0 4.4 0 2.2 2.2 0 1 0-4.4 0M9 16q3 2 6 0',
  blind: 'M2 12s4-6.5 10-6.5S22 12 22 12s-4 6.5-10 6.5S2 12 2 12zM12 9.2a2.8 2.8 0 1 0 0 5.6 2.8 2.8 0 0 0 0-5.6M4 4l16 16',
  bound: 'M8 7.5a4.5 4.5 0 1 0 0 9 4.5 4.5 0 0 0 0-9M16 7.5a4.5 4.5 0 1 0 0 9 4.5 4.5 0 0 0 0-9',
  frail: 'M12 20s-7.5-4.6-7.5-10.2A4.2 4.2 0 0 1 12 7.3a4.2 4.2 0 0 1 7.5 2.5C19.5 15.4 12 20 12 20zM12.5 7.5l-2 4 3 2-2 4',
  heavy: 'M7.5 9.5h9L20 20H4zM9.2 9.5a2.8 2.8 0 0 1 5.6 0',
  small: 'M4 4l5.5 5.5M10 5v5H5M20 20l-5.5-5.5M14 19v-5h5',
  blade: 'M14.5 3.5H20.5V9.5L9 21l-3-3zM6 15l3 3M3.5 20.5l2.5-2.5',
  armor: 'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z',
  faint: 'M3 6l6 6 3-3 8 8M20 11v6h-6',
  faint2: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16M8.5 9.5l2 2M10.5 9.5l-2 2M13.5 9.5l2 2M15.5 9.5l-2 2M9 16q3-2 6 0',
  might: 'M13 2L5 13h6l-1 9 8-11h-6z',
  steel: 'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6zM12 8v8M8 12h8'
};
const glyph = (d, sz = 13) => `<svg class="wfx-g" width="${sz}" height="${sz}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${d}"/></svg>`;
const fxBadge = (cls, g, n, tip) => `<span class="wfx ${cls}" data-tip="${esc(tip)}">${g}${n != null ? `<i>${n}</i>` : ''}</span>`;
export function wellFx(m, floor) {
  if (!m) return '';
  const R = WELL.rules || {}, T = R.tools || {}, bad = [], good = [];
  const fw = m.faint, fl = fw && +fw.left > 0 ? (R.faint?.lv || [])[(+fw.s || 1) - 1] : null;
  if (fl) bad.push(fxBadge('bad faint', glyph(FX_GLYPH[+fw.s === 2 ? 'faint2' : 'faint']), fw.left, `약화 · ${fl.name} · ${fw.left}층 남음\n쓰러진 후유증 — 주는 피해 −${fl.dealt}%, 받는 피해 +${fl.taken}%. ${+fw.s === 2 ? '또 쓰러지면 남은 층이 다시 차오릅니다.' : `풀리기 전에 또 쓰러지면 「${(R.faint?.lv || [])[1]?.name || ''}」(주는 피해 −${(R.faint?.lv || [])[1]?.dealt}%, 받는 피해 +${(R.faint?.lv || [])[1]?.taken}%).`} 쉬는 방에서 풀림.`));
  for (const c of m.cur || []) { const d = WELL.curse(c.k); bad.push(fxBadge('bad', glyph(FX_GLYPH[c.k] || FX_GLYPH.frail), c.left, `약화 · ${d.name} · ${c.left}층 남음\n${d.desc || ''}`)); }
  for (const k of ['blade', 'armor']) if (m[k] > 0) good.push(fxBadge('good', glyph(FX_GLYPH[k]), m[k], `벼리기 · ${WELL.temperLine(k, m[k])} · ${WELL.temperFx(k, m[k])}\n${WELL.temper}`));
  for (const [k, until] of Object.entries(m.buf || {})) { const left = +until - (+floor || 0) + 1; if (left > 0 && T[k]) good.push(fxBadge('good', glyph(FX_GLYPH[k] || TOOL_ICON[k] || FX_GLYPH.armor), left, `북돋기 · ${T[k].name} · ${left}층 남음\n${T[k].desc || ''}`)); }
  for (const [k, on] of Object.entries(m.arm || {})) if (on && T[k]) good.push(fxBadge('good arm', glyph(TOOL_ICON[k] || FX_GLYPH.armor), null, `준비됨 · ${T[k].name}\n${T[k].desc || ''}`));
  return bad.length + good.length ? `<span class="wfx-row">${bad.join('')}${good.join('')}</span>` : '';
}
