import { avatarPixels } from '../housing/avatarsprite.js';

const OUT = '#1a120e', W = 30, H = 36, HEAD = 24;
const art = (x0, y0, rows, pal) => { const out = []; rows.forEach((r, y) => [...r].forEach((ch, x) => { if (ch !== '.' && pal[ch]) out.push([x0 + x, y0 + y, pal[ch]]); })); return out; };
const half = (rows, pal) => art(0, 0, rows.map(r => r.padEnd(15, '.') + [...r.padEnd(15, '.')].reverse().join('')), pal);
const mixc = (a, b, t) => { const p = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)); const A = p(a), C = p(b); return '#' + A.map((v, i) => Math.round(v + (C[i] - v) * t).toString(16).padStart(2, '0')).join(''); };
const mirror = pts => pts.map(([x, y, c]) => [W - 1 - x, y, c]);

export const KINDS = {
  bigeum: { name: '비금', look: { top: 'jeoksam', bottom: 'haengjeon' },
    head: () => half([
      '', '.............F', '............Ff', '......F....FFfF', '......FF.FFFFFF', '......FfFFFfFFF', '.....FFFFFFFFFF',
      '.....FFFfFFFFfF', '.....FFFFWWWFFF', '.....FFWWWWWWWF', '.....FWWWWWWWWW', '.....FWWWEEEWWW', '.....FWWEEEEEWW',
      '.....FWWEGEEEWW', '.....FWWEEEEEWW', '.....FWWWEEEWWB', '.....FFWWWWWWWb', '.....FFWPWWWWWW', '......FFWWWWWWW',
      '......FFFWWWWWW', '.......FFFWWWWW', '........FFFFFFF', '..........fFFFF', '...........FFFF'],
      { F: '#a8784a', f: '#c89a64', W: '#f6f0e6', w: '#e2d8c6', E: '#1e1820', G: '#ffffff', B: '#f0a030', b: '#b86a18', P: '#f2b8a8' }),
    body: () => { const pal = { F: '#a8784a', f: '#c89a64', D: '#6e4a2c', B: '#f0a030', b: '#b86a18' };
      const wing = art(4, 24, ['...fF', '..fFF', '.fFFF', 'fFDFF', 'FDFDF', 'DFDF.', 'D.D..'], pal);
      const foot = art(9, 33, ['B.B.B', '.bbb.'], pal);
      return [...wing, ...mirror(wing), ...foot, ...mirror(foot)]; }, noFeet: true },
  sugwi: { name: '수귀', look: { top: 'galot', bottom: 'ug_kelp_skirt' },
    head: () => half([
      '..............F', '.............fF', '............fFF', '...........fFFF', '..........SSfFF', '........SSSSSfF', '.......sSSsSSSS',
      '......SSSSSSsSS', '......SSsSSSSSS', '.....SSSSSSSSSS', '.....SSSSSSSSSS', '...ffSSSSSSSSSS', '..fFFSSSSYYYYSS',
      '..ffFSSSYYEEYSS', '...fFSSSYEGEYSS', '....FSSSYEEEYSS', '.....SSSSYYYSSS', '.....SCSSSSSSSS', '.....SSCSSSSSSS',
      '.....TSCSSSMMMM', '......TSSSSSSSS', '.......TTSSSSSS', '.........TTTTTT', '...........TTTT'],
      { S: '#8fd0c8', s: '#c0ece4', T: '#5aa8a4', F: '#4a9ac0', f: '#a8dcf0', Y: '#f0d060', E: '#1a2030', G: '#ffffff', C: '#4a9894', M: '#24485a' }),
    body: () => { const pal = { F: '#4a9ac0', f: '#a8dcf0' };
      const fin = art(6, 27, ['.fF', 'fFF', '.fF'], pal);
      return [...fin, ...mirror(fin)]; } },
  gapgak: { name: '갑각', look: { top: 'guard', bottom: 'guard' },
    head: () => half([
      '.......WWW', '.......WEE', '........A', '........A.RRRRR', '.........ARRrRR', '.........ARrRRR', '....RRRRrRRRRRR',
      '...RRrRRRRRRRRR', '..RRRRRRRRRrRRR', '..RRRRRRRRRRRRR', '.RRRrRRRRRRRRRR', '.RRRRRRRRRRRRRR', '.RKRKRKRKRKRKRK',
      '..KKKKKKKKKKKKK', '...LLLLLLLLLLLL', '...LLLLLLLLLLLL', '...LLLLLLLLLLLL', '...LLPPLLLLLLLL', '...LLLLLLLLLMLM',
      '...lLLLLLLLLLLM', '....lLLLLLLLLLL', '.....llLLLLLLLL', '.......llllllll'],
      { R: '#d0503a', r: '#f08a5a', K: '#9a3222', L: '#f4b08a', l: '#e0906a', E: '#1a1418', G: '#ffffff', A: '#b84030', W: '#ffffff', P: '#f07a6a', M: '#7a2a1a' }),
    body: () => { const pal = { R: '#d0503a', r: '#f08a5a', K: '#9a3222' };
      const claw = art(3, 25, ['....RR', '...RrR', 'RRRRR.', 'Rr....', 'RRrR..', '.KK...'], pal);
      return [...claw, ...mirror(claw)]; } },
  mokryeong: { name: '목령', look: { top: 'knitvest', bottom: 'emberwrap' },
    head: () => [...half([
      '...T', '...TT..T', '....TT.T..HG', '......TTGGGgGG', '......GGGgGGGHG', '....GGgGGGHGGgG', '...GGGGGGgGGGGG',
      '..GGgGGHGGGGgGG', '.GGGGGGGGGGGGGG', '.GgGGGgGGGHGGGG', '.GGHGGGGGGGGgGG', '.GGGGGGHGGGGGGG', '......GGBBBBBBG',
      '.......BBbBBBBB', '.......BBBBBDBB', '.......BBBEEEBB', '.......BBBEYEBB', '.......BBDEEEBB', '.......BBBBBBBB',
      '.......DBBBBBEE', '.......BBbBBBEE', '.......DBBBBBBB', '.......DDBBBBBB', '..........DDDDD'],
      { G: '#5aa040', g: '#8ac860', H: '#3a7030', B: '#a07850', b: '#c09a6a', D: '#6a4a2a', E: '#241810', Y: '#c8f070', T: '#6a4a2a' }),
      [19, 5, '#f0a0b8'], [20, 4, '#f0a0b8'], [21, 5, '#f0a0b8'], [20, 5, '#f8e070'], [8, 8, '#f0a0b8']],
    body: () => { const pal = { T: '#6a4a2a', G: '#5aa040' };
      const twig = art(6, 23, ['.gG.', 'gGGG', 'GHGG', '.GH.'], { ...pal, g: '#8ac860', H: '#3a7030' });
      return [...twig, ...mirror(twig)]; } },
  yeonggwi: { name: '영귀', look: { top: 'doroni', bottom: 'chima' },
    paint: (x, y, c) => mixc(c, '#d8d4f0', .55),
    head: () => [...half([
      '..............l', '.............lL', '.............vV', '............vVV', '...........vVVV', '.........vvVVVV', '.......vvVVVVVV',
      '......vVVVVVVVV', '.....vVVVVVVVVV', '.....VVVVVVVVVV', '....vVVVVVVVVVV', '....VVVVVVVVVVV', '....VVVVVVVVVVV',
      '....VVVVVEEEVVV', '....VVVVVEEEVVV', '....VVVVVVVVVVV', '....VVVVBBVVVVV', '....VVVVVVVVVVM', '....UVVVVVVVVVV',
      '.....UVVVVVVVVV', '.....UUVVVVVVVV', '......UUUVVVVVV', '........UUUUUUU', '..........UUUUU'],
      { V: '#d8d4f0', v: '#f0eefc', U: '#a8a0d0', E: '#2a2440', B: '#ecb4d4', M: '#6a5a90', L: '#5ac8d8', l: '#c8f6f8' }),
      [16, 0, '#5ac8d8'], [17, 1, '#5ac8d8'], [15, 0, null]].filter(p => p[2]),
    body: () => { const pal = { V: '#d8d4f0', v: '#f0eefc', U: '#a8a0d0', L: '#5ac8d8', l: '#c8f6f8' };
      const sleeve = art(5, 25, ['..vV', '.vVV', 'vVVU', 'VVU.', 'VU..', 'U...'], pal);
      return [...art(9, 32, ['VVVVVVVVVVVV', '.UVVVVVVVV..', '...UUVVVV...', '.....UUV....'], pal), ...sleeve, ...mirror(sleeve), ...art(2, 19, ['.l', 'lL', 'LL'], pal), ...art(26, 27, ['l', 'L'], pal)]; }, noFeet: true },
  dokchung: { name: '독충', look: { top: 'shadow', bottom: 'shadow' },
    paint: (x, y) => y >= 32 ? null : (y % 3 === 0 ? '#e0d040' : (x + y) % 4 ? '#8a5ab8' : '#5e3a88'),
    body: () => { const pal = { Q: '#5e3a88' }; const leg = art(6, 26, ['QQ', '..', 'QQ', '..', 'QQ'], pal); return [...leg, ...mirror(leg)]; },
    head: () => half([
      '......J', '.......J', '........J.ppPP', '.......pPPPPPPP', '......pPPPPPPPP', '.....YYYYYYYYYY', '.....PPPPPPPPPP',
      '....pPPPPPPPPPP', '....PPPPPPPPPPP', '....YYYYYYYYYYY', '....PPPPPPPPPPP', '...PPPPPPPPPPPP', '...PPPPPPEEEPPP',
      '...PPEPPPEEGEPP', '...PPPPPPEEEEPP', '...PPPPPPPEEPPP', '...PPPPPPPPPPPP', '...QPPPPPPPPJPP', '...QPPPPPPPPJJP',
      '....QPPPPPPPPJP', '....QQPPPPPPPPP', '.....QQPPPPPPPP', '.......QQQQQQQQ', '..........QQQQQ'],
      { P: '#8a5ab8', p: '#b08ad8', Q: '#5e3a88', Y: '#e0d040', E: '#1a1020', G: '#ffffff', J: '#3a2a2a' }) },
  eunhyeong: { name: '은형', look: { top: 'shadowrobe', bottom: 'inkpleat' },
    head: () => half([
      '...K', '...KK', '...KkK', '...KkkK', '...KkkKK', '...KkKKKKKKKKKK', '...KKKKKKKKKKKK',
      '....KKKKKKKKKKK', '....KKKKKKKKKKK', '....KKKKKKKKKKK', '....KKKKKYYYKKK', '....KKKKKYyYYKK', '.....KKKKKKYYKK',
      '.....KKKKKKKKKK', '.....KKKKKKKKKK', '......KKKKKKKKK', '......kKKKKKKKK', '.......kKKKKKNN', '........kKKKKKK',
      '.........kKKKKK', '...........kKKK', '.............KK', '............kKK', '..........kKKKK'],
      { K: '#2e2a3a', k: '#4a445c', N: '#1c1826', Y: '#f0d040', y: '#7a5a10' }),
    body: () => { const pal = { S: '#6a6480', s: '#8a84a0', K: '#2e2a3a', k: '#4a445c', w: '#d8d4e8' };
      const tail = art(20, 23, ['....ww', '...kKKw', '..KKkKK', '.KKKKK.', 'KKKKK..', 'KKKK...', 'KKK....'], pal);
      return [...tail, ...art(7, 30, ['s.', 'Ss', '.S'], pal)]; } },
  gunchung: { name: '군충', look: { top: 'apron', bottom: 'shorts' },
    paint: (x, y) => y >= 30 ? null : (y % 3 === 1 ? '#2a2018' : '#f0c030'),
    head: () => half([
      '......AA', '......AA', '........A', '.........A.yYYY', '.........yYYYYY', '.......yYYYYYYY', '......YYYYYYYYY',
      '.....YKKKKKKKKK', '....YKKKKKKKKKK', '....YYYYYYYYYYY', '...YYYYYYYYYYYY', '...YYYYEEEEYYYY', '...YYYEEeEEYYYY',
      '...YYYEeEEEYYYY', '...YYYEEEEEYYYY', '...YYYYEEEYYYYY', '...YYYYYYYYYYYY', '...YYYPPYYYYYYM', '....ZYYYYYYYYYY',
      '....ZZYYYYYYYYY', '.....ZZYYYYYYYY', '.......ZZZZZZZZ', '..........ZZZZZ', '...........ZZZZ'],
      { Y: '#f0c030', y: '#f8e070', Z: '#c08a18', K: '#2a2018', E: '#2a2030', e: '#7a7aa8', P: '#f0a080', M: '#6a3a1a', A: '#2a2018' }),
    body: () => { const pal = { W: '#cfe6f6', w: '#f4fbff' };
      const wing = art(4, 24, ['wWW.', 'WwWW', 'wWWW', '.wWW', '..wW'], pal);
      return [...wing, ...mirror(wing)]; } },
  geumju: { name: '금주', look: { top: 'magoja', bottom: 'haengjeon' },
    head: () => half([
      '', '.............hH', '...mm..mm...SHH', '..mMMmmMMmmSSSS', '..MMMMMMMMSSSSS', '.mMMSSSSSSSSsSS', '.MMSSsSSSSSSSSS',
      '.mMSSSSSSSSSSSS', '.MMSSSSSDDDSSSS', '.mMSSSSSWWWWSSS', '.MMSSSSWWEEWWSS', '.mMSSSSWEEEEWSS', '.MMSSSSWEEEEWSS',
      '.mMSSSSSWWWWSSS', '.MMSSSSSSSSsDDD', '.mMSSSSSSSSSDDD', '.MMSSSSSSSSSSSS', '.mMSRRRRRRRRRRR', '.MMSRTRTTTTTTTT',
      '.mMSSRRRRRRRRRR', '..MMSSSSSSSSSSS', '..mMMDSSSSSSSSS', '...mMMDDDDDDDDD', '.....mMMMMMMMMM'],
      { S: '#9aa0a8', s: '#c0c6cc', D: '#6a7078', M: '#4a7a6a', m: '#8ab8a8', W: '#ffffff', E: '#1a1418', T: '#f8f4e8', R: '#8a2a2a', H: '#d8c070', h: '#f0e0a0' }),
    body: () => { const pal = { S: '#9aa0a8', s: '#c0c6cc', D: '#6a7078', M: '#4a7a6a', m: '#8ab8a8' };
      const mane = art(6, 23, ['mMmM', 'MmMm', '.mM.'], pal), paw = art(8, 32, ['sSSSs', 'SSSSS', 'DSDSD'], pal);
      return [...mane, ...mirror(mane), ...paw, ...mirror(paw), ...art(21, 27, ['..mM', '.mMm', 'mM..'], pal)]; }, noFeet: true },
  gyeongyo: { name: '경요', look: { top: 'dallyeong', bottom: 'okchima' },
    head: () => [...half([
      '..............K', '.............KK', '..........DOOOO', '........DOOoOOO', '.......DOOFFFFF', '......DOOFFFFFF', '......DOFFfFFFF',
      '.....DOOFfFFFFF', '.....DOFFFFFFFF', '.....DOFFFFFFFF', '.....DOFFFFFFFF', '.....DOFFFFEFFF', '.....DOFFFEFEFF',
      '.....DOFFFFFFFF', '.....DOFFBBFFFF', '.....DOFFFFFFFM', '.....DOOFFFFFFF', '......DOOFFFFFF', '......DDOOFFFFF',
      '.......DDOOOOOO', '.........DDDOOO', '............DDD', '.............KK', '............KKK'],
      { O: '#c8a040', o: '#f0d070', D: '#8a6a20', F: '#d8e4ec', f: '#ffffff', E: '#3a3a4a', B: '#f2b8c8', M: '#c06070', K: '#8a6a20' }),
      ...art(24, 12, ['T.', 'T.', 'tT', 'TT', 'Tt', '.T'], { T: '#c84040', t: '#e87070' })],
    body: () => { const pal = { D: '#8a6a20', O: '#c8a040', T: '#c84040', t: '#e87070' };
      return [...art(9, 32, ['OOOOOOOOOOOO', '.D........D.', 'D..........D'], pal), ...art(7, 29, ['T', 't'], pal), ...art(22, 29, ['T', 't'], pal)]; }, noFeet: true },
  pabong: { name: '파봉', look: { top: 'furvest', bottom: 'leatherboots' },
    paint: (x, y) => y >= 32 ? '#d85a48' : y >= 29 ? ((x + y) % 4 === 0 ? '#2a1e1a' : '#f0b040') : null,
    head: () => half([
      '.h...........K', '.hH.....K..K.KK', '..HH...KK.KKkKK', '..HHH.KKkKKKKKK', '...HHKKKKKKkKKK', '....HKKkKKKKKKK', '....KKKKKkKKKKK',
      '....KKKKKKKKKKK', '....KRRKKRKKRKK', '....RRRRRRRRRRR', '....RRRRRRRRRRR', '...RRRRRBBBRRRR', '...RRRRRRRBBRRR',
      '...RRRRRRREEPRR', '...RRRRRRRREERR', '...RRRRRRRRRRRR', '...RRRRRRRRRQQR', '...RRRRRRTRRRRR', '...RRMMMMTMMMMM',
      '...RRRMMMMMMMMM', '...QRRRRRRRRRRR', '....QRRRRRRRRRR', '.....QQQRRRRRRR', '........QQQQQQQ'],
      { R: '#d85a48', Q: '#a03a30', H: '#f0e4c8', h: '#c8b898', K: '#2a1e1a', k: '#4a3a30', E: '#ffe060', P: '#1a1010', B: '#2a1e1a', T: '#fffaf0', M: '#6a1a1a' }),
    body: () => { const fist = art(5, 27, ['.RR', 'RrRR', 'RRRR', '.QQ'], { R: '#d85a48', r: '#f08a70', Q: '#a03a30' }); return [...fist, ...mirror(fist)]; } },
  cheonsang: { name: '천상', look: { top: 'durumagi', bottom: 'chima' },
    head: () => half([
      '........LLLLLLL', '......LL', '........LLLLLLL', '', '............CCC', '..........wCCCC', '.........wWWCCC',
      '........wWWWWWW', '.......wWWWWWWW', '.......WWWWWWWW', '.......WWWWWWWW', '.......WWWWWWWW', '.......WWWWEEWW',
      '.......WWWWEGWW', '.......WWWWWWBB', '.......WWWWWWWb', '.......WWWWWWWW', '.......UWWWWWWW', '........UWWWWWW',
      '........UUWWWWW', '.........NNNNNN', '..........NNNNN', '...........WWWW', '..........cWWWW'],
      { W: '#f8f8f4', w: '#e2e4ec', U: '#c4c8d4', C: '#e04040', B: '#d8b850', b: '#8a7030', E: '#1a1a2a', G: '#ffffff', N: '#2a2a30', L: '#f0d060', c: '#dce8f4' }),
    body: () => { const pal = { c: '#eef4fa', C: '#c4d4e8' };
      const wing = art(3, 23, ['....wW', '..wWWW', '.wWWWU', 'wWWWN.', 'WWNN..', 'NN....'], { w: '#ffffff', W: '#eef0f4', U: '#c4c8d4', N: '#2a2a30' });
      return [...wing, ...mirror(wing), ...art(7, 32, ['..cccc..cccc..', 'cccCCccCCccccc', '.cCCCCCCCCCCc.'], pal)]; }, noFeet: true },
  geogoe: { name: '거괴', look: { top: 'hw_yak_vest', bottom: 'jogger' },
    paint: (x, y) => ['#8a7a6a', '#a8988a', '#8a7a6a', '#5e5248', '#8a7a6a'][(x * 3 + y * 2) % 5],
    head: () => [...half([
      '', '.........ssSSSS', '.......sSSSSSSS', '.....sSSSSSSSSs', '....sSSSSsSSSSS', '...SSSSSSSSSSSS', '..sSSSSSSDSSSSS',
      '..SSSSSSSSSSSSS', '.sSSSSSSSSSSSSS', '.SSSDDDDDDDSSSS', '.SSDDDDDDDDDDSS', '.SSSSSSSSSEeSSS', '.SSSSSSSSSSSDSS',
      '.sSSSSSSSSSSDSS', '.SSSSSSSSSSSSSS', '.SSSSSSSSSSSSSS', '.SSSRRRRRRRRRRR', '.SSSRtRRRRRRRRR', '.SSSSSSSSSSSSSS',
      '.DSSSSSSSSSSSSS', '..DSSSSSSSSsSSS', '..DDSSSSSSSSSSS', '...DDDSSSSSSSSS', '.....DDDDDDDDDD'],
      { S: '#8a7a6a', s: '#a8988a', D: '#5e5248', E: '#f0c040', e: '#1a1410', R: '#3a2a22', t: '#e8e0d0' }),
      ...art(5, 3, ['.mm', 'mMMm', 'MMm'], { M: '#5a8a3a', m: '#8ab860' }), [20, 7, '#5e5248'], [21, 8, '#5e5248'], [21, 9, '#5e5248']],
    body: () => { const pal = { S: '#8a7a6a', s: '#a8988a', D: '#5e5248' };
      const rock = art(4, 23, ['..sS.', '.sSSS', 'sSSDS', 'SSDS.', '.DS..'], pal);
      return [...rock, ...mirror(rock)]; } },

};

const hsl = h => { let [r, g, b] = [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255); const mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2; if (mx === mn) return [0, 0, l]; const d = mx - mn, s = l > .5 ? d / (2 - mx - mn) : d / (mx + mn); let hh = mx === r ? (g - b) / d + (g < b ? 6 : 0) : mx === g ? (b - r) / d + 2 : (r - g) / d + 4; return [hh * 60, s, l]; };
const hex = (h, s, l) => { const f = n => { const k = (n + h / 30) % 12, a = s * Math.min(l, 1 - l); return Math.round(255 * (l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1)))).toString(16).padStart(2, '0'); }; return '#' + f(0) + f(8) + f(4); };
const tint = (c, v) => { const [h, s, l] = hsl(c); if (s < .18 || l < .12 || l > .93) return c; return hex((h + (v.h || 0) + 360) % 360, Math.max(0, Math.min(1, s * (v.s ?? 1))), Math.max(0, Math.min(1, l + (v.l || 0)))); };
const A = (x, y, rows, pal) => ({ x, y, rows, pal });
const M2 = (x, y, rows, pal) => [A(x, y, rows, pal), A(W - x - Math.max(...rows.map(r => r.length)), y, rows.map(r => [...r].reverse().join('')), pal)];
const rect = (x0, y0, x1, y1) => { const o = []; for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) o.push([x, y]); return o; };
export const VARIANTS = {
  bigeum: [{ n: '갈색 부엉이' },
    { n: '붉은 깃', swap: { '#a8784a': '#c8503a', '#c89a64': '#e8805a', '#6e4a2c': '#8a2a20' }, mark: [...M2(9, 0, ['.R', 'RR', '.R'], { R: '#e8805a' })] },
    { n: '흰 점박이', swap: { '#a8784a': '#e8e4dc', '#c89a64': '#f8f6f0', '#6e4a2c': '#a8a094' }, mark: [A(7, 5, ['K...K....K', '..K...K...', 'K....K..K.', '..K......K'], { K: '#4a4038' }), A(18, 5, ['K...K', '..K..', 'K...K'], { K: '#4a4038' })] },
    { n: '파랑 눈테', swap: { '#a8784a': '#3a6ab0', '#c89a64': '#6a9ad8', '#6e4a2c': '#22406a', '#f6f0e6': '#f0f4f8' }, mark: [A(7, 12, ['KK.', '.K.'], { K: '#22406a' }), A(21, 12, ['.KK', '.K.'], { K: '#22406a' })] }],
  sugwi: [{ n: '청록 물귀' },
    { n: '줄무늬', mark: [A(7, 6, ['.TTTTTTTTTTTTTT.'], { T: '#3a8a86' }), A(5, 9, ['TTTTTTTTTTTTTTTTTTTT'], { T: '#3a8a86' })] },
    { n: '비단잉어', swap: { '#8fd0c8': '#f8f4ee', '#c0ece4': '#ffffff', '#5aa8a4': '#d8d0c8', '#4a9ac0': '#e86a30', '#a8dcf0': '#f8a870', '#4a9894': '#d8c0b0' }, mark: [A(8, 5, ['.OOO..', 'OOOOO.', '.OOOO.', '..OO..'], { O: '#e86a30' }), A(17, 8, ['OO.', 'OOO', '.OO'], { O: '#e86a30' })] },
    { n: '초롱 아귀', swap: { '#8fd0c8': '#2a3a5a', '#c0ece4': '#3a5078', '#5aa8a4': '#1a2438', '#4a9ac0': '#1a2438', '#a8dcf0': '#3a5078', '#f0d060': '#c8f0ff', '#4a9894': '#1a2438', '#24485a': '#c8f0ff' }, mark: [A(17, 0, ['..oO', '.L..', 'L...'], { o: '#fff8c0', O: '#f0d040', L: '#2a3a5a' })] }],
  gapgak: [{ n: '붉은 게' },
    { n: '흰 점 게', mark: [A(6, 5, ['..w......w..w...', 'w....w.......w..', '...w....w.w....w', '.w....w.....w...'], { w: '#f8e8d8' })] },
    { n: '푸른 가재', swap: { '#d0503a': '#3a6ab8', '#f08a5a': '#6a9ae0', '#9a3222': '#1e3a78', '#b84030': '#2a4a8a' }, mark: [...M2(0, 3, ['L..', '.L.', '..L'], { L: '#1e3a78' })] },
    { n: '소라 집게', swap: { '#d0503a': '#e8d0b0', '#f08a5a': '#f8ecd8', '#9a3222': '#b8906a' }, mark: [A(10, 4, ['..DDDDDDDD..', '.D........D.', 'D..DDDDDD..D', 'D.D......D.D', 'D.D..DD..D.D', 'D..D....D..D', '.D..DDDD..D.'], { D: '#9a6a40' })] }],
  mokryeong: [{ n: '푸른 잎' },
    { n: '가을 단풍', swap: { '#5aa040': '#d86a2a', '#8ac860': '#f0a040', '#3a7030': '#a83a1a' } },
    { n: '벚꽃', swap: { '#5aa040': '#f0b0c8', '#8ac860': '#fbe0ea', '#3a7030': '#d880a0' }, mark: [A(5, 5, ['w....w...w....w...w', '...w....w...w....w.', '.w...w.....w...w...'], { w: '#ffffff' })] },
    { n: '눈 쌓인 솔', swap: { '#5aa040': '#2e5a3a', '#8ac860': '#4a7a50', '#3a7030': '#1e3a28', '#a07850': '#7a5a40' }, mark: [A(6, 3, ['..wwwwwwwwwwwwwwww..', 'wwwwwwww....wwwwwwww', 'ww......ww......w..w'], { w: '#f4f8fc' })] }],
  yeonggwi: [{ n: '연보라 넋' },
    { n: '등불 넋', swap: { '#5ac8d8': '#f08a30', '#c8f6f8': '#fbd080', '#d8d4f0': '#f6e0c8', '#f0eefc': '#fff4e4', '#a8a0d0': '#d8b090' }, mark: [A(13, 0, ['.oo.', 'oOOo'], { o: '#fbd080', O: '#f08a30' })] },
    { n: '별빛 넋', swap: { '#d8d4f0': '#3a3a7a', '#f0eefc': '#5a5aa0', '#a8a0d0': '#24245a', '#2a2440': '#f8f0a0', '#ecb4d4': '#7a7ad0' }, mark: [A(7, 6, ['w.......w..', '....w......', '.......w...', '..w.......w'], { w: '#ffffff' }), A(11, 28, ['w...w', '..w..'], { w: '#ffffff' })] },
    { n: '붉은 인장', swap: { '#d8d4f0': '#f4f0ea', '#f0eefc': '#ffffff', '#a8a0d0': '#c8c0b4' }, mark: [A(13, 8, ['RRRR', 'R.RR', 'RR.R', 'RRRR'], { R: '#c83030' })] }],
  dokchung: [{ n: '보라 독충' },
    { n: '지네', swap: { '#8a5ab8': '#a83a28', '#b08ad8': '#d86a48', '#5e3a88': '#6a1a14', '#e0d040': '#f0a020' }, mark: [...M2(6, 25, ['QQ', '..', 'QQ', '..', 'QQ'], { Q: '#6a1a14' })] },
    { n: '눈알 애벌레', swap: { '#8a5ab8': '#6ab040', '#b08ad8': '#9ad870', '#5e3a88': '#3a7a2a', '#e0d040': '#f8e060' }, mark: [...M2(6, 6, ['.KK.', 'KYYK', 'KYKK', '.KK.'], { K: '#1a1a14', Y: '#f8e060' })] },
    { n: '붉은 모래시계', swap: { '#8a5ab8': '#2a2430', '#b08ad8': '#4a4058', '#5e3a88': '#141018', '#e0d040': '#2a2430', '#1a1020': '#e83030' }, mark: [A(13, 25, ['RRRR', '.RR.', '.RR.', 'RRRR'], { R: '#d82a2a' })] }],
  eunhyeong: [{ n: '검은 그림자' },
    { n: '붉은 여우', swap: { '#2e2a3a': '#c8602a', '#4a445c': '#e08a4a', '#1c1826': '#2a1a14' }, mark: [A(10, 15, ['..WWWWWWWW..', '.WWWWWWWWWW.', '..WWWNNWWW..', '...WWWWWW...', '....WWWW....', '.....WW.....'].map(r => r.slice(0)), { W: '#f8f0e4', N: '#2a1a14' }), ...M2(4, 2, ['P', 'PP'], { P: '#e8a0a0' })] },
    { n: '두 꼬리', swap: { '#f0d040': '#e84040', '#7a5a10': '#7a1010' }, mark: [A(3, 23, ['ww....', 'wKKk...', 'KKkKK..', '.KKKKK.', '..KKKKK', '...KKKK', '....KKK'], { K: '#2e2a3a', k: '#4a445c', w: '#d8d4e8' }), A(14, 6, ['ww'], { w: '#e8e4f0' })] },
    { n: '반달 회색', swap: { '#2e2a3a': '#6e6e7a', '#4a445c': '#9a9aa6', '#1c1826': '#2a2a34', '#f0d040': '#a8e0f0', '#7a5a10': '#2a5a7a' }, mark: [A(13, 5, ['.SS.', 'S...', 'S...', '.SS.'], { S: '#f8f0c8' }), ...M2(5, 13, ['D.', '.D', 'D.'], { D: '#3a3a44' })] }],
  gunchung: [{ n: '꿀벌' },
    { n: '말벌', swap: { '#f0c030': '#f08a20', '#f8e070': '#f8b850', '#c08a18': '#b85a10' }, mark: [...M2(6, 9, ['KK...', '..KKK'], { K: '#2a2018' })] },
    { n: '털 나방', swap: { '#f0c030': '#f0ece0', '#f8e070': '#ffffff', '#c08a18': '#c8bca8', '#2a2018': '#a89a80', '#cfe6f6': '#e8dcc0', '#f4fbff': '#f8f0e0' }, mark: [...M2(5, 0, ['F.F', '.FF', 'F.F'], { F: '#a89a80' })], clear: [] },
    { n: '청벌', swap: { '#f0c030': '#4a8ad8', '#f8e070': '#8ab8f0', '#c08a18': '#2a5aa0' }, mark: [A(8, 5, ['w.......w', '...w..w..'], { w: '#e0f0ff' })] }],
  geumju: [{ n: '돌 해태' },
    { n: '쌍뿔 금해치', swap: { '#9aa0a8': '#d8b060', '#c0c6cc': '#f0d890', '#6a7078': '#9a7830', '#4a7a6a': '#3a5a9a', '#8ab8a8': '#7a9ad8' }, clear: rect(12, 1, 17, 2), mark: [A(12, 2, ['SSSSSS'], { S: '#d8b060' }), ...M2(7, 0, ['.h', 'hH', 'HH'], { h: '#f0e0a0', H: '#d8c070' })] },
    { n: '이끼 석등', swap: { '#1a1418': '#e83030', '#ffffff': '#ffd0a0' }, mark: [A(4, 5, ['GG.......g.....', '.G..........GG.', '.........g...G.', 'g..............'], { G: '#5a8a3a', g: '#8ab860' }), A(19, 15, ['D.', '.D', '.D', 'D.'], { D: '#4a5058' })] },
    { n: '청동 사자', swap: { '#9aa0a8': '#5a9a88', '#c0c6cc': '#8ac8b4', '#6a7078': '#2e6a5a', '#4a7a6a': '#c8402a', '#8ab8a8': '#f07850', '#8a2a2a': '#3a1a1a' }, mark: [A(13, 26, ['.GG.', 'GgGG', 'GGGG', '.GG.'], { G: '#e0b030', g: '#fff0a0' })] }],
  gyeongyo: [{ n: '청동 거울' },
    { n: '옥 거울', swap: { '#c8a040': '#4aa880', '#f0d070': '#8ad8b0', '#8a6a20': '#2a6a50', '#d8e4ec': '#e0f4ec' }, mark: [A(8, 5, ['D.....', '.D....', '..D...', '..D...', '...D..'], { D: '#9ab8a8' }), A(18, 15, ['..D', '.D.', 'D..'], { D: '#9ab8a8' })] },
    { n: '옻칠 거울', swap: { '#c8a040': '#3a1a1a', '#f0d070': '#6a3a30', '#8a6a20': '#140a0a', '#d8e4ec': '#e8dcd0' }, mark: [A(7, 4, ['R...........R...', '................', 'R..............R'], { R: '#d83a3a' }), A(6, 12, ['R', '.', '.', 'R'], { R: '#d83a3a' }), A(23, 12, ['R', '.', '.', 'R'], { R: '#d83a3a' })] },
    { n: '달 새김', swap: { '#c8a040': '#b8c0cc', '#f0d070': '#eef2f8', '#8a6a20': '#7a8290', '#d8e4ec': '#c8d4e8' }, mark: [A(17, 5, ['.ww', 'w..', 'w..', '.ww'], { w: '#ffffff' })] }],
  pabong: [{ n: '붉은 도깨비' },
    { n: '외뿔 푸른', swap: { '#d85a48': '#4a6ad8', '#a03a30': '#2a3a98', '#f08a70': '#7a9af0' }, clear: [[1, 0], [1, 1], [2, 1], [2, 2], [3, 2], [2, 3], [3, 3], [4, 3], [3, 4], [4, 4], [4, 5]].flatMap(([x, y]) => [[x, y], [W - 1 - x, y]]), mark: [A(13, 0, ['.hh.', 'hHHh', 'HHHH'], { h: '#f0e4c8', H: '#c8b898' })] },
    { n: '범 무늬', swap: { '#d85a48': '#e8a040', '#a03a30': '#b87020', '#f08a70': '#f8c070' }, mark: [...M2(4, 10, ['KK..', '.KK.', '....', 'KK..', '.K..'], { K: '#2a1e1a' }), A(13, 9, ['.KK.', 'K..K'], { K: '#2a1e1a' })] },
    { n: '세 눈', swap: { '#d85a48': '#9a5ac8', '#a03a30': '#6a3a98', '#f08a70': '#c08af0' }, mark: [A(13, 9, ['.EE.', 'EPPE', '.EE.'], { E: '#ffe060', P: '#1a1010' })] }],
  cheonsang: [{ n: '흰 두루미' },
    { n: '구름 갓', clear: rect(0, 0, 29, 2), mark: [A(9, 0, ['..ccc..cc.', '.cCCCccCCc', 'ccCCCCCCCC'], { c: '#ffffff', C: '#dce8f4' }), A(19, 1, ['c', 'C'], { c: '#ffffff', C: '#dce8f4' }), ...M2(8, 15, ['R.', 'RR'], { R: '#e86a6a' })] },
    { n: '금빛 봉황', swap: { '#f8f8f4': '#f8d870', '#e2e4ec': '#e8b840', '#c4c8d4': '#c08a28', '#2a2a30': '#c83a2a', '#e04040': '#e85a20', '#eef0f4': '#f0c860', '#ffffff': '#fff0b0' }, clear: rect(0, 0, 29, 2), mark: [A(12, 0, ['..rr..', '.rRRr.', 'rRRRRr'], { r: '#f8a040', R: '#e85a20' })] },
    { n: '먹 두루미', swap: { '#f8f8f4': '#3a3a44', '#e2e4ec': '#54546a', '#c4c8d4': '#24242e', '#2a2a30': '#f8f8f4', '#f0d060': '#c8d0e0', '#eef0f4': '#3a3a44' }, mark: [A(9, 11, ['.WWWWWWWWWW.', 'WWWWWWWWWWWW', 'WWWWWWWWWWWW', '.WWWWWWWWWW.'], { W: '#f8f8f4' }), A(11, 12, ['EE', 'EG'], { E: '#1a1a2a', G: '#ffffff' }), A(17, 12, ['EE', 'GE'], { E: '#1a1a2a', G: '#ffffff' })] }],
  geogoe: [{ n: '바위 거인' },
    { n: '수정 거인', swap: { '#f0c040': '#80e0ff' }, mark: [A(8, 0, ['..c...', '.cC.c.', '.cCcC.'], { c: '#c8f0ff', C: '#5aa8d8' }), A(17, 0, ['.c....', 'cC.c..', 'cCcCc.'], { c: '#c8f0ff', C: '#5aa8d8' }), A(4, 22, ['.c', 'cC'], { c: '#c8f0ff', C: '#5aa8d8' })] },
    { n: '용암 거인', swap: { '#8a7a6a': '#3a3030', '#a8988a': '#4a4040', '#5e5248': '#241c1c', '#f0c040': '#ff6020', '#3a2a22': '#f07a20' }, mark: [A(6, 4, ['O.......', '.O......', '.O..O...', '..O.O...'], { O: '#f07a20' }), A(19, 13, ['O.', 'O.', '.O', '.O', 'O.'], { O: '#f07a20' }), A(11, 27, ['O..', '.OO', '...', 'O..'], { O: '#f07a20' })] },
    { n: '눈 덮인 거인', swap: { '#8a7a6a': '#8a92a0', '#a8988a': '#a8b0bc', '#5e5248': '#5a6270' }, mark: [A(4, 1, ['.....wwwwwwwwwwwwwwww.....', '...wwwwwwwwwwwwwwwwwwww...', '.wwwww..wwwwwwwwww..wwww..', 'ww........ww...........ww.'], { w: '#f4f8fc' }), A(5, 9, ['w.w...w.....w.w...w'], { w: '#d8ecf8' })] }],
};
const PP = { W: '#8a6a40', w: '#b08a58', B: '#c8a070', b: '#8a6a30', g: '#5aa040', G: '#8ac860', H: '#6a4a2a', M: '#5c6470', m: '#9aa4b0', L: '#a8aeb8', l: '#d8dce2', K: '#1a1418', P: '#f4ecd8', p: '#d8ccb0', Y: '#e86a9a', y: '#f4a8c4', N: '#2a3a6a', n: '#4a5a9a', S: '#f0d060', R: '#6a3a1a', U: '#d08a40', u: '#8a5020', Q: '#3a2010', F: '#9a6a38', O: '#2a1a10', o: '#ece4cc', T: '#b8862a', t: '#f0c860', D: '#5a3a1a', A: '#b8642a', a: '#e89a5a', Z: '#6a2e14', J: '#e8b830', j: '#fff0a0', V: '#2a3aa0', v: '#9ab0f0' };
export const PROPS = {
  oar: { name: '뱃사공 · 노', art: [20, 8, ['.ww.', 'wBBw', 'wBBw', 'wBBw', 'wBBw', 'wBBw', '.ww.', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.W..', '.ww.']] },
  basket: { name: '약초꾼 · 바구니', art: [19, 23, ['.gGgG..', 'gGgGgG.', 'H.GgG.H', '.H...H.', 'BbBbBbB', 'bBbBbBb', 'BbBbBbB', '.bBbBb.']] },
  hammer: { name: '대장장이 · 망치', art: [19, 19, ['MMMMMMm', 'MmmmmMm', 'MMMMMMm', '...H...', '...H...', '...H...', '...H...', '...H...', '...H...', '...H...', '...b...']] },
  pipa: { name: '악사 · 비파', art: [18, 12, ['...OOO...', '.OOOOOOO.', '...OOO...', '.OOOOOOO.', '...OOO...', '...UoU...', '...UUU...', '..uUoUu..', '..UUUUU..', '..uUoUu..', '.uUUUUUu.', '.UUUoUUU.', '.UQUUUQU.', 'uUUUUUUUu', 'UUUUUUUUU', 'UUUUUUUUU', 'uUUUUUUUu', 'uUOOOOOUu', '.uUUUUUu.', '..uuuuu..']] },
  ladle: { name: '요리사 · 국자', art: [20, 19, ['...lLLLL', '...LLLLL', '....LLL.', '...H....', '...H....', '..H.....', '..H.....', '.H......', '.H......', 'H.......', 'b.......']] },
  brush: { name: '글쟁이 · 붓과 종이', art: [21, 19, ['..H.', '..H.', '..H.', '..H.', '..H.', '.www', '.KKK', '.KKK', '..K.']], art2: [3, 26, ['bPPPPb', 'bPpPPb', 'bPPpPb', 'bPPPPb', 'bPpPPb']] },
  yarn: { name: '뜨개꾼 · 실타래', art: [19, 25, ['..m...m', '...m.m.', '.YYYmY.', 'YyYYyYY', 'YYyYYyY', 'YyYYyYY', '.YYyYY.']] },
  telescope: { name: '별지기 · 망원경', art: [12, 17, ['............JJ.', '...........aavv', '..........aaAAV', '..........jAAAA', '.........aAjAAZ', '........aAAAJZZ', '.......aAAAAZJ.', '.......jAAAZ...', '......aAJAZ....', '.....aAAZJ.....', '....jAAZ.......', '....aJZ........', '...jZ..........']] },
};
export function folkPixels(kind, opt = {}) {
  const k = KINDS[kind], px = avatarPixels(k.look).slice(), mine = new Set(), v = (VARIANTS[kind] || [])[opt.v || 0] || {};
  for (let i = 0; i < HEAD * W; i++) px[i] = null;
  if (k.noFeet) for (let i = 32 * W; i < H * W; i++) px[i] = null;
  if (k.paint) for (let y = HEAD; y < H; y++) for (let x = 0; x < W; x++) { const c = px[y * W + x]; if (c && c !== OUT) { const n = k.paint(x, y, c); if (n) px[y * W + x] = n; } }
  for (const [x, y, c] of [...k.head(), ...(k.body ? k.body() : [])]) { if (x < 0 || y < 0 || x >= W || y >= H) continue; px[y * W + x] = c; mine.add(y * W + x); }
  const sw = v.swap || {};
  for (let i = 0; i < px.length; i++) if (px[i] && px[i] !== OUT) px[i] = sw[px[i]] || tint(px[i], v);
  for (const [x, y] of v.clear || []) { px[y * W + x] = null; mine.delete(y * W + x); }
  for (const m of v.mark || []) for (const [x, y, c] of art(m.x, m.y, m.rows, m.pal)) { if (x < 0 || y < 0 || x >= W || y >= H) continue; px[y * W + x] = c; mine.add(y * W + x); }
  const pr = PROPS[opt.prop];
  if (pr) for (const a of [pr.art, pr.art2].filter(Boolean)) for (const [x, y, c] of art(a[0], a[1], a[2], PP)) { if (x < 0 || y < 0 || x >= W || y >= H) continue; px[y * W + x] = c; mine.add(y * W + x); }
  const out = px.slice();
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (px[y * W + x]) continue;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => x + dx >= 0 && x + dx < W && mine.has((y + dy) * W + x + dx))) out[y * W + x] = OUT;
  }
  return out;
}
export const FW = W, FH = H;
const IMG = new Map();
export function folkImage(kind, { v = 0, prop = null, scale = 4 } = {}) {
  if (!KINDS[kind]) return '';
  const key = `${kind}|${v}|${prop}|${scale}`;
  if (IMG.has(key)) return IMG.get(key);
  const px = folkPixels(kind, { v, prop }), c = document.createElement('canvas');
  c.width = W * scale; c.height = H * scale;
  const g = c.getContext('2d');
  px.forEach((col, i) => { if (col) { g.fillStyle = col; g.fillRect((i % W) * scale, Math.floor(i / W) * scale, scale, scale); } });
  const url = c.toDataURL();
  IMG.set(key, url);
  return url;
}
