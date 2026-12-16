import { esc, $, $$, openLayer, store } from './core.js';
import { bgroup, bclear } from './rtb.js';
import { sceneHtml, mountScene } from './scene.js';

export const eventLogHtml = (v, empty) => [...(v?.script || []), ...(v?.lines || [])].sort((a, b) => new Date(a.at) - new Date(b.at))
  .map(x => `<li class="k-${esc(x.k)}"><span>${esc(x.t)}</span></li>`).join('') || empty;

export async function openLiveEvent({ title, cls = '', scene, read, every, over, draw, topic }) {
  const l = openLayer({ title, body: `${sceneHtml()}<div class="wed-box ${cls}"><p class="muted">불러오는 중…</p></div>` });
  const box = $('.wed-box', l), sbox = $('.scene-box', l);
  const ctx = { box, v: null, skew: 0, scene: null, t: null, cd: null };
  ctx.now = () => Date.now() + ctx.skew;
  let rt = '', live = false, last = 0, pend = null, edge = null;
  const alive = () => {
    if (box.isConnected) return true;
    clearInterval(ctx.t); clearInterval(ctx.cd); clearTimeout(pend); clearTimeout(edge); ctx.scene?.stop(); if (rt) bclear('live-ev');
    return false;
  };
  const redraw = () => {
    if (!alive()) return;
    const v = ctx.v;
    if (v) { if (!ctx.scene) ctx.scene = mountScene(sbox, scene(v)); sbox.hidden = false; ctx.scene.update(v.folks); }
    else sbox.hidden = true;
    draw(ctx, v);
  };
  ctx.set = v => { ctx.v = v; if (v?.now) ctx.skew = new Date(v.now) - Date.now(); redraw(); };
  ctx.wait = (readyAt, slot, btns) => {
    clearInterval(ctx.cd);
    if (!(readyAt > ctx.now())) return;
    const paint = () => {
      if (!alive()) return;
      const left = Math.ceil((readyAt - ctx.now()) / 1000), s = $(slot, box);
      if (s) s.textContent = left > 0 ? ` · ${left}초 뒤 다시` : '';
      if (left <= 0) { clearInterval(ctx.cd); $$(btns, box).forEach(b => { if (!b.dataset.cap) b.disabled = false; }); }
    };
    paint(); ctx.cd = setInterval(paint, 500);
  };
  const soon = () => { if (pend) return; const w = Math.max(250, last + every - Date.now()); pend = setTimeout(() => { pend = null; if (alive() && !document.hidden) pull(); }, w); };
  const watch = () => {
    const tp = topic && ctx.v && !over(ctx.v) ? topic(ctx.v) : '';
    if (tp === rt) return;
    rt = tp; live = false;
    if (!tp) { bclear('live-ev'); return; }
    bgroup('live-ev', [tp], 'change', p => { if (!p?.who || p.who !== store.character?.owner_id) soon(); }, ok => { const was = live; live = ok; if (ok && !was) soon(); });
  };
  const edges = () => {
    clearTimeout(edge);
    const at = [ctx.v?.starts_at, ctx.v?.ends_at].map(x => x ? new Date(x).getTime() - ctx.skew : 0).filter(x => x > Date.now()).sort((a, b) => a - b)[0];
    if (at && at - Date.now() < 864e5) edge = setTimeout(() => { if (alive()) pull(); }, at - Date.now() + 800);
  };
  const pull = async () => {
    last = Date.now();
    try { ctx.set(await read()); if (over(ctx.v)) { clearInterval(ctx.t); bclear('live-ev'); rt = ''; } else { watch(); edges(); } }
    catch (e) { if (alive()) box.innerHTML = `<p class="bad">${esc(e.message)}</p>`; clearInterval(ctx.t); }
  };
  ctx.pull = pull;
  await pull();
  if (!over(ctx.v)) ctx.t = setInterval(() => { if (alive() && !document.hidden && (!live || Date.now() - last > 60000)) pull(); }, every);
  return ctx;
}
