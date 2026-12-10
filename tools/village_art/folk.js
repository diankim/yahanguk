import { avatarPixels } from '../../assets/js/housing/avatarsprite.js';

const OUT = '#1a120e', W = 30, H = 36, HEAD = 24;
const art = (x0, y0, rows, pal) => { const out = []; rows.forEach((r, y) => [...r].forEach((ch, x) => { if (ch !== '.' && pal[ch]) out.push([x0 + x, y0 + y, pal[ch]]); })); return out; };
const half = (rows, pal) => art(0, 0, rows.map(r => r.padEnd(15, '.') + [...r.padEnd(15, '.')].reverse().join('')), pal);
const mirror = pts => pts.map(([x, y, c]) => [W - 1 - x, y, c]);

export const KINDS = {
  bigeum: { name: '비금', look: { top: 'jeoksam', bottom: 'haengjeon' },
    head: () => half([
      '', '.............F', '............Ff', '......F....FFfF', '......FF.FFFFFF', '......FfFFFfFFF', '.....FFFFFFFFFF',
      '.....FFFfFFFFfF', '.....FFFFWWWFFF', '.....FFWWWWWWWF', '.....FWWWWWWWWW', '.....FWWEEEWWWW', '.....FWEEEEEWWW',
      '.....FWEGEEEWWW', '.....FWEEEEEWWW', '.....FWWEEEWWWB', '.....FFWWWWWWWb', '.....FFWPWWWWWW', '......FFWWWWWWW',
      '......FFFWWWWWW', '.......FFFWWWWW', '........FFFFFFF', '..........fFFFF', '...........FFFF'],
      { F: '#a8784a', f: '#c89a64', W: '#f6f0e6', w: '#e2d8c6', E: '#1e1820', G: '#ffffff', B: '#f0a030', b: '#b86a18', P: '#f2b8a8' }),
    body: () => { const pal = { F: '#a8784a', f: '#c89a64', D: '#6e4a2c', B: '#f0a030', b: '#b86a18' };
      const wing = art(4, 24, ['...fF', '..fFF', '.fFFF', 'fFDFF', 'FDFDF', 'DFDF.', 'D.D..'], pal);
      const foot = art(9, 33, ['B.B.B', '.bbb.'], pal);
      return [...wing, ...mirror(wing), ...foot, ...mirror(foot)]; }, noFeet: true },
  sugwi: { name: '수귀', look: { top: 'galot', bottom: 'ug_kelp_skirt' },
    head: () => half([
      '..............F', '.............fF', '............fFF', '...........fFFF', '..........SSfFF', '........SSSSSfF', '.......sSSsSSSS',
      '......SSSSSSsSS', '......SSsSSSSSS', '.....SSSSSSSSSS', '.....SSSSSSSSSS', '...ffSSSSSSSSSS', '..fFFSSYYYYSSSS',
      '..ffFSYYEEYSSSS', '...fFSYEGEYSSSS', '....FSYEEEYSSSS', '.....SSYYYSSSSS', '.....SCSSSSSSSS', '.....SSCSSSSSSS',
      '.....TSCSSSMMMM', '......TSSSSSSSS', '.......TTSSSSSS', '.........TTTTTT', '...........TTTT'],
      { S: '#8fd0c8', s: '#c0ece4', T: '#5aa8a4', F: '#4a9ac0', f: '#a8dcf0', Y: '#f0d060', E: '#1a2030', G: '#ffffff', C: '#4a9894', M: '#24485a' }),
    body: () => { const pal = { F: '#4a9ac0', f: '#a8dcf0' };
      const fin = art(6, 27, ['.fF', 'fFF', '.fF'], pal);
      return [...fin, ...mirror(fin)]; } },
  gapgak: { name: '갑각', look: { top: 'guard', bottom: 'guard' },
    head: () => half([
      '....WWW', '....WEE', '.....A', '.....A....RRRRR', '.....A..RRRRrRR', '......ARRrrRRRR', '....RRRRrRRRRRR',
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
      '.......BBbBBBBB', '.......BBBBBDBB', '.......BEEEBBBB', '.......BEYEBBBB', '.......BEEEBBDB', '.......BBBBBBBB',
      '.......DBBBBBEE', '.......BBbBBBEE', '.......DBBBBBBB', '.......DDBBBBBB', '..........DDDDD'],
      { G: '#5aa040', g: '#8ac860', H: '#3a7030', B: '#a07850', b: '#c09a6a', D: '#6a4a2a', E: '#241810', Y: '#c8f070', T: '#6a4a2a' }),
      [19, 5, '#f0a0b8'], [20, 4, '#f0a0b8'], [21, 5, '#f0a0b8'], [20, 5, '#f8e070'], [8, 8, '#f0a0b8']],
    body: () => { const pal = { T: '#6a4a2a', G: '#5aa040' };
      const twig = art(6, 23, ['.gG.', 'gGGG', 'GHGG', '.GH.'], { ...pal, g: '#8ac860', H: '#3a7030' });
      return [...twig, ...mirror(twig)]; } },
  yeonggwi: { name: '영귀', look: { top: 'doroni', bottom: 'chima' },
    head: () => [...half([
      '..............l', '.............lL', '.............vV', '............vVV', '...........vVVV', '.........vvVVVV', '.......vvVVVVVV',
      '......vVVVVVVVV', '.....vVVVVVVVVV', '.....VVVVVVVVVV', '....vVVVVVVVVVV', '....VVVVVVVVVVV', '....VVVVVVVVVVV',
      '....VVVEEEVVVVV', '....VVEEEEEVVVV', '....VVVEEEVVVVV', '....VVBBVVVVVVV', '....VVVVVVVVVVM', '....UVVVVVVVVVV',
      '.....UVVVVVVVVV', '.....UUVVVVVVVV', '......UUUVVVVVV', '........UUUUUUU', '..........UUUUU'],
      { V: '#d8d4f0', v: '#f0eefc', U: '#a8a0d0', E: '#2a2440', B: '#ecb4d4', M: '#6a5a90', L: '#5ac8d8', l: '#c8f6f8' }),
      [16, 0, '#5ac8d8'], [17, 1, '#5ac8d8'], [15, 0, null]].filter(p => p[2]),
    body: () => { const pal = { V: '#d8d4f0', U: '#a8a0d0', L: '#5ac8d8', l: '#c8f6f8' };
      return [...art(9, 32, ['VVVVVVVVVVVV', '.UVVVVVVVV..', '...UUVVVV...', '.....UUV....'], pal), ...art(2, 19, ['.l', 'lL', 'LL'], pal), ...art(25, 27, ['l', 'L'], pal)]; }, noFeet: true },
  dokchung: { name: '독충', look: { top: 'shadow', bottom: 'shadow' },
    head: () => half([
      '......J', '.......J', '........J.ppPP', '.......pPPPPPPP', '......pPPPPPPPP', '.....YYYYYYYYYY', '.....PPPPPPPPPP',
      '....pPPPPPPPPPP', '....PPPPPPPPPPP', '....YYYYYYYYYYY', '....PPPPPPPPPPP', '...PPPPPPPPPPPP', '...PPPEEEPPPPPP',
      '...PPEEGEPPEPPP', '...PPEEEEPPPPPP', '...PPPEEPPPPPPP', '...PPPPPPPPPPPP', '...QPPPPPPPPJPP', '...QPPPPPPPPJJP',
      '....QPPPPPPPPJP', '....QQPPPPPPPPP', '.....QQPPPPPPPP', '.......QQQQQQQQ', '..........QQQQQ'],
      { P: '#8a5ab8', p: '#b08ad8', Q: '#5e3a88', Y: '#e0d040', E: '#1a1020', G: '#ffffff', J: '#3a2a2a' }) },
  eunhyeong: { name: '은형', look: { top: 'shadowrobe', bottom: 'inkpleat' },
    head: () => half([
      '...K', '...KK', '...KkK', '...KkkK', '...KkkKK', '...KkKKKKKKKKKK', '...KKKKKKKKKKKK',
      '....KKKKKKKKKKK', '....KKKKKKKKKKK', '....KKKKKKKKKKK', '....KKKYYYKKKKK', '....KKKYyYYKKKK', '.....KKKKYYKKKK',
      '.....KKKKKKKKKK', '.....KKKKKKKKKK', '......KKKKKKKKK', '......kKKKKKKKK', '.......kKKKKKNN', '........kKKKKKK',
      '.........kKKKKK', '...........kKKK', '.............KK', '............kKK', '..........kKKKK'],
      { K: '#2e2a3a', k: '#4a445c', N: '#1c1826', Y: '#f0d040', y: '#7a5a10' }),
    body: () => { const pal = { S: '#6a6480', s: '#8a84a0' };
      return [...art(7, 30, ['s.', 'Ss', '.S'], pal), ...art(21, 29, ['.s', 'sS', 'S.'], pal)]; } },
  gunchung: { name: '군충', look: { top: 'apron', bottom: 'shorts' },
    head: () => half([
      '......AA', '......AA', '........A', '.........A.yYYY', '.........yYYYYY', '.......yYYYYYYY', '......YYYYYYYYY',
      '.....YKKKKKKKKK', '....YKKKKKKKKKK', '....YYYYYYYYYYY', '...YYYYYYYYYYYY', '...EEEEYYYYYYYY', '..EEeEEYYYYYYYY',
      '..EeEEEYYYYYYYY', '..EEEEEYYYYYYYY', '...EEEYYYYYYYYY', '...YYYYYYYYYYYY', '...YYYPPYYYYYYM', '....ZYYYYYYYYYY',
      '....ZZYYYYYYYYY', '.....ZZYYYYYYYY', '.......ZZZZZZZZ', '..........ZZZZZ', '...........ZZZZ'],
      { Y: '#f0c030', y: '#f8e070', Z: '#c08a18', K: '#2a2018', E: '#2a2030', e: '#7a7aa8', P: '#f0a080', M: '#6a3a1a', A: '#2a2018' }),
    body: () => { const pal = { W: '#cfe6f6', w: '#f4fbff' };
      const wing = art(4, 21, ['.wW', 'wWW', 'WWw', '.W.'], pal);
      return [...wing, ...mirror(wing)]; } },
  geumju: { name: '금주', look: { top: 'magoja', bottom: 'haengjeon' },
    head: () => half([
      '', '.............hH', '...mm..mm...SHH', '..mMMmmMMmmSSSS', '..MMMMMMMMSSSSS', '.mMMSSSSSSSSsSS', '.MMSSsSSSSSSSSS',
      '.mMSSSSSSSSSSSS', '.MMSDDDSSSSSSSS', '.mMSWWWWSSSSSSS', '.MMWWEEWWSSSSSS', '.mMWEEEEWSSSSSS', '.MMWEEEEWSSSSSS',
      '.mMSWWWWSSSSSSS', '.MMSSSSSSSSsDDD', '.mMSSSSSSSSSDDD', '.MMSSSSSSSSSSSS', '.mMSRRRRRRRRRRR', '.MMSRTRTTTTTTTT',
      '.mMSSRRRRRRRRRR', '..MMSSSSSSSSSSS', '..mMMDSSSSSSSSS', '...mMMDDDDDDDDD', '.....mMMMMMMMMM'],
      { S: '#9aa0a8', s: '#c0c6cc', D: '#6a7078', M: '#4a7a6a', m: '#8ab8a8', W: '#ffffff', E: '#1a1418', T: '#f8f4e8', R: '#8a2a2a', H: '#d8c070', h: '#f0e0a0' }) },
  gyeongyo: { name: '경요', look: { top: 'dallyeong', bottom: 'okchima' },
    head: () => [...half([
      '..............K', '.............KK', '..........DOOOO', '........DOOoOOO', '.......DOOFFFFF', '......DOOFFFFFF', '......DOFFfFFFF',
      '.....DOOFfFFFFF', '.....DOFFFFFFFF', '.....DOFFFFFFFF', '.....DOFFFFFFFF', '.....DOFFEFFFFF', '.....DOFEFEFFFF',
      '.....DOFFFFFFFF', '.....DOFBBFFFFF', '.....DOFFFFFFFM', '.....DOOFFFFFFF', '......DOOFFFFFF', '......DDOOFFFFF',
      '.......DDOOOOOO', '.........DDDOOO', '............DDD', '.............KK', '............KKK'],
      { O: '#c8a040', o: '#f0d070', D: '#8a6a20', F: '#d8e4ec', f: '#ffffff', E: '#3a3a4a', B: '#f2b8c8', M: '#c06070', K: '#8a6a20' }),
      ...art(24, 12, ['T.', 'T.', 'tT', 'TT', 'Tt', '.T'], { T: '#c84040', t: '#e87070' })] },
  pabong: { name: '파봉', look: { top: 'furvest', bottom: 'leatherboots' },
    head: () => half([
      '.h...........K', '.hH.....K..K.KK', '..HH...KK.KKkKK', '..HHH.KKkKKKKKK', '...HHKKKKKKkKKK', '....HKKkKKKKKKK', '....KKKKKkKKKKK',
      '....KKKKKKKKKKK', '....KRRKKRKKRKK', '....RRRRRRRRRRR', '....RRRRRRRRRRR', '...RRBBBRRRRRRR', '...RRRRBBRRRRRR',
      '...RREEPRRRRRRR', '...RRREERRRRRRR', '...RRRRRRRRRRRR', '...RRRRRRRRRQQR', '...RRRRTRRRRRRR', '...RRMMTMMMMMMM',
      '...RRRMMMMMMMMM', '...QRRRRRRRRRRR', '....QRRRRRRRRRR', '.....QQQRRRRRRR', '........QQQQQQQ'],
      { R: '#d85a48', Q: '#a03a30', H: '#f0e4c8', h: '#c8b898', K: '#2a1e1a', k: '#4a3a30', E: '#ffe060', P: '#1a1010', B: '#2a1e1a', T: '#fffaf0', M: '#6a1a1a' }) },
  cheonsang: { name: '천상', look: { top: 'durumagi', bottom: 'chima' },
    head: () => half([
      '........LLLLLLL', '......LL', '........LLLLLLL', '', '............CCC', '..........wCCCC', '.........wWWCCC',
      '........wWWWWWW', '.......wWWWWWWW', '.......WWWWWWWW', '.......WWWWWWWW', '.......WWWWWWWW', '.......WWEEWWWW',
      '.......WWEGWWWW', '.......WWWWWWBB', '.......WWWWWWWb', '.......WWWWWWWW', '.......UWWWWWWW', '........UWWWWWW',
      '........UUWWWWW', '.........NNNNNN', '..........NNNNN', '...........WWWW', '..........cWWWW'],
      { W: '#f8f8f4', w: '#e2e4ec', U: '#c4c8d4', C: '#e04040', B: '#d8b850', b: '#8a7030', E: '#1a1a2a', G: '#ffffff', N: '#2a2a30', L: '#f0d060', c: '#dce8f4' }),
    body: () => { const pal = { c: '#eef4fa', C: '#c4d4e8' };
      return art(7, 32, ['..cccc..cccc..', 'cccCCccCCccccc', '.cCCCCCCCCCCc.'], pal); }, noFeet: true },
  geogoe: { name: '거괴', look: { top: 'hw_yak_vest', bottom: 'jogger' },
    head: () => [...half([
      '', '.........ssSSSS', '.......sSSSSSSS', '.....sSSSSSSSSs', '....sSSSSsSSSSS', '...SSSSSSSSSSSS', '..sSSSSSSDSSSSS',
      '..SSSSSSSSSSSSS', '.sSSSSSSSSSSSSS', '.SSSDDDDDDDSSSS', '.SSDDDDDDDDDDSS', '.SSSSEeSSSSSSSS', '.SSSSSSSSSSSDSS',
      '.sSSSSSSSSSSDSS', '.SSSSSSSSSSSSSS', '.SSSSSSSSSSSSSS', '.SSSRRRRRRRRRRR', '.SSSRtRRRRRRRRR', '.SSSSSSSSSSSSSS',
      '.DSSSSSSSSSSSSS', '..DSSSSSSSSsSSS', '..DDSSSSSSSSSSS', '...DDDSSSSSSSSS', '.....DDDDDDDDDD'],
      { S: '#8a7a6a', s: '#a8988a', D: '#5e5248', E: '#f0c040', e: '#1a1410', R: '#3a2a22', t: '#e8e0d0' }),
      ...art(5, 3, ['.mm', 'mMMm', 'MMm'], { M: '#5a8a3a', m: '#8ab860' }), [20, 7, '#5e5248'], [21, 8, '#5e5248'], [21, 9, '#5e5248']],
    body: () => { const pal = { S: '#8a7a6a', s: '#a8988a', D: '#5e5248' };
      const rock = art(5, 23, ['.sS.', 'sSSS', 'SSDS', '.DS.'], pal);
      return [...rock, ...mirror(rock)]; } },

};

export function folkPixels(kind) {
  const k = KINDS[kind], px = avatarPixels(k.look).slice(), mine = new Set();
  for (let i = 0; i < HEAD * W; i++) px[i] = null;
  if (k.noFeet) for (let i = 32 * W; i < H * W; i++) px[i] = null;
  for (const [x, y, c] of [...k.head(), ...(k.body ? k.body() : [])]) { if (x < 0 || y < 0 || x >= W || y >= H) continue; px[y * W + x] = c; mine.add(y * W + x); }
  const out = px.slice();
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (px[y * W + x]) continue;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => x + dx >= 0 && x + dx < W && mine.has((y + dy) * W + x + dx))) out[y * W + x] = OUT;
  }
  return out;
}
export const FW = W, FH = H;
