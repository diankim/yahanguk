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
