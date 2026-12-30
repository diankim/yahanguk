import { store, on, emit, rpc, esc, icon, fmt, effectText, effectGood, ENV_ICON, openModal, openLayer } from './core.js';
import { hit } from './changes.js';
import { WHITE_NIGHT, forecastOf } from './rules.js';

let timer = null, loading = null;

export function loadEnv() {
  if (loading) return loading;
  loading = rpc('world_environment_snapshot').then(e => {
    store.env = e;
    emit('env', e);
    schedule(e);
    return e;
  }).catch(err => { console.warn('날씨 정보를 받지 못했습니다', err); return null; }).finally(() => { loading = null; });
  return loading;
}
function schedule(e) {
  clearTimeout(timer);
  const next = Math.min(...[e?.phase?.ends_at, e?.weather?.ends_at].filter(Boolean).map(t => new Date(t).getTime()));
  if (!Number.isFinite(next)) return;
  timer = setTimeout(loadEnv, Math.max(5000, next - Date.now() + 3000));
}
function sameLand(loc) {
  const t = store.env?.territory_id, regs = store.snaps?.['world_map_snapshotnull']?.regions;
  if (!t || !loc || !Array.isArray(regs)) return false;
  const r = regs.find(x => x.region_name === loc || x.region_id === loc);
  return !!r?.territory_id && r.territory_id === t;
}
export function mountEnv() {
  loadEnv();
  window.addEventListener('yahang:arrived', e => { if (!sameLand(e?.detail?.location)) loadEnv(); });
  on('changed', ({ name }) => { if (hit('env', name)) setTimeout(loadEnv, 400); });
}

export function envChip(e = store.env, { compact = false } = {}) {
  if (!e?.phase || !e?.weather) return '';
  const wn = !!store.hud?.domain?.white_night;
  return `<button class="env-chip w-${esc(e.weather.key)} p-${esc(e.phase.key)}" data-env-open title="${esc(wn ? WHITE_NIGHT.phaseTip : '날씨와 시간대 효과 보기')}">
    ${icon(ENV_ICON[e.phase.key] || 'moon', 14)}<span>${esc(wn ? WHITE_NIGHT.phase(e.phase.name) : e.phase.name)}</span>${icon(ENV_ICON[e.weather.key] || 'cloud', 14)}<span>${esc(e.weather.name)}</span>
    ${compact ? '' : `<small data-env-left="${new Date(e.weather.ends_at).getTime()}">${fmt.remain(new Date(e.weather.ends_at) - Date.now())}</small>`}</button>`;
}
function fxList(effects) {
  return `<ul class="fx-list">${Object.entries(effects || {}).map(([k, v]) => `<li class="${effectGood(k, v) ? 'good' : 'bad'}">${esc(effectText({ [k]: v })[0] || '')}</li>`).join('')}</ul>`;
}
export function openEnv(e = store.env) {
  if (!e) return;
  const left = t => fmt.remain(new Date(t) - Date.now());
  openModal({ title: '날씨와 시간대', body: `<div class="env-detail">
    <section><h3>${icon(ENV_ICON[e.phase.key], 16)} ${esc(e.phase.name)} <small>${left(e.phase.ends_at)} 뒤 바뀜</small></h3><p>${esc(e.phase.description)}</p>${fxList(e.phase.effects)}</section>
    <section><h3>${icon(ENV_ICON[e.weather.key], 16)} ${esc(e.weather.name)} <small>${left(e.weather.ends_at)} 뒤 ${esc((e.next_weather?.name || '') + '(으)로')}</small></h3><p>${esc(e.weather.description)}</p>${fxList(e.weather.effects)}</section>
    ${e.forecast?.length ? `<button class="btn block" data-forecast>${icon('cloud', 15)}<span>${esc(forecastOf(e.forecast_realm).open)}</span></button>` : ''}
    <p class="muted small">시간대는 한국 시각으로 6시간마다(해돋이 6시·한낮 12시·땅거미 18시·삼경 0시), 날씨는 12시간마다(0시·12시) 바뀝니다. 날씨는 영역마다 다르며, 효과는 탐색·채집·제작·이동·회복·전투에 모두 적용됩니다.</p>
  </div>` });
}
export function openForecast(e = store.env) {
  const list = e?.forecast || []; if (!list.length) return;
  const FORECAST = forecastOf(e.forecast_realm);
  const nm = k => (e.catalog || []).find(x => x.key === k)?.name || k;
  const cell = k => `<span class="fc-w w-${esc(k)}">${icon(ENV_ICON[k] || 'cloud', 15)}<b>${esc(nm(k))}</b></span>`;
  const warn = ['blood', 'snow', 'rain', 'fog'].map(k => list.find(t => t.next === k && t.now !== k)).find(Boolean);
  const say = warn ? FORECAST.warn[warn.next].replace('{t}', warn.name) : FORECAST.calm;
  const left = fmt.remain(new Date(e.weather?.ends_at) - Date.now());
  openLayer({ title: FORECAST.who, body: `<div class="fc">
    <p class="fc-scene">${esc(FORECAST.scene)}</p>
    <p class="fc-say"><b>${esc(FORECAST.who)}</b> ${esc(FORECAST.hello[e.phase?.key] || FORECAST.hello.day)}</p>
    <div class="fc-scroll"><table class="fc-table"><tr><th>영역</th><th>지금</th><th>다음 · ${esc(left)} 뒤</th></tr>
      ${list.map(t => `<tr class="${t.mine ? 'mine' : ''}"><td>${esc(t.name)}${t.mine ? ' <small>여기</small>' : ''}</td><td>${cell(t.now)}</td><td>${cell(t.next)}</td></tr>`).join('')}</table></div>
    <p class="fc-say"><b>${esc(FORECAST.who)}</b> ${esc(say)}</p>
    <p class="muted small">${esc(FORECAST.bye)}</p>
  </div>` });
}
document.addEventListener('click', ev => { if (ev.target.closest('[data-env-open]')) openEnv(); else if (ev.target.closest('[data-forecast]')) openForecast(); });
setInterval(() => document.querySelectorAll('[data-env-left]').forEach(x => { x.textContent = fmt.remain(Number(x.dataset.envLeft) - Date.now()); }), 30000);
