import { rpc, act, esc, icon, guard, $, $$, toast, kstDate } from './core.js';
import { GAMEDATA } from './gamedata.js';
import { openLiveEvent } from './liveevent.js';

const SF = GAMEDATA.snowfest || null;
const dayOf = (now = Date.now()) => kstDate(now).toISOString().slice(0, 10);
export function snowfestOn(now = Date.now()) { if (!SF) return false; const d = dayOf(now); return d >= SF.start && d <= SF.end; }
export const snowfestHere = regionId => !!SF && regionId === SF.region && snowfestOn();
export const snowfestBgm = regionId => snowfestHere(regionId) ? SF.bgm : null;
export const snowfestTile = () => SF ? ['snowfest', 'lantern', SF.tree, `${SF.name} · 하루 한 번 장식 달기`] : null;
export function snowfestBandRow() {
  if (!snowfestOn()) return '';
  return `<a class="raid-band-row hot" href="#" data-snowfest-band>${icon('lantern', 14)}<span><b>${esc(SF.name)}</b> · ${esc(SF.place)} ${esc(SF.tree)}에 장식 달기 · ${esc(SF.end.slice(5).replace('-', '월 '))}일까지</span><small>보기</small></a>`;
}
export function bindSnowfestBand(box) {
  const b = $('[data-snowfest-band]', box);
  if (b) b.onclick = e => { e.preventDefault(); openSnowfest(); };
}
const rewardLine = (v, r) => {
  const got = v.n >= r.n;
  return `<li class="${got ? 'ok' : ''}">${icon(r.kind === 'pet' ? 'heart' : 'route', 14)} <b>${esc(r.name)}</b> · 장식 ${r.n}번${got ? ' · 받음' : ` · ${r.n - v.n}번 더`}</li>`;
};
export function openSnowfest() {
  if (!SF) return null;
  return openLiveEvent({
    title: SF.name, cls: 'snowfest-box', every: 20000, scene: () => SF.scene,
    read: () => rpc('world_snowfest_view'), over: v => !v || v.status === 'done', topic: () => '',
    draw: (ctx, v) => {
      const box = ctx.box;
      if (!v) { box.innerHTML = '<p class="muted">불러오지 못했습니다.</p>'; return; }
      const ru = v.rules || SF;
      let act = '';
      if (v.status === 'soon') act = `<p class="hint">${icon('lantern', 14)} ${esc(ru.start.slice(5).replace('-', '월 '))}일부터 장식을 달 수 있습니다.</p>`;
      else if (v.status === 'done') act = `<p class="hint">${esc(ru.name)}이(가) 끝났습니다.</p>`;
      else if (v.done) act = `<p class="hint ok">${icon('lantern', 14)} 오늘 장식을 달았습니다. 내일 다시 달 수 있습니다.</p>`;
      else if (!v.here) act = `<p class="hint">${icon('pin', 14)} ${esc(ru.place)}에 가면 ${esc(ru.tree)}에 장식을 달 수 있습니다.</p>`;
      else act = `<div class="btn-row"><button class="btn primary" data-snowfest-hang data-here="장식 달기">${icon('lantern', 16)}<span>장식 달기</span></button></div>`;
      box.innerHTML = `<p class="desc"><b>${esc(ru.name)}(${esc(ru.hanja)})</b> · ${esc(ru.place)} ${esc(ru.tree)} · ${esc(ru.start.slice(5).replace('-', '월 '))}일 ~ ${esc(ru.end.slice(5).replace('-', '월 '))}일 · 오늘 장식을 단 이 ${v.count || 0}명</p>
        <p class="muted small">${esc(ru.intro)}</p>
        <ul class="snowfest-rw">${(ru.rewards || []).map(r => rewardLine(v, r)).join('')}</ul>
        <p class="muted small">내가 단 장식 ${v.n}개 · 하루 한 번 (한국 시각 0시에 새로) · 보상은 거래할 수 없습니다.</p>
        ${act}
        <details class="snowfest-lore"><summary>${esc(ru.name)}의 유래</summary>${(ru.lore || []).map(t => `<p>${esc(t)}</p>`).join('')}</details>`;
      $$('[data-snowfest-hang]', box).forEach(b => b.onclick = () => guard(b, async () => {
        const r = await act('world_snowfest_hang');
        (r.got || []).forEach(g => toast(`${g.name}${g.kind === 'pet' ? '이(가) 동무가 되었습니다.' : '이(가) 곁에 머물게 되었습니다.'}`));
        ctx.set(r);
        return null;
      }));
    },
  });
}
