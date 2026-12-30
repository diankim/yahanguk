const rnd = (a, b) => a + Math.random() * (b - a);
const f1 = v => (+v).toFixed(1);
let uid = 0;

function wave() {
  const p = [rnd(0, 6.3), rnd(0, 6.3), rnd(0, 6.3)], a = [rnd(.03, .07), rnd(.02, .05), rnd(.01, .03)];
  return t => a[0] * Math.sin(t * 5 + p[0]) + a[1] * Math.sin(t * 11 + p[1]) + a[2] * Math.sin(t * 23 + p[2]);
}

function prof(t, tail, head) {
  const h = t < head ? 0.55 + 0.5 * (t / head) : 1.05 - 0.12 * Math.min(1, (t - head) / 0.25);
  if (tail === 'blunt') return t > 0.92 ? h * (0.25 + 0.75 * Math.sqrt(Math.max(0, 1 - ((t - 0.92) / 0.08) ** 2))) : h;
  if (tail === 'point') return h * Math.pow(1 - t, 1.25) * 1.25;
  if (tail === 'dab') return t < 0.35 ? 0.7 + 0.9 * (t / 0.35) : 1.6 * Math.pow(Math.max(0, 1 - (t - 0.35) / 0.65), 0.55);
  return h * Math.pow(1 - t, tail === 'split' ? 0.5 : 0.7);
}

function brushPath(len, w, o = {}) {
  const n = 34, tail = o.tail || 'taper', head = o.head ?? 0.1, bend = o.bend ?? rnd(-0.3, 0.3), wv = wave(), ev = wave(), top = [], bot = [];
  for (let i = 0; i <= n; i++) {
    const t = i / n, x = t * len, c = w + bend * w * Math.sin(Math.PI * t) + wv(t) * w * 0.6;
    const th = Math.max(0.2, w * prof(t, tail, head) * (1 + ev(t) * 1.6));
    top.push(`${f1(x)} ${f1(c - th / 2 + rnd(-0.5, 0.5))}`);
    bot.push(`${f1(x)} ${f1(c + th / 2 + rnd(-0.5, 0.5))}`);
  }
  return `M${top.join(' L')} L${bot.reverse().join(' L')} Z`;
}

function dryMask(id, len, w, dry, from) {
  let s = `<mask id="${id}" maskUnits="userSpaceOnUse" x="${-w - 20}" y="-20" width="${len + w * 2 + 60}" height="${w * 2 + 40}"><rect x="${-w - 20}" y="-20" width="${len + w * 2 + 60}" height="${w * 2 + 40}" fill="#fff"/>`;
  for (let i = 0; i < Math.round(dry * 9); i++) {
    const y = w + rnd(-w * 0.42, w * 0.42), x0 = len * rnd(from, from + 0.3), x1 = len * rnd(0.92, 1.1);
    s += `<path d="M${f1(x0)} ${f1(y)} L${f1(x1)} ${f1(y + rnd(-w * 0.06, w * 0.06))}" stroke="#000" stroke-width="${f1(w * rnd(0.03, 0.09))}" stroke-dasharray="${f1(rnd(8, 40))} ${f1(rnd(2, 10))}" stroke-linecap="round" fill="none"/>`;
  }
  return s + '</mask>';
}

function hairs(len, w, n, spread) {
  let s = '';
  for (let i = 0; i < n; i++) {
    const y0 = w + rnd(-w * 0.3, w * 0.3), x0 = len * rnd(0.72, 0.85), l = len * rnd(0.18, 0.32), hw = w * rnd(0.05, 0.11), dy = rnd(-spread, spread) * w;
    s += `<path d="M${f1(x0)} ${f1(y0 - hw)} Q${f1(x0 + l * 0.6)} ${f1(y0 + dy * 0.4)} ${f1(x0 + l)} ${f1(y0 + dy)} Q${f1(x0 + l * 0.6)} ${f1(y0 + dy * 0.4 + hw * 0.6)} ${f1(x0)} ${f1(y0 + hw)} Z" fill="currentColor" opacity="${f1(rnd(0.55, 0.85))}"/>`;
  }
  return s;
}

const T = { k: 1, seq: false };
const tm = v => Math.round(v * T.k);
const td = v => T.seq ? tm(v) : Math.round(Math.min(v * 0.2, 60));
const tv = o => `--dl:${td(o.dl || 0)}ms;--dd:${tm(o.dd || 120)}ms;--hd:${tm(o.hold ?? 240)}ms;--fd:${tm(o.fade ?? 380)}ms;${o.op ? `--op:${o.op};` : ''}`;

function stroke(o) {
  const len = o.len, w = o.w, id = `j2m${++uid}`, dry = o.dry ?? 0.4, pad = w;
  const wet = o.wet ? `<path d="${brushPath(len * 1.02, w * 1.3, { ...o, bend: o.bend ?? 0 })}" fill="currentColor" opacity="${o.wet}" transform="translate(${f1(-len * 0.01)} ${f1(-w * 0.3)})"/>` : '';
  const svg = `<svg width="${f1(len + pad * 2)}" height="${f1(w * 2)}" viewBox="${f1(-pad)} 0 ${f1(len + pad * 2)} ${f1(w * 2)}" overflow="visible">${dry ? dryMask(id, len, w, dry, o.dryFrom ?? 0.5) : ''}<g ${dry ? `mask="url(#${id})"` : ''}>${wet}<path d="${brushPath(len, w, o)}" fill="currentColor"/>${o.split ? hairs(len, w, o.split, o.spread ?? 0.5) : ''}</g></svg>`;
  const st = `left:${f1(o.x)}px;top:${f1(o.y)}px;--rot:${f1(o.rot || 0)}deg;--fx:${f1(o.fx || 0)}px;--fy:${f1(o.fy || 0)}px;margin:${f1(-w)}px 0 0 ${f1(-(len / 2 + pad))}px;${tv(o)}`;
  const main = `<div class="j2s ${o.cls || ''} ${o.ink || ''} ${o.fly ? 'fly' : ''}" style="${st}">${svg}</div>`;
  return o.echo ? main + stroke({ ...o, echo: 0, dl: (o.dl || 0) + 60, x: o.x + 7, y: o.y + 6, op: 0.3, cls: `${o.cls || ''} ghost`, split: 0 }) : main;
}

function blobPath(r, rough, k = 22) {
  const wv = wave(), pts = [];
  for (let i = 0; i < k; i++) { const a = i / k * Math.PI * 2, rr = r * (1 + wv(i / k) * rough * 4 + rnd(-rough, rough)); pts.push(`${f1(Math.cos(a) * rr)} ${f1(Math.sin(a) * rr)}`); }
  return `M${pts.join(' L')} Z`;
}
function blot(o) {
  const r = o.r, sat = o.sat ?? 4, sz = r * 4;
  let s = `<path d="${blobPath(r * 1.3, 0.14)}" fill="currentColor" opacity="${o.halo ?? 0.28}"/><path d="${blobPath(r, 0.1)}" fill="currentColor"/>`;
  for (let i = 0; i < sat; i++) { const a = rnd(0, 6.3), d = r * rnd(1.25, 1.75), rr = r * rnd(0.08, 0.2); s += `<circle cx="${f1(Math.cos(a) * d)}" cy="${f1(Math.sin(a) * d)}" r="${f1(rr)}" fill="currentColor"/>`; }
  return `<div class="j2b ${o.cls || ''} ${o.ink || ''}" style="left:${f1(o.x)}px;top:${f1(o.y)}px;--s0:${o.s0 ?? 0.25};${tv({ dd: 220, hold: 200, fade: 420, ...o })}"><svg width="${f1(sz)}" height="${f1(sz)}" viewBox="${f1(-sz / 2)} ${f1(-sz / 2)} ${f1(sz)} ${f1(sz)}" style="margin:${f1(-sz / 2)}px 0 0 ${f1(-sz / 2)}px" overflow="visible">${s}</svg></div>`;
}

function drops(o) {
  let s = '';
  const a0 = o.dir ?? null, arc = o.arc ?? Math.PI * 2;
  for (let i = 0, nn = Math.round(o.n * 1.3); i < nn; i++) {
    const a = a0 == null ? rnd(0, Math.PI * 2) : a0 + rnd(-arc / 2, arc / 2), d = rnd(o.spread * 0.45, o.spread), r = rnd(o.r0 ?? 1.6, o.r1 ?? 4.4) * 1.12, el = rnd(1.2, 2.6);
    const ink = typeof o.ink === 'function' ? o.ink(i) : (o.ink || '');
    s += `<i class="j2d ${ink}" style="left:${f1(o.x)}px;top:${f1(o.y)}px;width:${f1(r * 2 * el)}px;height:${f1(r * 2)}px;margin:${f1(-r)}px 0 0 ${f1(-r * el)}px;--a:${f1(a * 180 / Math.PI)}deg;--d:${f1(d)}px;--dl:${td((o.dl || 0) + rnd(0, 70))}ms;--dd:${tm(o.dd || 480)}ms"></i>`;
  }
  return s;
}

function suck(o) {
  let s = '';
  for (let i = 0; i < o.n; i++) {
    const r = rnd(2, 4.2), ox = rnd(-16, 16), oy = rnd(-14, 14);
    s += `<i class="j2k ${o.ink || ''}" style="left:${f1(o.x + ox)}px;top:${f1(o.y + oy)}px;width:${f1(r * 2)}px;height:${f1(r * 2)}px;margin:${f1(-r)}px 0 0 ${f1(-r)}px;--tx:${f1(o.tx - o.x - ox)}px;--ty:${f1(o.ty - o.y - oy)}px;--dl:${td((o.dl || 0) + i * 45)}ms;--dd:${tm(o.dd || 520)}ms"></i>`;
  }
  return s;
}

function enso(o) {
  const size = o.size, w = o.w, cx = size / 2, r = size / 2 - w, n = 48, sweep = o.sweep ?? 320, a0 = (o.a0 ?? rnd(0, 360)) * Math.PI / 180, out = [], inn = [], id = `j2e${++uid}`, wv = wave();
  for (let i = 0; i <= n; i++) {
    const t = i / n, a = a0 + t * sweep * Math.PI / 180, th = w * (t < 0.07 ? 0.65 + 5 * t : Math.pow(1 - t, 0.5) * 1.02) * (1 + wv(t) * 1.8);
    out.push(`${f1(cx + Math.cos(a) * (r + th / 2))} ${f1(cx + Math.sin(a) * (r + th / 2))}`);
    inn.push(`${f1(cx + Math.cos(a) * (r - th / 2))} ${f1(cx + Math.sin(a) * (r - th / 2))}`);
  }
  const deg = a0 * 180 / Math.PI;
  let gaps = '';
  for (let i = 0; i < Math.round((o.dry ?? 0.4) * 6); i++) gaps += `<circle cx="${f1(cx)}" cy="${f1(cx)}" r="${f1(r + rnd(-w * 0.35, w * 0.35))}" fill="none" stroke="#000" stroke-width="${f1(w * rnd(0.04, 0.1))}" stroke-dasharray="${f1(rnd(4, 18))} ${f1(rnd(20, 60))}" transform="rotate(${f1(deg + sweep * rnd(0.4, 0.8))} ${f1(cx)} ${f1(cx)})"/>`;
  return `<div class="j2e ${o.cls || ''} ${o.ink || ''}" style="left:${f1(o.x)}px;top:${f1(o.y)}px;${tv({ dd: 220, ...o })}"><svg width="${f1(size)}" height="${f1(size)}" viewBox="0 0 ${f1(size)} ${f1(size)}" style="margin:${f1(-size / 2)}px 0 0 ${f1(-size / 2)}px;transform:rotate(${o.rot || 0}deg) scaleY(${o.sy ?? 1})" overflow="visible"><mask id="${id}"><circle cx="${f1(cx)}" cy="${f1(cx)}" r="${f1(r)}" fill="none" stroke="#fff" stroke-width="${f1(w * 2.6)}" pathLength="100" stroke-dasharray="100 100" transform="rotate(${f1(deg)} ${f1(cx)} ${f1(cx)})" class="j2em"/>${gaps}</mask><path d="M${out.join(' L')} L${inn.reverse().join(' L')} Z" fill="currentColor" mask="url(#${id})"/></svg></div>`;
}

function seal(o) {
  const n = o.size, j = () => rnd(-n * 0.03, n * 0.03), id = `j2t${++uid}`;
  const sq = `M${f1(j())} ${f1(j())} L${f1(n + j())} ${f1(j())} L${f1(n + j())} ${f1(n + j())} L${f1(j())} ${f1(n + j())} Z`;
  let specks = '';
  for (let i = 0; i < 18; i++) specks += `<circle cx="${f1(rnd(0, n))}" cy="${f1(rnd(0, n))}" r="${f1(rnd(0.4, n * 0.035))}" fill="#000"/>`;
  for (let i = 0; i < 3; i++) specks += `<rect x="${f1(rnd(-2, n * 0.8))}" y="${f1(Math.random() < 0.5 ? rnd(-2, 0) : n - rnd(0, 2))}" width="${f1(rnd(4, n * 0.3))}" height="2.4" fill="#000"/>`;
  return `<div class="j2st ${o.ink || ''}" style="left:${f1(o.x)}px;top:${f1(o.y)}px;--rot:${f1(o.rot ?? rnd(-9, 9))}deg;${tv({ dd: 140, hold: 320, ...o })}"><svg width="${f1(n)}" height="${f1(n)}" viewBox="0 0 ${f1(n)} ${f1(n)}" style="margin:${f1(-n / 2)}px 0 0 ${f1(-n / 2)}px" overflow="visible"><mask id="${id}"><rect x="-6" y="-6" width="${f1(n + 12)}" height="${f1(n + 12)}" fill="#fff"/>${specks}<rect x="${f1(n * 0.09)}" y="${f1(n * 0.09)}" width="${f1(n * 0.82)}" height="${f1(n * 0.82)}" fill="none" stroke="#000" stroke-width="${f1(n * 0.04)}"/><text x="${f1(n / 2)}" y="${f1(n * 0.53)}" text-anchor="middle" dominant-baseline="central" font-size="${f1(n * 0.62)}" font-family="'Noto Serif CJK KR','Noto Serif CJK SC','Noto Serif KR',serif" font-weight="900" fill="#000">${o.ch || '符'}</text></mask><path d="${sq}" fill="currentColor" mask="url(#${id})"/></svg></div>`;
}

function puff(o) {
  const r = o.r;
  return `<div class="j2p ${o.ink || ''}" style="left:${f1(o.x)}px;top:${f1(o.y)}px;--dl:${td(o.dl || 0)}ms;--dd:${tm(o.dd || 900)}ms;--tx:${f1(o.tx || 0)}px;--ty:${f1(o.ty ?? -18)}px;--op:${o.op ?? 0.42}"><svg width="${f1(r * 4)}" height="${f1(r * 4)}" viewBox="${f1(-r * 2)} ${f1(-r * 2)} ${f1(r * 4)} ${f1(r * 4)}" style="margin:${f1(-r * 2)}px 0 0 ${f1(-r * 2)}px" overflow="visible"><path d="${blobPath(r * 1.15, 0.16)}" fill="currentColor" opacity=".55"/><path d="${blobPath(r * 0.7, 0.14)}" fill="currentColor" transform="translate(${f1(rnd(-r * .3, r * .3))} ${f1(rnd(-r * .3, r * .1))})"/></svg></div>`;
}

const ang = (a, b) => Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI;
const mid = (a, b) => ({ x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 });
const PAW = [[-0.5, -0.3], [0.15, -0.08]];
const BLEED = [[-0.5, -0.4], [0.5, -0.35], [0.55, 0.4], [-0.5, 0.42], [0.02, -0.62]];
const PAINT3 = ['jb', 'jb2', 'jb3'];
const DABS = [[-0.35, -0.2], [0.25, -0.3], [-0.05, 0.12], [0.38, 0.18], [-0.32, 0.3], [0.08, -0.05], [0.0, 0.38]];

const JOB = {
  artificer: {
    name: '호위 무사', jb: '#4f86ec', brush: '굵은 일필 — 넓은 붓을 한 번에 내리긋고 머리 먹이 묵직, 꼬리가 갈라진 비백 · 강조 청색 방울',
    atk: (F, M, u, c) => stroke({ x: F.x, y: F.y, len: u * 2.3, w: u * 0.34, rot: rnd(-58, -48) + 180, dd: 110, dry: 0.55, split: 4, wet: 0.22, echo: c.burst }) + drops({ x: F.x + u * 0.5, y: F.y + u * 0.35, n: 7, spread: u * 0.9, dir: Math.PI * 0.3, arc: 1.6, dl: 80 }) + drops({ x: F.x, y: F.y, n: 3, spread: u * 0.6, ink: 'jb', dl: 100, r0: 2.4, r1: 3.6 }),
    skill: (F, M, u, c) => stroke({ x: F.x, y: F.y - u * 0.05, len: u * 2.6, w: u * 0.42, rot: 92, dd: 120, dry: 0.65, split: 5, wet: 0.24, tail: 'split', echo: c.burst })
      + stroke({ x: F.x + u * 0.05, y: F.y + u * 0.1, len: u * 1.2, w: u * 0.1, rot: rnd(-12, -4), dl: 170, dd: 70, dry: 0.8, tail: 'point', hold: 160, ink: 'jb' })
      + drops({ x: F.x - u * 0.1, y: F.y + u * 0.1, n: 5, spread: u * 1.0, dir: Math.PI, arc: 1.2, dl: 180, r0: 2.5, r1: 5 }) + drops({ x: F.x + u * 0.1, y: F.y + u * 0.1, n: 5, spread: u * 1.0, dir: 0, arc: 1.2, dl: 180, r0: 2.5, r1: 5 }) + drops({ x: F.x, y: F.y, n: 3, spread: u * 0.5, ink: 'jb', dl: 200, r0: 2.6, r1: 4 }),
  },
  bloodknight: {
    name: '혈기사', jb: '#b42858', brush: '대각 굵은 획 — 획 끝이 핏빛 먹으로 번지고, 핏방울이 내 쪽으로 빨려 옴(피흡)',
    atk: (F, M, u, c) => { const r = rnd(32, 42), tx = F.x + Math.cos(r * Math.PI / 180) * u * 0.95, ty = F.y + Math.sin(r * Math.PI / 180) * u * 0.95; return stroke({ x: F.x, y: F.y, len: u * 2.1, w: u * 0.3, rot: r, dd: 120, dry: 0.4, split: 3, wet: 0.2, echo: c.burst }) + blot({ x: tx, y: ty, r: u * 0.21, ink: 'jb', dl: 110, dd: 260, hold: 180 }) + suck({ x: F.x, y: F.y, tx: M.x, ty: M.y, n: 4, ink: 'jb', dl: 220 }); },
    skill: (F, M, u, c) => enso({ x: M.x, y: M.y, size: u * 1.6, w: u * 0.16, ink: 'jb', dd: 240, hold: 320, dry: 0.5 }) + blot({ x: M.x + u * 0.5, y: M.y - u * 0.45, r: u * 0.1, ink: 'jb', dl: 200, sat: 2 })
      + stroke({ x: F.x, y: F.y, len: u * 2.2, w: u * 0.32, rot: rnd(-42, -32), dl: 260, dd: 120, dry: 0.45, split: 3, wet: 0.2, echo: c.burst }) + blot({ x: F.x + u * 0.9, y: F.y - u * 0.65, r: u * 0.24, ink: 'jb', dl: 360, dd: 260 }),
  },
  banyo: {
    name: '반요 전사', jb: '#36b8a6', brush: '곤봉 내리찍기 — 짧고 뭉툭한 세로 획, 닿은 자리에 먹이 납작하게 좌우로 튀고 청록 요기 방울이 내 쪽으로',
    atk: (F, M, u, c) => stroke({ x: F.x, y: F.y - u * 0.25, len: u * 1.0, w: u * 0.46, rot: 86, dd: 80, tail: 'blunt', head: 0.14, dry: 0.65, dryFrom: 0.05, wet: 0.15, bend: 0.18, split: 3, spread: 0.3, echo: c.burst }) + blot({ x: F.x, y: F.y + u * 0.34, r: u * 0.2, dl: 70, dd: 150, s0: 0.5, sat: 0 })
      + drops({ x: F.x, y: F.y + u * 0.34, n: 9, spread: u * 1.1, dir: Math.PI, arc: 0.6, dl: 80, r0: 2, r1: 4.6 }) + drops({ x: F.x, y: F.y + u * 0.34, n: 9, spread: u * 1.1, dir: 0, arc: 0.6, dl: 80, r0: 2, r1: 4.6 }) + drops({ x: F.x, y: F.y + u * 0.3, n: 4, spread: u * 0.7, dir: -Math.PI / 2, arc: 1.2, dl: 90, ink: 'jb' }) + suck({ x: F.x, y: F.y, tx: M.x, ty: M.y, n: 3, ink: 'jb', dl: 280 }),
    skill: (F, M, u) => [-0.3, 0.3].map((d, i) => stroke({ x: F.x + u * d, y: F.y - u * 0.25, len: u * 1.0, w: u * 0.46, rot: 90 + d * 14, dl: i * 110, dd: 80, tail: 'blunt', head: 0.06, dry: 0.3, wet: 0.24, bend: 0.05 })).join('')
      + blot({ x: F.x, y: F.y + u * 0.36, r: u * 0.36, dl: 200, dd: 220, s0: 0.4, sat: 7 }) + drops({ x: F.x, y: F.y + u * 0.36, n: 16, spread: u * 1.45, dl: 200, r0: 2, r1: 5.5 }) + drops({ x: F.x, y: F.y, n: 5, spread: u * 0.9, ink: 'jb', dl: 230 }) + suck({ x: F.x, y: F.y, tx: M.x, ty: M.y, n: 5, ink: 'jb', dl: 380 }),
  },
  analyst: {
    name: '암영 검객', jb: '#9058ea', brush: '가는 갈필 X — 먹이 마른 두 가닥을 빠르게 엇갈려 긋고 비백이 많음 · 기술은 점 셋 뒤 꿰뚫는 실획, 급소에 보랏빛 점',
    atk: (F, M, u, c) => stroke({ x: F.x, y: F.y, len: u * 1.9, w: u * 0.11, rot: -42, dd: 70, dry: 0.9, dryFrom: 0.25, tail: 'point', split: 2, spread: 0.8, echo: c.burst }) + stroke({ x: F.x, y: F.y, len: u * 1.9, w: u * 0.11, rot: 222, dl: 80, dd: 70, dry: 0.9, dryFrom: 0.25, tail: 'point', split: 2, spread: 0.8, echo: c.burst }) + drops({ x: F.x, y: F.y, n: 4, spread: u * 0.5, r0: 1, r1: 2.2, dl: 120 }) + drops({ x: F.x, y: F.y, n: 2, spread: u * 0.4, r0: 1.2, r1: 2.2, dl: 140, ink: 'jb' }),
    skill: (F, M, u) => [[-0.42, -0.25], [0.3, -0.35], [-0.05, 0.3]].map(([dx, dy], i) => blot({ x: F.x + u * dx, y: F.y + u * dy, r: u * 0.07, dl: i * 90, dd: 90, hold: 300, sat: 1, s0: 1.6, halo: 0.2 })).join('')
      + stroke({ x: F.x, y: F.y, len: u * 2.6, w: u * 0.09, rot: rnd(-24, -18) + 180, dl: 300, dd: 60, dry: 0.85, dryFrom: 0.2, tail: 'point', split: 2 }) + blot({ x: F.x - u * 0.05, y: F.y + u * 0.02, r: u * 0.085, ink: 'jb', dl: 340, dd: 90, hold: 260, sat: 2 }),
  },
  spearman: {
    name: '여명 창객', jb: '#52bfe8', brush: '길게 뻗는 한 획 — 가늘게 들어가 끝이 송곳처럼 뾰족, 겹마다 길어지고 끝에 하늘빛 점이 하나씩',
    atk: (F, M, u, c) => { const n = c.n || 0, len = u * (2.2 + n * 0.22), x0 = F.x - u * 0.9; return stroke({ x: x0 + len / 2, y: F.y + rnd(-4, 4), len, w: u * (0.14 + n * 0.014), rot: rnd(-3, 3), dd: 90, tail: 'point', head: 0.04, dry: 0.5, dryFrom: 0.2, fly: 1, fx: -u * 0.5, echo: c.burst }) + Array.from({ length: n }, (_, i) => blot({ x: x0 + len + u * 0.12 + i * u * 0.14, y: F.y + (i % 2 ? 3 : -3), r: u * 0.036, dl: 110 + i * 25, dd: 60, sat: 0, halo: 0.15, ink: 'jb' })).join('') + drops({ x: x0 + len * 0.9, y: F.y, n: 4, spread: u * 0.5, dir: 0, arc: 1.4, dl: 100, r0: 1.2, r1: 2.6 }); },
    skill: (F, M, u, c) => { const n = c.n || 0, len = u * (3.4 + n * 0.2), x0 = F.x - u * 1.3; return stroke({ x: x0 + len / 2, y: F.y, len, w: u * 0.24, rot: 0, dd: 110, tail: 'point', head: 0.05, dry: 0.55, dryFrom: 0.15, split: 3, spread: 0.25, fly: 1, fx: -u * 0.6, echo: c.burst }) + stroke({ x: x0 + len / 2 + u * 0.1, y: F.y - u * 0.2, len: len * 0.7, w: u * 0.05, rot: -2, dl: 70, dd: 90, tail: 'point', dry: 0.8, op: 0.6, ink: 'jb' }) + stroke({ x: x0 + len / 2 + u * 0.1, y: F.y + u * 0.2, len: len * 0.66, w: u * 0.05, rot: 2, dl: 90, dd: 90, tail: 'point', dry: 0.8, op: 0.6, ink: 'jb' }) + drops({ x: F.x + u * 1.5, y: F.y, n: 7, spread: u * 0.8, dir: 0, arc: 1, dl: 140 }) + drops({ x: F.x, y: F.y, n: 3, spread: u * 0.4, ink: 'jb', dl: 150 }); },
  },
  monk: {
    name: '무도승', jb: '#f2b030', brush: '짧은 점획 연타 — 붓끝을 톡톡 찍는 측점(側點)이 다다닥, 겹마다 빨라짐(3겹 0.7배) · 덤 행동이면 옅은 한 벌이 더 찍히고 「二」 두 획',
    seq: true, speed: c => 1 / (1 + Math.min(3, c.n || 0) * 0.1428),
    atk: (F, M, u, c) => { const n = Math.min(3, c.n || 0), cnt = 3 + n, step = 85; const set = (k0, op, sc) => DABS.slice(0, cnt).map(([dx, dy], i) => stroke({ x: F.x + u * dx * sc, y: F.y + u * dy * sc, len: u * 0.5 * sc, w: u * 0.2 * sc, rot: rnd(30, 60), dl: k0 + i * step, dd: 45, tail: 'dab', head: 0.3, dry: 0.15, hold: 160 + (cnt - 1 - i) * step, fade: 260, bend: 0.1, op, echo: c.burst && i === cnt - 1 && !op }) + (op ? '' : drops({ x: F.x + u * dx, y: F.y + u * dy, n: 2, spread: u * 0.35, dl: k0 + i * step + 30, r0: 1.2, r1: 2.4, dd: 300, ink: i % 2 ? 'jb' : '' }))).join('');
      return set(0, 0, 1) + (n >= 3 ? [-0.3, 0, 0.3].map((d, i) => stroke({ x: F.x - u * 0.2, y: F.y + u * d, len: u * 1.8, w: u * 0.05, rot: 0, dl: i * 30, dd: 140, dry: 0.9, dryFrom: 0.1, tail: 'point', op: 0.45, fly: 1, fx: -u * 0.7, hold: 120, ink: 'jb' })).join('') : '') + (c.extra ? set(cnt * step + 110, 0.55, 0.8) + extraMark(F, u, cnt * step + 90) : ''); },
    skill: (F, M, u, c) => DABS.map(([dx, dy], i) => stroke({ x: F.x + u * dx, y: F.y + u * dy, len: u * 0.46, w: u * 0.19, rot: rnd(25, 65), dl: i * 60, dd: 40, tail: 'dab', head: 0.3, dry: 0.15, hold: 140 + (6 - i) * 60, fade: 240, bend: 0.1 })).join('') + stroke({ x: F.x, y: F.y, len: u * 0.9, w: u * 0.42, rot: 40, dl: 480, dd: 60, tail: 'dab', head: 0.3, dry: 0.3, wet: 0.25, echo: c.burst }) + drops({ x: F.x, y: F.y, n: 10, spread: u * 1.1, dl: 500 }) + drops({ x: F.x, y: F.y, n: 4, spread: u * 0.6, ink: 'jb', dl: 520 }) + (c.extra ? extraMark(F, u, 560) : ''),
  },
  medic: {
    fin: 'me', name: '의무관', jb: '#9fd45c', brush: '부채 바람 — 반원 붓 획 세 가닥이 부채살처럼 펼쳐지며 쓸고 지나감 · 기술은 내 칸 연두 원상 속 굵은 십자',
    atk: (F, M, u, c) => [0, 1, 2].map(i => enso({ x: F.x - u * 0.55, y: F.y + u * 0.55, size: u * (1.7 + i * 0.5), w: u * (0.13 - i * 0.025), sweep: 80, a0: 255 + i * 4, dl: i * 55, dd: 150, hold: 180, dry: 0.7, op: 1 - i * 0.22, ink: i === 2 ? 'jb' : '' })).join('') + drops({ x: F.x + u * 0.25, y: F.y - u * 0.25, n: 5, spread: u * 0.6, dir: -0.6, arc: 1.4, dl: 160, r0: 1.4, r1: 3 }) + drops({ x: F.x + u * 0.25, y: F.y - u * 0.25, n: 2, spread: u * 0.5, dl: 170, ink: 'jb' }),
    skill: (F, M, u) => enso({ x: M.x, y: M.y, size: u * 1.3, w: u * 0.1, sweep: 330, dd: 220, hold: 320, dry: 0.4, ink: 'jb' }) + stroke({ x: M.x, y: M.y, len: u * 0.72, w: u * 0.16, rot: 90, dl: 120, dd: 90, dry: 0.3, tail: 'blunt', hold: 360 }) + stroke({ x: M.x, y: M.y, len: u * 0.72, w: u * 0.16, rot: 0, dl: 190, dd: 90, dry: 0.3, tail: 'blunt', hold: 300 }) + drops({ x: M.x, y: M.y - u * 0.3, n: 5, spread: u * 0.5, dir: -Math.PI / 2, arc: 1.4, dl: 260, ink: 'jb', r0: 1.4, r1: 2.6 }),
  },
  formation: {
    fin: 'me', name: '진법가', jb: '#7a78ee', brush: '산가지 획 — 곧고 짧은 세로획 셋이 꽂히고 가로 한 획이 묶음 · 기술은 내 칸에 우물 정(井) 진, 마지막 획만 쪽빛',
    atk: (F, M, u, c) => [-0.3, 0, 0.3].map((d, i) => stroke({ x: F.x + u * d, y: F.y - u * 0.05, len: u * 0.95, w: u * 0.1, rot: 90 + rnd(-5, 5), dl: i * 70, dd: 60, tail: 'blunt', head: 0.05, dry: 0.35, hold: 260, fly: 1, fy: -u * 0.4, echo: c.burst && i === 1 })).join('') + stroke({ x: F.x, y: F.y + u * 0.08, len: u * 1.1, w: u * 0.08, rot: rnd(-6, 0), dl: 260, dd: 90, dry: 0.6, tail: 'point', hold: 180, ink: 'jb' }) + drops({ x: F.x, y: F.y + u * 0.4, n: 4, spread: u * 0.5, dir: Math.PI / 2, arc: 2, dl: 240, r0: 1.4, r1: 2.6 }),
    skill: (F, M, u) => [[-0.25, 90], [0.25, 90], [-0.25, 0], [0.25, 0]].map(([d, r], i) => stroke({ x: M.x + (r ? u * d : 0), y: M.y + (r ? 0 : u * d), len: u * 1.2, w: u * 0.09, rot: r + rnd(-3, 3), dl: i * 80, dd: 80, dry: 0.5, tail: 'blunt', hold: 380 - i * 60, ink: i === 3 ? 'jb' : '' })).join('') + stroke({ x: F.x, y: F.y, len: u * 1.0, w: u * 0.11, rot: 88, dl: 380, dd: 60, tail: 'blunt', dry: 0.3, fly: 1, fy: -u * 0.4 }),
  },
  diviner: {
    fin: 'me', name: '점술사', jb: '#f7d81a', brush: '괘선 — 짧은 가로획 셋(이어진 효·끊긴 효)이 차례로 찍히고 황금 점 하나 · 기술은 내 칸 원상 속 괘 셋',
    atk: (F, M, u, c) => [Math.random() < 0.5, Math.random() < 0.5, Math.random() < 0.5].map((broken, i) => { const y = F.y + u * (-0.32 + i * 0.3), dl = i * 90; return broken ? stroke({ x: F.x - u * 0.32, y, len: u * 0.5, w: u * 0.13, rot: rnd(-3, 3), dl, dd: 50, tail: 'blunt', dry: 0.35, hold: 260, echo: c.burst && i === 0 }) + stroke({ x: F.x + u * 0.32, y, len: u * 0.5, w: u * 0.13, rot: rnd(-3, 3), dl: dl + 30, dd: 50, tail: 'blunt', dry: 0.35, hold: 230 }) : stroke({ x: F.x, y, len: u * 1.15, w: u * 0.13, rot: rnd(-3, 3), dl, dd: 70, tail: 'blunt', dry: 0.35, hold: 260, echo: c.burst && i === 0 }); }).join('') + blot({ x: F.x + u * 0.7, y: F.y + u * 0.32, r: u * 0.07, ink: 'jb', dl: 300, dd: 80, sat: 2 }),
    skill: (F, M, u) => enso({ x: M.x, y: M.y, size: u * 1.4, w: u * 0.1, sweep: 340, dd: 240, hold: 360, dry: 0.4, ink: 'jb' }) + [0, 1, 2].map(i => stroke({ x: M.x, y: M.y + u * (-0.22 + i * 0.22), len: u * 0.55, w: u * 0.08, rot: 0, dl: 200 + i * 70, dd: 50, tail: 'blunt', dry: 0.3, hold: 260 })).join('') + blot({ x: M.x + u * 0.5, y: M.y - u * 0.55, r: u * 0.07, ink: 'jb', dl: 420, dd: 90, sat: 3, hold: 260 }) + blot({ x: F.x, y: F.y, r: u * 0.1, dl: 440, dd: 90, sat: 3, ink: 'jb' }),
  },
  scout: {
    name: '월궁 사수', jb: '#4cc47a', brush: '나는 획 — 가늘고 긴 획이 날아와 꽂히고 뒤로 마른 꼬리가 갈라져 남음 · 기술은 과녁 원상 두 겹과 초록 표식',
    atk: (F, M, u, c) => stroke({ x: F.x - u * 0.3, y: F.y + rnd(-4, 4), len: u * 2.0, w: u * 0.1, rot: rnd(-4, 2), dd: 70, tail: 'point', head: 0.02, dry: 0.75, dryFrom: 0.05, fly: 1, fx: -u * 1.6, hold: 160, echo: c.burst }) + blot({ x: F.x + u * 0.68, y: F.y, r: u * 0.08, dl: 170, dd: 90, sat: 3 }) + drops({ x: F.x + u * 0.68, y: F.y, n: 5, spread: u * 0.55, dir: 0, arc: 2.2, dl: 180, r0: 1.2, r1: 2.8, ink: i => i < 2 ? 'jb' : '' }),
    skill: (F, M, u, c) => enso({ x: F.x + u * 0.1, y: F.y, size: u * 1.5, w: u * 0.07, sweep: 300, dd: 180, hold: 380, dry: 0.6, op: 0.75 }) + enso({ x: F.x + u * 0.1, y: F.y, size: u * 0.8, w: u * 0.06, sweep: 280, dl: 60, dd: 160, hold: 360, dry: 0.6, op: 0.8, ink: 'jb' })
      + stroke({ x: F.x - u * 0.6, y: F.y, len: u * 1.9, w: u * 0.12, rot: 0, dl: 200, dd: 70, tail: 'point', head: 0.02, dry: 0.75, dryFrom: 0.05, fly: 1, fx: -u * 1.6, echo: c.burst }) + blot({ x: F.x + u * 0.1, y: F.y, r: u * 0.09, ink: 'jb', dl: 330, dd: 90, sat: 2, hold: 280 }),
  },
  tamer: {
    name: '조련사', jb: '#b4c43c', brush: '발톱 세 획 — 휘어진 날카로운 획 셋이 엇박으로 긁고 끝이 갈고리처럼 꺾임 · 기술은 발자국 둘 찍고 큰 발톱',
    atk: (F, M, u, c) => [-0.25, 0, 0.25].map((d, i) => stroke({ x: F.x + u * d, y: F.y + u * d * 0.3, len: u * 1.4, w: u * 0.15, rot: 62 + i * 4, dl: i * 55, dd: 70, tail: 'point', head: 0.06, bend: -0.6, dry: 0.5, hold: 200, echo: c.burst && i === 1 })).join('') + drops({ x: F.x, y: F.y + u * 0.5, n: 5, spread: u * 0.6, dir: Math.PI / 2, arc: 1.4, dl: 150, r0: 1.4, r1: 3 }) + drops({ x: F.x, y: F.y, n: 2, spread: u * 0.4, ink: 'jb', dl: 160 }),
    skill: (F, M, u) => PAW.map(([dx, dy], i) => blot({ x: F.x + u * dx, y: F.y + u * dy + u * 0.08, r: u * 0.1, dl: i * 140, dd: 70, hold: 260, sat: 0, s0: 1.4, ink: 'jb' }) + [-0.12, 0, 0.12].map(e => blot({ x: F.x + u * (dx + e), y: F.y + u * (dy - 0.1 + Math.abs(e) * 0.3), r: u * 0.045, dl: i * 140 + 20, dd: 70, hold: 260, sat: 0, s0: 1.4, ink: 'jb' })).join('')).join('')
      + [-0.3, 0, 0.3].map((d, i) => stroke({ x: F.x + u * d, y: F.y + u * 0.1, len: u * 1.8, w: u * 0.19, rot: 64 + i * 4, dl: 320 + i * 45, dd: 70, tail: 'point', bend: -0.7, dry: 0.55, wet: 0.18 })).join('') + drops({ x: F.x, y: F.y + u * 0.5, n: 7, spread: u * 0.8, dl: 420 }),
  },
  gunner: {
    name: '화승 포수', jb: '#f58a2c', brush: '먹 연기 — 총구에서 먹물 연기가 몽글 퍼지고 화약 주황 불꽃 점, 곧은 마른 선이 꽂혀 먹 구멍',
    atk: (F, M, u, c) => { const mz = { x: M.x + u * 0.55, y: M.y - u * 0.2 }, a = ang(mz, F), L = Math.hypot(F.x - mz.x, F.y - mz.y); return drops({ x: mz.x, y: mz.y, n: 5, spread: u * 0.35, ink: 'jb', dir: a * Math.PI / 180, arc: 1.3, dd: 260, r0: 1.4, r1: 2.6 }) + stroke({ ...mid(mz, F), len: L, w: u * 0.075, rot: a, dl: 20, dd: 50, tail: 'point', head: 0.01, dry: 0.5, dryFrom: 0, hold: 160, fade: 260, op: 0.9, echo: c.burst })
      + [0, 1, 2].map(i => puff({ x: mz.x + u * (0.1 + i * 0.18), y: mz.y - u * 0.05 * i, r: u * (0.17 + i * 0.06), dl: 40 + i * 50, dd: 1000, tx: u * 0.3, ty: -u * 0.35, op: 0.55 })).join('') + blot({ x: F.x, y: F.y, r: u * 0.09, dl: 80, dd: 80, sat: 3 }) + drops({ x: F.x, y: F.y, n: 4, spread: u * 0.6, dir: a * Math.PI / 180, arc: 1.6, dl: 90 }) + drops({ x: F.x, y: F.y, n: 4, spread: u * 0.4, ink: 'jb', dl: 90, r0: 1.2, r1: 2.4 }); },
    skill: (F, M, u, c) => { const mz = { x: M.x + u * 0.55, y: M.y - u * 0.2 }, a = ang(mz, F), L = Math.hypot(F.x - mz.x, F.y - mz.y) + u * 1.1, end = { x: mz.x + Math.cos(a * Math.PI / 180) * L, y: mz.y + Math.sin(a * Math.PI / 180) * L }; return drops({ x: mz.x, y: mz.y, n: 8, spread: u * 0.55, ink: 'jb', dir: a * Math.PI / 180, arc: 1.8, dd: 300, r0: 1.6, r1: 3.2 }) + stroke({ ...mid(mz, end), len: L, w: u * 0.1, rot: a, dl: 30, dd: 70, tail: 'point', head: 0.01, dry: 0.65, dryFrom: 0, hold: 90, echo: c.burst })
      + [0, 1, 2, 3].map(i => puff({ x: mz.x + u * (0.1 + i * 0.2), y: mz.y - u * 0.06 * i, r: u * (0.2 + i * 0.06), dl: 40 + i * 45, dd: 1000, tx: u * 0.4, ty: -u * 0.35, op: 0.5 })).join('') + blot({ x: F.x, y: F.y, r: u * 0.18, dl: 100, dd: 120, sat: 6 }) + drops({ x: F.x, y: F.y, n: 8, spread: u * 1.0, dl: 110 }) + drops({ x: F.x, y: F.y, n: 7, spread: u * 0.75, ink: 'jb', dl: 110, r0: 1.4, r1: 2.8 }) + puff({ x: F.x, y: F.y, r: u * 0.25, dl: 140, dd: 800, ty: -u * 0.4, op: 0.35 }); },
  },
  exorcist: {
    name: '퇴마관', jb: '#f04a3a', brush: '부적 낙관 — 세로 먹 획 위에 주사 인장 「符」가 툭 찍힘 · 기술은 원상과 네 점 속 큰 인장 「破」',
    atk: (F, M, u, c) => stroke({ x: F.x, y: F.y, len: u * 1.3, w: u * 0.13, rot: 88, dd: 80, dry: 0.5, tail: 'taper', hold: 300, echo: c.burst }) + seal({ x: F.x + u * 0.08, y: F.y + u * 0.06, size: u * 0.46, ch: '符', dl: 110, dd: 120, hold: 300, ink: 'jb' }) + drops({ x: F.x, y: F.y, n: 5, spread: u * 0.6, dl: 130, r0: 1.4, r1: 3 }) + drops({ x: F.x, y: F.y, n: 3, spread: u * 0.45, ink: 'jb', dl: 140, r0: 1.4, r1: 2.6 }),
    skill: (F, M, u) => enso({ x: F.x, y: F.y, size: u * 1.75, w: u * 0.14, sweep: 345, dd: 240, hold: 360, dry: 0.45 }) + [0, 90, 180, 270].map((a, i) => { const r = a * Math.PI / 180; return blot({ x: F.x + Math.cos(r) * u * 0.62, y: F.y + Math.sin(r) * u * 0.62, r: u * 0.055, dl: 150 + i * 40, dd: 70, hold: 260, sat: 1 }); }).join('') + seal({ x: F.x, y: F.y, size: u * 0.66, ch: '破', dl: 300, dd: 130, hold: 340, ink: 'jb' }) + drops({ x: F.x, y: F.y, n: 8, spread: u * 0.9, ink: i => i % 2 ? 'jb' : '', dl: 330 }),
  },
  sealmaster: {
    name: '봉인술사', jb: '#e070d0', brush: '사슬 획 — 작은 고리 획이 끊이지 않고 이어져 사슬처럼 감김 · 기술은 두 사슬이 X로 조이고 자홍 고리가 잠김',
    atk: (F, M, u, c) => { const n = 6, a = -24, r = a * Math.PI / 180, sp = u * 0.3; return Array.from({ length: n }, (_, i) => { const t = i - (n - 1) / 2; return enso({ x: F.x + Math.cos(r) * sp * t, y: F.y + Math.sin(r) * sp * t, size: u * 0.5, w: u * 0.11, sweep: 330, sy: i % 2 ? 0.5 : 1, rot: a + (i % 2 ? 90 : 0), a0: 200, dl: i * 40, dd: 90, hold: 280 - i * 20, dry: 0.3, ink: i === n - 1 ? 'jb' : '' }); }).join('') + drops({ x: F.x, y: F.y, n: 3, spread: u * 0.5, ink: 'jb', dl: 240 }) + (c.burst ? enso({ x: F.x + 6, y: F.y + 5, size: u * 0.5, w: u * 0.06, op: 0.3, dl: 60 }) : ''); },
    skill: (F, M, u) => [-36, 36].map((a, k) => { const n = 7, r = a * Math.PI / 180, sp = u * 0.27; return Array.from({ length: n }, (_, i) => { const t = i - (n - 1) / 2; return enso({ x: F.x + Math.cos(r) * sp * t, y: F.y + Math.sin(r) * sp * t, size: u * 0.46, w: u * 0.1, sweep: 330, sy: i % 2 ? 0.5 : 1, rot: a + (i % 2 ? 90 : 0), a0: 200, dl: k * 160 + i * 32, dd: 80, hold: 340 - k * 100, dry: 0.3 }); }).join(''); }).join('') + enso({ x: F.x, y: F.y, size: u * 0.72, w: u * 0.15, sweep: 340, dl: 420, dd: 140, hold: 240, ink: 'jb' }) + drops({ x: F.x, y: F.y, n: 6, spread: u * 0.8, dl: 440, ink: i => i % 3 ? '' : 'jb' }),
  },
  painter: {
    name: '도화가', jb: '#badb35', jb2: '#e46a4e', jb3: '#4689d6', brush: '번지는 곡선 — 굽이치는 한 획 끝에 먹이 번져 얼룩으로 남음(번짐 겹마다 하나 남음, 연두·주홍·쪽빛 세 물감이 돌아가며) · 기술은 남은 얼룩이 모여 발묵으로 터짐',
    atk: (F, M, u, c) => { const n = Math.max(1, Math.min(5, c.n || 1)); return stroke({ x: F.x - u * 0.1, y: F.y, len: u * 1.9, w: u * 0.2, rot: rnd(-18, -10), bend: 0.9, dd: 140, dry: 0.3, wet: 0.3, tail: 'taper', head: 0.12, echo: c.burst }) + blot({ x: F.x + u * 0.75, y: F.y - u * 0.25, r: u * 0.21, dl: 120, dd: 320, hold: 220, halo: 0.38, s0: 0.15, ink: 'deep' })
      + BLEED.slice(0, n).map(([dx, dy], i) => blot({ x: F.x + u * dx, y: F.y + u * dy, r: u * 0.08, dl: 200 + i * 60, dd: 260, hold: 3000, fade: 400, s0: 0.2, sat: 1, op: 0.75, cls: 'stay', ink: PAINT3[i % 3] })).join(''); },
    skill: (F, M, u, c) => { const n = Math.max(1, Math.min(5, c.n || 5)); return BLEED.slice(0, n).map(([dx, dy], i) => blot({ x: F.x + u * dx, y: F.y + u * dy, r: u * 0.08, dd: 1, hold: 150, fade: 150, s0: 1, sat: 1, op: 0.75, ink: PAINT3[i % 3] }) + drops({ x: F.x + u * dx, y: F.y + u * dy, n: 3, spread: u * 0.4, dir: Math.atan2(dy, dx), arc: 1.2, dl: 150, r0: 1.4, r1: 3 })).join('')
      + blot({ x: F.x, y: F.y, r: u * (0.32 + n * 0.03), dl: 170, dd: 260, hold: 260, halo: 0.42, s0: 0.1, sat: 8 }) + blot({ x: F.x + u * 0.1, y: F.y - u * 0.05, r: u * 0.17, dl: 200, dd: 200, hold: 220, s0: 0.3, sat: 0, ink: 'deep' }) + drops({ x: F.x, y: F.y, n: 14, spread: u * 1.4, dl: 200, r0: 2, r1: 5.5 }) + drops({ x: F.x, y: F.y, n: 6, spread: u * 0.9, ink: i => PAINT3[i % 3], dl: 220 }); },
  },
};

function extraMark(F, u, dl) {
  return [0, 1].map(i => stroke({ x: F.x + u * 0.95, y: F.y - u * 0.78 + i * u * 0.2, len: u * (0.34 + i * 0.1), w: u * 0.09, rot: -4, dl: dl + i * 50, dd: 50, tail: 'blunt', dry: 0.3, ink: 'jb', hold: 420 })).join('');
}

export const JOB_BRUSH = Object.fromEntries(Object.entries(JOB).map(([k, v]) => [k, { name: v.name, brush: v.brush, jb: v.jb, jb2: v.jb2, jb3: v.jb3 }]));

export function jobFx(layer, job, kind, c = {}) {
  const spec = JOB[job];
  if (!layer || !spec) return null;
  const r0 = layer.getBoundingClientRect(), fe = c.foe.getBoundingClientRect(), me = c.me.getBoundingClientRect(), fb = (c.box || c.foe).getBoundingClientRect();
  const F = { x: fe.left + fe.width / 2 - r0.left, y: fe.top + fe.height * 0.5 - r0.top }, M = { x: me.left + me.width * 0.5 - r0.left, y: me.top + me.height * 0.5 - r0.top };
  const u = Math.max(50, Math.min(120, fb.height * 0.37)) * (c.crit ? 1.15 : 1);
  T.k = spec.speed ? spec.speed(c) : 1; T.seq = !!spec.seq;
  const box = document.createElement('div');
  box.className = `j2fx${c.faint ? ' faint' : ''}`;
  box.style.setProperty('--jb', `var(--jb-${job}, ${spec.jb})`);
  if (spec.jb2) { box.style.setProperty('--jb2', spec.jb2); box.style.setProperty('--jb3', spec.jb3); }
  box.style.transformOrigin = `${F.x}px ${F.y}px`;
  let html = (spec[kind] || spec.atk)(F, M, u, c);
  const lastHit = Math.max(0, ...[...html.matchAll(/--dl:(\d+)ms;--dd:(\d+)ms/g)].map(m => +m[1] + +m[2]));
  const lastStroke = Math.max(0, ...[...html.matchAll(/class="j2s [^"]*" style="[^"]*?--dl:(\d+)ms;--dd:(\d+)ms/g)].map(m => +m[1] + +m[2]));
  const firstHit = Math.min(...[...html.matchAll(/--dl:(\d+)ms;--dd:(\d+)ms/g)].map(m => +m[1] + +m[2]));
  T.k = spec.speed ? spec.speed(c) : 1; T.seq = !!spec.seq;
  html += drops({ x: F.x, y: F.y, n: 6, spread: u * 1.25, dl: spec.seq ? firstHit / T.k : 80, r0: 1.2, r1: 3.2 }) + drops({ x: F.x, y: F.y, n: 3, spread: u * 0.95, dl: spec.seq ? firstHit / T.k + 20 : 90, ink: 'jb', r0: 1.6, r1: 3.4 });
  if (kind === 'skill') { const at = spec.fin === 'me' ? M : F, d = spec.seq ? lastHit / T.k + 40 : 60; html += spec.fin === 'me' ? enso({ x: at.x, y: at.y, size: u * 1.8, w: u * 0.06, sweep: 350, dl: d, dd: 200, hold: 120, fade: 320, dry: 0.7, ink: 'jb', op: 0.7 }) + drops({ x: at.x, y: at.y, n: 8, spread: u * 1.0, dl: d, ink: i => i % 2 ? 'jb' : '', r0: 1.4, r1: 3 })
    : blot({ x: at.x + rnd(-6, 6), y: at.y + rnd(-6, 6), r: u * 0.3, dl: d, dd: 200, hold: 200, halo: 0.34, s0: 0.2, sat: 7, op: 0.85 }) + stroke({ x: at.x, y: at.y + u * 0.05, len: u * 2.0, w: u * 0.08, rot: rnd(-20, -8), dl: d + 30, dd: 70, tail: 'point', dry: 0.85, dryFrom: 0.1, split: 2, ink: 'jb', hold: 140, fade: 300, op: 0.85 }) + drops({ x: at.x, y: at.y, n: 12, spread: u * 1.5, dl: d + 10, ink: i => i % 3 ? '' : 'jb', r0: 1.8, r1: 5 }); }
  if (c.crit) html += stroke({ x: F.x, y: F.y, len: u * 1.9, w: u * 0.26, rot: rnd(24, 36), ink: 'jb crit', dl: spec.seq ? lastStroke / T.k - 45 : 0, dd: 90, dry: 0.45, split: 3, wet: 0.32 }) + drops({ x: F.x, y: F.y, n: 7, spread: u * 1.0, ink: spec.jb2 ? (i => PAINT3[i % 3] + ' crit') : 'jb crit', dl: spec.seq ? lastStroke / T.k - 20 : 60, r0: 2.4, r1: 5 });
  box.innerHTML = html;
  layer.append(box);
  T.k = 1; T.seq = false;
  if (!c.keep) setTimeout(() => box.remove(), c.ms || 1700);
  return box;
}
