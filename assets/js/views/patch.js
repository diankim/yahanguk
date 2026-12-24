import { db, icon, esc, $, store, isGM, act, guard, openModal, closeModal } from '../core.js';
import { loading, errorBox } from './common.js';

let cache = null, cacheAt = 0;
const NOTICE = '0.0.0';
async function notes() {
  if (cache && Date.now() - cacheAt < 300000) return cache;
  const { data, error } = await db.from('world_patch_notes').select('note_id,title,body,created_at').order('created_at', { ascending: false }).limit(60);
  if (error) throw error;
  cache = data || []; cacheAt = Date.now(); return cache;
}
const inl = s => esc(s).replace(/\*\*(.+?)\*\*/g, '<b>$1</b>').replace(/#패치노트:([0-9][0-9.@-]{2,15})/g, (_, id) => `<button type="button" class="patch-link" data-post="${id}">${icon('scroll', 12)}패치노트 ${id}</button>`);
function bodyHtml(t) {
  const out = []; let list = null, kind = 'ul', start = 1;
  const flush = () => { if (list) { out.push(kind === 'ol' ? `<ol start="${start}">${list.join('')}</ol>` : `<ul>${list.join('')}</ul>`); list = null; } };
  String(t || '').split('\n').forEach(line => {
    const l = line.trim();
    if (!l) { flush(); return; }
    if (l.startsWith('### ')) { flush(); out.push(`<h4>${inl(l.slice(4))}</h4>`); return; }
    if (l.startsWith('## ')) { flush(); out.push(`<h3>${inl(l.slice(3))}</h3>`); return; }
    const num = l.match(/^(\d+)\.\s+(.*)$/);
    if (num) { if (!list || kind !== 'ol') { flush(); kind = 'ol'; start = Number(num[1]); list = []; } list.push(`<li>${inl(num[2])}</li>`); return; }
    if (/^[·\-]\s?/.test(l)) { if (list && kind !== 'ul') flush(); if (!list) { kind = 'ul'; list = []; } list.push(`<li>${inl(l.replace(/^[·\-]\s?/, ''))}</li>`); return; }
    flush(); out.push(`<p>${inl(l)}</p>`);
  });
  flush(); return out.join('');
}
const DATE_HEAD = /^##\s*(\d{1,2})월\s*(\d{1,2})일\s*업데이트\s*$/;
const PAGE = 5;
const CATS = [['all', '전체'], ['day', '날짜별 업데이트'], ['big', '패치'], ['old', '시험 기간 기록']];
let cat = 'all', page = 0;
function splitPosts(n) {
  const base = new Date(n.created_at), lines = String(n.body || '').split('\n'), out = [];
  let main = [], cur = null;
  for (const line of lines) {
    const m = line.trim().match(DATE_HEAD);
    if (m) {
      const mo = Number(m[1]), d = Number(m[2]), y = base.getFullYear() + (mo < base.getMonth() + 1 ? 1 : 0);
      cur = { id: `${n.note_id}@${String(mo).padStart(2, '0')}${String(d).padStart(2, '0')}`, kind: 'day', title: `${mo}월 ${d}일 업데이트`, parent: n, at: new Date(y, mo - 1, d, 23, 59).getTime(), lines: [] };
      out.push(cur); continue;
    }
    (cur ? cur.lines : main).push(line);
  }
  const old = n.note_id.startsWith('0-');
  return [{ id: n.note_id, kind: old ? 'old' : 'big', title: n.title, parent: n, at: base.getTime(), body: main.join('\n') },
    ...out.map(x => ({ ...x, kind: old ? 'old' : 'day', body: x.lines.join('\n') }))];
}
const shownId = id => id.replace(/^0-/, '');
const dateOf = t => new Date(t).toLocaleDateString('ko-KR', { year: 'numeric', month: 'long', day: 'numeric' });
const noTag = t => String(t || '').replace(/^\[공지\]\s*/, '');
const isNew = p => Date.now() - p.at < 3 * 86400000;
export async function render(el, sub) {
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('scroll', 14)} 야행국 소식</p><h1>패치노트</h1></div>
    <div class="head-actions"><a class="btn small ghost" href="#/guide">${icon('help', 15)}<span>도움말</span></a></div></div><div id="patch-body">${loading()}</div>`;
  const box = $('#patch-body', el);
  try {
    const list = await notes();
    if (!list.length) { box.innerHTML = '<p class="muted">아직 올라온 패치노트가 없습니다.</p>'; return; }
    const notice = list.find(n => n.note_id === NOTICE);
    const posts = list.filter(n => n.note_id !== NOTICE).flatMap(splitPosts).sort((a, b) => b.at - a.at);
    const want = sub ? decodeURIComponent(sub) : '';
    let sel = want === NOTICE && notice ? NOTICE : posts.find(p => p.id === want)?.id || posts.find(p => p.id === '0-' + want)?.id || null;
    if (!sel) sel = posts.find(p => p.kind !== 'old')?.id || posts[0]?.id || null;
    const selPost = sel === NOTICE ? null : posts.find(p => p.id === sel);
    if (want && selPost) { const k = selPost.kind; if (cat !== 'all' && cat !== k) cat = 'all'; const i = posts.filter(p => cat === 'all' ? p.kind !== 'old' || k === 'old' : p.kind === cat).indexOf(selPost); if (i >= 0) page = Math.floor(i / PAGE); }
    const gm = isGM(store.character?.owner_id);
    const draw = () => {
      const shown = posts.filter(p => cat === 'all' ? p.kind !== 'old' : p.kind === cat);
      const pages = Math.max(1, Math.ceil(shown.length / PAGE)); page = Math.min(Math.max(0, page), pages - 1);
      const rows = shown.slice(page * PAGE, page * PAGE + PAGE);
      const cur = sel === NOTICE ? { id: NOTICE, title: notice?.title || '공지', body: notice?.body || '', notice: true } : posts.find(p => p.id === sel);
      const row = p => `<li><button class="pb-row ${p.id === sel ? 'on' : ''}" data-post="${esc(p.id)}">
        <span class="pb-kind k-${p.kind}">${p.kind === 'day' ? '업데이트' : p.kind === 'old' ? '기록' : '패치'}</span>
        <b>${esc(p.title)}</b><span class="pb-meta">${isNew(p) ? '<span class="pb-new">새 글</span>' : ''}<small class="muted">${dateOf(p.at)}</small></span></button></li>`;
      box.innerHTML = `<section class="panel pb-list">
        <div class="pb-cats">${CATS.map(([k, n]) => `<button class="chip-btn ${cat === k ? 'on' : ''}" data-cat="${k}">${esc(n)}</button>`).join('')}</div>
        <ul class="pb-rows">${notice ? `<li><button class="pb-row pin ${sel === NOTICE ? 'on' : ''}" data-post="${NOTICE}"><span class="pb-kind k-pin">공지</span><b>${esc(noTag(notice.title))}</b></button></li>` : ''}${rows.map(row).join('') || '<li class="muted small">글이 없습니다.</li>'}</ul>
        <div class="pb-pager"><button class="btn small ghost" data-pg="-1" ${page <= 0 ? 'disabled' : ''}>${icon('back', 14)}<span>최근 글</span></button><small class="muted">${page + 1} / ${pages}</small><button class="btn small ghost" data-pg="1" ${page >= pages - 1 ? 'disabled' : ''}><span>지난 글</span>${icon('chevron', 14)}</button></div>
        ${gm ? `<div class="btn-row"><button class="btn small" id="notice-edit">${icon('scroll', 14)}<span>${notice ? '공지 고치기' : '공지 쓰기'}</span></button></div>` : ''}
      </section>
      ${cur ? `<article class="panel pb-post ${cur.notice ? 'notice-pin' : ''}" id="pb-post">
        <header class="pb-head">${cur.notice ? '<span class="pb-kind k-pin">공지</span>' : `<span class="pb-kind k-${cur.kind}">${cur.kind === 'day' ? '업데이트' : cur.kind === 'old' ? '기록' : '패치'}</span>`}
          <h2>${esc(cur.notice ? noTag(cur.title) : cur.title)}</h2>${cur.notice ? '' : `<small class="muted">${cur.kind === 'day' ? `${esc(shownId(cur.parent.note_id))} · ` : `${esc(shownId(cur.id))} · `}${dateOf(cur.at)}</small>`}</header>
        <div class="patch-body">${bodyHtml(cur.body) || '<p class="muted">본문이 없습니다.</p>'}</div>
        ${cur.notice ? '' : (() => { const i = posts.indexOf(cur), nx = posts[i - 1], pv = posts[i + 1];
          return `<nav class="pb-nav">${pv ? `<button class="btn small ghost" data-post="${esc(pv.id)}">${icon('back', 14)}<span>이전 글 · ${esc(pv.title)}</span></button>` : '<span></span>'}${nx ? `<button class="btn small ghost" data-post="${esc(nx.id)}"><span>다음 글 · ${esc(nx.title)}</span>${icon('chevron', 14)}</button>` : ''}</nav>`; })()}
      </article>` : ''}`;
      box.querySelectorAll('[data-cat]').forEach(b => b.onclick = () => { cat = b.dataset.cat; page = 0; draw(); });
      box.querySelectorAll('[data-pg]').forEach(b => b.onclick = () => { page += Number(b.dataset.pg); draw(); });
      box.querySelectorAll('[data-post]').forEach(b => b.onclick = () => {
        sel = b.dataset.post; window.history.replaceState(null, '', `#/patch/${encodeURIComponent(sel)}`);
        const inList = !!b.closest('.pb-list'); draw();
        if (!inList || window.innerWidth < 900) $('#pb-post', box)?.scrollIntoView({ block: 'start', behavior: 'smooth' });
      });
      $('#notice-edit', box)?.addEventListener('click', () => editNotice(notice, () => render(el, sel)));
    };
    draw();
    if (want) $('#pb-post', box)?.scrollIntoView({ block: 'start' });
  } catch (e) { box.innerHTML = errorBox(e.message || '패치노트를 읽지 못했습니다.'); }
}
function editNotice(n, done) {
  const m = openModal({ title: '공지 고치기', wide: true, body: `<form class="notice-form" id="notice-form">
      <label class="field"><span>제목 (80자)</span><input name="title" maxlength="80" required value="${esc(n?.title || '[공지] ')}"></label>
      <label class="field"><span>본문 (6,000자) · 「## 」 제목 · 「· 」 항목 · 「**굵게**」 · 빈 줄로 문단</span><textarea name="body" rows="16" maxlength="6000" required>${esc(n?.body?.trim() || '')}</textarea></label>
      <p class="muted small">저장하면 모든 조사원의 패치노트 맨 위 공지가 바로 바뀝니다(이미 열어 둔 화면은 5분 안에).</p>
      <button class="btn primary" type="submit">${icon('check', 15)}<span>저장</span></button></form>` });
  const f = $('#notice-form', m);
  f.onsubmit = e => {
    e.preventDefault();
    guard(f.querySelector('[type=submit]'), async () => {
      const r = await act('world_patch_notice_save', { p_title: f.title.value, p_body: f.body.value });
      cache = null; closeModal(); done(); return r;
    });
  };
}
export function destroy() {}
