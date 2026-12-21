import { esc, openLayer } from './core.js';

export const CREDITS = [
  { what: '악기 소리', name: 'FluidR3 GM 사운드폰트', by: 'Frank Wen', lic: 'CC BY 3.0', url: 'https://creativecommons.org/licenses/by/3.0/',
    note: '배경음악·효과음의 악기 소리입니다. gleitz/midi-js-soundfonts에 담긴 것에서 음 몇 개를 잘라 음량을 맞춰 씁니다.' },
  { what: '효과음·썰매 방울', name: 'Pixabay 효과음', by: '여러 제작자(yodguard·freesound_community 등)', lic: 'Pixabay Content License', url: 'https://pixabay.com/service/license-summary/',
    note: '싸움의 타격·화살·칼·술법 소리입니다. 앞의 빈 부분을 자르고 음량을 맞춰 씁니다.' },
  { what: '글꼴', name: 'Pretendard', by: '길형진(orioncactus)', lic: 'SIL Open Font License 1.1', url: 'https://openfontlicense.org/' },
  { what: '글꼴', name: 'Noto Serif KR', by: 'Google', lic: 'SIL Open Font License 1.1', url: 'https://openfontlicense.org/' },
  { what: '서버 연결', name: 'supabase-js', by: 'Supabase', lic: 'MIT License', url: 'https://github.com/supabase/supabase-js/blob/master/LICENSE' },
];
export const CREDIT_NOTES = [
  '이야기 인물의 초상 그림(초상 화첩)은 생성형 AI로 만든 그림입니다.',
  '그 밖의 도트 그림·배경음악·글은 야행국에서 직접 만들었습니다.',
];

export function openCredits() {
  const body = `<ul class="credit-list">${CREDITS.map(c => `<li><span class="muted small">${esc(c.what)}</span>
    <span><b>${esc(c.name)}</b> · ${esc(c.by)}</span><a href="${esc(c.url)}" target="_blank" rel="noopener noreferrer">${esc(c.lic)}</a>${c.note ? `<p class="small muted">${esc(c.note)}</p>` : ''}</li>`).join('')}</ul>
    ${CREDIT_NOTES.map(n => `<p class="small">${esc(n)}</p>`).join('')}`;
  openLayer({ title: '출처·라이선스', body });
}
