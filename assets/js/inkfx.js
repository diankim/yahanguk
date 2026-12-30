import { hitSfx } from './sound.js';
import { jobFx, JOB_BRUSH } from './jobfx.js';
const rnd = (a, b) => a + Math.random() * (b - a);

function brush(len, w) {
  const n = 26, bend = rnd(-w * 0.35, w * 0.35), top = [], bot = [];
  for (let i = 0; i <= n; i++) {
    const t = i / n, x = t * len, c = w / 2 + bend * Math.sin(Math.PI * t);
    const th = w * (t < 0.1 ? 0.55 + 4.5 * t : Math.pow(1 - t, 0.65)) * (1 + rnd(-0.12, 0.12));
    top.push(`${x.toFixed(1)} ${(c - th / 2 + rnd(-0.6, 0.6)).toFixed(1)}`);
    bot.push(`${x.toFixed(1)} ${(c + th / 2 + rnd(-0.6, 0.6)).toFixed(1)}`);
  }
  return `M${top.join(' L')} L${bot.reverse().join(' L')} Z`;
}
function dry(len, w) {
  let s = '';
  for (let i = 0; i < 5; i++) {
    const y = w / 2 + rnd(-w * 0.38, w * 0.38), x0 = len * rnd(0.35, 0.6), x1 = len * rnd(0.9, 1.08), g = rnd(4, 14).toFixed(1);
    s += `<path d="M${x0.toFixed(1)} ${y.toFixed(1)} L${x1.toFixed(1)} ${(y + rnd(-1.5, 1.5)).toFixed(1)}" stroke-width="${rnd(0.7, 1.6).toFixed(2)}" fill="none" stroke="currentColor" stroke-dasharray="${rnd(10, 30).toFixed(1)} ${g}" opacity=".7"/>`;
  }
  return s;
}
function strokeSvg({ len, w, rot, dx = 0, dy = 0, cls = '', delay = 0 }) {
  return `<svg class="ink-stroke ${cls}" width="${len}" height="${w}" viewBox="0 0 ${len} ${w}" style="--rot:${rot}deg;--dx:${dx}px;--dy:${dy}px;--dl:${delay}ms;margin:${-w / 2}px 0 0 ${-len / 2}px"><path d="${brush(len, w)}" fill="currentColor"/>${dry(len, w)}</svg>`;
}
function drops(n, spread, color = '') {
  let s = '';
  for (let i = 0; i < n; i++) {
    const a = rnd(0, Math.PI * 2), d = rnd(spread * 0.4, spread), r = rnd(1.6, 4.2);
    s += `<i class="ink-drop ${color}" style="--x:${(Math.cos(a) * d).toFixed(1)}px;--y:${(Math.sin(a) * d * 0.7).toFixed(1)}px;width:${(r * 2).toFixed(1)}px;height:${(r * 2).toFixed(1)}px;--dl:${Math.round(rnd(60, 140))}ms"></i>`;
  }
  return s;
}
function plus(x, y, n, dl) {
  const w = Math.max(4, n * 0.3);
  return `<i class="ink-plus" style="--px:${x}px;--py:${y}px;--dl:${dl}ms;width:${n}px;height:${n}px;margin:${-n / 2}px 0 0 ${-n / 2}px"><svg width="${n}" height="${n}" viewBox="0 0 ${n} ${n}" overflow="visible"><g transform="translate(0 ${(n - w) / 2})"><path d="${brush(n, w)}" fill="currentColor"/></g><g transform="rotate(90 ${n / 2} ${n / 2}) translate(0 ${(n - w) / 2})"><path d="${brush(n, w)}" fill="currentColor"/></g></svg></i>`;
}
function shield(n) {
  const h = n * 1.15, j = () => rnd(-1.2, 1.2), pts = [];
  const P = [[0.1, 0.12], [0.3, 0.06], [0.5, 0.02], [0.7, 0.06], [0.9, 0.12], [0.92, 0.42], [0.84, 0.66], [0.68, 0.84], [0.5, 0.98], [0.32, 0.84], [0.16, 0.66], [0.08, 0.42], [0.1, 0.12]];
  for (const [x, y] of P) pts.push(`${(x * n + j()).toFixed(1)} ${(y * h + j()).toFixed(1)}`);
  const d = `M${pts.join(' L')}`;
  return `<svg class="ink-shield" width="${n}" height="${h}" viewBox="0 0 ${n} ${h}" style="margin:${-h / 2}px 0 0 ${-n / 2}px" overflow="visible">
    <path d="${d}" fill="none" stroke="currentColor" stroke-width="${n * 0.11}" stroke-linejoin="round" stroke-linecap="round" pathLength="100" class="sh-a"/>
    <path d="${d}" fill="none" stroke="currentColor" stroke-width="1.2" stroke-dasharray="14 6" transform="translate(${rnd(-3, -1)} ${rnd(1, 3)})" opacity=".6"/>
    <path d="M${n * 0.5} ${h * 0.22} L${n * 0.5 + j()} ${h * 0.74}" stroke="currentColor" stroke-width="${n * 0.07}" stroke-linecap="round" opacity=".75"/>
  </svg>${drops(4, 46)}`;
}
let uid = 0;
function enso(size, w, cls = '', sweep = 320) {
  const cx = size / 2, r = size / 2 - w, n = 40, a0 = rnd(0, 360) * Math.PI / 180, out = [], inn = [], id = `ie${++uid}`;
  for (let i = 0; i <= n; i++) {
    const t = i / n, a = a0 + t * sweep * Math.PI / 180;
    const th = w * (t < 0.08 ? 0.6 + 5 * t : Math.pow(1 - t, 0.55)) * (1 + rnd(-0.12, 0.12));
    out.push(`${(cx + Math.cos(a) * (r + th / 2)).toFixed(1)} ${(cx + Math.sin(a) * (r + th / 2)).toFixed(1)}`);
    inn.push(`${(cx + Math.cos(a) * (r - th / 2)).toFixed(1)} ${(cx + Math.sin(a) * (r - th / 2)).toFixed(1)}`);
  }
  const deg = a0 * 180 / Math.PI;
  return `<svg class="ink-enso ${cls}" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" style="margin:${-size / 2}px 0 0 ${-size / 2}px"><mask id="${id}"><circle cx="${cx}" cy="${cx}" r="${r}" fill="none" stroke="#fff" stroke-width="${w * 2.4}" pathLength="100" stroke-dasharray="100 100" transform="rotate(${deg.toFixed(1)} ${cx} ${cx})"/></mask><path d="M${out.join(' L')} L${inn.reverse().join(' L')} Z" fill="currentColor" mask="url(#${id})"/></svg>`;
}

const MAKE = {
  slash: o => { const rot = rnd(-38, -24); return strokeSvg({ len: 170, w: 16, rot, cls: 'ghost', dx: -7, dy: 5, delay: 40 }) + strokeSvg({ len: 170, w: 16, rot }) + drops(6, 70, o.tone); },
  arrow: o => strokeSvg({ len: 150, w: 9, rot: rnd(-6, 6), cls: 'ghost fly', dy: 7, delay: 30 }) + strokeSvg({ len: 150, w: 11, rot: rnd(-4, 4), cls: 'fly' }) + drops(5, 50, o.tone),
  burst: o => enso(96, 9, 'ghost') + enso(84, 10) + drops(7, 64, o.tone),
  crit: () => strokeSvg({ len: 150, w: 16, rot: rnd(26, 40), cls: 'verm', delay: 70 }) + drops(5, 66, 'verm'),
  claw: o => [-14, 0, 14].map((d, i) => strokeSvg({ len: 104, w: 8, rot: 34, dx: d, dy: -d * 0.4, delay: i * 45 })).join('') + drops(4, 44, o.tone),
  guard: () => shield(64),
  rise: () => [[-30, 10, 18, 0], [4, 18, 24, 90], [30, 4, 16, 180], [-12, 26, 14, 260], [16, 30, 12, 340]].map(([x, y, n, dl]) => plus(x, y, n, dl)).join(''),
};

export function inkFx(layer, kind, opts = {}) {
  if (!layer || !MAKE[kind]) return;
  const box = document.createElement('div');
  box.className = `ink-fx ink-${kind} ${opts.tone || ''}`;
  if (opts.color) box.style.color = opts.color;
  box.innerHTML = MAKE[kind](opts);
  layer.append(box);
  setTimeout(() => box.remove(), opts.ms || 820);
}

function overlay(box) {
  if (!box) return null;
  let l = box.querySelector(':scope > .fx-ovl');
  if (!l) { l = document.createElement('div'); l.className = 'fx-ovl'; box.append(l); }
  return l;
}
function pop(box, cls, ms) { if (!box) return; box.classList.remove(cls); void box.offsetWidth; box.classList.add(cls); setTimeout(() => box.classList.remove(cls), ms); }
function num(layer, text, cls, dx = 0) { if (!layer) return; const s = document.createElement('span'); s.className = `float ${cls}`; s.textContent = text; if (dx) s.style.translate = `${dx}px ${-dx / 2}px`; layer.append(s); setTimeout(() => s.remove(), 1100); }

export function fightFx(root, a, b, o = {}) {
  if (!root || !a || !b) return;
  const boss = root.querySelector('.raid-boss'), pic = boss?.querySelector('.pf-bosspic'), bl = overlay(pic || boss);
  const me = o.me, ma = a.mem[me], mb = b.mem[me];
  const mine = Math.max(ma && mb ? Math.max(0, (mb.dmg || 0) - (ma.dmg || 0)) : 0, o.dealt || 0);
  const drop = Math.max(0, (a.boss || 0) - (b.boss || 0));
  const style = o.style === 'ranged' ? 'arrow' : o.style === 'magic' ? 'burst' : 'slash';
  const job = o.job || o.sfx, brush = !!job && Object.hasOwn(JOB_BRUSH, job);
  if (mine > 0 && o.sfx) { window.dispatchEvent(new CustomEvent('yh-sfx', { detail: hitSfx(o.sfx, !!o.crit) })); if (o.extra) setTimeout(() => window.dispatchEvent(new CustomEvent('yh-sfx', { detail: hitSfx(o.sfx, false) })), 320); }
  if (mine > 0 && bl) {
    if (brush) jobFx(fixedOver(boss, 1900), job, o.skill ? 'skill' : 'atk', { foe: pic || boss, box: boss, me: root.querySelector('.raid-me') || boss, crit: !!o.crit, extra: !!o.extra, n: o.n ?? (o.extra ? 3 : 0) });
    else { inkFx(bl, style); if (o.crit) inkFx(bl, 'crit'); }
    if (o.extra) { const a1 = Math.ceil(mine / 2); num(bl, `-${a1.toLocaleString()}`, o.crit ? 'crit' : 'dmg'); setTimeout(() => { num(bl, `-${(mine - a1).toLocaleString()}`, 'dmg', 34); pop(pic, 'mon-hit', 380); }, 320); }
    else num(bl, `-${mine.toLocaleString()}`, o.crit ? 'crit' : 'dmg');
    pop(bl, 'ovl-hit', 260);
    pop(boss.querySelector('.raid-hp'), o.crit ? 'shake-big' : 'shake', o.crit ? 520 : 360);
    pop(pic, o.crit ? 'mon-hit-big' : 'mon-hit', o.crit ? 520 : 380);
  } else if (drop > 0 && bl && o.others) {
    inkFx(bl, style === 'burst' ? 'slash' : style, { tone: 'faint' });
    pop(pic, 'mon-hit', 380);
  }
  let hurt = 0, alive = 0, meUp = false;
  for (const [id, m] of Object.entries(b.mem)) {
    const p = a.mem[id]; if (!p) continue;
    if (!m.out) alive++;
    const d = (p.hp ?? 0) - (m.hp ?? 0);
    if (d > 0) {
      hurt++;
      const li = root.querySelector(`[data-pick="${CSS.escape(id)}"]`)?.closest('li');
      pop(li, 'mem-hurt', 420);
      if (id === me) {
        const mbox = root.querySelector('.raid-me'), ml = overlay(mbox);
        setTimeout(() => { inkFx(ml, 'claw', { tone: 'bad' }); num(ml, `-${d}`, 'hurt'); pop(ml, 'ovl-hurt', 380); pop(mbox, d >= 15 ? 'shake-big' : 'shake', d >= 15 ? 520 : 360); hurtVignette(d); }, mine > 0 ? 220 : 0);
      }
    }
    const up = Math.max(-d, o.selfHeal && id === me ? Math.max(0, (m.heal || 0) - (p.heal || 0)) : 0);
    if (up > 0) {
      const li = root.querySelector(`[data-pick="${CSS.escape(id)}"]`)?.closest('li'), ll = overlay(li);
      if (ll) inkFx(ll, 'rise', { color: 'var(--ok)', ms: 700 });
      if (id === me) { meUp = true; const ml = overlay(root.querySelector('.raid-me')); setTimeout(() => { inkFx(ml, 'rise', { color: 'var(--ok)' }); num(ml, `+${up}`, 'heal'); }, d > 0 ? 260 : 0); }
    }
  }
  if (o.item && me && ma && mb && !meUp) {
    const sp = Math.max(0, (mb.sp || 0) - (ma.sp || 0)), ml = overlay(root.querySelector('.raid-me'));
    setTimeout(() => { inkFx(ml, 'rise', { color: sp > 0 ? 'var(--sp)' : 'var(--ok)' }); num(ml, `+${sp}`, 'heal'); }, (ma.hp ?? 0) > (mb.hp ?? 0) ? 260 : 0);
    inkFx(overlay(root.querySelector(`[data-pick="${CSS.escape(me)}"]`)?.closest('li')), 'rise', { color: sp > 0 ? 'var(--sp)' : 'var(--ok)', ms: 700 });
  }
  if (o.guard && me) {
    const ml = overlay(root.querySelector('.raid-me'));
    inkFx(ml, 'guard', { tone: 'gold' });
    const li = root.querySelector(`[data-pick="${CSS.escape(me)}"]`)?.closest('li');
    inkFx(overlay(li), 'guard', { tone: 'gold', ms: 700 });
  }
  if (hurt >= 3 || (hurt >= 2 && hurt >= alive)) pop(root.querySelector('.raid-members'), 'ovl-aoe', 520);
}

export function fixedOver(el, ms = 1300) {
  if (!el) return null;
  const r = el.getBoundingClientRect(), d = document.createElement('div');
  d.className = 'fx-fixed';
  Object.assign(d.style, { left: `${r.left}px`, top: `${r.top}px`, width: `${r.width}px`, height: `${r.height}px` });
  document.body.append(d);
  setTimeout(() => d.remove(), ms);
  return d;
}
function hurtVignette(d) {
  const v = document.createElement('div');
  v.className = `hurt-vig${d >= 30 ? ' big' : ''}`;
  document.body.append(v);
  setTimeout(() => v.remove(), d >= 30 ? 800 : 600);
}
