import { ID_RULE, idToEmail, selfReload } from './config.js';
import { IDENTITY_NOTE } from './rules.js';
import { loadStaff, db, store, on, emit, loadCharacter, rpc, JOBS, JOB_ORDER, FACTIONS, esc, h, $, $$, icon, toast, friendlyError, guard, forgetEquipped } from './core.js';
import { JOB_LORE, AFFIL_LORE, AFFIL_VS_FACTION, jobLoreHtml, affilLoreHtml, primerHtml } from './lore.js';
import { PETS, petImage } from './housing/petsprite.js';
import { FIRST_PETS, petGroupOf, petGroupLine } from './petpick.js';
import { mountHud } from './hud.js';
import { mountChat } from './chat.js';
import { mountWhisper, mountWhisperPage } from './whisper.js';
import { mountGrowth } from './growth.js';
import { mountVersionCheck } from './version.js';
import { mountBug } from './bug.js';
import { applySavedTheme, initSound, mountNotifications } from './settings.js';
import { mountEnv } from './env.js';
import { installColorPicker } from './colorpick.js';
installColorPicker();
document.addEventListener('keydown', e => {
  if (!(e.ctrlKey || e.metaKey) || e.shiftKey || e.altKey || e.key.toLowerCase() !== 'z') return;
  if (e.target.closest?.('input, textarea, select, [contenteditable]') || document.querySelector('.ask-layer')) return;
  const top = [...document.querySelectorAll('.modal-backdrop')].pop();
  const btn = top?.querySelector('[data-undo]');
  if (!btn || btn.disabled) return;
  e.preventDefault(); btn.click();
});
import { maybeStartTutorial, markPending } from './tutorial.js';
import { mountTravelBanner } from './banner.js';
import { mountCards } from './views/card.js';
import { mountTitleDot } from './titledot.js';
import { claimSession, expectLogin, loginFailed, mountSessionGuard, stopSessionGuard, takeKickNote, logout } from './session.js';
import * as home from './views/home.js';
import * as map from './views/map.js';
import * as character from './views/character.js';
import * as bag from './views/bag.js';
import * as journal from './views/journal.js';
import * as party from './views/party.js';
import * as guide from './views/guide.js';
import * as account from './views/account.js';
import * as settingsPage from './views/settings.js';
import * as patchPage from './views/patch.js';
import * as raidPage from './views/raid.js';
import * as gwPage from './views/gw.js';
import * as pfightPage from './views/pfight.js';
import * as bijangPage from './views/bijang.js';
import * as wellPage from './views/well.js';
import * as tourneyPage from './views/tourney.js';
import * as housePage from './views/housing.js';
import * as gardenPage from './views/garden.js';
import * as portPage from './views/port.js';
import * as beastPage from './views/beast.js';
import * as villagePage from './views/village.js';
import { preloadNames, hasNameCache, ensureCatalog } from './views/common.js';
import { helpLine } from './tips.js';

mountCards();

applySavedTheme();
initSound();

const app = $('#app');
const VIEWS = {
  home: { mod: home, label: '현장', icon: 'home' },
  map: { mod: map, label: '지도', icon: 'map' },
  char: { mod: character, label: '캐릭터', icon: 'user' },
  bag: { mod: bag, label: '가방', icon: 'bag' },
  log: { mod: journal, label: '일지', icon: 'scroll' },
};
const PAGES = { party: { mod: party, label: '동료' }, guide: { mod: guide, label: '도움말' }, account: { mod: account, label: '계정' }, settings: { mod: settingsPage, label: '설정' }, patch: { mod: patchPage, label: '패치노트' }, raid: { mod: raidPage, label: '토벌' }, gw: { mod: gwPage, label: '귀허의 주인' }, pfight: { mod: pfightPage, label: '파티 토벌' }, bijang: { mod: bijangPage, label: '비장고' }, tourney: { mod: tourneyPage, label: '비무 방' }, house: { mod: housePage, label: '별채' }, garden: { mod: gardenPage, label: '뒤뜰 밭' }, port: { mod: portPage, label: '항구' }, beast: { mod: beastPage, label: '등 위 쉼터' }, well: { mod: wellPage, label: '깊은 우물' }, village: { mod: villagePage, label: '마을 되살리기' } };

const REOPEN_AT = Date.parse('2026-11-02T00:00:00+09:00');
let routedFor = null, routing = null;
function route(session) {
  const uid = session?.user?.id || null;
  if (uid && routing?.uid === uid) return routing.p;
  const p = routeOnce(session).finally(() => { if (routing?.p === p) routing = null; });
  routing = uid ? { uid, p } : null;
  return p;
}
async function routeOnce(session) {
  const uid = session?.user?.id || null;
  if (uid && routedFor === uid && $('.shell')) return;
  store.user = session?.user || null;
  if (!store.user) { routedFor = null; return renderAuth('login', takeKickNote()); }
  loginMusicOff();
  mountSessionGuard();
  try {
    const c = await loadCharacter();
    routedFor = uid;
    if (!c) return renderCreate();
    if (c.is_dead) return renderDeath(c);
    if (POP) return renderPop(POP);
    renderGame();
  } catch (e) {
    renderError(friendlyError(e));
  }
}
db.auth.onAuthStateChange((evt, session) => {
  if (evt === 'SIGNED_OUT') {
    const wasIn = !!routedFor;
    stopSessionGuard(); routedFor = null; store.user = null; store.character = null;
    if (wasIn) { try { if (!sessionStorage.getItem('yh-kick-note')) sessionStorage.setItem('yh-kick-note', '로그인이 풀려 로그아웃되었습니다. 다시 로그인해 주세요.'); } catch {} location.replace(location.pathname + '#/home'); return selfReload('signout'); }
    return renderAuth('login', takeKickNote());
  }
  if (evt === 'SIGNED_IN' || evt === 'INITIAL_SESSION') route(session);
});

function renderError(msg) {
  app.replaceChildren(h(`<div class="center-screen"><div class="card narrow"><h1>연결 오류</h1><p class="muted">${esc(msg)}</p><button class="btn primary" id="retry">다시 시도</button></div></div>`));
  $('#retry').onclick = () => selfReload('retry');
}

const TIPS = [
  '탐색력은 15분에 1씩 찹니다. 바닥나면 원정을 보내 두면 시간을 버리지 않습니다.',
  '원정은 2시간 이상 끝까지 다녀오면 경험치·전·숙련 경험이 더 붙고, 비경을 찾기도 합니다.',
  '안전지대에 서 있기만 해도 체력·정신이 천천히 찹니다(10분마다 체력 +12·정신 +6). 다쳤다면 마을에서 잠시 숨을 고르세요.',
  '같은 지역으로 원정 간 파티원은 함께 싸우고, 귀환 때 경험치가 더 붙습니다.',
  '장착한 장비는 가방 칸을 차지하지 않습니다.',
  '물품을 잠그면 팔기·버리기·거래가 막혀 실수로 내놓지 않습니다.',
  '창고는 어느 안전지대에서 열어도 같은 창고입니다. 안전지대에서 제작하면 창고의 재료도 씁니다.',
  '요괴를 한 번 쓰러뜨리면 도감에 상성과 수법 대처법이 적힙니다.',
  '방어는 어느 수법이든 피해를 줄입니다. 모으는 턴에 크게 몰아치면 끊기도 합니다.',
  '내 레벨보다 높은 요괴는 더 아프게, 낮은 요괴는 덜 아프게 칩니다(레벨마다 3%, 최대 30%).',
  '침식이 30·55·80을 넘으면 불이익이 커집니다. 정화 부적·마음 다잡기로 미리 낮추세요.',
  '침식이 80을 넘으면 드물게 요화가 시작됩니다. 귀령초나 안전지대 봉인으로 풉니다.',
  '본부 구조대는 한국 시각 하루 첫 구조가 반값입니다.',
  '쓰러진 동료가 있으면 같은 곳에 가서 구조할 수 있습니다. 의무관은 회복품 효과가 더 큽니다.',
  '노정패는 토벌·탐색·채집·이야기·의뢰로 얻고, 탈것 운임·원정 운임·탈것 단련에 씁니다.',
  '이동은 출발 60초 안에만 위약금 없이 취소할 수 있습니다.',
  '상점 품목과 값은 하루 세 번(07·15·23시) 바뀝니다.',
  '상점에 되파는 수익은 24시간 한도가 있습니다. 내 한도와 남은 몫은 팔기 칸에 보입니다.',
  '희귀 재료 일부는 거래소에서만 팔 수 있습니다(직접 거래·선물 불가).',
  '무기 강화는 +3까지 반드시 붙고, 그 뒤로는 확률입니다. 실패해도 단계는 그대로입니다.',
  '부서진 장비는 효과가 없습니다. 내구도 4분의 1 아래면 성능이 20% 떨어집니다.',
  '같은 계열의 높은 단계 도구를 장착하면 낮은 단계 도구가 필요한 제작법도 만듭니다.',
  '제작법에 적힌 장소에서 만들면 품질이 더 좋습니다.',
  '칭호는 세 개까지 장착해 효과를 받습니다. 칭호 묶음으로 한 번에 바꿔 낄 수 있습니다.',
  '기술은 3·8·13·18·24·30·36·43·50단계에서 새로 익힙니다. 24·43단계는 둘 가운데 하나를 고릅니다.',
  '자율 활동은 접속하지 않는 동안에도 쌓입니다. 도중에 그만두면 지난 시간만큼만 받습니다.',
  '세력 의뢰판은 하루 세 가지가 바뀝니다. 공훈은 세력 비고에서만 씁니다.',
  '보조 퀘스트는 일지에서 포기하고 처음부터 다시 받을 수 있습니다.',
  '설정 › 알림에서 끄고 싶은 알림을 고를 수 있습니다. 끈 알림은 지난 알림에만 남습니다.',
  '버그·밸런스·제안은 도움말이나 설정의 「제보·소감」으로 바로 보낼 수 있습니다.',
];
let stopLoginMusic = null;
function loginMusicOn() {
  if (stopLoginMusic || Date.now() < REOPEN_AT) return;
  stopLoginMusic = () => {};
  import('./cutscene.js').then(m => { if (stopLoginMusic && !store.user) stopLoginMusic = m.loginMusic(); else stopLoginMusic = null; }).catch(() => { stopLoginMusic = null; });
}
function loginMusicOff() { const f = stopLoginMusic; stopLoginMusic = null; f?.(); }
function renderAuth(mode = 'login', notice = '') {
  window.dispatchEvent(new Event('yh-booted'));
  loginMusicOn();
  document.title = '야행국 · 입국';
  app.replaceChildren(h(`
  <div class="auth-screen auth-wait">
    <div class="auth-hero">
      <div class="seal seal-lg">夜</div>
      <h1>야행국</h1>
      <p>밤의 도시를 조사하는 비밀 관청. 공용 세계에서 다른 조사원과 함께 탐사·전투·채집·제작·사건 조사를 이어갑니다.</p>
    </div>
    <form class="card auth-card" id="auth-form" novalidate>
      <div class="segmented" style="--n:2" role="tablist">
        <button type="button" data-mode="login" class="${mode === 'login' ? 'on' : ''}">로그인</button>
        <button type="button" data-mode="signup" class="${mode === 'signup' ? 'on' : ''}">회원가입</button>
      </div>
      <label class="field"><span>아이디</span><input name="uid" type="text" autocomplete="username" autocapitalize="none" spellcheck="false" inputmode="latin" required maxlength="40" placeholder="영문 소문자·숫자 4~16자"></label>
      <label class="field"><span>비밀번호</span><input name="password" type="password" autocomplete="${mode === 'login' ? 'current-password' : 'new-password'}" required minlength="6" placeholder="6자 이상"></label>
      ${mode === 'signup' ? `<label class="field"><span>비밀번호 확인</span><input name="password2" type="password" autocomplete="new-password" required minlength="6"></label>
      <label class="field"><span>초대권 번호</span><input name="invite" type="text" autocomplete="off" autocapitalize="characters" spellcheck="false" maxlength="12" placeholder="영문 대문자·숫자 8자"></label>
      <label class="check auth-agree"><input type="checkbox" name="agree"><span>만 14세 이상이며, <a href="policy.html#rules" target="_blank" rel="noopener">운영정책</a>과 <a href="policy.html#privacy" target="_blank" rel="noopener">개인정보 처리방침</a>을 읽고 동의합니다.</span></label>` : ''}
      <p class="form-msg ${notice ? 'show' : ''}" id="auth-msg">${esc(notice)}</p>
      <button class="btn primary block" type="submit">${mode === 'login' ? '로그인' : '계정 만들기'}</button>
      <p class="fine">${mode === 'login' ? '처음이라면 회원가입 후 캐릭터를 만들어 입국합니다. 이미 계정이 있으면 초대권 없이 그대로 로그인합니다.' : '새 가입에는 조사원에게 받은 초대권 번호가 필요합니다(서버를 다시 연 때부터 7일 동안). 아이디는 로그인에만 쓰이고 다른 조사원에게 보이지 않습니다. 가입 후 캐릭터 이름·직업·소속을 정합니다. ' + IDENTITY_NOTE}</p>
      <p class="auth-links"><a href="policy.html#contact" target="_blank" rel="noopener">로그인 문의</a><a href="policy.html#privacy" target="_blank" rel="noopener"><b>개인정보 처리방침</b></a><a href="policy.html#rules" target="_blank" rel="noopener">운영정책</a><button type="button" class="auth-credit" id="auth-credit">출처·라이선스</button></p>
    </form>
    <button type="button" class="auth-tip" id="auth-tip" title="누르면 다음 안내">${icon('scroll', 14)}<span></span></button>
  </div>`));
  const scr = $('.auth-screen'), rise = () => scr?.classList.replace('auth-wait', 'auth-up');
  const late = setTimeout(rise, Date.now() >= OPEN_AT ? 3000 : 5000);
  import('./cutscene.js').then(m => { if (scr?.isConnected) m.loginBackdrop(app, { quick: Date.now() >= OPEN_AT, onReady: () => { clearTimeout(late); rise(); } }); }).catch(rise);
  const tipBox = $('#auth-tip'); let tipN = Math.floor(Math.random() * TIPS.length);
  const showTip = () => { tipBox.querySelector('span').textContent = TIPS[tipN % TIPS.length]; tipN++; };
  showTip(); tipBox.onclick = showTip;
  $('#auth-credit').onclick = () => import('./credits.js').then(m => m.openCredits());
  $$('[data-mode]').forEach(b => b.onclick = () => renderAuth(b.dataset.mode));
  $('#auth-form').onsubmit = async e => {
    e.preventDefault();
    const f = new FormData(e.target), raw = String(f.get('uid') || '').trim().toLowerCase(), pw = String(f.get('password') || '');
    const email = raw.includes('@') ? raw : idToEmail(raw);
    const msg = $('#auth-msg'), btn = e.submitter || $('button[type=submit]', e.target);
    const say = (t, ok = false) => { msg.textContent = t; msg.className = 'form-msg show' + (ok ? ' ok' : ''); };
    if (!raw || pw.length < 6) return say('아이디와 6자 이상의 비밀번호를 입력하세요.');
    if (mode === 'signup' && !ID_RULE.test(raw)) return say('아이디는 영문 소문자와 숫자 4~16자로 정하세요.');
    if (mode === 'signup' && pw !== String(f.get('password2') || '')) return say('비밀번호 확인이 일치하지 않습니다.');
    if (mode === 'signup' && !f.get('agree')) return say('만 14세 이상인지와 운영정책·개인정보 처리방침 동의를 확인해 주세요.');
    btn.disabled = true;
    expectLogin();
    try {
      if (mode === 'login') {
        const { error } = await db.auth.signInWithPassword({ email, password: pw });
        if (error) throw error;
        await claimSession();
      } else {
        const invite = String(f.get('invite') || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
        const { data, error } = await db.auth.signUp({ email, password: pw, options: { data: { ...(invite ? { invite } : {}), agree: '1', agree_at: new Date().toISOString() } } });
        if (error) throw error;
        if (data.session) await claimSession();
        if (!data.session) return renderAuth('login', '가입은 되었지만 바로 로그인되지 않았습니다. 운영진에게 알려 주세요.');
      }
    } catch (err) { loginFailed(); say(friendlyError(err)); }
    finally { btn.disabled = false; loginFailed(); }
  };
}

const OPEN_AT = Date.parse('2026-11-03T10:00:00+09:00');
async function renderCreate() {
  const mk = `yh-morning:${store.user?.id || ''}`;
  let seen = true; try { seen = !!localStorage.getItem(mk); } catch {}
  if (!seen && Date.now() >= REOPEN_AT) {
    try { localStorage.setItem(mk, '1'); } catch {}
    import('./cutscene.js').then(m => m.playCutscene('morning', { onEnd: () => renderCreate() })).catch(() => renderCreate());
    return;
  }
  renderCreateForm();
}
function renderCreateForm() {
  document.title = '야행국 · 캐릭터 생성';
  const draftKey = `yh-create-draft:${store.user?.id || ''}`;
  let draft = {};
  try { draft = JSON.parse(localStorage.getItem(draftKey) || '{}') || {}; } catch {}
  const FIRST = FIRST_PETS;
  const pick = { job: JOBS[draft.job] ? draft.job : '', faction: FACTIONS[draft.faction] ? draft.faction : '', pet: FIRST.includes(draft.pet) ? draft.pet : '' };
  const saveDraft = () => { try { localStorage.setItem(draftKey, JSON.stringify({ name: form.name.value, job: pick.job, faction: pick.faction, pet: pick.pet })); } catch {} };
  const petCards = FIRST.map(id => { const g = petGroupOf(id); return `<button type="button" class="choice-card pet-choice" data-pet="${id}" aria-pressed="false"><img src="${petImage(id, false, { scale: 3 })}" alt=""><strong>${esc(PETS[id]?.name || id)}</strong><span class="tag">${esc(g?.name || '')}</span><small>${esc(petGroupLine(g))}</small></button>`; }).join('');
  const cards = (obj, kind) => Object.entries(obj).map(([k, v]) => `
    <button type="button" class="choice-card" data-${kind}="${k}" aria-pressed="false">
      <strong>${esc(v.name)}</strong><span class="tag">${esc(v.trait)}</span><small>${esc(kind === 'job' ? `「${JOB_LORE[k]?.motto || ''}」` : AFFIL_LORE[k]?.work || '')}</small>
    </button>`).join('');
  app.replaceChildren(h(`
  <div class="create-screen">
    <header class="create-head"><div class="seal">夜</div><div><h1>조사원 등록</h1><p class="muted">야행국에 입국할 캐릭터를 만듭니다.</p></div>
      <button class="btn ghost small" id="create-logout">${icon('logout', 16)}<span>로그아웃</span></button></header>
    <form id="create-form" class="create-body" novalidate>
      <div id="create-invites"></div>
      <section class="card"><h2 class="step"><b>夜</b>야행국에 오신 것을 환영합니다</h2>${primerHtml()}</section>
      <section class="card"><h2 class="step"><b>1</b>이름</h2>
        <label class="field"><span>캐릭터 이름 (2~12자 · 한글·영문·숫자)</span><input name="name" maxlength="12" autocomplete="off" required placeholder="예: 서하윤"></label>
      </section>
      <section class="card"><h2 class="step"><b>2</b>직업</h2><p class="muted small">직업은 전투 역할(${esc(JOB_ORDER.map(k => `${JOBS[k].name} ${JOBS[k].trait}`).join(' · '))})과 기본 능력치·시작 장비를 정합니다. 무기는 직업마다 정해진 두 갈래만 들 수 있습니다. 채집·제작은 직업과 상관없이 누구나 같은 조건입니다.</p><div class="choice-grid job-grid">${cards(Object.fromEntries(JOB_ORDER.map(k => [k, JOBS[k]])), 'job')}</div><div class="lore-detail" id="job-detail"></div>
        <div id="pet-pick" hidden><h3 class="step-sub">함께 시작할 꼬마 동무</h3>${helpLine(`조련사는 데리고 다니는 동무와 함께 싸웁니다. 무리마다 하는 일이 다르고, 힘은 등급이 아니라 친밀도로만 정해집니다(처음엔 약하고 돌볼수록 세집니다). 다른 동무도 나중에 상점 바구니·알·퀘스트로 얻을 수 있습니다.`, '동무 안내')}<div class="choice-grid pet-grid">${petCards}</div></div></section>
      <section class="card"><h2 class="step"><b>3</b>소속</h2><p class="muted small">소속은 처음 배속되는 야행국 안의 부서로, 늘 붙는 소속 효과와 일일 보급·전용 임무를 정합니다. ${esc(AFFIL_VS_FACTION.split('. ').slice(1).join('. '))}</p><div class="choice-grid">${cards(FACTIONS, 'faction')}</div><div class="lore-detail" id="faction-detail"></div></section>
      <section class="card confirm-card">
        <div class="confirm-row"><span>이름</span><b id="sum-name">—</b></div>
        <div class="confirm-row"><span>직업</span><b id="sum-job">—</b></div>
        <div class="confirm-row"><span>소속</span><b id="sum-faction">—</b></div>
        <p class="warn">${icon('shield', 16)} 이름·소속은 생성 후 바꿀 수 없고, 이름은 다른 조사원과 겹칠 수 없습니다. 직업은 나중에 캐릭터 › 성장 › 신원에서 바꿀 수 있습니다.</p>
        <p class="form-msg" id="create-msg"></p>
        <button class="btn primary block" type="submit" id="create-btn">이 조사원으로 입국하기</button>
      </section>
    </form>
  </div>`));
  const form = $('#create-form');
  const sync = () => {
    $('#sum-name').textContent = form.name.value.trim() || '—';
    $('#sum-job').textContent = pick.job ? JOBS[pick.job].name + (pick.job === 'tamer' ? ` · ${pick.pet ? PETS[pick.pet]?.name : '동무를 고르세요'}` : '') : '—';
    $('#pet-pick').hidden = pick.job !== 'tamer';
    $('#sum-faction').textContent = pick.faction ? FACTIONS[pick.faction].name : '—';
    $('#job-detail').innerHTML = pick.job ? jobLoreHtml(pick.job) : '<p class="muted small">직업을 고르면 이야기와 역할이 여기에 펼쳐집니다.</p>';
    $('#faction-detail').innerHTML = pick.faction ? affilLoreHtml(pick.faction) : '<p class="muted small">소속을 고르면 부서 이야기가 여기에 펼쳐집니다.</p>';
  };
  if (typeof draft.name === 'string') form.name.value = draft.name.slice(0, 12);
  for (const kind of ['job', 'faction', 'pet']) if (pick[kind]) $$(`[data-${kind}]`, form).forEach(x => x.setAttribute('aria-pressed', x.dataset[kind] === pick[kind]));
  sync();
  form.addEventListener('input', () => { sync(); saveDraft(); });
  form.addEventListener('click', e => {
    const b = e.target.closest('.choice-card'); if (!b) return;
    const kind = b.dataset.job ? 'job' : b.dataset.pet ? 'pet' : 'faction';
    pick[kind] = b.dataset[kind];
    $$(`[data-${kind}]`, form).forEach(x => x.setAttribute('aria-pressed', x === b));
    sync(); saveDraft();
  });
  $('#create-logout').onclick = () => logout();
  account.fillInvites($('#create-invites'));
  form.onsubmit = async e => {
    e.preventDefault();
    const name = form.name.value.trim(), msg = $('#create-msg');
    const say = t => { msg.textContent = t; msg.classList.add('show'); };
    if (name.length < 2 || name.length > 12) return say('이름은 2~12자로 입력하세요.');
    if (!/^[가-힣A-Za-z0-9 ]+$/.test(name)) return say('이름에는 한글·영문·숫자·공백만 사용할 수 있습니다.');
    if (!pick.job) return say('직업을 선택하세요.');
    if (pick.job === 'tamer' && !pick.pet) return say('함께 시작할 꼬마 동무를 고르세요.');
    if (!pick.faction) return say('소속을 선택하세요.');
    const btn = $('#create-btn'); btn.disabled = true;
    try {
      await rpc('world_create_character_v2', { p_name: name, p_job: pick.job, p_faction: pick.faction, p_pet: pick.job === 'tamer' ? pick.pet : null });
      forgetEquipped();
      const made = await loadCharacter();
      if (!made) throw new Error('캐릭터 정보를 불러오지 못했습니다. 새로고침해 주세요.');
      markPending(made.owner_id);
      try { localStorage.removeItem(draftKey); } catch {}
      toast(`${name} 조사원으로 입국했습니다.`, 'ok');
      renderGame();
    } catch (err) { say(friendlyError(err)); btn.disabled = false; }
  };
}

function renderDeath(c) {
  document.title = '야행국 · 영면';
  app.replaceChildren(h(`<div class="center-screen"><div class="card narrow death-card">
    <div class="seal seal-lg">夜</div><h1>${esc(c.character_name)}, 영면하다</h1>
    <p class="muted">${esc(c.death_reason || '구조를 받지 못하고 숨을 거두었습니다.')} · ${c.died_at ? new Date(c.died_at).toLocaleString('ko-KR') : ''}</p>
    <p>마지막으로 머문 ${esc(c.location)}에 시신이 남았습니다. 다른 조사원이 명복을 빌고 유품을 수습할 수 있습니다.</p>
    <button class="btn primary block" id="reborn">${icon('plus', 16)}<span>새 조사원으로 다시 시작</span></button>
    <button class="btn ghost block" id="death-logout">${icon('logout', 16)}<span>로그아웃</span></button></div></div>`));
  $('#death-logout').onclick = () => logout();
  $('#reborn').onclick = e => guard(e.currentTarget, async () => { await rpc('world_character_delete', { p_confirm: c.character_name }); await loadCharacter(); return { content: '새 조사원을 만드세요.' }; });
}

const POP = (p => ['chat', 'whisper'].includes(p) ? p : null)(new URLSearchParams(location.search).get('pop'));
let popMounted = false;
function renderPop(kind) {
  if (popMounted) return; popMounted = true;
  window.dispatchEvent(new Event('yh-booted'));
  document.body.classList.add('pop-win');
  document.title = kind === 'whisper' ? '야행국 · 귓속말' : '야행국 · 통신망';
  if (kind === 'whisper') {
    app.replaceChildren(h(`<div class="pop-shell"><div class="pop-wh" id="pop-wh"></div></div>`));
    mountWhisperPage($('#pop-wh'));
  } else {
    app.replaceChildren(h(`<div class="pop-shell"><aside class="chat-col" id="chat-col" aria-label="채팅"></aside><button id="chat-fab" hidden></button></div>`));
    mountChat($('#chat-col'), $('#chat-fab'));
  }
  Promise.allSettled([preloadNames(), loadStaff()]);
  document.addEventListener('click', e => {
    const a = e.target.closest('a[href^="#/"]'); if (!a) return;
    e.preventDefault();
    try { if (window.opener && !window.opener.closed) { window.opener.location.hash = a.getAttribute('href'); window.opener.focus(); return; } } catch {}
    window.open(location.pathname + a.getAttribute('href'), 'yh-main');
  });
}
export function openPopWindow(kind) {
  const size = kind === 'whisper' ? 'width=800,height=640' : 'width=420,height=760';
  const w = window.open(`${location.pathname}?pop=${kind}`, `yh-pop-${kind}`, `popup,${size}`);
  if (w) w.focus(); else toast('브라우저가 새 창을 막았습니다. 주소창의 팝업 허용을 눌러 주세요.', 'error');
}
window.yahangPop = openPopWindow;
export const isPopWin = () => !!POP;

let current = null;
let gameMounted = false;
function renderGame() {
  if (gameMounted) { selfReload('remount'); return; }
  gameMounted = true;
  window.dispatchEvent(new Event('yh-booted'));
  document.title = '야행국';
  const tabs = Object.entries(VIEWS).map(([k, v]) => `<a href="#/${k}" data-view="${k}" aria-label="${v.label}" title="${v.label}">${icon(v.icon, 20)}<span>${v.label}</span></a>`).join('');
  app.replaceChildren(h(`
  <div class="shell">
    <header class="topbar">
      <a class="brand" href="#/home"><span class="seal">夜</span><span class="brand-name">야행국</span></a>
      <nav class="topnav" aria-label="주요 메뉴">${tabs}</nav>
      <div class="top-actions">
        <button class="icon-btn" id="btn-bell" aria-label="알림">${icon('bell')}<i class="dot" hidden></i></button>
        <button class="icon-btn" id="btn-whisper" aria-label="귓속말" title="귓속말">${icon('letter')}</button>
        <a class="icon-btn" href="#/party" data-page="party" aria-label="동료" title="동료">${icon('users')}</a>
        <a class="icon-btn" href="#/guide" data-page="guide" aria-label="도움말" title="도움말">${icon('help')}</a>
        <a class="icon-btn" href="#/settings" data-page="settings" aria-label="설정 (프로필·테마·소리·계정·로그아웃)" title="설정 · 프로필 · 테마 · 로그아웃">${icon('gear')}</a>
      </div>
    </header>
    <div class="travel-banner" id="travel-banner" hidden></div>
    <div class="layout">
      <aside class="hud" id="hud" aria-label="캐릭터 상태"></aside>
      <main class="main" id="main"><div id="view"></div></main>
      <aside class="chat-col" id="chat-col" aria-label="채팅"></aside>
    </div>
    <nav class="tabbar" aria-label="주요 메뉴">${tabs}</nav>
    <button class="chat-fab" id="chat-fab" aria-label="채팅 열기">${icon('chat', 22)}</button>
  </div>`));
  mountTravelBanner($('#travel-banner'));
  mountNotifications($('#btn-bell'));
  mountHud($('#hud'));
  mountEnv();
  mountChat($('#chat-col'), $('#chat-fab'));
  mountWhisper($('#btn-whisper'));
  mountVersionCheck();
  mountBug();
  mountTitleDot();
  ensureCatalog();
  if (!location.hash.startsWith('#/')) location.replace(lastView() || '#/home');
  const cached = hasNameCache();
  const names = Promise.allSettled([cached ? new Promise(r => setTimeout(() => preloadNames().then(r, r), 3000)) : preloadNames(), loadStaff()]);
  if (cached) { onHash(); names.finally(maybeStartTutorial); }
  else names.finally(() => { onHash(); maybeStartTutorial(); });
}

function parseHash() {
  const [, view = 'home', sub = ''] = location.hash.match(/^#\/([a-z]+)\/?([a-z0-9./-]*)/) || [];
  return { view: VIEWS[view] || PAGES[view] ? view : 'home', sub };
}
const LAST_VIEW = 'yh-last-view';
function lastView() {
  try { const v = JSON.parse(localStorage.getItem(LAST_VIEW) || 'null'); if (v && v.uid === store.user?.id && Date.now() - v.t < 6 * 3600000 && /^#\/[a-z]+(\/[a-z0-9.-]*)?$/.test(v.h)) return v.h; } catch {}
  return null;
}
async function onHash() {
  if (!$('.shell')) return;
  const { view, sub } = parseHash();
  try { localStorage.setItem(LAST_VIEW, JSON.stringify({ h: `#/${view}${sub ? '/' + sub : ''}`, t: Date.now(), uid: store.user?.id })); } catch {}
  $$('[data-view]').forEach(a => a.classList.toggle('on', a.dataset.view === view));
  markHeader(view, sub);
  const entry = VIEWS[view] || PAGES[view];
  const el = $('#view');
  if (current?.mod?.destroy) { try { current.mod.destroy(); } catch (e) { console.error(e); } }
  current = { name: view, mod: entry.mod };
  const host = document.createElement('div');
  host.className = 'view-host';
  el.replaceChildren(host);
  el.dataset.view = view;
  $('#main').scrollTop = 0; window.scrollTo(0, 0);
  try { await entry.mod.render(host, sub); }
  catch (e) { console.error(e); if (host.isConnected) host.replaceChildren(h(`<div class="card"><h2>화면을 불러오지 못했습니다</h2><p class="muted">${esc(friendlyError(e))}</p></div>`)); }
}
function markHeader(view, sub) {
  $$('[data-page]').forEach(a => {
    const want = a.dataset.pageSub;
    const subOk = !want || (want.startsWith('!') ? sub !== want.slice(1) : sub === want);
    a.classList.toggle('on', a.dataset.page === view && subOk);
  });
}
window.addEventListener('yh-subpage', () => { const { view, sub } = parseHash(); markHeader(view, sub); });
window.addEventListener('hashchange', onHash);
export function go(view, sub = '') { const target = `#/${view}${sub ? '/' + sub : ''}`; window.dispatchEvent(new Event('yh-nav')); if (location.hash === target) onHash(); else location.hash = target; }
window.yahangGo = go;
mountGrowth();

on('character', c => { if (!store.user) return; if (!c && ($('.shell') || $('.death-card'))) renderCreate(); else if (c?.is_dead && $('.shell')) renderDeath(c); });
emit('boot');
