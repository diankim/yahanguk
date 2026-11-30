import { rpc, act, ask, esc, icon, guard, openLayer, fmt } from './core.js';

const when = t => t ? new Date(t).toLocaleString('ko-KR', { timeZone: 'Asia/Seoul', month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit' }) : '';
const hoursName = h => h % 24 ? `${h}시간` : `${h / 24}일`;

export async function openSanction(id, name) {
  const body = document.createElement('div');
  const lay = openLayer({ title: `운영진 제재 · ${name}`, body });
  const draw = async () => {
    body.innerHTML = '<p class="muted small">불러오는 중…</p>';
    let s;
    try { s = await rpc('world_sanction_list', { p_target: id }); } catch (e) { body.innerHTML = `<p class="hint warn">${esc(e.message)}</p>`; return; }
    const R = s.rules || {}, N = R.names || {};
    body.innerHTML = `<form class="sc-form" id="sc-form">
        <div class="field"><span>종류</span><div class="btn-row sc-kinds">${(R.order || Object.keys(N)).map((k, i) => `<label class="chip sc-k"><input type="radio" name="kind" value="${esc(k)}" ${i === 0 ? 'checked' : ''}><span>${esc(N[k] || k)}</span></label>`).join('')}</div></div>
        <label class="field sc-hours"><span>기간</span><select name="hours">${(R.hours || []).map(h => `<option value="${h}">${esc(hoursName(h))}</option>`).join('')}</select></label>
        <label class="field"><span>까닭 (대상에게 그대로 보입니다)</span><textarea name="reason" rows="2" maxlength="${R.reason_max || 200}" required placeholder="예: 전체 채팅 도배"></textarea></label>
        <button class="btn primary" type="submit">${icon('flag', 16)}<span>제재 걸기</span></button>
      </form>
      <h3 class="sub-h">지난 제재 ${(s.list || []).length}</h3>
      ${(s.list || []).length ? `<ul class="spot-list">${s.list.map(x => `<li><div><b>${esc(N[x.kind] || x.kind)}</b><span class="sc-state">${x.active ? '<span class="chip bad">걸려 있음</span>' : x.lifted_at ? '<span class="chip">풀림</span>' : '<span class="chip">끝남</span>'}</span>
          <small>${esc(when(x.at))}${x.until ? ` → ${esc(when(x.until))}` : ''} · ${esc(x.by || '운영진')}</small><small class="muted">${esc(x.reason)}</small></div>
          ${x.active && x.kind !== 'warn' ? `<button class="btn small" data-lift="${x.id}">풀기</button>` : ''}</li>`).join('')}</ul>` : '<p class="muted small">제재 기록이 없습니다.</p>'}
      <p class="muted small">기간 정지·영구 정지는 곧바로 로그아웃시키고 로그인을 막습니다. 버그로 얻은 것은 따로 거둬들입니다.</p>`;
    const form = body.querySelector('#sc-form'), hrs = body.querySelector('.sc-hours');
    const sync = () => { const k = form.kind.value; hrs.hidden = !(k === 'mute' || k === 'suspend'); };
    form.querySelectorAll('[name=kind]').forEach(r => r.onchange = sync); sync();
    form.onsubmit = async e => {
      e.preventDefault();
      const k = form.kind.value, reason = form.reason.value.trim(), h = Number(form.hours.value);
      if (!reason) return;
      const what = `${N[k]}${k === 'mute' || k === 'suspend' ? ` ${hoursName(h)}` : ''}`;
      if (!(await ask(`${name}님에게 「${what}」을(를) 걸까요?\n까닭: ${reason}`, { title: '제재 걸기', ok: '걸기', danger: k !== 'warn' }))) return;
      await guard(form.querySelector('button[type=submit]'), () => act('world_sanction_apply', { p_target: id, p_kind: k, p_hours: k === 'mute' || k === 'suspend' ? h : null, p_reason: reason }));
      draw();
    };
    body.querySelectorAll('[data-lift]').forEach(b => b.onclick = async () => {
      if (!(await ask('이 제재를 풀까요?', { title: '제재 풀기', ok: '풀기' }))) return;
      await guard(b, () => act('world_sanction_lift', { p_id: Number(b.dataset.lift) }));
      draw();
    });
  };
  draw();
  return lay;
}
