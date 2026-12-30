const { chromium } = require('playwright');
const OUT = process.argv[2] || __dirname;
const f = n => Math.round(n * 10) / 10;
const JOBC = { banyo: '#7a8fd0', mudo: '#d98a4a', jeom: '#f7d81a', hwaseung: '#e0564f', dohwa: '#badb35' };
const CSS = `
:root{--bg:#0c0a0e;--surface:#16131a;--surface-2:#1e1a23;--line:#2e2733;--text:#efe7da;--muted:#a39889;--accent:#c8432d;--gold:#d1a65a;--ok:#5fb98a;--hp:#d4584c;--mp:#6c8fe0;--sp:#b07ae0;--er:#8b6fbf}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font-family:'WenQuanYi Zen Hei',sans-serif;font-size:13px;line-height:1.45}
.top{display:flex;align-items:center;gap:10px;padding:8px 14px;border-bottom:1px solid var(--line);background:var(--surface)}
.top b{font-size:16px}.top .mode{color:var(--gold);font-size:12px;border:1px solid var(--gold);padding:1px 6px;border-radius:9px}
.ladder{display:flex;gap:4px;margin-left:12px}.ladder span{font-size:11px;padding:2px 7px;border:1px solid var(--line);border-radius:3px;color:var(--muted)}
.ladder span.on{border-color:var(--hp);color:var(--text);background:#2a161a}.ladder span.done{opacity:.45}
.wrap{display:grid;grid-template-columns:1.45fr 1fr;gap:10px;padding:10px}
.panel{background:var(--surface);border:1px solid var(--line);border-radius:6px;padding:8px 10px}
.gauge{display:flex;align-items:center;gap:8px;margin-bottom:6px}.gauge .bar{flex:1;height:16px;background:#241417;border:1px solid var(--line);border-radius:3px;position:relative;overflow:hidden}
.gauge .bar i{position:absolute;inset:0;width:var(--w);background:linear-gradient(90deg,#8e2f2a,#d4584c)}.gauge .bar em{position:absolute;right:6px;top:0;font-style:normal;font-size:11px}
.gauge .cut{position:absolute;top:-2px;bottom:-2px;width:2px;background:var(--gold)}
.duo{display:flex;gap:10px;align-items:flex-start}.band{flex:0 0 210px;background:var(--surface-2);border:1px solid var(--line);border-radius:6px;padding:8px}
.band .rnd{font-size:12px;color:var(--muted)}.band .rnd b{font-size:28px;color:var(--text);margin-right:4px}
.band .bar2{height:5px;background:var(--line);border-radius:3px;margin:4px 0 8px}.band .bar2 i{display:block;height:5px;width:60%;background:var(--gold);border-radius:3px}
.chips{display:flex;flex-wrap:wrap;gap:4px}.chip{font-size:11px;padding:2px 7px;border:1px solid var(--line);border-radius:10px;background:var(--bg)}
.chip.due{border-color:var(--hp);color:#ffb2a8}.chip.gold{border-color:var(--gold);color:var(--gold)}
.mine{margin-top:8px;font-size:12px;color:var(--muted)}.mine b{color:var(--gold)}
.acts{display:flex;gap:6px;margin-top:8px;flex-wrap:wrap}.btn{border:1px solid var(--line);background:var(--surface-2);color:var(--text);padding:7px 12px;border-radius:5px;font-size:13px}
.btn.sp{border-color:var(--gold);color:var(--gold)}.btn.sp.due{border-color:var(--hp);color:#ffb2a8;background:#2a161a}
.skills{display:grid;grid-template-columns:repeat(4,1fr);gap:5px;margin-top:6px}.skills .btn{padding:5px 6px;font-size:11.5px;text-align:center}
.mem{display:flex;flex-direction:column;gap:6px}.m{border:1px solid var(--line);border-left:4px solid var(--jb);border-radius:4px;padding:5px 8px;background:var(--surface-2)}
.m .n{display:flex;justify-content:space-between}.m .n b{font-size:13px}.m .n small{color:var(--muted)}.m .hp{height:8px;background:#241417;border-radius:2px;margin-top:3px}.m .hp i{display:block;height:8px;width:var(--w);background:var(--hp);border-radius:2px}
.m .fx{font-size:11px;color:var(--muted);margin-top:2px}.m.me{outline:1px solid var(--gold)}
.note{font-size:11px;color:var(--muted);margin-top:8px;border-top:1px dashed var(--line);padding-top:6px}
svg text{font-family:'WenQuanYi Zen Hei',sans-serif}
.lg{display:flex;flex-wrap:wrap;gap:4px 12px;font-size:11px;color:var(--muted);margin-top:6px}.lg i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:4px;vertical-align:-1px}
.cap{font-size:12px;color:var(--gold);margin:2px 0 4px}
`;
const defs = `<defs>
<marker id="ar" viewBox="0 0 10 10" refX="5" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="#9fd0ff"/></marker>
<pattern id="frostp" width="10" height="10" patternUnits="userSpaceOnUse"><path d="M5 0v10M0 5h10M1.5 1.5l7 7M8.5 1.5l-7 7" stroke="#e8f4ff" stroke-width=".7" opacity=".55"/></pattern>
<pattern id="hatch" width="8" height="8" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><line x1="0" y1="0" x2="0" y2="8" stroke="#d4584c" stroke-width="2" opacity=".55"/></pattern>
</defs>`;
function token(x, y, job, label, opt = {}) {
  const c = JOBC[job];
  let s = `<g>${opt.me ? `<circle cx="${f(x)}" cy="${f(y)}" r="19" fill="none" stroke="#d1a65a" stroke-width="3"/>` : ''}<circle cx="${f(x)}" cy="${f(y)}" r="15" fill="${c}" stroke="#0c0a0e" stroke-width="2"/><text x="${f(x)}" y="${f(y + 4.5)}" text-anchor="middle" font-size="12" font-weight="900" fill="#0c0a0e">${label}</text></g>`;
  if (opt.half) s += `<g><circle cx="${f(x + 13)}" cy="${f(y - 15)}" r="8" fill="#0c0a0e" stroke="#d1a65a" stroke-width="1.5"/><path d="M${f(x + 13)} ${f(y - 22)} a7 7 0 0 ${opt.half === 'L' ? 0 : 1} 0 14z" fill="#d1a65a"/></g>`;
  if (opt.frost) s += frost(x, y, opt.frost);
  return s;
}
function frost(x, y, n) {
  let s = `<circle cx="${f(x)}" cy="${f(y)}" r="${n >= 2 ? 20 : 18}" fill="${n >= 2 ? 'rgba(220,240,255,.35)' : 'none'}" stroke="#e8f4ff" stroke-width="${n >= 2 ? 3 : 1.5}"/>`;
  for (let i = 0; i < (n >= 2 ? 6 : 3); i++) { const a = (i * 60 - 90) * Math.PI / 180; const x1 = x + Math.cos(a) * 20, y1 = y + Math.sin(a) * 20, x2 = x + Math.cos(a) * 27, y2 = y + Math.sin(a) * 27; s += `<line x1="${f(x1)}" y1="${f(y1)}" x2="${f(x2)}" y2="${f(y2)}" stroke="#e8f4ff" stroke-width="2"/><circle cx="${f(x2)}" cy="${f(y2)}" r="2" fill="#e8f4ff"/>`; }
  return s;
}
function numTag(x, y, n, due, col) {
  const c = due ? '#d4584c' : (col || '#d1a65a');
  return `<g><circle cx="${f(x)}" cy="${f(y)}" r="10" fill="#0c0a0e" stroke="${c}" stroke-width="2.5"/><text x="${f(x)}" y="${f(y + 4.5)}" text-anchor="middle" font-size="12.5" font-weight="900" fill="${c}">${n}</text></g>`;
}
function orderN(x, y, n, col = '#d1a65a') { return `<g><circle cx="${f(x)}" cy="${f(y)}" r="9" fill="#0c0a0e" stroke="${col}" stroke-width="2"/><text x="${f(x)}" y="${f(y + 4)}" text-anchor="middle" font-size="11.5" font-weight="900" fill="${col}">${n}</text></g>`; }
function wave(x, y, ang, due) {
  let s = ''; for (let k = 0; k < 3; k++) { const d = k * 8; s += `<path d="M-8 ${-6 + 0} q4 -4 8 0 t8 0" transform="translate(${f(x)} ${f(y)}) rotate(${ang}) translate(${-8 + d} 0) rotate(90)" fill="none" stroke="${due ? '#9fd0ff' : '#6ea7d8'}" stroke-width="2" opacity="${0.45 + k * 0.25}"/>`; }
  return s;
}
function chev(x, y, ang, col = '#c9a86a') { let s = ''; for (let k = 0; k < 3; k++) s += `<path d="M-4 -6 L3 0 L-4 6" transform="translate(${f(x)} ${f(y)}) rotate(${ang}) translate(${(k - 1) * 7} 0)" fill="none" stroke="${col}" stroke-width="2.4" opacity="${0.45 + k * 0.25}"/>`; return s; }

function gyeopBoard(opt = {}) {
  const S = 64, P = 14, W = 7, H = 5, TOP = 0;
  const at = c => { const x = (c - 1) % W + 1, y = Math.floor((c - 1) / W) + 1; return [P + (x - 0.5) * S, P + TOP + (y - 0.5) * S]; };
  const xy = c => [(c - 1) % W + 1, Math.floor((c - 1) / W) + 1];
  const gone = new Set(opt.gone || []), edge = new Set(opt.edge || []), zone = opt.zone || {};
  let s = '';
  for (let c = 1; c <= 35; c++) {
    const [x, y] = xy(c), [cx, cy] = at(c);
    if (y === 1 && x >= 3 && x <= 5) continue;
    let fill = x < 4 ? '#1f2530' : x > 4 ? '#2a2018' : '#0d2233', stroke = x < 4 ? '#3d4a5c' : x > 4 ? '#5a4330' : '#24506e';
    if (gone.has(c)) { fill = '#071520'; stroke = '#1d3d55'; }
    s += `<rect x="${f(cx - S / 2 + 2)}" y="${f(cy - S / 2 + 2)}" width="${S - 4}" height="${S - 4}" rx="5" fill="${fill}" stroke="${stroke}" stroke-width="1.5" ${gone.has(c) ? 'stroke-dasharray="3 3"' : ''}/>`;
    if (x === 4 && y > 1) s += `<path d="M${f(cx - 20)} ${f(cy - 8)} q5 -5 10 0 t10 0 t10 0 t10 0 M${f(cx - 20)} ${f(cy + 8)} q5 -5 10 0 t10 0 t10 0 t10 0" fill="none" stroke="#3f86b4" stroke-width="1.5" opacity=".7"/>`;
    if (x !== 4 && !gone.has(c)) { if (x < 4) s += `<path d="M${f(cx - 22)} ${f(cy + 14)}h44M${f(cx - 22)} ${f(cy - 2)}h44" stroke="#2b3544" stroke-width="1"/>`; else s += `<path d="M${f(cx - 10)} ${f(cy - 24)}v48M${f(cx + 10)} ${f(cy - 24)}v48" stroke="#3a2c20" stroke-width="1"/>`; }
    if (edge.has(c)) s += `<rect x="${f(cx - S / 2 + 4)}" y="${f(cy - S / 2 + 4)}" width="${S - 8}" height="${S - 8}" rx="4" fill="url(#hatch)" stroke="#d4584c" stroke-width="2.5" stroke-dasharray="6 4"/>`;
    if (zone[c] != null) s += `<rect x="${f(cx - S / 2 + 3)}" y="${f(cy - S / 2 + 3)}" width="${S - 6}" height="${S - 6}" rx="5" fill="rgba(212,88,76,.38)" stroke="#d4584c" stroke-width="2"/><path d="M${f(cx - 12)} ${f(cy + 2)} l12 -10 l12 10 z" fill="#8a6a44" stroke="#1a1410"/>` + numTag(cx + 18, cy - 18, zone[c], zone[c] === '!');
  }
  const [b0x, b0y] = at(3), [b1x] = at(5);
  s += `<g><rect x="${f(b0x - S / 2 + 2)}" y="${f(b0y - S / 2 + 2)}" width="${f(b1x - b0x + S - 4)}" height="${S - 4}" rx="16" fill="#241820" stroke="#a5524a" stroke-width="2.5"/>
  <circle cx="${f((b0x + b1x) / 2 - 18)}" cy="${f(b0y - 2)}" r="13" fill="none" stroke="#8aa4c8" stroke-width="2.5"/><rect x="${f((b0x + b1x) / 2 + 6)}" y="${f(b0y - 14)}" width="24" height="24" fill="none" stroke="#c9a06a" stroke-width="2.5"/>
  <text x="${f((b0x + b1x) / 2)}" y="${f(b0y + 24)}" text-anchor="middle" font-size="12" font-weight="800" fill="#d1a65a">겹성</text></g>`;
  for (const [c, lab] of [[17, '쇠'], [19, '나무']]) { const [cx, cy] = at(c); s += `<rect x="${f(c === 17 ? cx + 16 : cx - 30)}" y="${f(cy - 4)}" width="14" height="8" rx="2" fill="${c === 17 ? '#8aa4c8' : '#a07850'}"/><text x="${f(cx)}" y="${f(cy - 34 + 8)}" text-anchor="middle" font-size="9.5" fill="#a39889">${lab} 빗장</text>`; }
  if (opt.wedge) for (const [c, lab] of opt.wedge) { const [cx, cy] = at(c); s += `<circle cx="${f(cx)}" cy="${f(cy)}" r="27" fill="none" stroke="${lab === '!' ? '#d4584c' : '#d1a65a'}" stroke-width="3.5"/>` + (String(lab).match(/^[①②③④]/) ? lab.split('').map((q, i) => orderN(cx - 20 + i * 0, cy + 22 - i * 44, q)).join('') : numTag(cx + 22, cy - 22, lab, lab === '!')); }
  if (opt.wave) for (const c of [9, 16, 23, 30, 10, 24, 13, 20, 27, 12, 26]) { if (gone.has(c)) continue; const [cx, cy] = at(c); const [x] = xy(c); s += wave(cx + (x < 4 ? 14 : -14), cy + 18, x < 4 ? 0 : 180, opt.wave === '!'); }
  if (opt.wave) { const [cx, cy] = at(32); s += numTag(cx, cy, opt.wave, opt.wave === '!', '#6ea7d8'); }
  if (opt.mirror) for (const [a, b] of opt.mirror) { const [ax, ay] = at(a), [bx, by] = at(b); s += `<line x1="${f(ax)}" y1="${f(ay)}" x2="${f(bx)}" y2="${f(by)}" stroke="#d1a65a" stroke-width="2.5" stroke-dasharray="5 5"/><circle cx="${f(bx)}" cy="${f(by)}" r="15" fill="none" stroke="#d1a65a" stroke-width="2" stroke-dasharray="4 3"/><text x="${f(bx)}" y="${f(by + 4)}" text-anchor="middle" font-size="11" fill="#d1a65a">짝</text>`; }
  if (opt.tether) { const [tx, ty] = at(opt.tether); s += `<path d="M${f((b0x + b1x) / 2 - 18)} ${f(b0y + 10)} L${f(tx - 3)} ${f(ty - 12)}" stroke="#8aa4c8" stroke-width="3" stroke-dasharray="7 4"/><path d="M${f((b0x + b1x) / 2 + 18)} ${f(b0y + 10)} L${f(tx + 3)} ${f(ty - 12)}" stroke="#c9a06a" stroke-width="3" stroke-dasharray="7 4"/>` + numTag(tx + 20, ty - 34, opt.tetherN || 2, false); }
  for (const t of opt.tokens || []) { const [cx, cy] = at(t.c); s += token(cx, cy, t.job, t.l, t); }
  // scale
  const sx = P + 3.5 * S, sy = P + H * S + 58, ang = opt.tilt ? -Math.min(14, Math.abs(opt.tilt.a - opt.tilt.b) * 6) * Math.sign(opt.tilt.a - opt.tilt.b) : 0;
  if (opt.tilt) {
    s += `<g><path d="M${f(sx - 10)} ${f(sy + 16)} L${f(sx)} ${f(sy)} L${f(sx + 10)} ${f(sy + 16)} z" fill="#24506e"/>
    <g transform="rotate(${ang} ${f(sx)} ${f(sy)})"><rect x="${f(sx - 120)}" y="${f(sy - 4)}" width="240" height="8" rx="3" fill="#8aa4c8"/><rect x="${f(sx)}" y="${f(sy - 4)}" width="120" height="8" rx="3" fill="#a07850"/>
    <circle cx="${f(sx - 112)}" cy="${f(sy - 18)}" r="15" fill="#1f2530" stroke="#8aa4c8" stroke-width="2"/><text x="${f(sx - 112)}" y="${f(sy - 13)}" text-anchor="middle" font-size="15" font-weight="900" fill="#efe7da">${opt.tilt.a}</text>
    <circle cx="${f(sx + 112)}" cy="${f(sy - 18)}" r="15" fill="#2a2018" stroke="#a07850" stroke-width="2"/><text x="${f(sx + 112)}" y="${f(sy - 13)}" text-anchor="middle" font-size="15" font-weight="900" fill="#efe7da">${opt.tilt.b}</text></g>
    <text x="${f(sx - 150)}" y="${f(sy + 22)}" text-anchor="middle" font-size="10.5" fill="#8aa4c8">돌 물문</text><text x="${f(sx + 150)}" y="${f(sy + 22)}" text-anchor="middle" font-size="10.5" fill="#c9a06a">나무 물문</text>` + numTag(sx + 34, sy + 18, opt.tilt.n, opt.tilt.n === '!') + `</g>`;
  }
  const Wd = P * 2 + W * S, Hd = P * 2 + H * S + (opt.tilt ? 84 : 0);
  return `<svg viewBox="0 0 ${Wd} ${Hd}" width="${opt.w || Wd}" style="display:block">${defs}${s}</svg>`;
}

function ongBoard(opt = {}) {
  const C = 260, R0 = 52, R1 = 118, R2 = 196, RB = 222;
  const rad = a => a * Math.PI / 180;
  const arc = (r1, r2, a1, a2) => { const p = (r, a) => [C + Math.cos(rad(a)) * r, C + Math.sin(rad(a)) * r]; const [x1, y1] = p(r2, a1), [x2, y2] = p(r2, a2), [x3, y3] = p(r1, a2), [x4, y4] = p(r1, a1); return `M${f(x1)} ${f(y1)} A${r2} ${r2} 0 0 1 ${f(x2)} ${f(y2)} L${f(x3)} ${f(y3)} A${r1} ${r1} 0 0 0 ${f(x4)} ${f(y4)}z`; };
  const outerA = i => -90 + (i - 1) * 30, innerA = j => -60 + (j - 13) * 60;
  const pos = c => { if (c === 19) return [C, C]; if (c <= 12) { const a = rad(outerA(c)); const r = (R1 + R2) / 2; return [C + Math.cos(a) * r, C + Math.sin(a) * r]; } const a = rad(innerA(c)); const r = (R0 + R1) / 2; return [C + Math.cos(a) * r, C + Math.sin(a) * r]; };
  const seats = { 1: '一', 3: '丨', 5: '丿', 7: '丶', 9: '乙', 11: '亅' };
  const frostC = new Set(opt.frostCells || []), dangerC = new Set(opt.danger || []), greenC = new Set(opt.green || []);
  let s = '';
  // beads
  const B = opt.beads || [40, 40];
  for (let k = 0; k < 40; k++) { const a = rad(-90 + k * 9); const lit = k < B[0]; const red = opt.beadRed && lit; s += `<circle cx="${f(C + Math.cos(a) * RB)}" cy="${f(C + Math.sin(a) * RB)}" r="5" fill="${lit ? (red ? '#d4584c' : '#d1a65a') : '#2e2733'}" stroke="#0c0a0e"/>`; }
  for (let i = 1; i <= 12; i++) {
    const a = outerA(i); const seat = seats[i];
    s += `<path d="${arc(R1 + 2, R2, a - 14, a + 14)}" fill="${seat ? '#1e2422' : '#171c1c'}" stroke="${seat ? '#4f6b66' : '#2e3a38'}" stroke-width="1.6"/>`;
    if (frostC.has(i)) s += `<path d="${arc(R1 + 4, R2 - 2, a - 13, a + 13)}" fill="url(#frostp)" stroke="#e8f4ff" stroke-width="2" stroke-dasharray="5 4"/>`;
    if (dangerC.has(i)) s += `<path d="${arc(R1 + 4, R2 - 2, a - 13, a + 13)}" fill="rgba(212,88,76,.35)" stroke="#d4584c" stroke-width="2"/>`;
    if (greenC.has(i)) s += `<path d="${arc(R1 + 4, R2 - 2, a - 13, a + 13)}" fill="none" stroke="#5fb98a" stroke-width="2.5" stroke-dasharray="5 4"/>`;
    if (seat) { const p = [C + Math.cos(rad(a)) * (R2 - 14), C + Math.sin(rad(a)) * (R2 - 14)]; s += `<text x="${f(p[0])}" y="${f(p[1] + 5)}" text-anchor="middle" font-size="14" fill="#7f9c96">${seat}</text>`; }
  }
  for (let j = 13; j <= 18; j++) { const a = innerA(j); s += `<path d="${arc(R0 + 2, R1, a - 28, a + 28)}" fill="#141819" stroke="#2e3a38" stroke-width="1.6"/>`; if (frostC.has(j)) s += `<path d="${arc(R0 + 4, R1 - 2, a - 27, a + 27)}" fill="url(#frostp)" stroke="#e8f4ff" stroke-width="2" stroke-dasharray="5 4"/>`; if (greenC.has(j)) s += `<path d="${arc(R0 + 4, R1 - 2, a - 27, a + 27)}" fill="none" stroke="#5fb98a" stroke-width="2.5" stroke-dasharray="5 4"/>`; }
  s += `<circle cx="${C}" cy="${C}" r="${R0}" fill="#1a1416" stroke="#8b6fbf" stroke-width="3"/><rect x="${C - 16}" y="${C - 18}" width="32" height="30" rx="4" fill="#2a2430" stroke="#6b5a80"/><rect x="${C - 16}" y="${C - 30}" width="32" height="14" rx="3" fill="#2a2430" stroke="#6b5a80"/><text x="${C}" y="${C + 34}" text-anchor="middle" font-size="10.5" fill="#a39889">돌 의자</text>`;
  if (opt.pull) for (const a of [-60, 0, 60, 120, 180, 240]) { const r = R1 + 8; s += chev(C + Math.cos(rad(a)) * r, C + Math.sin(rad(a)) * r, a + 180); }
  if (opt.pull) s += numTag(C + 40, C - 40, opt.pull, opt.pull === '!', '#c9a86a');
  if (opt.whirl) { for (const a of [-75, 15, 105, 195]) { const r = R2 + 10; const x = C + Math.cos(rad(a)) * r, y = C + Math.sin(rad(a)) * r; s += wave(x, y, a + 90, false); } s += `<path d="M${f(C + Math.cos(rad(-100)) * (R2 + 10))} ${f(C + Math.sin(rad(-100)) * (R2 + 10))} A${R2 + 10} ${R2 + 10} 0 0 1 ${f(C + Math.cos(rad(-50)) * (R2 + 10))} ${f(C + Math.sin(rad(-50)) * (R2 + 10))}" fill="none" stroke="#6ea7d8" stroke-width="2" marker-end="url(#ar)"/>` + numTag(C + Math.cos(rad(-28)) * (R2 + 14), C + Math.sin(rad(-28)) * (R2 + 14), opt.whirl, false, '#6ea7d8'); }
  if (opt.flags) for (const [c, n, strong] of opt.flags) { const [x, y] = pos(c); s += `<g opacity="${strong ? 1 : .55}"><line x1="${f(x + 10)}" y1="${f(y - 4)}" x2="${f(x + 10)}" y2="${f(y - 34)}" stroke="#d1a65a" stroke-width="2"/><path d="M${f(x + 10)} ${f(y - 34)} l18 6 l-18 6z" fill="#d1a65a"/></g><circle cx="${f(x)}" cy="${f(y)}" r="22" fill="none" stroke="#d1a65a" stroke-width="${strong ? 3 : 2}" stroke-dasharray="${strong ? 'none' : '4 3'}"/>` + (n ? numTag(x - 20, y - 20, n, n === '!') : ''); }
  if (opt.path) opt.path.forEach((c, i) => { const [x, y] = pos(c); s += orderN(x + 14, y + 16, '①②③④⑤'[i], '#9b7fd0'); });
  if (opt.shadow) for (const c of opt.shadow) { const [x, y] = pos(c); s += `<g><circle cx="${f(x)}" cy="${f(y)}" r="16" fill="#1a1222" stroke="#9b7fd0" stroke-width="2.5"/><text x="${f(x)}" y="${f(y + 4.5)}" text-anchor="middle" font-size="12" font-weight="900" fill="#cdb8f0">온</text><line x1="${f(x + 8)}" y1="${f(y - 18)}" x2="${f(x + 16)}" y2="${f(y - 30)}" stroke="#d1a65a" stroke-width="2.5"/></g>`; }
  if (opt.thread) { const [x, y] = pos(opt.thread); s += `<path d="M${C} ${C - 30} Q ${f((C + x) / 2 + 30)} ${f((C + y) / 2 - 30)} ${f(x)} ${f(y - 14)}" fill="none" stroke="#6b5a80" stroke-width="3.5" stroke-dasharray="3 5"/>` + numTag((C + x) / 2 + 26, (C + y) / 2 - 22, opt.threadN || 2, false, '#9b7fd0'); }
  if (opt.calls) for (const c of opt.calls) { const [x, y] = pos(c); s += `<line x1="${f(x)}" y1="${f(y)}" x2="${C}" y2="${C}" stroke="#d1a65a" stroke-width="2.5"/>`; }
  if (opt.seal) { const [x, y] = pos(opt.seal); s += `<rect x="${f(x - 13)}" y="${f(y - 13)}" width="26" height="26" rx="3" fill="none" stroke="#d4584c" stroke-width="2.5"/><text x="${f(x)}" y="${f(y + 5)}" text-anchor="middle" font-size="14" font-weight="900" fill="#d4584c">印</text>` + orderN(x + 18, y - 18, '①', '#d4584c'); }
  if (opt.walk) opt.walk.forEach((c, i) => { const [x, y] = pos(c); s += orderN(x + (c === 19 ? 30 : 0), y + (c === 19 ? -34 : 0), '③④⑤'[i], '#5fb98a'); });
  for (const t of opt.tokens || []) { const [x, y] = pos(t.c); s += t.ghost ? `<circle cx="${f(x)}" cy="${f(y - 4)}" r="15" fill="${JOBC[t.job]}" opacity=".45"/><text x="${f(x)}" y="${f(y)}" text-anchor="middle" font-size="12" font-weight="900" fill="#0c0a0e">${t.l}</text>` : token(x + (t.dx || 0), y + (t.dy || 0), t.job, t.l, t); }
  return `<svg viewBox="0 0 ${C * 2} ${C * 2}" width="${opt.w || C * 2}" style="display:block">${defs}${s}</svg>`;
}

const mem = (rows) => `<div class="mem">${rows.map(r => `<div class="m ${r.me ? 'me' : ''}" style="--jb:${JOBC[r.job]}"><div class="n"><b>${r.n}</b><small>${r.jn}</small></div><div class="hp" style="--w:${r.hp}%"><i></i></div><div class="fx">${r.fx || '&nbsp;'}</div></div>`).join('')}</div>`;
const PARTY = (fx) => [
  { n: '연주', jn: '화승 포수', job: 'hwaseung', hp: 82, me: true, fx: fx[0] },
  { n: '도윤', jn: '반요 전사', job: 'banyo', hp: 64, fx: fx[1] },
  { n: '하린', jn: '점술사', job: 'jeom', hp: 91, fx: fx[2] },
  { n: '서준', jn: '무도승', job: 'mudo', hp: 70, fx: fx[3] }];

function page(o) {
  return `<!doctype html><html><head><meta charset="utf-8"><style>${CSS}</style></head><body>
<div class="top"><b>${o.name}</b><span class="mode">${o.mode}</span><div class="ladder">${o.phases.map((p, i) => `<span class="${i < o.ph ? 'done' : i === o.ph ? 'on' : ''}">${i + 1} ${p}</span>`).join('')}</div><span style="margin-left:auto;color:var(--muted);font-size:12px">남은 시간 11:42 · 포기</span></div>
<div class="wrap"><div class="panel"><div class="gauge"><b style="font-size:12px">${o.gauge}</b><div class="bar" style="--w:${o.g}%"><i></i>${o.cuts.map(c => `<span class="cut" style="left:${c}%"></span>`).join('')}<em>${o.g}%</em></div></div>
<div class="duo">${o.board}<div class="band"><div class="rnd"><b>${o.round}</b>라운드 · 3초</div><div class="bar2"><i></i></div><div class="chips">${o.chips}</div><div class="mine">내 행동: <b>${o.myact}</b></div></div></div>
<div class="acts"><span class="btn">공격</span><span class="btn">방어</span><span class="btn">버티기</span>${o.sp}<span class="btn">물품</span></div>
<div class="skills"><span class="btn">불씨 겨눔</span><span class="btn">겹쏘기</span><span class="btn">화승 연사</span><span class="btn">탄 나눠 주기</span></div>
<div class="lg">${o.legend}</div></div>
<div class="panel"><div class="cap">함께 싸우는 조사원</div>${mem(PARTY(o.fx))}<div class="note">${o.note}</div></div></div></body></html>`;
}
const L = (c, t) => `<span><i style="background:${c}"></i>${t}</span>`;

const G1 = gyeopBoard({
  w: 560, edge: [1, 8, 15, 22, 29], zone: { 23: 2, 30: 2, 31: 2 }, wave: 1, wedge: [[17, '!'], [19, '!']], mirror: [[9, 13]], tether: 17, tetherN: 3,
  tilt: { a: 3, b: 1, n: 2 },
  tokens: [{ c: 9, job: 'hwaseung', l: '연', me: true, half: 'L' }, { c: 17, job: 'banyo', l: '도' }, { c: 23, job: 'jeom', l: '하' }, { c: 19, job: 'mudo', l: '서', half: 'R' }]
});
const P1 = page({
  name: '겹성', mode: '깊은 물문', phases: ['거꾸로 흐름', '반쪽 이름', '기우는 문', '두 얼굴', '가쁜 물', '포개짐'], ph: 2, gauge: '겹', g: 62, cuts: [25, 50, 75], round: 23,
  board: G1, chips: '<span class="chip due">홈 내기 !</span><span class="chip">기울기 2</span><span class="chip">거꾸로 흐름 1</span><span class="chip">조각 2</span><span class="chip">두 얼굴 3</span>',
  myact: '오른쪽으로 · 공격', sp: '<span class="btn sp due">쐐기 박기 !</span>',
  legend: L('#1f2530', '돌 물문 쪽') + L('#2a2018', '나무 물문 쪽') + L('#0d2233', '문지방(물) — 빠지면 건너편 거울 칸으로') + L('#d4584c', '기울면 무너질 줄 · 떨어질 조각') + L('#d1a65a', '쐐기 칸 · 반쪽 이름 짝 자리'),
  fx: ['반쪽 이름 ◐ · 겹 1', '두 얼굴이 노림', '', '반쪽 이름 ◑'],
  note: '시안 — 겹성 깊은 판 셋째 구간. 저울이 돌 쪽 3 : 나무 쪽 1로 기울어 「기울기 2」 뒤 돌 쪽 끝 줄이 무너질 참. 연주는 짝(서준)의 거울 칸(점선 테)으로 가야 하고, 도윤·서준은 두 빗장에서 같은 라운드에 쐐기를 박아야 한다. 하린이 선 칸에 조각이 떨어진다. 글 띠는 칩 한 줄뿐 — 무엇을 할지는 판에서 읽힌다.'
});

const O1 = ongBoard({
  w: 520, beads: [23, 40], pull: 2, whirl: 1, flags: [[9, 2, true], [5, 4, false]], path: [8, 9], shadow: [7], thread: 15, threadN: 2,
  frostCells: [1, 3, 13], green: [1, 3, 13], tokens: [{ c: 11, job: 'hwaseung', l: '연', me: true }, { c: 15, job: 'banyo', l: '도' }, { c: 2, job: 'jeom', l: '하', frost: 2 }, { c: 12, job: 'mudo', l: '서', frost: 1 }]
});
const P2 = page({
  name: '온결', mode: '깊은 돌방', phases: ['당김', '소용돌이', '서리', '먹빛 실', '돌 자리 울림', '한 바퀴만 더'], ph: 3, gauge: '내기', g: 48, cuts: [25, 50, 75], round: 31,
  board: O1, chips: '<span class="chip gold">내기 2</span><span class="chip">당김 2</span><span class="chip">소용돌이 1</span><span class="chip">실 2</span><span class="chip">숨 23</span>',
  myact: '왼쪽으로 · 공격', sp: '<span class="btn sp">내기 받기</span><span class="btn sp">흘려보내기</span>',
  legend: L('#9b7fd0', '온결의 그림자 말과 걸음 자국 ①②') + L('#d1a65a', '내기 칸(먼저 닿아 「내기 받기」) · 숨 구슬') + L('#e8f4ff', '서리(두 겹이면 얼어붙음, 번질 칸 점선)') + L('#5fb98a', '흘려보낼 수 있는 칸') + L('#c9a86a', '의자 당김 ›››'),
  fx: ['', '먹빛 실에 묶임', '얼어붙음 · 번지기까지 2', '서리 1겹'],
  note: '시안 — 온결 깊은 판 넷째 구간. 그림자 말이 두 칸 뒤 왼쪽 아래 내기 칸(진한 깃발)에 닿는다 — 연주가 먼저 닿아 「내기 받기」. 하린이 얼어붙었고 2라운드 뒤 이웃 칸으로 서리가 번진다(흰 점선) — 서준이 초록 칸으로 옮겨 「흘려보내기」. 바깥 둘레 구슬은 다음 컷까지 남은 숨(23).'
});

const W1 = gyeopBoard({ w: 470, gone: [1, 8, 15, 22, 29, 7, 14, 21, 28, 35], edge: [2, 9, 16, 23, 30, 6, 13, 20, 27, 34], wedge: [[17, '①③'], [19, '②④']], mirror: [[10, 12], [24, 26]], tilt: { a: 2, b: 2, n: 3 },
  tokens: [{ c: 10, job: 'hwaseung', l: '연', half: 'L' }, { c: 17, job: 'banyo', l: '도' }, { c: 24, job: 'jeom', l: '하', half: 'L' }, { c: 19, job: 'mudo', l: '서', half: 'R' }] });
const W2 = ongBoard({ w: 470, beads: [12, 40], beadRed: false, seal: 5, calls: [15, 17], walk: [19, 14, 4], shadow: [10], flags: [[9, 3, false]],
  tokens: [{ c: 19, job: 'mudo', l: '서', ghost: true }, { c: 5, job: 'banyo', l: '도' }, { c: 15, job: 'hwaseung', l: '연' }, { c: 17, job: 'jeom', l: '하' }] });
const P3 = `<!doctype html><html><head><meta charset="utf-8"><style>${CSS} .two{display:grid;grid-template-columns:1fr 1fr;gap:12px;padding:12px}.two h3{margin:0 0 4px;font-size:15px;color:var(--gold)}.two p{margin:6px 0 0;font-size:12px;color:var(--muted)}</style></head><body>
<div class="top"><b>마지막 무용담</b><span class="mode">전멸기 두 장면 — 시안</span></div>
<div class="two"><div class="panel"><h3>1막 겹성 「포개진 날」</h3>${W1}<p>바깥 줄부터 양쪽이 대칭으로 무너지고(짙은 물빛 = 무너짐, 붉은 점선 = 다음에 무너질 줄), 쐐기 넷을 번호 ①②③④ 순으로 돌·나무 번갈아 박는다. 마지막 라운드엔 반쪽 이름 짝이 거울 칸(금빛 점선)에 서고 저울이 2 : 2로 맞아야 넘긴다. 짝은 시작 라운드에만 보인다.</p></div>
<div class="panel"><h3>2막 온결 「세 가닥」</h3>${W2}<p>한 사람(서준)이 가운데 돌 의자에 앉혀진다. ① 인장(적힌 가닥) — 돌 자리 그림 칸에서 도윤이 찍는다. 불리는 가닥 — 연주·하린이 의자 옆 안 고리에서 이름을 부를 때마다 금빛 실이 한 가닥씩 이어진다. ③④⑤ 스스로 아는 가닥 — 서준이 의자 → 안 고리 → 바깥 고리로 세 라운드 안에 걸어 나온다(초록 번호 = 걸어 나올 길). 그사이 그림자 말은 계속 돈다.</p></div></div></body></html>`;

const MOB = `<!doctype html><html><head><meta charset="utf-8"><style>${CSS} body{font-size:12px}.top{padding:6px 8px}.top b{font-size:14px}.panel{margin:6px;padding:6px}.bandm{display:flex;align-items:center;gap:6px;margin:4px 0;flex-wrap:wrap}.bandm b{font-size:20px}.acts .btn{padding:6px 9px;font-size:12px}.skills .btn{font-size:10.5px;padding:4px}.vit{display:flex;gap:6px;font-size:11px;color:var(--muted)}.tabbar{position:fixed;bottom:8px;left:50%;transform:translateX(-50%);width:280px;height:44px;border-radius:22px;background:var(--surface-2);border:1px solid var(--line)}</style></head><body>
<div class="top"><b>온결</b><span class="mode">깊은 돌방</span><span style="margin-left:auto;color:var(--muted);font-size:11px">4 먹빛 실 · 11:42</span></div>
<div class="panel"><div class="gauge"><b style="font-size:11px">내기</b><div class="bar" style="--w:48%"><i></i><em>48%</em></div></div>
${ongBoard({ w: 340, beads: [23, 40], pull: 2, whirl: 1, flags: [[9, 2, true], [5, 4, false]], path: [8, 9], shadow: [7], thread: 15, frostCells: [1, 3, 13], green: [1, 3, 13], tokens: [{ c: 11, job: 'hwaseung', l: '연', me: true }, { c: 15, job: 'banyo', l: '도' }, { c: 2, job: 'jeom', l: '하', frost: 2 }, { c: 12, job: 'mudo', l: '서', frost: 1 }] }).replace('style="display:block"', 'style="display:block;margin:0 auto"')}
<div class="bandm"><b>31</b><span class="chip gold">내기 2</span><span class="chip">당김 2</span><span class="chip">소용돌이 1</span><span class="chip">숨 23</span></div>
<div class="vit"><span>체력 82</span><span>영력 41</span><span>정신 76</span><span style="margin-left:auto;color:var(--gold)">내 행동: 왼쪽 · 공격</span></div>
<div class="acts"><span class="btn">공격</span><span class="btn">방어</span><span class="btn">버티기</span><span class="btn sp">내기 받기</span><span class="btn sp">흘려보내기</span></div>
<div class="skills"><span class="btn">불씨 겨눔</span><span class="btn">겹쏘기</span><span class="btn">화승 연사</span><span class="btn">탄 나눠 주기</span></div></div>
<div class="tabbar"></div></body></html>`;

(async () => {
  const b = await chromium.launch();
  const shots = [['boss60_gyeop_pc', P1, 1280, 760], ['boss60_ongyeol_pc', P2, 1280, 760], ['boss60_ug_wipe', P3, 1280, 760], ['boss60_mobile', MOB, 375, 667]];
  for (const [name, html, w, h] of shots) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
    p.on('pageerror', e => console.log('ERR', e.message));
    await p.setContent(html, { waitUntil: 'load' });
    await p.screenshot({ path: `${OUT}/${name}.png`, fullPage: true });
    require('fs').writeFileSync(`${OUT}/${name}.html`, html);
    await p.close(); console.log('ok', name);
  }
  await b.close();
})();
