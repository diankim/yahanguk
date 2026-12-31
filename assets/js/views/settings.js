import { ask, store, act, rpc, esc, icon, $, $$, toast, guard, emblem, profileOf, EMBLEMS, EMBLEM_COLORS, loadCharacter, nameOf, segmented, bindSegmented, JOBS } from '../core.js';
import { IDENTITY_NOTE } from '../rules.js';
import { THEMES, themeCard, applyTheme, savedThemeId, readCustom, bindCrop, openProfile, FONT_SIZES, savedFontSize, applyFontSize } from '../settings.js';
import { sound, setEnabled, setVolume, playSfx, SFX_SAMPLES, ALARMS, alarmOn, setAlarm, playAlarm } from '../sound.js';
import { load, panel, foldOpen } from './common.js';
import { patternLayer, patternSwatch, sealMark } from '../cosmetics.js';
import { hue as autoHue, NAME_STYLES } from '../chat.js';
const CHAT_HUES = [0, 18, 36, 50, 85, 130, 160, 185, 205, 225, 255, 280, 305, 330];
import { logout } from '../session.js';
import { wnSoft, setWnSoft, messDust, setMessDust } from '../hud.js';
import { prefMode, savePrefsDevice, savePrefsAccount, loadPrefsAccount } from '../prefs.js';
import { partyOrder, setPartyOrder } from '../partyorder.js';
import { tileOrder, setTileOrder } from '../tileorder.js';
import { PARTY_ORDER, FIELD_TILES, FIELD_TILES_TIP } from '../rules.js';
import { helpLine } from '../tips.js';
import { keysPanelHtml, bindKeysPanel } from '../hotbar.js';
import { setFightWin } from './fightwin.js';
import { FIGHT_WIN } from '../rules.js';

const PREF_NAME = { look: '테마·글자 크기·명단 순서', sound: '소리' };
const prefText = g => prefMode(g) === 'device' ? `이 기기 전용 — 다른 기기에서 ${PREF_NAME[g]}를 바꿔도 여기는 그대로입니다.` : '계정 설정을 따릅니다 — 바꾸면 계정에도 저장되어 다른 기기에서 접속할 때 같아집니다.';
const poRows = () => { const o = partyOrder(); return o.map((j, i) => `<li><b>${i + 1}</b><span>${esc(JOBS[j]?.name || j)}</span><button class="btn small ghost" type="button" data-po-up="${j}" ${i ? '' : 'disabled'} aria-label="위로">${icon('up', 14)}</button><button class="btn small ghost" type="button" data-po-down="${j}" ${i < o.length - 1 ? '' : 'disabled'} aria-label="아래로">${icon('down', 14)}</button></li>`).join(''); };
const tileName = k => (FIELD_TILES.find(t => t[0] === k) || [k, k])[1];
const toRows = () => { const o = tileOrder(); return o.map((k, i) => `<li><button class="btn small ghost" type="button" data-to-up="${k}" ${i ? '' : 'disabled'} aria-label="왼쪽으로">${icon('back', 14)}</button><span><b>${i + 1}</b>${esc(tileName(k))}</span><button class="btn small ghost" type="button" data-to-down="${k}" ${i < o.length - 1 ? '' : 'disabled'} aria-label="오른쪽으로">${icon('chevron', 14)}</button></li>`).join(''); };
const toSum = () => tileOrder().map(tileName).join(' · ');
const poSum = () => partyOrder().slice(0, 4).map(j => JOBS[j]?.name || j).join(' · ') + ' …';
const prefBar = g => `<div class="pref-bar" data-pref-bar="${g}"><p class="muted small" data-pref-st="${g}">${prefText(g)}</p>
  <div class="row-btns"><button class="btn small" type="button" data-pref-dev="${g}">이 기기에 저장</button><button class="btn small" type="button" data-pref-acc="${g}">계정에 저장</button><button class="btn small ghost" type="button" data-pref-load="${g}">계정 설정 불러오기</button></div></div>`;
const SUBS = [['profile', '프로필', 'idcard'], ['theme', '테마', 'palette'], ['sound', '소리', 'volume'], ['notify', '알림', 'bell'], ['account', '계정', 'shield']];
const NOTIFY_GROUPS = [
  ['rescue', '같은 곳의 구조 요청', '같은 지역에서 누가 쓰러졌을 때'],
  ['friend_rescue', '친구 구조', '친구가 다른 곳에서 쓰러졌을 때'],
  ['party', '파티', '초대·파티 원정 제안·돌보기·탈퇴'],
  ['friend', '친구', '친구 신청·수락'],
  ['trade', '거래', '직접 거래 제안·결과'],
  ['raid', '토벌·결전', '합동 토벌 소식·귀허의 주인 초대'],
  ['title', '칭호·꾸미기', '새 칭호·꾸미기를 얻었을 때'],
  ['reward', '보상', '보상 수령·기술 단계 변경'],
  ['bag', '가방', '가방이 가득 차 버린 물품'],
  ['circle', '모임', '모임 초대'],
  ['letter', '서신', '친구가 보낸 서신 · 등불 편지 답등'],
  ['spar', '비무', '비무 신청·결과'],
  ['spar_watch', '비무 관전', '같은 곳에서 벌어진 비무'],
  ['bond', '연리', '정인 신청·선물·안부'],
  ['faction', '세력', '세력 소식'],
  ['housing', '별채', '발걸음·방명록·새 가구·손님이 동무와 놀아 줌'],
  ['meisho', '명소', '채집·채광 숙련으로 캘 수 있는 명소가 열렸을 때'],
  ['project', '사업', '세력 거점 사업·공동 사업이 한 단계를 마쳤을 때'],
];
let el, onClick = null, dirty = false, draft = null, kept = null;

const sndBlock = (k, name, desc, v, sw) => `<div class="snd-block">
  <div class="snd-head"><span><b>${name}</b><small>${desc}</small></span>${sw ? `<label class="snd-on"><input type="checkbox" data-sw="${sw}" ${sound[sw] ? 'checked' : ''}><span>켜기</span></label>` : ''}</div>
  <div class="snd-range"><input type="range" data-vol="${k}" min="0" max="1" step="0.05" value="${v}" aria-label="${name} 음량"><output data-vol-out="${k}">${Math.round(v * 100)}%</output></div></div>`;

export async function render(root, sub) {
  if (!store.character) return;
  el = root;
  const c = store.character, cur = profileOf(c.owner_id, c.profile);
  const custom = readCustom() || { bg: '#101014', accent: '#c8432d', gold: '#d1a65a', r: 10, font: 'sans' };
  draft = { emblem: cur.emblem, color: cur.color, bio: cur.bio, avatar: undefined, theme: savedThemeId(), custom: { ...custom }, title: c.profile?.title || '', frame: c.profile?.frame || '', pattern: c.profile?.pattern || '', seal: c.profile?.seal || '', chatHue: Number.isInteger(c.profile?.chat_hue) ? c.profile.chat_hue : null };
  dirty = false;
  const resumed = kept && kept.owner === c.owner_id;
  if (resumed) { Object.assign(draft, kept.draft); dirty = true; if (draft.theme !== savedThemeId()) applyTheme(draft.theme, false, draft.theme === 'custom' ? draft.custom : undefined); }
  kept = null;
  const [titles, cos, styles] = await Promise.all([load('world_title_snapshot').catch(() => null), load('world_cosmetic_snapshot').catch(() => null), rpc('world_name_styles').catch(() => ({}))]);
  const earned = (titles?.titles || []).filter(t => t.earned);
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('gear', 14)} 이 기기와 캐릭터의 설정</p><h1>게임 설정</h1></div>
      <div class="head-actions"><a class="btn ghost" href="#/patch">${icon('scroll', 16)}<span>패치노트</span></a><button class="btn primary" id="set-save" disabled>${icon('check', 16)}<span>변경 사항 저장</span></button></div></div>
    <div class="set-links"><button class="btn small" id="set-view-profile">${icon('idcard', 14)}<span>프로필 보기</span></button><button class="btn small" id="set-bug">${icon('flag', 14)}<span>제보·소감</span></button><button class="btn small ghost" id="set-logout-top">${icon('logout', 14)}<span>로그아웃</span></button></div>
    ${segmented('set-sub', SUBS, SUBS.some(x => x[0] === sub) ? sub : 'profile')}
    <section id="sec-profile" class="set-sec">
      ${panel('프로필', `<div class="profile-edit">
        <div class="profile-card" id="pf-card"><span id="pf-pattern"></span><div class="pc-emblem" id="pf-preview">${emblem(c.owner_id, c.profile, 72)}</div>
          <div><h3>${esc(c.character_name)}<span id="pf-seal"></span></h3><p>${esc(nameOf(c.job_key))} · ${esc(nameOf(c.faction_key))}</p><p class="muted small">${esc(IDENTITY_NOTE)}</p></div></div>
        <h3 class="sub-h">사진</h3>
        <div class="avatar-edit">
          <div class="crop"><canvas width="240" height="240" id="crop-cv"></canvas></div>
          <div class="crop-tools">
            <label class="btn small"><input type="file" accept="image/*" id="av-file" hidden>${icon('plus', 14)}<span>사진 고르기</span></label>
            <label class="range-row"><span>확대</span><input type="range" id="av-zoom" min="1" max="4" step="0.01" value="1" disabled></label>
            ${c.profile?.avatar ? `<label class="toggle-row"><span><b>사진 지우기</b><small>저장하면 문장으로 돌아갑니다</small></span><input type="checkbox" id="av-clear"></label>` : ''}
            <p class="muted small">끌어서 위치를, 막대로 크기를 맞춥니다. 128×128로 줄여 저장합니다.</p>
          </div>
        </div>
        <h3 class="sub-h">문장</h3><div class="emblem-grid">${Object.entries(EMBLEMS).map(([k, [n]]) => `<button class="em-pick" data-em="${k}" aria-label="${n}">${emblem('x', { emblem: k, color: draft.color }, 40)}<small>${n}</small></button>`).join('')}</div>
        <h3 class="sub-h">색</h3><div class="color-grid">${Object.entries(EMBLEM_COLORS).map(([k, [n, col]]) => `<button class="col-pick" data-col="${k}" style="--c:${col}" aria-label="${n}"><i></i><small>${n}</small></button>`).join('')}</div>
        <h3 class="sub-h">채팅 이름 색</h3>
        <div class="hue-grid">${`<button class="hue-pick auto" data-hue="" aria-label="자동">자동</button>`}${CHAT_HUES.map(h => `<button class="hue-pick" data-hue="${h}" style="--hu:${h}" aria-label="색 ${h}">가</button>`).join('')}</div>
        <div class="hue-grid">${Object.entries(NAME_STYLES).map(([v, [n, how]]) => `<button class="hue-pick ns-${v}" data-hue="${v}" ${styles?.[v] ? '' : `data-locked="${esc(`${n}: ${how} 쓸 수 있습니다.`)}"`} title="${esc(styles?.[v] ? `칭호 보상 이름 색 · ${n}` : `${how} 쓸 수 있습니다`)}">${esc(n)}</button>`).join('')}</div>
        <p class="muted small">위의 특별 이름 색은 칭호·세력 비고·비무회 등으로 엽니다. 흐린 색은 아직 잠긴 것이고, 누르면 여는 조건이 보입니다. 채팅과 조사원 카드의 이름에 보입니다.</p>
        <p class="hue-preview muted" id="hue-preview"></p>
        <label class="field"><span>한 줄 소개 (60자)</span><input id="pf-bio" maxlength="60" value="${esc(draft.bio)}" placeholder="예: 밤길을 걷는 조사원"></label>
        <label class="field"><span>대표 칭호 (채팅과 프로필에 보입니다)</span><select id="pf-title"><option value="">걸지 않음</option>${earned.map(t => `<option value="${esc(t.key)}" ${t.key === draft.title ? 'selected' : ''}>${esc(t.name)}</option>`).join('')}</select></label>
        ${cosmeticsHtml(cos)}
      </div>`, { ico: 'idcard' })}
    </section>
    <section id="sec-theme" class="set-sec">
      ${panel('저장', prefBar('look'), { ico: 'shield' })}
      ${panel('글자 크기', `<p class="muted small">바로 바뀝니다(아래 저장 단추와 상관없음).</p>
        <div class="fz-row" role="radiogroup" aria-label="글자 크기">${FONT_SIZES.map(([k, n, z]) => `<button type="button" class="btn ${savedFontSize() === k ? 'primary' : ''}" data-fz="${k}" role="radio" aria-checked="${savedFontSize() === k}"><span style="font-size:${Math.round(14 * z * 10) / 10}px">가</span><small>${n}</small></button>`).join('')}</div>
        <label class="toggle-row"><span><b>백야를 옅게</b><small>등도의 흰 하늘 덧그림을 옅게, 움직이지 않게 합니다.</small></span><input type="checkbox" data-wn-soft ${wnSoft() ? 'checked' : ''}></label>
        <label class="toggle-row"><span><b>똥을 먼지로</b><small>별채에서 동무가 어지른 자리와 「똥」 장신구를 먼지 뭉치로 그립니다. 치우는 일은 같습니다.</small></span><input type="checkbox" data-mess-dust ${messDust() ? 'checked' : ''}></label>`, { ico: 'scroll' })}
      <details class="panel fold po-fold" data-fold="set-po" ${foldOpen('set-po', false) ? 'open' : ''}><summary class="panel-head"><h2>${icon('users', 16)}싸움 명단 순서 <small class="muted" id="po-sum">${esc(poSum())}</small></h2></summary><div class="panel-body">
        <p class="muted small">토벌·우두머리 싸움의 참가자 명단이 이 직업 순서대로 섭니다. 바로 바뀝니다(아래 저장 단추와 상관없음).</p>
        <ol class="po-list" id="po-list">${poRows()}</ol>
        <div class="row-btns"><button class="btn small ghost" type="button" data-po-reset>기본 순서로</button></div></div></details>
      <details class="panel fold po-fold" data-fold="set-to" ${foldOpen('set-to', false) ? 'open' : ''}><summary class="panel-head"><h2>${icon('search', 16)}현장 행동 칸 순서 <small class="muted" id="to-sum">${esc(toSum())}</small></h2></summary><div class="panel-body">
        <p class="muted small">${esc(FIELD_TILES_TIP)} 바로 바뀝니다(아래 저장 단추와 상관없음).</p>
        <ol class="to-list" id="to-list">${toRows()}</ol>
        <div class="row-btns"><button class="btn small ghost" type="button" data-to-reset>기본 순서로</button></div></div></details>
      <details class="panel fold fwp-fold" data-fold="set-fwp" ${foldOpen('set-fwp', false) ? 'open' : ''}><summary class="panel-head"><h2>${icon('gear', 16)}싸움 화면 배치 <small class="muted">PC 화면 조각 옮기기</small></h2></summary><div class="panel-body" id="fwp-box"><p class="muted small">${esc(FIGHT_WIN.setHelp)}</p><div class="row-btns"><button class="btn small primary" type="button" data-fwp-open>${icon('gear', 13)}<span>${esc(FIGHT_WIN.setOpen)}</span></button><button class="btn small ghost" type="button" data-fwp-reset>${icon('refresh', 13)}<span>${esc(FIGHT_WIN.reset)}</span></button></div><p class="muted small fwp-pc">${esc(FIGHT_WIN.setPc)}</p></div></details>
      <details class="panel fold hk-fold" data-fold="set-hk" ${foldOpen('set-hk', false) ? 'open' : ''}><summary class="panel-head"><h2>${icon('flag', 16)}싸움 단축키 <small class="muted">칸마다 키 지정</small></h2></summary><div class="panel-body" id="hk-box">${keysPanelHtml()}</div></details>
      ${panel('테마', `<p class="muted small">고르면 바로 미리 보입니다. 저장해야 다음 접속에도 남습니다.</p>
        <div class="theme-grid">${THEMES.map(t => themeCard(t, t.id === draft.theme)).join('')}</div>
        <h3 class="sub-h">직접 설정</h3>
        <div class="custom-theme ${draft.theme === 'custom' ? 'on' : ''}">
          <label class="color-row"><span>바탕</span><input type="color" data-cu="bg" value="${custom.bg}"></label>
          <label class="color-row"><span>강조</span><input type="color" data-cu="accent" value="${custom.accent}"></label>
          <label class="color-row"><span>포인트</span><input type="color" data-cu="gold" value="${custom.gold}"></label>
          <label class="range-row"><span>모서리</span><input type="range" data-cu="r" min="0" max="20" step="1" value="${custom.r ?? 10}"></label>
          <label class="field"><span>글꼴</span><select data-cu="font"><option value="sans" ${custom.font === 'sans' ? 'selected' : ''}>고딕</option><option value="serif" ${custom.font === 'serif' ? 'selected' : ''}>명조</option><option value="mixed" ${custom.font === 'mixed' ? 'selected' : ''}>제목만 명조</option></select></label>
          <p class="muted small">바탕이 밝으면 글자가 자동으로 어두워집니다.</p>
        </div>`, { ico: 'palette' })}
    </section>
    <section id="sec-sound" class="set-sec">
      ${panel('소리', `
        ${sndBlock('vol', '전체 음량', '배경음악·환경음·효과음을 한꺼번에 올리고 내립니다', sound.vol ?? 1)}
        ${sndBlock('bgm', '배경음악', '가야금·대금 느낌의 곡조가 영역마다 다르게 흐릅니다', sound.bgm, 'bgmOn')}
        ${sndBlock('amb', '환경음', '날씨와 시간대에 따라 빗소리·바람·풀벌레·새소리가 작게 깔립니다', sound.amb, 'ambOn')}
        ${sndBlock('sfx', '효과음', '이동·전투·거래·제작·보상마다 다른 짧은 소리', sound.sfx, 'sfxOn')}
        <div class="sfx-preview">${SFX_SAMPLES.map(([k, n]) => `<button class="btn small" data-try="${k}">${n}</button>`).join('')}<button class="btn small" type="button" data-try-alarm>알림</button></div>
        <div class="snd-block"><div class="snd-head"><span><b>알림음</b><small>게임 창을 내려 두고 다른 일을 하다가도 알 수 있게 울립니다. 효과음을 꺼도 울리고, 크기는 효과음 음량을 따릅니다. 소리는 위 「알림」 단추로 들어 볼 수 있습니다.</small></span></div>
          <div id="alarm-list">${ALARMS.map(([k, n, d]) => `<label class="toggle-row"><span><b>${n}</b><small>${d}</small></span><input type="checkbox" data-alarm="${k}" ${alarmOn(k) ? 'checked' : ''}></label>`).join('')}</div></div>
        ${prefBar('sound')}
        <p class="muted small">소리 설정은 바로 적용됩니다. 음악은 지금 있는 지역의 악기 소리만 받아 브라우저에서 직접 연주합니다.</p>`, { ico: 'volume' })}
    </section>
    <section id="sec-notify" class="set-sec">
      ${panel('알림', `${helpLine(`끈 알림은 화면 위에 뜨지 않고 알림 창의 「지난 알림」에만 남습니다. 운영 공지·제보 답장·원정 귀환·요화 같은 알림은 끌 수 없습니다. 바꾸면 바로 저장됩니다(어느 기기에서나 같음).`, '알림 설정 안내')}
        <div id="nt-list">${NOTIFY_GROUPS.map(([k, n, d]) => `<label class="toggle-row"><span><b>${n}</b><small>${d}</small></span><input type="checkbox" data-nt="${k}" checked disabled></label>`).join('')}</div>`, { ico: 'bell' })}
    </section>
    <section id="sec-account" class="set-sec">
      ${panel('계정', `<p class="desc">아이디 확인·비밀번호 변경, 로그아웃, 캐릭터 정리는 계정 화면에서 합니다.</p>
        <div class="btn-row"><a class="btn" href="#/account">${icon('idcard', 16)}<span>계정 관리 열기</span></a>
          <button class="btn ghost" id="set-logout">${icon('logout', 16)}<span>로그아웃</span></button></div>`, { ico: 'shield' })}
    </section>`;

  $('#set-logout', el).onclick = $('#set-logout-top', el).onclick = async () => { if (await ask('로그아웃할까요?', { title: '로그아웃', ok: '로그아웃' })) logout(); };
  $('#set-view-profile', el).onclick = () => openProfile();
  $('#set-bug', el).onclick = () => window.dispatchEvent(new CustomEvent('yh-open-bug'));
  const save = $('#set-save', el);
  const touch = () => { dirty = true; save.disabled = false; };
  if (resumed) { save.disabled = false; toast('저장하지 않은 설정을 이어서 고칩니다.', 'info'); }
  let ntLoaded = false;
  const loadNotify = async () => {
    if (ntLoaded) return; ntLoaded = true;
    const boxes = $$('[data-nt]', el);
    try {
      const p = await rpc('world_notify_prefs_get');
      const off = new Set(p?.off || []);
      boxes.forEach(b => { b.checked = !off.has(b.dataset.nt); b.disabled = false; });
    } catch (e) { ntLoaded = false; toast(e.message, 'error'); return; }
    boxes.forEach(b => b.onchange = async () => {
      const off = boxes.filter(x => !x.checked).map(x => x.dataset.nt);
      boxes.forEach(x => x.disabled = true);
      try { await rpc('world_notify_prefs_set', { p_off: off }); toast('알림 설정을 저장했습니다.', 'ok'); }
      catch (e) { b.checked = !b.checked; toast(e.message, 'error'); }
      finally { boxes.forEach(x => x.disabled = false); }
    });
  };
  const showSub = k => { $$('.set-sec', el).forEach(s => s.classList.toggle('on', s.id === `sec-${k}`)); if (k === 'notify') loadNotify(); };
  bindSegmented(el, 'set-sub', k => { history.replaceState(null, '', `#/settings/${k}`); window.dispatchEvent(new Event('yh-subpage')); showSub(k); });
  showSub(SUBS.some(x => x[0] === sub) ? sub : 'profile');

  const cosInfo = b => {
    const kind = b.dataset.cosKind || b.dataset.cosLock, box = $(`[data-cos-info="${kind}"]`, el); if (!box) return;
    if (!b.dataset.cosName) { box.innerHTML = ''; return; }
    box.innerHTML = `<b>${esc(b.dataset.cosName)}</b> · ${b.dataset.cosLock ? '얻는 방법' : '얻은 경로'}: ${esc(b.dataset.cosHint || '-')}`;
  };
  const drawProfile = () => {
    $('#pf-preview', el).innerHTML = emblem(c.owner_id, { ...c.profile, emblem: draft.emblem, color: draft.color, frame: draft.frame || null, avatar: $('#av-clear', el)?.checked ? null : c.profile?.avatar }, 72);
    $('#pf-pattern', el).innerHTML = patternLayer(draft.pattern);
    $('#pf-seal', el).innerHTML = sealMark(draft.seal);
    $$('[data-cos-kind]', el).forEach(b => b.classList.toggle('on', (draft[b.dataset.cosKind] || '') === b.dataset.cosKey));
    $$('.em-pick', el).forEach(b => { b.classList.toggle('on', b.dataset.em === draft.emblem); b.querySelector('.emblem').style.setProperty('--em', EMBLEM_COLORS[draft.color][1]); });
    $$('.col-pick', el).forEach(b => b.classList.toggle('on', b.dataset.col === draft.color));
    $$('.hue-pick', el).forEach(b => b.classList.toggle('on', b.dataset.hue === (draft.chatHue == null ? '' : String(draft.chatHue))));
    const pv = $('#hue-preview', el), sp = NAME_STYLES[draft.chatHue];
    pv.className = `hue-preview muted${sp ? ` ns-${draft.chatHue}` : ''}`; pv.style.setProperty('--hu', sp || draft.chatHue == null ? autoHue(c.owner_id) : draft.chatHue);
    pv.innerHTML = `<b>${esc(c.character_name)}</b> 채팅에 이렇게 보입니다.${draft.chatHue == null ? ' (자동: 이름마다 정해진 색)' : ''} 저장한 뒤 보내는 말부터 바뀝니다.`;
  };
  const fwb = $('#fwp-box', el); if (fwb) {
    const pc = window.matchMedia('(min-width: 1100px) and (hover: hover)').matches, ob = $('[data-fwp-open]', fwb);
    ob.disabled = !pc; $('.fwp-pc', fwb).hidden = pc;
    ob.onclick = () => { location.hash = '#/gw/layout'; };
    $('[data-fwp-reset]', fwb).onclick = () => { setFightWin(null); toast(FIGHT_WIN.resetDone, 'ok'); };
  }
  const hkb = $('#hk-box', el); if (hkb) { const redraw = () => { hkb.innerHTML = keysPanelHtml(); bindKeysPanel(hkb, redraw); }; bindKeysPanel(hkb, redraw); }
  if (onClick) el.removeEventListener('click', onClick);
  el.addEventListener('click', onClick = e => {
    const em = e.target.closest('[data-em]'), col = e.target.closest('[data-col]'), th = e.target.closest('[data-theme-id]'), tr = e.target.closest('[data-try]'), cs = e.target.closest('[data-cos-kind]');
    if (cs && !cs.disabled) { draft[cs.dataset.cosKind] = cs.dataset.cosKey; touch(); drawProfile(); cosInfo(cs); }
    const lk = e.target.closest('[data-cos-lock]'); if (lk) cosInfo(lk);
    const hp = e.target.closest('[data-hue]'); if (hp?.dataset.locked) { toast(hp.dataset.locked, 'info'); return; } if (hp) { draft.chatHue = hp.dataset.hue === '' ? null : Number(hp.dataset.hue); touch(); drawProfile(); }
    if (em) { draft.emblem = em.dataset.em; touch(); drawProfile(); }
    if (col) { draft.color = col.dataset.col; touch(); drawProfile(); }
    if (th) { draft.theme = th.dataset.themeId; applyTheme(draft.theme, false); markTheme(); touch(); }
    if (tr) playSfx(tr.dataset.try);
    const pd = e.target.closest('[data-pref-dev]'), pa = e.target.closest('[data-pref-acc]'), pl = e.target.closest('[data-pref-load]');
    if (pd || pa || pl) { prefAct(pd, pa, pl); return; }
    const tu = e.target.closest('[data-to-up],[data-to-down]'), trs = e.target.closest('[data-to-reset]');
    if (tu || trs) {
      const o = tileOrder();
      if (trs) setTileOrder(null);
      else { const k = tu.dataset.toUp || tu.dataset.toDown, i = o.indexOf(k), j = tu.dataset.toUp ? i - 1 : i + 1; if (j >= 0 && j < o.length) { [o[i], o[j]] = [o[j], o[i]]; setTileOrder(o); } }
      const ls = $('#to-list', el); if (ls) ls.innerHTML = toRows(); const sm = $('#to-sum', el); if (sm) sm.textContent = toSum(); return;
    }
    const pu = e.target.closest('[data-po-up],[data-po-down]'), pr = e.target.closest('[data-po-reset]');
    if (pu || pr) {
      const o = partyOrder();
      if (pr) setPartyOrder(PARTY_ORDER);
      else { const j = pu.dataset.poUp || pu.dataset.poDown, i = o.indexOf(j), k = pu.dataset.poUp ? i - 1 : i + 1; if (k >= 0 && k < o.length) { [o[i], o[k]] = [o[k], o[i]]; setPartyOrder(o); } }
      const ls = $('#po-list', el); if (ls) ls.innerHTML = poRows(); const sm = $('#po-sum', el); if (sm) sm.textContent = poSum(); return;
    }
    const wn = e.target.closest('[data-wn-soft]');
    if (wn) setWnSoft(wn.checked);
    const md = e.target.closest('[data-mess-dust]');
    if (md) setMessDust(md.checked);
    const fz = e.target.closest('[data-fz]');
    if (fz) { applyFontSize(fz.dataset.fz); $$('[data-fz]', el).forEach(x => { const on = x === fz; x.classList.toggle('primary', on); x.setAttribute('aria-checked', String(on)); }); }
  });
  $('#pf-bio', el).oninput = () => { draft.bio = $('#pf-bio', el).value; touch(); };
  $('#pf-title', el).onchange = () => { draft.title = $('#pf-title', el).value; touch(); };
  $('#av-clear', el)?.addEventListener('change', () => { touch(); drawProfile(); });
  const crop = bindCrop(el, () => { draft.avatar = 'pending'; touch(); });
  drawProfile();
  $$('[data-cos-kind].on', el).forEach(cosInfo);
  let cf = null; try { cf = sessionStorage.getItem('yh-cos-focus'); sessionStorage.removeItem('yh-cos-focus'); } catch {}
  const cb = cf && $(`[data-cos-kind][data-cos-key="${CSS.escape(cf)}"]`, el);
  if (cb) { cosInfo(cb); cb.classList.add('focus'); cb.closest('details')?.setAttribute('open', ''); requestAnimationFrame(() => cb.scrollIntoView({ block: 'center', behavior: 'smooth' })); setTimeout(() => cb.classList.remove('focus'), 2600); }

  const markTheme = () => { $$('.theme-card', el).forEach(x => x.classList.toggle('on', x.dataset.themeId === draft.theme)); $('.custom-theme', el).classList.toggle('on', draft.theme === 'custom'); };
  $$('[data-cu]', el).forEach(i => i.oninput = () => {
    const k = i.dataset.cu; draft.custom[k] = k === 'r' ? Number(i.value) : i.value; draft.theme = 'custom';
    applyTheme('custom', false, draft.custom); markTheme(); touch();
  });

  const prefSt = g => { const x = $(`[data-pref-st="${g}"]`, el); if (x) x.textContent = prefText(g); };
  const commitLook = () => { if (draft.theme !== savedThemeId() || draft.theme === 'custom') applyTheme(draft.theme, true, draft.theme === 'custom' ? draft.custom : undefined); };
  const prefAct = (pd, pa, pl) => {
    const b = pd || pa || pl, g = b.dataset.prefDev || b.dataset.prefAcc || b.dataset.prefLoad;
    if (pd) { savePrefsDevice(g); if (g === 'look') commitLook(); prefSt(g); toast(`${PREF_NAME[g]}를 이 기기에만 저장했습니다.`, 'ok'); return; }
    if (pa) return guard(b, async () => { if (g === 'look') commitLook(); await savePrefsAccount(g); prefSt(g); return { content: `${PREF_NAME[g]}를 계정에 저장했습니다.` }; });
    return guard(b, async () => {
      if (!(await loadPrefsAccount(g))) return { content: `계정에 저장된 ${PREF_NAME[g]}가 없습니다.` };
      if (g === 'look') { const tl = $('#to-list', el); if (tl) tl.innerHTML = toRows(); const ts = $('#to-sum', el); if (ts) ts.textContent = toSum(); const ls = $('#po-list', el); if (ls) ls.innerHTML = poRows(); const sm = $('#po-sum', el); if (sm) sm.textContent = poSum(); draft.theme = savedThemeId(); Object.assign(draft.custom, readCustom()); markTheme(); $$('[data-fz]', el).forEach(x => { const on = x.dataset.fz === savedFontSize(); x.classList.toggle('primary', on); x.setAttribute('aria-checked', String(on)); }); }
      else { $$('[data-vol]', el).forEach(i => { const v = sound[i.dataset.vol]; if (v != null) { i.value = v; const o = $(`[data-vol-out="${i.dataset.vol}"]`, el); if (o) o.textContent = `${Math.round(v * 100)}%`; } }); $$('[data-sw]', el).forEach(i => { i.checked = !!sound[i.dataset.sw]; }); $$('[data-alarm]', el).forEach(i => { i.checked = alarmOn(i.dataset.alarm); }); }
      return { content: `계정의 ${PREF_NAME[g]}를 불러왔습니다.` };
    });
  };
  $$('[data-sw]', el).forEach(i => i.onchange = () => setEnabled(i.dataset.sw, i.checked));
  $$('[data-alarm]', el).forEach(i => i.onchange = () => setAlarm(i.dataset.alarm, i.checked));
  $('[data-try-alarm]', el)?.addEventListener('click', () => playAlarm(null));
  $$('[data-vol]', el).forEach(i => i.oninput = () => { setVolume(i.dataset.vol, Number(i.value)); const o = $(`[data-vol-out="${i.dataset.vol}"]`, el); if (o) o.textContent = `${Math.round(i.value * 100)}%`; if (i.dataset.vol === 'sfx') playSfx('tap'); });

  save.onclick = () => guard(save, async () => {
    const tasks = [];
    const p = profileOf(c.owner_id, c.profile);
    if (draft.emblem !== p.emblem || draft.color !== p.color || draft.bio !== p.bio) tasks.push(act('world_set_profile_v2', { p_emblem: draft.emblem, p_color: draft.color, p_bio: draft.bio }));
    if (crop.has() && draft.avatar === 'pending') tasks.push(act('world_set_avatar', { p_image: crop.dataUrl() }));
    else if ($('#av-clear', el)?.checked) tasks.push(act('world_set_avatar', { p_image: null }));
    if (draft.chatHue !== (Number.isInteger(c.profile?.chat_hue) ? c.profile.chat_hue : null)) tasks.push(NAME_STYLES[draft.chatHue] ? act('world_set_name_style', { p_style: draft.chatHue }) : act('world_set_chat_hue', { p_hue: draft.chatHue }));
    if (draft.title !== (c.profile?.title || '')) tasks.push(act('world_title_set_display', { p_title_key: draft.title || null }));
    for (const k of ['frame', 'pattern', 'seal']) if ((draft[k] || '') !== (c.profile?.[k] || '')) tasks.push(act('world_cosmetic_equip', { p_kind: k, p_key: draft[k] || null }));
    for (const t of tasks) await t;
    applyTheme(draft.theme, true, draft.theme === 'custom' ? draft.custom : undefined);
    await loadCharacter();
    dirty = false; save.disabled = true;
    return { content: '설정을 저장했습니다.' };
  });
}
const KINDS = [['frame', '테두리'], ['pattern', '바탕 무늬'], ['seal', '낙관']];
const TIER = { common: '', rare: '희귀', legend: '전설', legacy: '흔적' };
function cosmeticsHtml(cos) {
  if (!cos) return `<h3 class="sub-h">꾸미기</h3><p class="muted small">꾸미기 목록을 불러오지 못했습니다.</p>`;
  const sample = (kind, key) => kind === 'frame' ? emblem(store.character.owner_id, { ...store.character.profile, frame: key || null }, 60)
    : kind === 'pattern' ? (key ? patternSwatch(key) : '<span class="pt-swatch"></span>') : (key ? sealMark(key) : '<span class="seal-mark none">없음</span>');
  return `<h3 class="sub-h">꾸미기</h3><p class="muted small">칭호·사건·탐사·제작·채집·낚시·교류·거래 등 여러 활동으로 얻습니다. 고른 뒤 저장해야 다른 조사원에게 보입니다(채팅에는 보이지 않습니다).</p>
    ${KINDS.map(([kind, label]) => {
      const list = (cos.items || []).filter(i => i.kind === kind), got = list.filter(i => i.owned).length;
      return `<h4 class="cos-h">${label} <small class="muted">${got}/${list.length}</small></h4><div class="cos-grid">
        <button type="button" class="cos-pick" data-cos-kind="${kind}" data-cos-key="">${sample(kind, '')}<b>없음</b></button>
        ${list.map(i => i.owned ? `<button type="button" class="cos-pick t-${i.tier}" data-cos-kind="${kind}" data-cos-key="${esc(i.key)}" data-cos-name="${esc(i.name)}" data-cos-hint="${esc(i.hint)}" title="${esc(i.hint)}">${sample(kind, i.key)}<b>${esc(i.name)}</b>${TIER[i.tier] ? `<small>${TIER[i.tier]}</small>` : ''}</button>`
          : `<button type="button" class="cos-pick locked" aria-disabled="true" data-cos-lock="${kind}" data-cos-name="${esc(i.name)}" data-cos-hint="${esc(i.hint)}" title="${esc(i.hint)}">${i.key ? sample(kind, i.key) : '<span class="cos-q">?</span>'}<b>${esc(i.name)}</b><small>${esc(i.hint)}</small></button>`).join('')}</div>
        <p class="cos-info" data-cos-info="${kind}" aria-live="polite"></p>`;
    }).join('')}`;
}
export function destroy() {
  if (onClick && el) el.removeEventListener('click', onClick);
  onClick = null;
  if (dirty && draft) {
    kept = { owner: store.character?.owner_id, draft: { emblem: draft.emblem, color: draft.color, bio: draft.bio, title: draft.title, frame: draft.frame, pattern: draft.pattern, seal: draft.seal, theme: draft.theme, custom: { ...draft.custom } } };
    applyTheme(savedThemeId(), false);
    toast('아직 저장하지 않았습니다. 설정으로 돌아오면 이어서 고칠 수 있습니다.', 'info');
  }
  dirty = false;
}
