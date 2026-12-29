import { on, toast } from './core.js';
import { SFX_ACTS } from './changes.js';
import { LAYERS as AMB, bird, cricket, owl, drip } from './ambience.js';

export const sound = { vol: 1, bgm: 0.4, sfx: 0.55, amb: 0.35, bgmOn: true, sfxOn: true, ambOn: true };
let ctx, master, bgmBus, ambBus, sfxBus, reverb, noiseBuf, brownBuf, wnLow, wnHigh;
const scene = { territory: 'capital', safe: false, battle: false, exp: false, fight: null };
const inBattle = () => scene.exp;
const MOBILE = (() => { try { return matchMedia('(pointer: coarse)').matches || /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent); } catch { return false; } })();
let away = false;
const POPWIN = (() => { try { return !!new URLSearchParams(location.search).get('pop'); } catch { return false; } })();
let yielded = POPWIN;
const musicOk = () => sound.bgmOn && !yielded;
let env = { weather: 'clear', phase: 'noon' };

export function loadSound() { try { Object.assign(sound, JSON.parse(localStorage.getItem('yh-sound') || '{}')); } catch {} }
export function saveSound() { try { localStorage.setItem('yh-sound', JSON.stringify(sound)); } catch {} if (!POPWIN) window.dispatchEvent(new Event('yh-prefs-changed')); }
const masterLevel = () => 0.9 * Math.max(0, Math.min(1, sound.vol ?? 1));
export function applyVolumes() {
  if (!ctx) return;
  const t = ctx.currentTime;
  if (!away) master.gain.setTargetAtTime(masterLevel(), t, 0.1);
  bgmBus.gain.setTargetAtTime(musicOk() ? sound.bgm * 0.8 : 0, t, 0.3);
  ambBus.gain.setTargetAtTime(sound.ambOn && !yielded && !held ? sound.amb * 0.5 : 0, t, 0.4);
  sfxBus.gain.setTargetAtTime(sound.sfxOn ? sound.sfx * 0.95 : 0, t, 0.05);
}

function ensureCtx() {
  if (ctx) return ctx;
  const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return null;
  try { ctx = new AC({ sampleRate: 32000 }); } catch { ctx = new AC(); }
  master = ctx.createGain(); master.gain.value = masterLevel(); master.connect(ctx.destination);
  bgmBus = ctx.createGain(); ambBus = ctx.createGain(); sfxBus = ctx.createGain();
  wnLow = ctx.createBiquadFilter(); wnLow.type = 'lowpass'; wnLow.Q.value = 0.5; wnLow.frequency.value = 15000;
  wnHigh = ctx.createBiquadFilter(); wnHigh.type = 'lowshelf'; wnHigh.frequency.value = 120; wnHigh.gain.value = 0;
  wnLow.connect(wnHigh); wnHigh.connect(master);
  [bgmBus, ambBus].forEach(g => { g.gain.value = 0; g.connect(wnLow); });
  sfxBus.gain.value = 0; sfxBus.connect(master);
  paintWn();
  reverb = ctx.createConvolver();
  const len = ctx.sampleRate * 3.4, ir = ctx.createBuffer(2, len, ctx.sampleRate);
  for (let ch = 0; ch < 2; ch++) {
    const d = ir.getChannelData(ch); let lp = 0;
    for (let i = 0; i < len; i++) { const x = i / len; lp += ((Math.random() * 2 - 1) - lp) * (0.3 - 0.26 * x); d[i] = lp * Math.pow(1 - x, 2.2) * 2.4; }
  }
  reverb.buffer = ir;
  const rlp = ctx.createBiquadFilter(); rlp.type = 'lowpass'; rlp.frequency.value = 3200;
  const wet = ctx.createGain(); wet.gain.value = 0.3; reverb.connect(rlp); rlp.connect(wet); wet.connect(bgmBus);
  noiseBuf = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
  const nd = noiseBuf.getChannelData(0); for (let i = 0; i < nd.length; i++) nd[i] = Math.random() * 2 - 1;
  brownBuf = ctx.createBuffer(1, ctx.sampleRate * 4, ctx.sampleRate);
  const bd = brownBuf.getChannelData(0); let last = 0;
  for (let i = 0; i < bd.length; i++) { last = (last + 0.02 * (Math.random() * 2 - 1)) / 1.02; bd[i] = last * 3.5; }
  applyVolumes();
  if (!POPWIN) CLIPS.forEach(loadClip);
  return ctx;
}
const now = () => ctx.currentTime;
function envGain(g, t, peak, a, d) { g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(Math.max(0.0002, peak), t + a); g.gain.exponentialRampToValueAtTime(0.0001, t + a + d); }
function toBgm(node, send = 0.5) { node.connect(bgmBus); if (send > 0) { const s = ctx.createGain(); s.gain.value = send; node.connect(s); s.connect(reverb); } }

const SLOT = 3.2;
const INS = {
  piano:      { notes: [33, 37, 41, 45, 49, 53, 57, 61, 65, 69, 73, 77, 81, 85], len: 3.1, sus: false, gain: 0.45, att: 0.004, rel: 0.7, pan: 0.08, send: 0.5 },
  koto:       { notes: [45, 48, 51, 54, 57, 60, 63, 66, 69, 72, 75, 78, 81, 84], len: 2.8, sus: false, gain: 0.5, att: 0.004, rel: 0.5, pan: -0.28, send: 0.45 },
  harp:       { notes: [43, 47, 51, 55, 59, 63, 67, 71, 75, 79, 83, 87], len: 2.6, sus: false, gain: 0.42, att: 0.004, rel: 0.6, pan: 0.3, send: 0.5 },
  shakuhachi: { notes: [57, 60, 63, 66, 69, 72, 75, 78, 81, 84, 87, 90], len: 3.1, sus: true, gain: 0.5, att: 0.07, rel: 0.45, pan: 0.05, send: 0.55 },
  flute:      { notes: [60, 63, 66, 69, 72, 75, 78, 81, 84, 87, 90, 93], len: 3.1, sus: true, gain: 0.42, att: 0.06, rel: 0.4, pan: 0.05, send: 0.55 },
  fiddle:     { notes: [55, 58, 61, 64, 67, 70, 73, 76, 79, 82, 85, 88], len: 3.1, sus: true, gain: 0.4, att: 0.1, rel: 0.45, pan: 0, send: 0.5 },
  strings:    { notes: [36, 40, 44, 48, 52, 56, 60, 64, 68, 72], len: 3.1, sus: true, gain: 0.3, att: 0.5, rel: 0.9, pan: 0.15, send: 0.6 },
  cello:      { notes: [33, 37, 41, 45, 49, 53, 57], len: 3.1, sus: true, gain: 0.6, att: 0.12, rel: 0.7, pan: -0.12, send: 0.4 },
  bell:       { notes: [60, 66, 72, 78, 84], len: 3.1, sus: false, gain: 0.16, att: 0.003, rel: 1.2, pan: 0.2, send: 0.7 },
  taiko:      { notes: [36], len: 2.0, sus: false, gain: 0.45, att: 0.003, rel: 0.4, pan: 0, send: 0.3 },
  marimba:    { notes: [36, 43, 50, 57, 64, 71, 78, 85], len: 2.2, sus: false, gain: 0.5, att: 0.003, rel: 0.5, pan: -0.2, send: 0.4 },
  steeldrum:  { notes: [52, 58, 64, 70, 76, 82], len: 2.6, sus: false, gain: 0.34, att: 0.003, rel: 0.6, pan: 0.25, send: 0.5 },
  kalimba:    { notes: [55, 61, 67, 73, 79, 85], len: 2.6, sus: false, gain: 0.42, att: 0.003, rel: 0.6, pan: 0.3, send: 0.55 },
  vibes:      { notes: [41, 47, 53, 59, 65, 71, 77, 83], len: 3.1, sus: false, gain: 0.4, att: 0.004, rel: 1.0, pan: -0.15, send: 0.55 },
  glock:      { notes: [67, 73, 79, 85, 91, 97], len: 2.8, sus: false, gain: 0.24, att: 0.002, rel: 0.8, pan: 0.3, send: 0.6 },
  tubular:    { notes: [36, 42, 48, 54, 60, 66, 72], len: 3.1, sus: false, gain: 0.32, att: 0.003, rel: 1.4, pan: 0, send: 0.65 },
  xylophone:  { notes: [53, 59, 65, 71, 77, 83, 89], len: 1.4, sus: false, gain: 0.4, att: 0.002, rel: 0.4, pan: -0.25, send: 0.4 },
  dulcimer:   { notes: [48, 54, 60, 66, 72, 78, 84], len: 2.8, sus: false, gain: 0.38, att: 0.003, rel: 0.6, pan: 0.25, send: 0.5 },
  shanai:     { notes: [58, 62, 66, 70, 74, 78, 82, 86], len: 3.1, sus: true, gain: 0.34, att: 0.05, rel: 0.35, pan: 0.05, send: 0.5 },
  oboe:       { notes: [58, 62, 66, 70, 74, 78, 82, 86], len: 3.1, sus: true, gain: 0.36, att: 0.06, rel: 0.4, pan: 0.04, send: 0.55 },
  oud:        { notes: [40, 45, 50, 55, 60, 65, 70, 75, 80], len: 3.1, sus: false, gain: 0.48, att: 0.004, rel: 0.7, pan: -0.18, send: 0.45 },
  rawap:      { notes: [48, 53, 58, 63, 68, 73, 78, 83], len: 3.1, sus: false, gain: 0.4, att: 0.003, rel: 0.6, pan: -0.12, send: 0.5 },
  sitar:      { notes: [38, 43, 48, 53, 58, 63, 68, 73, 78], len: 3.1, sus: false, gain: 0.46, att: 0.004, rel: 0.8, pan: -0.1, send: 0.5 },
  panflute:   { notes: [60, 64, 68, 72, 76, 80, 84, 88], len: 3.1, sus: true, gain: 0.44, att: 0.07, rel: 0.45, pan: 0.05, send: 0.6 },
  ocarina:    { notes: [60, 64, 68, 72, 76, 80, 84], len: 3.1, sus: true, gain: 0.42, att: 0.05, rel: 0.4, pan: 0.05, send: 0.55 },
  choir:      { notes: [40, 46, 52, 58, 64, 70, 76], len: 3.1, sus: true, gain: 0.32, att: 0.4, rel: 0.9, pan: 0.1, send: 0.65 },
  sleigh:     { notes: [84], len: 0.8, sus: false, gain: 0.5, att: 0.001, rel: 0.2, pan: 0.18, send: 0.3 },
  tinkle:     { notes: [72, 78, 84, 90], len: 3.1, sus: false, gain: 0.18, att: 0.003, rel: 1.5, pan: 0.25, send: 0.75 },
  tom:        { notes: [40, 47, 54], len: 1.4, sus: false, gain: 0.5, att: 0.002, rel: 0.3, pan: 0, send: 0.25 },
  woodblock:  { notes: [70, 77], len: 0.5, sus: false, gain: 0.34, att: 0.001, rel: 0.2, pan: -0.2, send: 0.25 },
  agogo:      { notes: [64, 72], len: 1.2, sus: false, gain: 0.24, att: 0.001, rel: 0.4, pan: 0.2, send: 0.3 },
  eguitar:    { notes: [40, 43, 46, 49, 52, 55, 58, 61, 64, 67, 70, 73, 76], len: 3.1, sus: true, gain: 0.26, att: 0.003, rel: 0.07, pan: -0.55, send: 0.08 },
  eguitarR:   { file: 'eguitar', notes: [40, 43, 46, 49, 52, 55, 58, 61, 64, 67, 70, 73, 76], len: 3.1, sus: true, gain: 0.24, att: 0.003, rel: 0.07, pan: 0.55, send: 0.08 },
  eguitar2:   { notes: [52, 55, 58, 61, 64, 67, 70, 73, 76, 79, 82, 85, 88], len: 3.1, sus: true, gain: 0.34, att: 0.01, rel: 0.25, pan: 0.05, send: 0.35 },
  ebass:      { notes: [28, 32, 36, 40, 44, 48, 52, 56], len: 3.1, sus: true, gain: 0.55, att: 0.004, rel: 0.08, pan: 0, send: 0.05 },
};
const buffers = {}, loadingIns = {};
function loadIns(k) {
  if (buffers[k]) return Promise.resolve(buffers[k]);
  if (loadingIns[k]) return loadingIns[k];
  loadingIns[k] = fetch(`assets/audio/${INS[k]?.file || k}.mp3`).then(r => { if (!r.ok) throw new Error(r.status); return r.arrayBuffer(); })
    .then(b => new Promise((res, rej) => ctx.decodeAudioData(b, res, rej)))
    .then(buf => { buffers[k] = buf; return buf; })
    .catch(() => { loadingIns[k] = null; return null; });
  return loadingIns[k];
}
function keepOnly(keys) { Object.keys(buffers).forEach(k => { if (!keys.includes(k)) { delete buffers[k]; loadingIns[k] = null; } }); }

let soft = 0, gmul = 1;
function playNote(k, midi, t, dur, vel, o = {}) {
  const I = INS[k], buf = buffers[k]; if (!I || !buf || vel <= 0) return;
  if (k === 'piano' && soft) { vel *= soft; o = { ...o, lp: o.lp || 1800, att: Math.max(o.att ?? I.att, 0.02) }; }
  let idx = 0, best = 99; I.notes.forEach((n, i) => { const d = Math.abs(midi - n); if (d < best) { best = d; idx = i; } });
  const rate = Math.pow(2, (midi - I.notes[idx]) / 12), off = idx * SLOT;
  const g = ctx.createGain(), pan = ctx.createStereoPanner ? ctx.createStereoPanner() : null;
  let head = g;
  if (o.lp) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = o.lp; f.Q.value = 0.4; g.connect(f); head = f; }
  if (pan) { pan.pan.value = I.pan + (Math.random() - 0.5) * 0.1; head.connect(pan); toBgm(pan, I.send); } else toBgm(head, I.send);
  const peak = Math.max(0.0002, vel * I.gain * gmul);
  const ring = I.sus ? dur : Math.max(dur, Math.min(I.len, dur + 1.6));
  const end = t + ring + I.rel;
  const att = o.att ?? I.att;
  g.gain.setValueAtTime(0.0001, t);
  if (I.sus && (o.expr || o.swell) && ring > 0.5) {
    const a2 = o.swell ? Math.min(ring * 0.45, Math.max(att, 0.4)) : Math.min(att, ring * 0.3);
    g.gain.exponentialRampToValueAtTime(peak * (o.swell ? 0.55 : 0.72), t + a2);
    g.gain.linearRampToValueAtTime(peak, t + ring * (o.swell ? 0.55 : 0.4));
    g.gain.linearRampToValueAtTime(peak * (o.swell ? 0.6 : 0.55), t + ring - 0.02);
  } else {
    g.gain.exponentialRampToValueAtTime(peak, t + att);
    g.gain.setValueAtTime(peak, Math.max(t + att, t + ring - 0.02));
  }
  g.gain.exponentialRampToValueAtTime(0.0001, end);
  const srcs = [];
  const seg = (start, offset, length, fadeIn, fadeOut, first) => {
    const s = ctx.createBufferSource(), sg = ctx.createGain();
    s.buffer = buf; s.playbackRate.setValueAtTime(rate, start);
    if (first && o.slide) { s.playbackRate.setValueAtTime(rate * Math.pow(2, -o.slide / 12), start); s.playbackRate.linearRampToValueAtTime(rate, start + 0.14); }
    sg.gain.setValueAtTime(fadeIn ? 0.0001 : 1, start); if (fadeIn) sg.gain.linearRampToValueAtTime(1, start + fadeIn);
    if (fadeOut) { sg.gain.setValueAtTime(1, start + length - fadeOut); sg.gain.linearRampToValueAtTime(0.0001, start + length); }
    s.connect(sg); sg.connect(g); s.start(start, offset, length * rate + 0.02); s.stop(start + length + 0.05); srcs.push(s);
  };
  const need = end - t, first = Math.min(need, (I.len - 0.15) / rate);
  if (!I.sus || need <= first) seg(t, off, Math.min(need, I.len / rate), 0, 0, true);
  else {
    const L = 2.0 / rate, X = 0.35;
    seg(t, off, first, 0, X, true);
    for (let at = t + first - X; at < end; at += L - X) seg(at, off + 0.9, Math.min(L, end - at + 0.05), X, X, false);
  }
  if (o.vib && I.sus && ring > 0.8 && srcs[0]?.detune) {
    const lfo = ctx.createOscillator(), dep = ctx.createGain();
    lfo.frequency.value = 4.8 + Math.random() * 0.8; dep.gain.setValueAtTime(0, t); dep.gain.setValueAtTime(0, t + 0.35); dep.gain.linearRampToValueAtTime(12, t + Math.min(ring, 1.1));
    lfo.connect(dep); srcs.forEach(x => dep.connect(x.detune)); lfo.start(t); lfo.stop(end + 0.05);
  }
  if (o.grace) playNote(k, midi + o.grace, t - 0.09, 0.08, vel * 0.7);
}

const DRUM_KIND = { big: { f0: 92, f1: 40, dec: 1.1, g: 1.0, hit: 0.5, smp: 0.5 }, mid: { f0: 135, f1: 68, dec: 0.55, g: 0.7, hit: 0.45, smp: 0.55 }, small: { f0: 230, f1: 140, dec: 0.22, g: 0.35, hit: 0.6, smp: 0.6 } };
const DKIT = {
  bera: { body: 0.35, big: ['tom', 41, 0.6, 0.85], mid: ['tom', 52, 0.35, 0.8], small: ['woodblock', 74, 0.25, 0.5] },
  hand: { body: 0.3, big: ['tom', 43, 0.6, 0.85], mid: ['tom', 50, 0.4, 0.75], small: ['woodblock', 75, 0.3, 0.55] },
  kendang: { body: 0.45, big: ['tom', 40, 0.7, 0.9], mid: ['tom', 47, 0.4, 0.75], small: ['tom', 56, 0.25, 0.5] },
  forest: { body: 0.15, big: ['tom', 45, 0.5, 0.7], mid: ['woodblock', 70, 0.3, 0.75], small: ['woodblock', 78, 0.2, 0.55] },
  himal: { body: 0.9, big: ['tom', 36, 1.0, 0.9], mid: ['tom', 42, 0.6, 0.7], small: ['tinkle', 86, 1.5, 0.45] },
  tabla: { body: 0.2, big: ['tom', 41, 0.6, 0.85], mid: ['tom', 53, 0.35, 0.8], small: ['tom', 60, 0.2, 0.6] },
  temple: { body: 0.5, big: ['tom', 38, 0.8, 0.85], mid: ['tom', 47, 0.4, 0.65], small: ['agogo', 76, 0.3, 0.45] },
};
const kitIns = p => !p.drum ? [] : p.kit && DKIT[p.kit] ? Object.values(DKIT[p.kit]).filter(Array.isArray).map(x => x[0]) : ['taiko'];
function playDrum(t, vel, kind = 'big', kit = null) {
  const K = DRUM_KIND[kind] || DRUM_KIND.big; if (vel <= 0) return;
  const D = kit && DKIT[kit], body = D ? D.body : 1;
  const bv = vel * body * gmul;
  const o = ctx.createOscillator(), g = ctx.createGain();
  o.type = 'sine'; o.frequency.setValueAtTime(K.f0, t); o.frequency.exponentialRampToValueAtTime(K.f1, t + Math.min(0.25, K.dec * 0.5));
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(Math.max(0.0002, 0.34 * K.g * bv), t + 0.006); g.gain.exponentialRampToValueAtTime(0.0001, t + K.dec);
  o.connect(g); toBgm(g, 0.22); o.start(t); o.stop(t + K.dec + 0.05);
  if (noiseBuf) {
    const n = ctx.createBufferSource(), lp = ctx.createBiquadFilter(), ng = ctx.createGain();
    n.buffer = noiseBuf; lp.type = 'lowpass'; lp.frequency.value = kind === 'small' ? 2200 : 900;
    ng.gain.setValueAtTime(0.0001, t); ng.gain.exponentialRampToValueAtTime(Math.max(0.0002, 0.12 * K.hit * bv), t + 0.003); ng.gain.exponentialRampToValueAtTime(0.0001, t + 0.07);
    n.connect(lp); lp.connect(ng); toBgm(ng, 0.15); n.start(t, Math.random()); n.stop(t + 0.1);
  }
  const S = D && D[kind];
  if (S) { if (buffers[S[0]]) playNote(S[0], S[1], t, S[2], vel * S[3]); }
  else if (buffers.taiko) playNote('taiko', kind === 'small' ? 43 : kind === 'mid' ? 38 : 34, t, 0.5, vel * K.smp);
}

const MODES = { minor: [0, 2, 3, 5, 7, 8, 10], major: [0, 2, 4, 5, 7, 9, 11], phryg: [0, 1, 3, 5, 7, 8, 10], dorian: [0, 2, 3, 5, 7, 9, 10], mixo: [0, 2, 4, 5, 7, 9, 10],
  pelog: [0, 1, 3, 6, 7, 8, 10], hijaz: [0, 1, 4, 5, 7, 8, 10], bhairav: [0, 1, 4, 5, 7, 8, 11], todi: [0, 1, 3, 6, 7, 8, 11] };
const SNAP = { penta: [0, 2, 4, 7, 9], selisir: [0, 1, 3, 7, 8], slendro: [0, 2, 5, 7, 9], himal: [0, 3, 5, 7, 10] };
const snapMode = (m, set) => !set ? m : m.map(x => [...set, set[0] + 12].reduce((a, b) => Math.abs(b - x) < Math.abs(a - x) ? b : a));
const PROG = {
  minor: { ante: [[0, 5, 3, 4], [0, 3, 5, 6], [0, 6, 5, 4], [5, 6, 0, 4], [0, 2, 3, 6]], cons: [[5, 6, 0, 0], [3, 4, 0, 0], [0, 5, 6, 0], [5, 3, 4, 0], [2, 5, 6, 0]],
           bA: [[5, 6, 2, 5], [3, 4, 5, 6], [5, 3, 6, 2]], bC: [[3, 6, 2, 4], [5, 3, 4, 4], [3, 5, 6, 6]] },
  major: { ante: [[0, 3, 4, 4], [0, 5, 3, 4], [0, 2, 3, 4], [5, 3, 1, 4]], cons: [[0, 3, 4, 0], [5, 3, 4, 0], [3, 4, 0, 0], [1, 4, 0, 0]],
           bA: [[5, 2, 3, 0], [3, 4, 2, 5], [5, 3, 0, 4]], bC: [[1, 4, 2, 5], [3, 1, 4, 4], [5, 1, 4, 4]] },
  metal: { ante: [[0, 5, 6, 0], [0, 6, 5, 6], [0, 0, 5, 6], [0, 3, 5, 4]], cons: [[5, 6, 4, 0], [5, 3, 6, 0], [3, 6, 4, 4], [6, 5, 4, 0]],
           bA: [[5, 6, 0, 0], [3, 5, 6, 6], [5, 3, 0, 6]], bC: [[1, 1, 0, 0], [3, 3, 4, 4], [5, 5, 6, 6]] },
  epic: { ante: [[0, 3, 5, 4], [0, 5, 3, 6], [0, 2, 5, 6]], cons: [[5, 6, 4, 4], [3, 6, 4, 0], [5, 3, 4, 0]],
          bA: [[3, 4, 5, 5], [5, 4, 3, 6], [3, 0, 4, 6]], bC: [[3, 4, 2, 4], [5, 6, 4, 4], [1, 5, 6, 6]] },
  tango: { ante: [[0, 6, 5, 4], [0, 3, 6, 2], [0, 5, 1, 4], [3, 6, 2, 5]], cons: [[5, 1, 4, 0], [3, 4, 0, 0], [5, 6, 4, 0], [3, 1, 4, 0]],
           bA: [[5, 2, 3, 4], [3, 6, 2, 5], [5, 6, 4, 4]], bC: [[3, 4, 5, 4], [1, 4, 0, 0], [5, 3, 4, 4]] },
};
const RHY = {
  calm: { move: [[2, 1, 1], [1.5, 0.5, 2], [1, 1, 2], [1, 0.5, 0.5, 2], [0.5, 0.5, 1, 2], [2.5, 0.5, 1], [1, 1, 1, 1], ['r1', 1, 1, 1], ['r0.5', 0.5, 1, 2]],
          mid: [[3, 1], [2, 2], [2, 1, 1], [1.5, 0.5, 2], [2.5, 0.5, 1]], end: [[4], [3, 1], [2, 2], [1, 3]] },
  fast: { move: [[0.5, 0.5, 1, 0.5, 0.5, 1], [1, 0.5, 0.5, 1, 1], [0.5, 0.5, 0.5, 0.5, 1, 1], [1.5, 0.5, 1, 1], [0.5, 1, 0.5, 2]],
          mid: [[1, 1, 2], [2, 1, 1], [0.5, 0.5, 1, 2], [1, 0.5, 0.5, 2]], end: [[2, 2], [3, 1], [4], [1, 1, 2]] },
  lament: { move: [[3, 1], [2, 'r1', 1], ['r1', 2, 1], [2, 2], [1.5, 0.5, 2]], mid: [[4], [3, 1], [2, 2]], end: [[4], [4]] },
  battle: { move: [[1, 0.5, 0.5, 1, 1], [0.5, 0.5, 1, 2], [1, 1, 1, 1], [1.5, 0.5, 1, 1], [0.5, 0.5, 0.5, 0.5, 2], [1, 1, 2]],
            mid: [[1, 0.5, 0.5, 1, 1], [1, 1, 2], [2, 1, 1]], end: [[1, 1, 2], [2, 2], [4]] },
  dance3: { move: [[1, 1, 1], [2, 1], [1.5, 0.5, 1], [1, 0.5, 0.5, 1], [0.5, 0.5, 1, 1]], mid: [[2, 1], [1, 2], [1.5, 0.5, 1]], end: [[3], [2, 1]] },
  slow3: { move: [[2, 1], [1.5, 0.5, 1], ['r1', 1, 1], [3]], mid: [[3], [2, 1]], end: [[3], [3]] },
  oblivion: { move: [[3, 1], [1.5, 0.5, 2], [2, 1, 1], ['r0.5', 0.5, 1, 2], [2.5, 0.5, 1]], mid: [[4], [3, 1], [2, 2]], end: [[4], [3, 1]] },
  rock: { move: [[0.5, 0.5, 0.5, 0.5, 1, 1], [1, 0.5, 1, 0.5, 1], [0.75, 0.75, 0.5, 2], [0.5, 1, 0.5, 2], [1.5, 0.5, 0.5, 0.5, 1], [0.25, 0.25, 0.5, 1, 2]],
          mid: [[1, 0.5, 0.5, 2], [1.5, 1.5, 1], [0.5, 0.5, 1, 2]], end: [[1, 3], [2, 2], [4], [0.5, 0.5, 3]] },
  epic2: { move: [[2, 1, 1], [1.5, 0.5, 1, 1], [3, 1], [1, 1, 2], [2, 2], [1.5, 0.5, 2]], mid: [[2, 2], [4], [3, 1]], end: [[4], [4], [2, 2]] },
  anthem: { move: [[2, 1, 1], [1.5, 0.5, 2], [1, 1, 2], [3, 1], [1, 2, 1]], mid: [[2, 2], [3, 1], [4]], end: [[4], [2, 2]] },
  shred: { move: [Array(8).fill(0.5), [0.25, 0.25, 0.25, 0.25, 0.5, 0.5, 1, 1], [0.5, 0.5, 0.25, 0.25, 0.5, 2], [0.25, 0.25, 0.5, 0.25, 0.25, 0.5, 2]],
           mid: [[0.5, 0.5, 0.5, 0.5, 2], [1, 0.5, 0.5, 2]], end: [[2, 2], [1, 3], [4]] },
  oblivion2: { move: [[1.5, 0.5, 1, 1], [1, 0.5, 0.5, 2], [2, 1, 1], [1.5, 0.5, 2], [0.5, 0.5, 1, 2]], mid: [[2, 2], [3, 1], [1.5, 0.5, 2]], end: [[4], [2, 2]] },
};
const ACC = {
  calm: [[0, 0, 1], [1, 4, .8], [2, 7, .85], [3, 4, .75]],
  flowing: [[0, 0, 1], [0.5, 4, .7], [1, 7, .8], [1.5, 9, .7], [2, 7, .8], [2.5, 4, .7], [3, 2, .75], [3.5, 4, .7]],
  sparse: [[0, 0, 1], [2, 4, .8], [2.5, 7, .7]],
  fast: Array.from({ length: 16 }, (_, k) => [k / 4, [0, 4, 2, 4][k % 4] + (k % 8 >= 4 ? 7 : 0), k % 4 ? .5 : .9]),
  shimmer: [[0, 0, .9], [0.5, 2, .6], [1, 4, .7], [1.5, 7, .6], [2, 9, .75], [2.5, 11, .6], [3, 14, .7], [3.5, 11, .55]],
  eerie: [[0, 0, .9], [1.5, 4, .55], [2.5, 9, .5], [3.25, 7, .45]],
  ostinato: Array.from({ length: 8 }, (_, k) => [k / 2, k % 2 ? 4 : 0, k % 2 ? .6 : .95]),
  waltz: [[1, 2, .7], [1, 4, .7], [2, 2, .6], [2, 4, .6]],
  dance3: [[0, 0, 1], [0.5, 4, .65], [1, 7, .8], [1.5, 9, .6], [2, 7, .75], [2.5, 4, .6]],
  slow3: [[0, 0, 1], [1, 4, .7], [2, 7, .75]],
  battle: [[0, 0, 1], [0.5, 0, .7], [1, 2, .8], [1.5, 0, .7], [2, 4, .85], [2.5, 0, .7], [3, 2, .8], [3.5, 4, .75]],
  tango: [[0, 2, .6], [0, 4, .55], [1.5, 2, .5], [1.5, 4, .45], [3, 2, .55], [3, 4, .5]],
  inkrain: [[0, 0, .75], [1.25, 7, .4], [2, 4, .5], [2.75, 9, .35], [3.5, 11, .3]],
  inkrain16: Array.from({ length: 16 }, (_, k) => [k / 4, [0, 4, 7, 9, 7, 4, 2, 4][k % 8] + (k >= 8 ? 2 : 0), k % 4 ? .32 + (k % 2 ? 0 : .08) : .6]),
  inkrain8: [[0, 0, .8], [0.5, 7, .4], [1.25, 4, .5], [1.75, 9, .35], [2.5, 7, .45], [3, 11, .35], [3.5, 9, .3]],
  tango8: [[0, 2, .7], [0, 4, .6], [0.5, 7, .35], [1, 4, .4], [1.5, 2, .65], [1.5, 4, .55], [2, 7, .35], [2.5, 4, .4], [3, 2, .7], [3, 4, .6], [3.5, 7, .4]],
  wave3: Array.from({ length: 9 }, (_, k) => [k / 3, [0, 4, 7, 9, 11, 9, 7, 4, 2][k], k % 3 ? .45 : .85]),
  anvil: [[0, 0, 1], [0.5, 0, .5], [1, 4, .7], [1.75, 0, .45], [2, 7, .8], [2.5, 0, .5], [3, 4, .7], [3.5, 7, .55]],
  raindrop: [[0, 0, .7], [0.75, 9, .35], [1.5, 4, .45], [2.25, 11, .3], [3, 7, .4], [3.5, 14, .25]],
  sitar: [[0, 0, .9], [0, 7, .55], [0.5, 7, .4], [1, 4, .6], [1.5, 7, .4], [2, 0, .75], [2.5, 7, .4], [3, 4, .6], [3.25, 7, .35], [3.5, 9, .45]],
  kotekan: Array.from({ length: 16 }, (_, k) => [k / 4, [0, 4, 2, 4, 7, 4, 9, 7][k % 8] + (k >= 8 ? 2 : 0), k % 2 ? .32 : .55]),
  drone: [[0, 0, .8], [2, 7, .5], [3, 11, .35]],
  steelwave: [[0, 0, .8], [0.75, 4, .45], [1.5, 7, .55], [2, 9, .4], [2.5, 7, .5], [3.25, 4, .42], [3.5, 2, .35]],
  steel16: Array.from({ length: 16 }, (_, k) => [k / 4, [0, 7, 4, 9, 7, 4, 11, 9][k % 8] + (k >= 8 ? 2 : 0), k % 4 ? (k % 2 ? .28 : .4) : .7]),
  polos: Array.from({ length: 8 }, (_, k) => [k / 2, [0, 2, 4, 2, 0, 2, 4, 7][k], k % 2 ? .45 : .65]),
  sangsih: Array.from({ length: 8 }, (_, k) => [k / 2 + 0.25, [4, 7, 9, 7, 4, 2, 7, 9][k], .4]),
  angklung: Array.from({ length: 16 }, (_, k) => [k / 4, [0, 4, 7, 9][Math.floor(k / 4)], k % 4 ? .26 : .5]),
  ranat: Array.from({ length: 8 }, (_, k) => [k / 2, [0, 4, 7, 9, 11, 9, 7, 4][k] + (k >= 4 ? 2 : 0), k % 2 ? .45 : .7]),
  ranat16: Array.from({ length: 16 }, (_, k) => [k / 4, [0, 2, 4, 7, 9, 7, 4, 2][k % 8] + (k >= 8 ? 7 : 0), k % 4 ? .38 : .66]),
  khim: [[0, 0, .6], [0.25, 0, .35], [1, 4, .5], [1.25, 4, .3], [2, 7, .55], [2.25, 7, .3], [3, 4, .5], [3.25, 4, .3]],
  bowl: [[0, 7, .7], [2.5, 11, .4]],
  jhala: Array.from({ length: 16 }, (_, k) => [k / 4, k % 4 === 0 ? [0, 4, 2, 7][k / 4] : 7, k % 4 ? .3 : .75]),
  raid16: Array.from({ length: 16 }, (_, k) => [k / 4, [0, 0, 7, 0, 0, 7, 0, 4][k % 8] + (k >= 12 ? [0, 2, 4, 7][k - 12] : 0), [1, .45, .7, .45][k % 4]]),
  raidarp: Array.from({ length: 16 }, (_, k) => [k / 4, [0, 4, 7, 11, 14, 11, 7, 4][k % 8] + (k >= 8 ? 2 : 0), k % 4 ? .34 : .58]),
  stab: [[0, 0, 1], [0, 4, .8], [1.5, 0, .7], [1.5, 4, .6], [2.5, 0, .75], [2.5, 4, .65], [3.5, 7, .6]],
};
const roll = (from, to, step, v0, v1, k = 'small') => { const o = []; for (let x = from, i = 0, n = Math.round((to - from) / step); x < to - 1e-6; x += step, i++) o.push([x, v0 + (v1 - v0) * i / Math.max(1, n - 1), k]); return o; };
const DRUM = {
  bera: { main: [[0, 0.8, 'big'], [0.75, 0.3, 'small'], [1.5, 0.55, 'mid'], [2.25, 0.25, 'small'], [3, 0.65, 'big'], [3.5, 0.3, 'small']],
    alt: [[0, 0.75, 'big'], [1.5, 0.5, 'mid'], [2, 0.3, 'small'], [3, 0.6, 'mid'], [3.5, 0.35, 'small']],
    fill: [[0, 0.8, 'big'], [1.5, 0.55, 'mid'], [2.5, 0.45, 'mid'], [3, 0.7, 'big'], [3.25, 0.45, 'small'], [3.5, 0.6, 'mid'], [3.75, 0.5, 'small']] },
  b_bera: { main: [[0, 1, 'big'], [0.5, 0.35, 'small'], [0.75, 0.35, 'small'], [1.5, 0.75, 'mid'], [2, 0.4, 'small'], [2.5, 0.35, 'small'], [3, 0.9, 'big'], [3.5, 0.55, 'mid']],
    alt: [[0, 1, 'big'], [0.75, 0.4, 'small'], [1.5, 0.7, 'mid'], [2.25, 0.4, 'small'], [3, 0.85, 'big'], [3.25, 0.4, 'small'], [3.5, 0.6, 'mid'], [3.75, 0.4, 'small']],
    fill: [[0, 1, 'big'], [1, 0.6, 'mid'], [1.5, 0.7, 'mid'], [2, 0.75, 'big'], [2.5, 0.6, 'mid'], [3, 0.85, 'big'], [3.25, 0.6, 'mid'], [3.5, 0.8, 'big'], [3.75, 0.7, 'mid']] },
  e_half: { main: [[0, 1, 'big'], [2, 0.85, 'big'], [3.5, 0.45, 'mid']], alt: [[0, 1, 'big'], [1.5, 0.5, 'mid'], [2, 0.85, 'big'], [3, 0.55, 'mid']],
            fill: [[0, 1, 'big'], [1, 0.8, 'big'], [2, 0.9, 'big'], ...roll(2.5, 4, 0.25, 0.4, 1, 'mid')] },
  e_drive: { main: [[0, 1, 'big'], [0.5, 0.3, 'small'], [1, 0.5, 'mid'], [1.5, 0.3, 'small'], [2, 0.9, 'big'], [2.5, 0.3, 'small'], [3, 0.5, 'mid'], [3.5, 0.4, 'small']],
             alt: [[0, 1, 'big'], [0.75, 0.45, 'mid'], [1.5, 0.6, 'mid'], [2, 0.9, 'big'], [2.75, 0.4, 'small'], [3.5, 0.6, 'mid']],
             fill: [[0, 1, 'big'], [1, 0.7, 'mid'], [2, 0.9, 'big'], ...roll(2.5, 4, 0.25, 0.5, 1, 'big')] },
  e_slow: { main: [[0, 1, 'big']], alt: [[0, 1, 'big'], [2, 0.6, 'big']], fill: [[0, 1, 'big'], [2, 0.8, 'big'], [3, 0.8, 'big'], [3.5, 0.9, 'big']] },
  r_epic: { main: [[0, 1, 'big'], [0.75, 0.45, 'small'], [1, 0.6, 'mid'], [1.5, 0.75, 'big'], [2, 1, 'big'], [2.5, 0.5, 'mid'], [2.75, 0.45, 'small'], [3, 0.7, 'mid'], [3.5, 0.6, 'mid']],
            alt: [[0, 1, 'big'], [0.5, 0.5, 'mid'], [1, 0.7, 'mid'], [1.75, 0.5, 'small'], [2, 0.95, 'big'], [2.5, 0.8, 'big'], [3, 0.6, 'mid'], [3.25, 0.45, 'small'], [3.5, 0.7, 'mid'], [3.75, 0.5, 'small']],
            fill: [[0, 1, 'big'], [0.5, 0.6, 'mid'], [1, 0.8, 'big'], [1.5, 0.6, 'mid'], ...roll(2, 4, 0.125, 0.4, 1, 'mid')] },
  r_war: { main: [[0, 1, 'big'], [1, 0.55, 'mid'], [1.5, 0.45, 'small'], [2, 0.9, 'big'], [2.5, 0.7, 'big'], [3, 0.55, 'mid'], [3.5, 0.5, 'mid'], [3.75, 0.4, 'small']],
           alt: [[0, 1, 'big'], [0.75, 0.6, 'big'], [1.5, 0.7, 'mid'], [2, 1, 'big'], [3, 0.7, 'mid'], [3.5, 0.8, 'big']],
           fill: [[0, 1, 'big'], [1, 0.9, 'big'], [2, 0.9, 'big'], ...roll(2.5, 4, 0.25, 0.55, 1, 'big')] },
  pulse: { main: [[0, 0.65, 'big']], alt: [[0, 0.5, 'big'], [2, 0.3, 'mid']], fill: [[0, 0.6, 'big'], [2, 0.4, 'mid'], [3, 0.45, 'mid']] },
  tap3: { main: [[0, 0.5, 'mid']], alt: [[0, 0.45, 'mid'], [2, 0.3, 'small']], fill: [[0, 0.5, 'mid'], [1.5, 0.3, 'small'], [2, 0.4, 'small'], [2.5, 0.45, 'small']] },
  groove: { main: [[0, 0.9, 'big'], [0.75, 0.35, 'small'], [1.5, 0.6, 'mid'], [2, 0.8, 'big'], [2.75, 0.35, 'small'], [3.5, 0.55, 'mid']],
            alt: [[0, 0.9, 'big'], [1, 0.4, 'small'], [1.5, 0.6, 'mid'], [2.5, 0.7, 'mid'], [3, 0.45, 'small'], [3.5, 0.6, 'mid']],
            fill: [[0, 0.9, 'big'], [1, 0.5, 'mid'], [1.5, 0.6, 'mid'], [2, 0.8, 'big'], ...roll(2.5, 4, 0.25, 0.35, 0.8, 'mid')] },
  march: { main: [[0, 1, 'big'], [1, 0.4, 'mid'], [2, 0.85, 'big'], [3, 0.4, 'mid'], [3.5, 0.5, 'mid']],
           alt: [[0, 1, 'big'], [0.5, 0.35, 'small'], [1, 0.45, 'mid'], [2, 0.85, 'big'], [3, 0.55, 'mid']],
           fill: [[0, 1, 'big'], [1, 0.6, 'mid'], [2, 0.7, 'mid'], [2.5, 0.7, 'mid'], [3, 0.85, 'big'], [3.5, 0.95, 'big']] },
  heavy: { main: [[0, 1, 'big'], [0.5, 0.45, 'mid'], [2, 1, 'big'], [3, 0.55, 'mid'], [3.5, 0.7, 'mid']],
           alt: [[0, 1, 'big'], [1.5, 0.55, 'mid'], [2, 0.9, 'big'], [2.75, 0.45, 'small'], [3.5, 0.8, 'big']],
           fill: [[0, 1, 'big'], [1, 0.7, 'big'], ...roll(2, 4, 0.25, 0.45, 1, 'mid')] },
  heart: { main: [[0, 0.8, 'big'], [0.4, 0.55, 'big']], alt: [], fill: [[0, 0.8, 'big'], [0.4, 0.55, 'big'], [2, 0.55, 'big'], [2.4, 0.4, 'big']] },
  b_capital: { main: [[0, 1, 'big'], [1.5, 0.55, 'mid'], [2, 0.9, 'big'], [3, 0.45, 'mid'], [3.5, 0.6, 'mid']],
               alt: [[0, 1, 'big'], [1, 0.45, 'mid'], [2, 0.9, 'big'], [2.5, 0.45, 'small'], [3.5, 0.7, 'mid']],
               fill: [[0, 1, 'big'], [1, 0.7, 'mid'], [2, 0.8, 'big'], [2.5, 0.8, 'mid'], [3, 0.9, 'big'], [3.5, 1, 'big']] },
  b_east: { main: [[0, 0.9, 'big'], [1.5, 0.6, 'mid'], [3, 0.7, 'mid']], alt: [[0, 0.9, 'big'], [1.5, 0.6, 'mid'], [2.5, 0.35, 'small'], [3, 0.7, 'mid'], [3.5, 0.4, 'small']],
            fill: [[0, 0.9, 'big'], [1.5, 0.6, 'mid'], [3, 0.7, 'mid'], ...roll(3.25, 4, 0.25, 0.45, 0.75)] },
  b_north: { main: [[0, 1, 'big']], alt: [[0, 0.9, 'big'], [2, 0.55, 'big']], fill: [[0, 1, 'big'], [2, 0.7, 'big'], [3, 0.5, 'mid'], [3.5, 0.65, 'mid']] },
  b_south: { main: [[0, 1, 'big'], [0.75, 0.4, 'small'], [1.5, 0.7, 'mid'], [2, 0.9, 'big'], [2.5, 0.45, 'small'], [2.75, 0.45, 'small'], [3.5, 0.7, 'mid']],
             alt: [[0, 1, 'big'], [0.5, 0.4, 'small'], [1, 0.6, 'mid'], [1.75, 0.5, 'mid'], [2.5, 0.85, 'big'], [3.25, 0.45, 'small'], [3.5, 0.6, 'mid']],
             fill: [[0, 1, 'big'], [1, 0.7, 'mid'], ...roll(1.5, 4, 0.25, 0.4, 1, 'mid')] },
  b_frontier: { main: [[0, 1, 'big'], [0.5, 0.4, 'small'], [1, 0.6, 'mid'], [2, 0.95, 'big'], [2.5, 0.4, 'small'], [3, 0.6, 'mid'], [3.5, 0.5, 'small']],
                alt: [[0, 1, 'big'], [1, 0.6, 'mid'], [1.5, 0.5, 'mid'], [2, 0.95, 'big'], [3, 0.7, 'big'], [3.5, 0.6, 'mid']],
                fill: [[0, 1, 'big'], [0.5, 0.6, 'mid'], [1, 0.7, 'mid'], [1.5, 0.7, 'mid'], [2, 0.9, 'big'], [2.5, 0.9, 'big'], [3, 1, 'big'], [3.5, 1, 'big']] },
  b_underworld: { main: [[0, 0.9, 'big'], [0.35, 0.6, 'big'], [2.5, 0.55, 'mid']], alt: [[0, 0.9, 'big'], [1.5, 0.5, 'mid'], [1.85, 0.5, 'mid']],
                  fill: [[0, 0.9, 'big'], [1, 0.6, 'mid'], [2, 0.7, 'big'], [3, 0.8, 'big'], [3.5, 0.65, 'mid']] },
  b_heaven: { main: [[0, 1, 'big'], [2.5, 0.55, 'mid']], alt: [[0, 0.9, 'big'], [1.5, 0.45, 'mid'], [3, 0.55, 'mid']], fill: [[0, 1, 'big'], [2, 0.8, 'big'], [3, 0.85, 'big'], [3.5, 0.95, 'big']] },
  b_abyss: { main: [[0, 1, 'big'], [0.5, 0.45, 'mid'], [1, 0.7, 'big'], [1.5, 0.45, 'mid'], [2, 1, 'big'], [2.5, 0.45, 'mid'], [3, 0.7, 'big'], [3.5, 0.55, 'mid']],
             alt: [[0, 1, 'big'], [0.75, 0.5, 'mid'], [1.5, 0.8, 'big'], [2, 0.9, 'big'], [3, 0.55, 'mid'], [3.25, 0.55, 'mid'], [3.5, 0.8, 'big']],
             fill: [[0, 1, 'big'], ...roll(1, 4, 0.25, 0.4, 1, 'mid')] },
  b_mukjeok: { main: [[0, 0.9, 'big'], [2.5, 0.5, 'mid']], alt: [[0, 0.9, 'big'], [1.5, 0.4, 'small'], [3, 0.6, 'mid']], fill: [[0, 0.9, 'big'], [1.5, 0.5, 'mid'], [2.5, 0.65, 'mid'], [3, 0.8, 'big'], [3.5, 0.85, 'big']] },
  b_mukjeok2: { main: [[0, 0.9, 'big'], [1, 0.4, 'small'], [1.5, 0.5, 'mid'], [2.5, 0.6, 'mid'], [3, 0.45, 'small'], [3.5, 0.55, 'mid']],
    alt: [[0, 0.9, 'big'], [0.75, 0.35, 'small'], [1.5, 0.55, 'mid'], [2, 0.75, 'big'], [3, 0.5, 'mid'], [3.5, 0.6, 'mid']],
    fill: [[0, 0.9, 'big'], [1, 0.55, 'mid'], [1.5, 0.6, 'mid'], [2, 0.8, 'big'], ...roll(2.5, 4, 0.25, 0.4, 0.85, 'mid')] },
  b_gwiheo: { main: [[0, 1, 'big'], [1.5, 0.5, 'mid'], [3, 0.7, 'big']], alt: [[0, 1, 'big'], [2, 0.6, 'big']], fill: [[0, 1, 'big'], [1, 0.6, 'mid'], [2, 0.8, 'big'], [2.5, 0.6, 'mid'], [3, 0.9, 'big'], [3.5, 0.9, 'big']] },
  p_wave: { main: [[0, 0.45, 'mid'], [1.5, 0.25, 'small']], alt: [[0, 0.4, 'mid'], [2, 0.3, 'small']], fill: [[0, 0.5, 'mid'], [1, 0.3, 'small'], [1.5, 0.35, 'small'], [2, 0.4, 'mid'], [2.5, 0.45, 'small']] },
  b_pado: { main: [[0, 0.9, 'big'], [1, 0.4, 'small'], [1.5, 0.55, 'mid'], [2.5, 0.7, 'mid'], [3, 0.4, 'small'], [3.5, 0.5, 'mid']],
            alt: [[0, 0.9, 'big'], [0.75, 0.35, 'small'], [1.5, 0.6, 'mid'], [2, 0.7, 'big'], [3, 0.5, 'mid'], [3.5, 0.45, 'small']],
            fill: [[0, 0.9, 'big'], [1.5, 0.6, 'mid'], [2, 0.75, 'big'], ...roll(2.5, 4, 0.25, 0.35, 0.8, 'mid')] },
  hammer: { main: [[0, 0.9, 'big'], [1, 0.5, 'small'], [1.5, 0.35, 'small'], [2, 0.7, 'mid'], [3, 0.5, 'small'], [3.25, 0.35, 'small'], [3.5, 0.5, 'small']],
            alt: [[0, 0.9, 'big'], [1, 0.5, 'small'], [2, 0.7, 'mid'], [2.5, 0.4, 'small'], [3, 0.6, 'small'], [3.5, 0.45, 'small']],
            fill: [[0, 0.9, 'big'], [1, 0.55, 'small'], [2, 0.75, 'mid'], ...roll(2.5, 4, 0.25, 0.4, 0.85)] },
  b_bulssi: { main: [[0, 1, 'big'], [0.5, 0.45, 'small'], [1, 0.6, 'small'], [1.5, 0.7, 'mid'], [2, 1, 'big'], [2.5, 0.45, 'small'], [3, 0.65, 'small'], [3.5, 0.75, 'mid']],
              alt: [[0, 1, 'big'], [0.75, 0.5, 'small'], [1.5, 0.7, 'mid'], [2, 0.9, 'big'], [2.25, 0.6, 'big'], [3, 0.6, 'small'], [3.5, 0.8, 'mid']],
              fill: [[0, 1, 'big'], [1, 0.8, 'big'], ...roll(2, 4, 0.25, 0.45, 1, 'small')] },
  b_jaebit: { main: [[0, 0.8, 'big'], [1.5, 0.4, 'small'], [2.5, 0.55, 'mid']], alt: [[0, 0.8, 'big'], [1, 0.35, 'small'], [2, 0.5, 'mid'], [3.5, 0.45, 'small']],
              fill: [[0, 0.8, 'big'], [1.5, 0.5, 'mid'], [2.5, 0.6, 'mid'], [3, 0.7, 'big'], [3.5, 0.75, 'mid']] },
  n_step: { main: [[0, 0.6, 'big']], alt: [[0, 0.5, 'big'], [3, 0.3, 'mid']], fill: [[0, 0.6, 'big'], [2, 0.45, 'big'], [3, 0.5, 'mid']] },
  b_nunmaru: { main: [[0, 1, 'big'], [1, 0.45, 'mid'], [2, 0.8, 'big']], alt: [[0, 1, 'big'], [2, 0.8, 'big'], [3, 0.5, 'mid']],
               fill: [[0, 1, 'big'], [1, 0.6, 'big'], [2, 0.8, 'big'], [3, 0.9, 'big'], [3.5, 0.7, 'mid']] },
  tabla: { main: [[0, 0.8, 'mid'], [0.5, 0.35, 'small'], [0.75, 0.3, 'small'], [1, 0.5, 'small'], [1.5, 0.6, 'mid'], [2, 0.35, 'small'], [2.5, 0.7, 'big'], [3, 0.4, 'small'], [3.5, 0.5, 'mid'], [3.75, 0.3, 'small']],
           alt: [[0, 0.8, 'mid'], [0.5, 0.4, 'small'], [1, 0.45, 'small'], [1.25, 0.3, 'small'], [1.5, 0.6, 'mid'], [2.5, 0.65, 'big'], [3, 0.45, 'small'], [3.5, 0.55, 'mid']],
           fill: [[0, 0.8, 'mid'], [1, 0.5, 'small'], [1.5, 0.65, 'mid'], ...roll(2, 4, 0.25, 0.3, 0.8)] },
  b_dalmaji: { main: [[0, 1, 'big'], [0.5, 0.4, 'small'], [0.75, 0.35, 'small'], [1, 0.6, 'mid'], [1.5, 0.7, 'mid'], [2, 0.9, 'big'], [2.5, 0.45, 'small'], [3, 0.6, 'mid'], [3.5, 0.7, 'mid'], [3.75, 0.4, 'small']],
               alt: [[0, 1, 'big'], [0.5, 0.45, 'small'], [1, 0.6, 'mid'], [1.75, 0.5, 'small'], [2, 0.9, 'big'], [2.5, 0.6, 'mid'], [3.25, 0.45, 'small'], [3.5, 0.75, 'mid']],
               fill: [[0, 1, 'big'], [1, 0.7, 'mid'], ...roll(1.5, 4, 0.25, 0.4, 1)] },
  gong: { main: [[0, 0.75, 'big'], [2, 0.35, 'mid']], alt: [[0, 0.6, 'big'], [1.5, 0.3, 'small'], [3, 0.4, 'mid']], fill: [[0, 0.7, 'big'], [2, 0.5, 'mid'], [2.5, 0.4, 'mid'], [3, 0.55, 'mid'], [3.5, 0.6, 'mid']] },
  b_haeoreum: { main: [[0, 1, 'big'], [1, 0.45, 'mid'], [1.5, 0.35, 'small'], [2, 0.8, 'big'], [3, 0.5, 'mid'], [3.5, 0.4, 'small']],
                alt: [[0, 1, 'big'], [0.5, 0.35, 'small'], [1.5, 0.55, 'mid'], [2.5, 0.7, 'big'], [3, 0.45, 'mid'], [3.5, 0.5, 'mid']],
                fill: [[0, 1, 'big'], [1, 0.6, 'mid'], [2, 0.8, 'big'], [2.5, 0.7, 'mid'], [3, 0.9, 'big'], [3.5, 0.95, 'big']] },
  doli: { main: [[0, 0.55, 'big'], [1.5, 0.3, 'small']], alt: [[0, 0.5, 'big'], [1, 0.25, 'small'], [2, 0.3, 'small']], fill: [[0, 0.55, 'big'], [1, 0.35, 'small'], [1.5, 0.35, 'small'], [2, 0.45, 'mid'], [2.5, 0.5, 'mid']] },
  b_gureum: { main: [[0, 1, 'big'], [0.75, 0.4, 'small'], [1, 0.55, 'mid'], [2, 0.9, 'big'], [2.75, 0.4, 'small'], [3, 0.55, 'mid'], [3.5, 0.45, 'small']],
              alt: [[0, 1, 'big'], [0.5, 0.4, 'small'], [1, 0.6, 'mid'], [1.5, 0.4, 'small'], [2, 0.9, 'big'], [3, 0.6, 'mid'], [3.5, 0.6, 'mid']],
              fill: [[0, 1, 'big'], [1, 0.6, 'mid'], ...roll(2, 4, 0.25, 0.4, 0.9, 'mid')] },
  maqsum: { main: [[0, 0.7, 'big'], [0.5, 0.35, 'small'], [1.5, 0.35, 'small'], [2, 0.6, 'big'], [3, 0.35, 'small']],
            alt: [[0, 0.7, 'big'], [0.5, 0.3, 'small'], [1, 0.25, 'small'], [1.5, 0.35, 'small'], [2, 0.6, 'big'], [3, 0.35, 'small'], [3.5, 0.25, 'small']],
            fill: [[0, 0.7, 'big'], [0.5, 0.35, 'small'], [1.5, 0.4, 'small'], [2, 0.6, 'big'], ...roll(2.5, 4, 0.25, 0.3, 0.6)] },
  b_saidi: { main: [[0, 1, 'big'], [0.5, 0.45, 'small'], [1, 0.9, 'big'], [1.5, 0.8, 'big'], [2, 0.5, 'mid'], [3, 0.5, 'small']],
             alt: [[0, 1, 'big'], [0.5, 0.45, 'small'], [1, 0.9, 'big'], [1.5, 0.8, 'big'], [2, 0.5, 'mid'], [2.5, 0.4, 'small'], [3, 0.55, 'mid'], [3.5, 0.45, 'small']],
             fill: [[0, 1, 'big'], [1, 0.9, 'big'], [1.5, 0.8, 'big'], ...roll(2, 4, 0.25, 0.4, 0.95, 'mid')] },
  dap: { main: [[0, 0.55, 'big'], [1.5, 0.3, 'small'], [2.5, 0.35, 'mid']], alt: [[0, 0.5, 'big'], [0.75, 0.25, 'small'], [2, 0.35, 'mid'], [3, 0.25, 'small']],
         fill: [[0, 0.55, 'big'], [1.5, 0.35, 'small'], [2, 0.4, 'mid'], [2.5, 0.45, 'mid'], [3, 0.5, 'mid'], [3.5, 0.55, 'big']] },
  b_dap: { main: [[0, 1, 'big'], [0.5, 0.4, 'small'], [0.75, 0.4, 'small'], [1.5, 0.7, 'mid'], [2, 0.9, 'big'], [2.75, 0.45, 'small'], [3, 0.6, 'mid'], [3.5, 0.5, 'small']],
           alt: [[0, 1, 'big'], [0.75, 0.45, 'small'], [1.5, 0.7, 'mid'], [2.5, 0.85, 'big'], [3, 0.5, 'small'], [3.5, 0.65, 'mid']],
           fill: [[0, 1, 'big'], [1, 0.7, 'mid'], ...roll(1.5, 4, 0.25, 0.4, 0.95)] },
  bodu3: { main: [[0, 0.75, 'big'], [1.5, 0.35, 'mid'], [2, 0.45, 'mid']], alt: [[0, 0.7, 'big'], [1, 0.3, 'small'], [2, 0.5, 'mid'], [2.5, 0.3, 'small']],
           fill: [[0, 0.75, 'big'], ...roll(1, 3, 0.25, 0.3, 0.75, 'mid')] },
  b_bodu: { main: [[0, 1, 'big'], [0.5, 0.5, 'mid'], [1, 0.7, 'big'], [1.5, 0.5, 'mid'], [2, 1, 'big'], [2.5, 0.5, 'mid'], [3, 0.7, 'big'], [3.25, 0.45, 'small'], [3.5, 0.6, 'mid']],
            alt: [[0, 1, 'big'], [0.75, 0.5, 'mid'], [1.5, 0.8, 'big'], [2, 1, 'big'], [2.75, 0.5, 'mid'], [3.5, 0.85, 'big']],
            fill: [[0, 1, 'big'], ...roll(0.5, 4, 0.25, 0.4, 1, 'big')] },
};
const F = (s, ins, v, o = {}) => ({ s, ins, v, ...o });
const PROFILES = {
  capital: { tonic: 62, mode: 'minor', bpm: 72, meter: 4, rhy: 'calm', lead: 'shakuhachi', lead2: 'koto', counter: 'koto', arp: 'harp', acc: 'calm', bass: 'half', drum: 'pulse', drumIn: ['B', 'A3'], pad: 'light', bell: 0.25,
    bt: { bpm: 104, lead: 'shakuhachi', lead2: 'flute', acc: 'battle', arp: 'koto', bass: 'battle', drum: 'b_capital', form: [F('A', 'lead', 0.85), F('B', 'lead2', 0.95, { duet: 'shakuhachi', trem: true })] },
    form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.5), F('A2', 'lead', 0.66, { echo: 'koto' }), F('B', 'lead2', 0.85, { duet: 'shakuhachi' }), F('A3', 'lead', 0.58), F('bridge', 0, 0.3, { n: 2 })] },
  east: { tonic: 64, mode: 'major', bpm: 108, meter: 3, rhy: 'dance3', lead: 'flute', lead2: 'koto', counter: 'harp', arp: 'koto', acc: 'waltz', bass: 'waltz', drum: 'tap3', drumIn: ['A2', 'B', 'C'], pad: 'light', bell: 0.15,
    bt: { bpm: 120, lead: 'flute', lead2: 'koto', acc: 'flowing', arp: 'harp', bass: 'drive', drum: 'b_east', form: [F('A', 'lead', 0.85, { echo: 'koto' }), F('B', 'lead2', 0.9, { duet: 'flute' })] },
    form: [F('intro', 0, 0.4, { n: 2 }), F('A', 'lead', 0.6), F('B', 'lead2', 0.7, { echo: 'harp' }), F('A2', 'lead', 0.75, { duet: 'shakuhachi' }), F('C', 'shakuhachi', 0.6), F('A', 'lead', 0.7)] },
  north: { tonic: 57, mode: 'minor', bpm: 54, meter: 4, rhy: 'lament', lead: 'piano', lead2: 'cello', counter: 'shakuhachi', arp: 'piano', acc: 'sparse', bass: 'long', drum: null, pad: 'light', bell: 0.12,
    bt: { bpm: 72, mode: 'minor', lead: 'piano', lead2: 'cello', counter: 'shakuhachi', arp: 'piano', acc: 'sparse', bass: 'long', drum: 'b_north', pad: 'swell', bell: 0.7, rhy: 'lament', form: [F('A', 'lead', 0.9, { oct: -7 }), F('B', 'lead2', 0.95, { oct: -14, duet: 'shakuhachi' })] },
    form: [F('intro', 0, 0.3, { n: 3 }), F('A', 'lead', 0.55), F('A2', 'lead2', 0.6, { oct: -14 }), F('B', 'lead', 0.78, { duet: 'shakuhachi' }), F('A3', 'lead', 0.5), F('bridge', 0, 0.25, { n: 2 })] },
  south: { tonic: 60, mode: 'major', bpm: 124, meter: 4, rhy: 'fast', lead: 'shakuhachi', lead2: 'koto', counter: 'koto', arp: 'koto', acc: 'fast', bass: 'drive', drum: 'groove', pad: 'light', bell: 0.08,
    bt: { bpm: 136, lead: 'shakuhachi', lead2: 'flute', acc: 'fast', arp: 'koto', bass: 'drive', drum: 'b_south', form: [F('A', 'lead', 0.85), F('B', 'lead2', 0.95, { duet: 'shakuhachi' })] },
    form: [F('drop', 0, 0.55, { n: 2 }), F('A', 'lead', 0.7, { duet: 'flute' }), F('A2', 'lead', 0.78, { echo: 'koto' }), F('B', 'lead2', 0.85, { duet: 'flute' }), F('drop', 0, 0.6, { n: 2 }), F('A', 'flute', 0.8, { duet: 'shakuhachi' })] },
  frontier: { tonic: 64, mode: 'minor', bpm: 88, meter: 4, rhy: 'calm', lead: 'fiddle', lead2: 'flute', counter: 'shakuhachi', arp: 'harp', acc: 'ostinato', accIns: 'strings', bass: 'march', drum: 'march', pad: 'swell', bell: 0.05,
    bt: { bpm: 112, lead: 'fiddle', lead2: 'strings', acc: 'ostinato', accIns: 'strings', bass: 'march', drum: 'b_frontier', pad: 'swell', form: [F('A', 'lead', 0.85), F('B', 'lead2', 0.95, { oct: -7, trem: true })] },
    form: [F('drop', 0, 0.5, { n: 2 }), F('A', 'lead', 0.65), F('A2', 'lead', 0.78, { duet: 'shakuhachi' }), F('B', 'lead2', 0.92, { duet: 'fiddle', trem: true }), F('A3', 'lead', 0.7), F('bridge', 0, 0.4, { n: 1 })] },
  underworld: { tonic: 61, mode: 'phryg', bpm: 48, meter: 4, rhy: 'lament', lead: 'shakuhachi', lead2: 'piano', counter: 'harp', arp: 'piano', acc: 'eerie', bass: 'pedal', drum: 'heart', pad: 'open', bell: 0.4,
    bt: { bpm: 96, lead: 'shakuhachi', lead2: 'piano', acc: 'eerie', arp: 'piano', bass: 'drive', drum: 'b_underworld', pad: 'open', form: [F('A', 'lead', 0.85), F('B', 'lead2', 0.95, { oct: -7 })] },
    form: [F('intro', 0, 0.3, { n: 2 }), F('A', 'lead', 0.5), F('drop', 0, 0.35, { n: 2 }), F('A2', 'lead', 0.55, { echo: 'harp' }), F('B', 'lead2', 0.65, { oct: -7 }), F('A3', 'lead', 0.45)] },
  heavenward: { tonic: 65, mode: 'major', bpm: 66, meter: 4, rhy: 'calm', lead: 'piano', lead2: 'flute', counter: 'harp', arp: 'harp', acc: 'shimmer', bass: 'long', drum: null, pad: 'light', bell: 0.55,
    bt: { bpm: 104, lead: 'piano', lead2: 'flute', acc: 'shimmer', arp: 'harp', bass: 'half', drum: 'b_heaven', bell: 0.6, form: [F('A', 'lead', 0.85), F('B', 'lead2', 0.95, { echo: 'bell' })] },
    form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.5), F('A2', 'lead', 0.62, { echo: 'bell' }), F('B', 'lead2', 0.7, { duet: 'shakuhachi' }), F('A3', 'lead', 0.5)] },
  abyss: { tonic: 59, mode: 'minor', prog: 'tango', bpm: 56, meter: 4, rhy: 'oblivion', lead: 'piano', lead2: 'piano', counter: 'piano', arp: 'piano', acc: 'tango', bass: 'tango', bassIns: 'piano', drum: null, pad: 'none', bell: 0, soft: 0.8,
    bt: { bpm: 72, soft: 0.85, rhy: 'oblivion2', lead: 'piano', lead2: 'piano', counter: 'piano', arp: 'piano', acc: 'tango8', bass: 'tango', bassIns: 'piano', pad: 'none', bell: 0,
      form: [F('A', 'lead', 0.8), F('B', 'lead2', 0.92, { duet: 'piano' }), F('A2', 'lead', 0.85, { oct: -7 })] },
    form: [F('intro', 0, 0.4, { n: 2 }), F('A', 'lead', 0.55), F('A2', 'lead', 0.62, { echo: 'piano' }), F('B', 'lead2', 0.78, { duet: 'piano' }), F('A3', 'lead', 0.5, { oct: -7 }), F('bridge', 0, 0.35, { n: 1 })] },
  gwiheo: { tonic: 50, mode: 'minor', prog: 'tango', bpm: 54, meter: 4, rhy: 'oblivion', lead: 'cello', lead2: 'strings', counter: 'cello', arp: 'harp', accIns: 'harp', acc: 'tango', bass: 'tango', drum: null, pad: 'sustain', bell: 0,
    bt: { bpm: 70, rhy: 'oblivion2', lead: 'cello', lead2: 'strings', counter: 'cello', arp: 'harp', accIns: 'harp', acc: 'tango8', bass: 'tango', pad: 'sustain', bell: 0,
      form: [F('A', 'lead', 0.85, { oct: -7 }), F('B', 'lead2', 0.95, { duet: 'cello' }), F('A2', 'lead', 0.88, { oct: -7, echo: 'strings' })] },
    form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.6, { oct: -7 }), F('A2', 'lead', 0.66, { oct: -7, echo: 'strings' }), F('B', 'lead2', 0.8, { duet: 'cello' }), F('A3', 'lead', 0.55, { oct: -7 }), F('bridge', 0, 0.35, { n: 1 })] },
  deungdo: { tonic: 54, mode: 'minor', bpm: 58, meter: 3, rhy: 'slow3', lead: 'harp', lead2: 'piano', counter: 'bell', arp: 'harp', accIns: 'harp', acc: 'slow3', bass: 'long', drum: null, pad: 'open', bell: 0.5, soft: 0.8,
    bt: { bpm: 96, rhy: 'battle', lead: 'piano', lead2: 'cello', counter: 'bell', arp: 'harp', accIns: 'harp', acc: 'battle', bass: 'battle', drum: 'b_heaven', pad: 'swell', bell: 0.4,
      form: [F('A', 'lead', 0.85, { echo: 'bell' }), F('B', 'lead2', 0.95, { duet: 'piano' }), F('A2', 'lead', 0.9, { echo: 'harp' })] },
    form: [F('intro', 0, 0.3, { n: 2 }), F('A', 'lead', 0.5, { echo: 'bell' }), F('drop', 0, 0.25, { n: 2 }), F('A2', 'lead2', 0.5), F('bridge', 0, 0.25, { n: 2 })],
    lit: { bpm: 62, lead2: 'cello', counter: 'fiddle', arp: 'koto', accIns: 'koto', acc: 'dance3', bass: 'waltz', pad: 'sustain', bell: 0.3, soft: 0.9,
      form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.55, { echo: 'bell' }), F('A2', 'lead2', 0.65, { oct: -7, duet: 'fiddle' }), F('B', 'fiddle', 0.75, { duet: 'cello' }), F('A3', 'lead', 0.6, { echo: 'koto' }), F('bridge', 0, 0.3, { n: 1 })] } },
  mukjeok: { tonic: 55, mode: 'minor', bpm: 76, meter: 4, rhy: 'oblivion2', lead: 'shakuhachi', lead2: 'piano', counter: 'harp', arp: 'piano', accIns: 'harp', acc: 'inkrain8', bass: 'half', drum: 'b_mukjeok', drumIn: null, pad: 'swell', bell: 0.1, soft: 0.9, bshape: true,
    bt: { bpm: 90, rhy: 'oblivion2', lead: 'shakuhachi', lead2: 'piano', counter: 'harp', arp: 'piano', accIns: 'piano', acc: 'inkrain16', bass: 'half', drum: 'b_mukjeok2', pad: 'swell', bell: 0.1,
      form: [F('A', 'lead', 0.88, { oct: -7 }), F('B', 'lead2', 0.95, { duet: 'shakuhachi' }), F('A2', 'lead', 0.9, { oct: -7, echo: 'harp' })] },
    form: [F('A', 'lead', 0.85, { oct: -7 }), F('B', 'lead2', 0.92, { duet: 'shakuhachi' }), F('A2', 'lead', 0.88, { oct: -7, echo: 'harp' })] },
  pado: { tonic: 58, mode: 'major', snap: 'penta', prog: 'major', bpm: 92, gain: 1.1, meter: 4, rhy: 'calm', lead: 'marimba', lead2: 'kalimba', counter: 'kalimba', arp: 'kalimba', accIns: 'steeldrum', acc: 'steelwave', accOct: -7, accLen: 0.7,
    bass: 'half', bassIns: 'marimba', bassOct: -7, drum: 'p_wave', kit: 'hand', drumIn: ['A2', 'B', 'A3'], pad: 'none', bell: 0.3, bellIns: 'kalimba', tremIns: 'marimba',
    bt: { bpm: 120, rhy: 'battle', lead: 'marimba', lead2: 'steeldrum', counter: 'kalimba', arp: 'kalimba', accIns: 'steeldrum', acc: 'steel16', accOct: -7, accLen: 0.35, bass: 'drive', bassIns: 'marimba', bassOct: -7,
      drum: 'b_pado', kit: 'hand', drumVol: 0.75, pad: 'none', bell: 0.2, bellIns: 'kalimba',
      form: [F('A', 'lead', 0.88, { echo: 'kalimba' }), F('B', 'lead2', 0.95, { duet: 'marimba', trem: true }), F('A2', 'lead', 0.9, { echo: 'steeldrum' })] },
    form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.6), F('A2', 'lead', 0.68, { echo: 'kalimba' }), F('B', 'lead2', 0.78, { duet: 'marimba' }), F('A3', 'lead', 0.62, { trem: true }), F('bridge', 0, 0.3, { n: 1 })] },
  bulssi: { tonic: 53, mode: 'pelog', snap: 'selisir', prog: 'minor', bpm: 104, meter: 4, rhy: 'calm', lead: 'vibes', lead2: 'tubular', counter: 'vibes', arp: 'glock', accIns: 'glock', acc: 'polos', accOct: 7, accLen: 0.45,
    acc2: 'sangsih', acc2Ins: 'vibes', acc2Oct: 0, acc2Len: 0.35, acc2Vol: 0.8, bass: 'gongan', bassIns: 'vibes', bassOct: -7, gong: ['tubular', -14, 0.75],
    drum: 'hammer', kit: 'kendang', drumIn: ['A', 'A2', 'B', 'A3'], pad: 'none', bell: 0, tremIns: 'glock',
    bt: { bpm: 132, rhy: 'battle', lead: 'vibes', lead2: 'tubular', counter: 'glock', arp: 'glock', accIns: 'glock', acc: 'polos', accOct: 7, accLen: 0.3, acc2: 'sangsih', acc2Ins: 'vibes', acc2Oct: 0, acc2Len: 0.25,
      bass: 'drive', bassIns: 'vibes', bassOct: -7, gong: ['tubular', -14, 0.85], drum: 'b_bulssi', kit: 'kendang', pad: 'none', bell: 0, tremIns: 'glock',
      form: [F('A', 'lead', 0.9), F('B', 'lead2', 0.95, { duet: 'vibes', trem: true }), F('A2', 'lead', 0.9, { echo: 'glock' })] },
    form: [F('drop', 0, 0.5, { n: 2 }), F('A', 'lead', 0.65), F('A2', 'lead', 0.72, { echo: 'glock' }), F('B', 'lead2', 0.82, { duet: 'vibes' }), F('A3', 'lead', 0.7, { trem: true }), F('bridge', 0, 0.4, { n: 1 })] },
  jaebit: { tonic: 56, mode: 'major', snap: 'slendro', prog: 'major', bpm: 66, meter: 4, rhy: 'calm', lead: 'ocarina', lead2: 'xylophone', counter: 'kalimba', arp: 'kalimba', accIns: 'kalimba', acc: 'raindrop', accOct: 0,
    acc2: 'angklung', acc2Ins: 'marimba', acc2Oct: -7, acc2Len: 0.22, acc2Vol: 0.55, bass: 'half', bassIns: 'marimba', bassOct: -7, drum: 'n_step', kit: 'forest', drumIn: ['A2', 'B', 'A3'],
    pad: 'sustain', padIns: 'choir', padVol: 0.5, bell: 0.25, bellIns: 'tinkle', tremIns: 'marimba', soft: 0.85,
    bt: { bpm: 96, gain: 1.15, rhy: 'oblivion2', lead: 'ocarina', lead2: 'xylophone', counter: 'kalimba', arp: 'kalimba', accIns: 'xylophone', acc: 'angklung', accOct: -7, accLen: 0.22, acc2: 'raindrop', acc2Ins: 'kalimba', acc2Oct: 0, acc2Len: 1,
      bass: 'half', bassIns: 'marimba', bassOct: -7, drum: 'b_jaebit', kit: 'forest', pad: 'sustain', padIns: 'choir', padVol: 0.4, bell: 0.2, bellIns: 'tinkle',
      form: [F('A', 'lead', 0.85), F('B', 'lead2', 0.95, { duet: 'ocarina', trem: true }), F('A2', 'lead', 0.9, { echo: 'kalimba' })] },
    form: [F('intro', 0, 0.3, { n: 2 }), F('A', 'lead', 0.5), F('A2', 'lead', 0.58, { echo: 'kalimba' }), F('B', 'lead2', 0.66, { trem: true }), F('A3', 'lead', 0.52), F('bridge', 0, 0.3, { n: 2 })] },
  nunmaru: { tonic: 60, mode: 'dorian', snap: 'himal', prog: 'minor', bpm: 46, meter: 4, rhy: 'lament', lead: 'panflute', lead2: 'choir', counter: 'panflute', arp: 'tinkle', accIns: 'tinkle', acc: 'bowl', accOct: 0, accLen: 2.5,
    bass: 'pedal', bassIns: 'choir', bassOct: -7, gong: ['tubular', -7, 0.45], drum: 'n_step', kit: 'himal', drumIn: ['B', 'A3'], pad: 'open', padIns: 'choir', padOct: -7, padVol: 0.8, bell: 0.5, bellIns: 'tinkle',
    bt: { bpm: 80, rhy: 'battle', lead: 'panflute', lead2: 'choir', counter: 'panflute', arp: 'tinkle', accIns: 'tubular', acc: 'drone', accOct: -7, accLen: 2, bass: 'long', bassIns: 'choir', bassOct: -7,
      gong: ['tubular', -7, 0.6], drum: 'b_nunmaru', kit: 'himal', pad: 'open', padIns: 'choir', padOct: -7, padVol: 0.7, bell: 0.5, bellIns: 'tinkle',
      form: [F('A', 'lead', 0.88), F('B', 'lead2', 0.95, { duet: 'panflute' }), F('A2', 'lead', 0.9, { echo: 'tubular' })] },
    form: [F('intro', 0, 0.3, { n: 3 }), F('A', 'lead', 0.5), F('A2', 'lead', 0.58, { echo: 'tubular' }), F('B', 'lead2', 0.7, { oct: -7, duet: 'panflute' }), F('A3', 'lead', 0.5), F('bridge', 0, 0.25, { n: 2 })] },
  dalmaji: { tonic: 62, mode: 'bhairav', prog: 'major', bpm: 100, meter: 4, rhy: 'fast', lead: 'sitar', lead2: 'shanai', counter: 'shanai', arp: 'sitar', accIns: 'sitar', acc: 'sitar', accOct: -7, accLen: 0.8,
    bass: 'tanpura', bassIns: 'sitar', bassOct: -7, drum: 'tabla', kit: 'tabla', pad: 'none', bell: 0.15, bellIns: 'tinkle', tremIns: 'sitar',
    bt: { bpm: 128, gain: 1.15, lead: 'sitar', lead2: 'shanai', counter: 'sitar', arp: 'sitar', accIns: 'sitar', acc: 'jhala', accOct: -7, accLen: 0.3, bass: 'tanpura', bassIns: 'sitar', bassOct: -7, drum: 'b_dalmaji', kit: 'tabla', pad: 'none', bell: 0.15, bellIns: 'tinkle', tremIns: 'sitar',
      form: [F('A', 'lead', 0.88, { oct: -7 }), F('B', 'lead2', 0.95, { duet: 'sitar' }), F('A2', 'lead', 0.9, { oct: -7, trem: true })] },
    form: [F('drop', 0, 0.55, { n: 2 }), F('A', 'lead', 0.65, { oct: -7 }), F('A2', 'lead', 0.72, { oct: -7, echo: 'sitar' }), F('B', 'lead2', 0.8, { duet: 'sitar' }), F('drop', 0, 0.55, { n: 1 }), F('A3', 'lead', 0.7, { oct: -7 })] },
  goimteo: { tonic: 62, mode: 'todi', prog: 'minor', bpm: 54, gain: 1.6, meter: 4, rhy: 'lament', lead: 'sitar', lead2: 'shanai', counter: 'sitar', arp: 'sitar', accIns: 'tubular', acc: 'drone', accOct: -14, accLen: 3,
    bass: 'tanpura', bassIns: 'sitar', bassOct: -14, gong: ['tubular', -14, 0.5], drum: 'tabla', kit: 'tabla', drumIn: ['A2', 'B'], pad: 'open', padIns: 'choir', padOct: -14, padVol: 0.7, bell: 0,
    bt: { bpm: 96, gain: 1.3, lead: 'sitar', lead2: 'shanai', counter: 'sitar', arp: 'sitar', accIns: 'sitar', acc: 'jhala', accOct: -14, accLen: 0.3, bass: 'tanpura', bassIns: 'sitar', bassOct: -14, gong: ['tubular', -14, 0.6],
      drum: 'b_dalmaji', kit: 'tabla', pad: 'open', padIns: 'choir', padOct: -14, padVol: 0.6, bell: 0,
      form: [F('A', 'lead', 0.88, { oct: -7 }), F('B', 'lead2', 0.95, { oct: -7, duet: 'sitar' }), F('A2', 'lead', 0.9, { oct: -7 })] },
    form: [F('intro', 0, 0.3, { n: 2 }), F('A', 'lead', 0.5, { oct: -7 }), F('drop', 0, 0.35, { n: 1 }), F('A2', 'lead', 0.58, { oct: -7 }), F('B', 'lead2', 0.68, { oct: -7 }), F('A3', 'lead', 0.52, { oct: -7 })] },
  gureum: { tonic: 64, mode: 'dorian', prog: 'minor', bpm: 64, meter: 3, rhy: 'slow3', lead: 'oboe', lead2: 'fiddle', counter: 'oud', arp: 'oud', accIns: 'oud', acc: 'slow3', accOct: -7,
    bass: 'long', bassIns: 'cello', drum: 'doli', kit: 'hand', drumIn: ['B', 'A3'], pad: 'open', padIns: 'choir', padOct: -7, padVol: 0.6, bell: 0.15, bellIns: 'tinkle', tremIns: 'oud', soft: 0.9,
    bt: { bpm: 112, rhy: 'battle', lead: 'fiddle', lead2: 'oboe', counter: 'oud', arp: 'oud', accIns: 'oud', acc: 'battle', accOct: -7, bass: 'drive', bassIns: 'cello', drum: 'b_gureum', kit: 'hand', pad: 'light', padIns: 'choir', bell: 0.1, bellIns: 'tinkle', tremIns: 'oud',
      form: [F('A', 'lead', 0.88, { echo: 'oboe' }), F('B', 'lead2', 0.95, { duet: 'fiddle', trem: true }), F('A2', 'lead', 0.9)] },
    form: [F('intro', 0, 0.3, { n: 2 }), F('A', 'lead', 0.55), F('A2', 'lead', 0.62, { echo: 'oud' }), F('B', 'lead2', 0.72, { duet: 'oboe' }), F('A3', 'lead', 0.58), F('bridge', 0, 0.3, { n: 1 })] },
  pulbaram: { tonic: 62, mode: 'hijaz', prog: 'minor', bpm: 80, meter: 4, rhy: 'calm', lead: 'dulcimer', lead2: 'flute', counter: 'oud', arp: 'harp', accIns: 'oud', acc: 'sitar', accOct: -7, accLen: 0.8,
    bass: 'long', bassIns: 'cello', drum: 'maqsum', kit: 'tabla', drumIn: ['A2', 'B', 'A3'], pad: 'light', bell: 0.2, bellIns: 'tinkle', tremIns: 'harp', soft: 0.92,
    bt: { bpm: 116, lead: 'oboe', lead2: 'dulcimer', counter: 'oud', arp: 'harp', accIns: 'oud', acc: 'jhala', accOct: -7, accLen: 0.3, bass: 'drive', bassIns: 'cello', drum: 'b_saidi', kit: 'tabla', pad: 'light', bell: 0.15, bellIns: 'tinkle', tremIns: 'harp',
      form: [F('A', 'lead', 0.88), F('B', 'lead2', 0.95, { duet: 'oud', trem: true }), F('A2', 'lead', 0.9, { echo: 'dulcimer' })] },
    form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.58), F('A2', 'lead2', 0.62, { oct: -7, echo: 'harp' }), F('B', 'oud', 0.72, { duet: 'flute', trem: true }), F('A3', 'lead', 0.6), F('bridge', 0, 0.3, { n: 1 })] },
  bamul: { tonic: 55, mode: 'dorian', prog: 'minor', bpm: 76, meter: 4, rhy: 'calm', lead: 'rawap', lead2: 'fiddle', counter: 'kalimba', arp: 'kalimba', accIns: 'kalimba', acc: 'raindrop', accOct: 7,
    bass: 'pedal', bassIns: 'cello', bassOct: -7, drum: 'dap', kit: 'hand', drumIn: ['A2', 'B', 'A3'], pad: 'sustain', padIns: 'strings', padOct: -7, padVol: 0.45, bell: 0.4, bellIns: 'bell', tremIns: 'rawap', soft: 0.9,
    bt: { bpm: 112, lead: 'rawap', lead2: 'fiddle', counter: 'kalimba', arp: 'rawap', accIns: 'rawap', acc: 'sitar', accOct: -7, accLen: 0.5, bass: 'drive', bassIns: 'cello', bassOct: -7, drum: 'b_dap', kit: 'hand', pad: 'light', bell: 0.3, bellIns: 'bell', tremIns: 'rawap',
      form: [F('A', 'lead', 0.88, { echo: 'kalimba' }), F('B', 'lead2', 0.95, { duet: 'rawap', trem: true }), F('A2', 'lead', 0.9)] },
    form: [F('intro', 0, 0.3, { n: 2 }), F('A', 'lead', 0.55), F('A2', 'lead', 0.62, { echo: 'kalimba', trem: true }), F('B', 'lead2', 0.72, { duet: 'rawap' }), F('A3', 'lead', 0.58), F('bridge', 0, 0.3, { n: 1 })] },
  neoul: { tonic: 65, mode: 'major', prog: 'major', bpm: 96, gain: 0.7, meter: 3, rhy: 'dance3', lead: 'flute', lead2: 'oud', counter: 'harp', arp: 'harp', accIns: 'harp', acc: 'dance3',
    bass: 'waltz', bassIns: 'oud', bassOct: -14, drum: 'bodu3', kit: 'kendang', drumIn: ['A2', 'B', 'A3'], pad: 'none', bell: 0.3, bellIns: 'tinkle', tremIns: 'harp', soft: 0.92,
    bt: { bpm: 128, gain: 0.62, lead: 'flute', lead2: 'oud', counter: 'harp', arp: 'harp', accIns: 'harp', acc: 'ranat16', accOct: -7, bass: 'drive', bassIns: 'oud', bassOct: -14, drum: 'b_bodu', kit: 'kendang', pad: 'none', bell: 0.2, bellIns: 'tinkle', tremIns: 'harp',
      form: [F('A', 'lead', 0.88, { echo: 'harp' }), F('B', 'lead2', 0.95, { duet: 'flute', trem: true }), F('A2', 'lead', 0.9)] },
    form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.6), F('A2', 'lead', 0.66, { echo: 'oud' }), F('B', 'lead2', 0.74, { duet: 'flute' }), F('A3', 'lead', 0.62, { trem: true }), F('bridge', 0, 0.3, { n: 1 })] },
  haeoreum: { tonic: 57, mode: 'mixo', prog: 'major', bpm: 84, gain: 1.4, meter: 4, rhy: 'calm', lead: 'xylophone', lead2: 'shanai', counter: 'dulcimer', arp: 'dulcimer', accIns: 'dulcimer', acc: 'khim', accOct: -7, accLen: 0.5,
    acc2: 'ranat', acc2Ins: 'marimba', acc2Oct: -14, acc2Len: 0.45, acc2Vol: 0.6, bass: 'half', bassIns: 'marimba', bassOct: -14, gong: ['tubular', -14, 0.7], drum: 'gong', kit: 'temple', drumIn: ['A2', 'B', 'C', 'A3'],
    pad: 'none', bell: 0.4, bellIns: 'tinkle', tremIns: 'xylophone',
    bt: { bpm: 112, gain: 1.1, rhy: 'battle', lead: 'xylophone', lead2: 'shanai', counter: 'dulcimer', arp: 'dulcimer', accIns: 'xylophone', acc: 'ranat16', accOct: -7, accLen: 0.3, acc2: 'khim', acc2Ins: 'dulcimer', acc2Oct: -7, acc2Len: 0.4,
      bass: 'march', bassIns: 'marimba', bassOct: -14, gong: ['tubular', -14, 0.8], drum: 'b_haeoreum', kit: 'temple', pad: 'none', bell: 0.35, bellIns: 'tinkle', tremIns: 'xylophone',
      form: [F('A', 'lead', 0.88, { echo: 'dulcimer' }), F('B', 'lead2', 0.95, { duet: 'xylophone' }), F('A2', 'lead', 0.9, { trem: true })] },
    form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.58), F('A2', 'lead', 0.64, { echo: 'dulcimer' }), F('B', 'lead2', 0.74, { duet: 'xylophone' }), F('C', 'dulcimer', 0.62), F('A3', 'lead', 0.6, { trem: true }), F('bridge', 0, 0.3, { n: 1 })] },
  ahop: { tonic: 57, litWhen: 'lifted', mode: 'minor', prog: 'tango', bpm: 58, meter: 4, rhy: 'oblivion', lead: 'flute', lead2: 'shanai', counter: 'harp', arp: 'kalimba', accIns: 'harp', acc: 'tango',
    acc2: 'raindrop', acc2Ins: 'kalimba', acc2Oct: 7, acc2Len: 1.2, acc2Vol: 0.45, bass: 'tango', bassIns: 'cello', bassOct: -7, gong: ['tubular', -14, 0.5],
    drum: 'bera', kit: 'bera', drumIn: ['B', 'A3'], pad: 'open', padIns: 'choir', padOct: -7, padVol: 0.45, bell: 0.25, bellIns: 'tinkle', tremIns: 'harp', soft: 0.85,
    bt: { bpm: 76, soft: 0.9, rhy: 'oblivion2', lead: 'shanai', lead2: 'flute', counter: 'harp', arp: 'kalimba', accIns: 'harp', acc: 'tango8', acc2: 'raindrop', acc2Ins: 'kalimba', acc2Oct: 7, acc2Len: 0.8, acc2Vol: 0.35,
      bass: 'tango', bassIns: 'cello', bassOct: -7, gong: ['tubular', -14, 0.65], drum: 'b_bera', kit: 'bera', pad: 'light', padIns: 'choir', bell: 0.2, bellIns: 'tinkle', tremIns: 'harp',
      form: [F('A', 'lead', 0.85), F('B', 'lead2', 0.95, { duet: 'shanai', trem: true }), F('A2', 'lead', 0.9, { oct: -7, echo: 'kalimba' })] },
    form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.55), F('A2', 'lead', 0.62, { echo: 'shanai' }), F('B', 'lead2', 0.75, { oct: -7, duet: 'flute' }), F('A3', 'lead', 0.52, { echo: 'kalimba' }), F('bridge', 0, 0.35, { n: 1 })],
    mix: { lead2: 'koto', counter: 'koto', acc: 'dance3', meter: 3, bass: 'waltz', bpm: 66, drum: null },
    lit: { mode: 'dorian', prog: 'minor', bpm: 72, rhy: 'calm', counter: 'koto', acc: 'calm', bass: 'half', pad: 'sustain', bell: 0.4, soft: 0.92,
      form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.6, { echo: 'kalimba' }), F('B', 'lead2', 0.72, { duet: 'koto' }), F('A3', 'lead', 0.62, { trem: true })] } }
};
let playing = false, phraseTimer = null, song = null, songKey = '', songLit = false, barNo = 0, nextAt = 0, loopNo = 0, held = false;
let droneKey = '';

const RIFF = {
  hit: [[0, 1.5, 0, 'o'], [2, 1.5, 0, 'o']],
  whole: [[0, 4, 0, 'o']],
  pulse8: Array.from({ length: 8 }, (_, k) => [k / 2, 0.5, 0, 'm']),
  heave: [[0, 1.5, 0, 'o'], [1.5, 0.5, 0, 'm'], [2, 1, 0, 'm'], [3, 1, 1, 'o']],
  rise: [[0, 1, 0, 'o'], [1, 1, 0, 'o'], [2, 0.5, 0, 'a'], [2.5, 0.5, 0, 'a'], [3, 0.25, 0, 'm'], [3.25, 0.25, 0, 'm'], [3.5, 0.25, 0, 'm'], [3.75, 0.25, 0, 'm']],
  gallop: [[0, 0.5, 0, 'o'], [0.5, 0.25, 0, 'm'], [0.75, 0.25, 0, 'm'], [1, 0.5, 0, 'm'], [1.5, 0.25, 0, 'm'], [1.75, 0.25, 0, 'm'], [2, 0.5, 0, 'o'], [2.5, 0.25, 0, 'm'], [2.75, 0.25, 0, 'm'], [3, 0.5, 1, 's'], [3.5, 0.5, -1, 's']],
  drive8: Array.from({ length: 8 }, (_, k) => [k / 2, 0.5, 0, k === 0 || k === 3 || k === 6 ? 'o' : 'm']),
  djent: [[0, 0.25, 0, 'm'], [0.25, 0.25, 0, 'm'], [0.75, 0.5, 0, 'o'], [1.5, 0.25, 0, 'm'], [1.75, 0.25, 0, 'm'], [2.25, 0.5, 0, 'o'], [3, 0.25, 0, 'm'], [3.25, 0.25, 0, 'm'], [3.5, 0.5, 2, 'o']],
  trem: Array.from({ length: 16 }, (_, k) => [k / 4, 0.25, [0, 0, 0, 0, 2, 2, 1, 1, 0, 0, 0, 0, -1, -1, 1, 1][k], 't']),
  hold: [[0, 2, 0, 'o'], [2, 2, 0, 'o']],
  stomp: [[0, 0.75, 0, 'o'], [0.75, 0.75, 0, 'm'], [1.5, 0.5, 0, 'm'], [2, 1, 1, 'o'], [3, 0.5, 0, 'm'], [3.5, 0.5, -1, 'o']],
  pedal: Array.from({ length: 16 }, (_, k) => [k / 4, 0.25, k % 2 ? [4, 3, 4, 5, 4, 3, 2, 1][(k - 1) / 2] : 0, k % 2 ? 's' : 'm']),
  chug16: Array.from({ length: 16 }, (_, k) => [k / 4, 0.25, 0, k % 4 === 0 ? 'a' : 'm']),
  six: [[0, 3, 0, 'o'], [3, 3, 0, 'o']],
  stomp5: [[0, 1.5, 0, 'o'], [1.5, 0.5, 0, 'm'], [2, 0.5, 0, 'm'], [2.5, 1, 0, 'o'], [3.5, 0.5, 0, 'm'], [4, 1, 0, 'o']],
  march: [[0, 0.5, 0, 'o'], [0.5, 0.5, 0, 'm'], [1, 0.25, 0, 'm'], [1.25, 0.25, 0, 'm'], [1.5, 0.5, 0, 'm'], [2, 0.5, 2, 'o'], [2.5, 0.5, 0, 'm'], [3, 1, 1, 'o']],
};
const RKIT = {
  rock: { k: [0, 1.5, 2, 2.75], s: [1, 3], h: 0.5 },
  gallop: { k: [0, 0.5, 0.75, 2, 2.5, 2.75], s: [1, 3], h: 0.5 },
  double: { k: Array.from({ length: 16 }, (_, i) => i / 4), s: [1, 3], h: 1, kv: 0.55 },
  blast: { k: [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], s: [0.25, 0.75, 1.25, 1.75, 2.25, 2.75, 3.25, 3.75], h: 0.5, kv: 0.7, sv: 0.6 },
  half: { k: [0, 0.75, 1.5, 3.25], s: [2], h: 1 },
  dbeat: { k: [0, 0.75, 1, 1.5, 2, 2.75, 3, 3.5], s: [1, 3], h: 0.5 },
  four: { k: [0, 1, 2, 3], s: [1, 3], h: 0.25 },
  build: { k: [0, 2], s: [3, 3.25, 3.5, 3.75], h: 1 },
};
const RK = (drop, A, A2, B, C, A3) => ({ riff: { drop: drop[0], A: A[0], A2: A2[0], B: B[0], C: C[0], A3: A3[0] }, kit: { drop: drop[1], A: A[1], A2: A2[1], B: B[1], C: C[1], A3: A3[1] } });
const ROCK = (o) => ({ lead: 'strings', lead2: 'choir', counter: 'cello', pad: 'sustain', padIns: 'choir', padVol: 0.85, bell: 0, drum: null, kit: null, acc2: null, gong: ['tubular', -14, 0.55], rhy: 'epic2', ...o });
const SN3 = { A: [3], A2: [3], B: [1, 3], A3: [1, 3] };
const FIGHT = {
  'raid:main': ROCK({ tonic: 62, mode: 'minor', prog: 'epic', bpm: 120, acc2: 'ostinato', acc2Ins: 'cello', acc2Oct: -14, acc2Len: 0.45, acc2Vol: 0.9,
    rock: { gtr: 0.7, snare: SN3, ...RK([null, 'taiko:e_slow'], ['pulse8', 'taiko:e_half'], ['heave', 'taiko:e_drive'], ['hold', 'taiko:e_drive'], [null, 'taiko:e_half'], ['pulse8', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.75, { n: 2 }), F('A', 'lead', 0.88, { duet: 'cello' }), F('A2', 'shakuhachi', 0.9, { duet: 'strings' }), F('B', 'lead2', 1, { duet: 'strings' }), F('C', 'cello', 0.8), F('A3', 'lead', 1, { duet: 'choir' })] }),
  'raid:hanul': ROCK({ tonic: 64, mode: 'hijaz', prog: 'minor', rhy: 'oblivion2', bpm: 116, acc2: 'jhala', acc2Ins: 'oud', acc2Oct: -7, acc2Len: 0.35, acc2Vol: 0.7,
    rock: { gtr: 0.65, snare: SN3, ...RK([null, 'taiko:e_slow'], ['heave', 'taiko:e_half'], ['pulse8', 'taiko:e_drive'], ['whole', 'taiko:e_drive'], [null, 'taiko:e_half'], ['heave', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.75, { n: 2 }), F('A', 'shanai', 0.9, { duet: 'cello' }), F('A2', 'lead', 0.9, { duet: 'oboe' }), F('B', 'lead2', 1, { duet: 'shanai' }), F('C', 'oud', 0.8), F('A3', 'lead', 1, { duet: 'shanai' })] }),
  'boss:gwiheo': ROCK({ tonic: 62, mode: 'minor', prog: 'minor', rhy: 'lament', bpm: 108, acc2: 'ostinato', acc2Ins: 'cello', acc2Oct: -14, acc2Len: 0.45, acc2Vol: 1,
    rock: { gtr: 0.6, snare: { B: [3], A3: [3] }, ...RK([null, 'taiko:e_slow'], [null, 'taiko:e_half'], ['whole', 'taiko:e_half'], ['hold', 'taiko:e_drive'], [null, 'taiko:e_slow'], ['heave', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.7, { n: 2 }), F('A', 'cello', 0.88, { duet: 'strings' }), F('A2', 'lead', 0.9, { duet: 'cello' }), F('B', 'lead2', 1, { duet: 'strings' }), F('C', 'harp', 0.75), F('A3', 'lead', 1, { duet: 'choir' })] }),
  'boss:sealed_lord': ROCK({ tonic: 59, mode: 'minor', prog: 'tango', rhy: 'oblivion2', bpm: 112, acc2: 'tango8', acc2Ins: 'piano', acc2Oct: -7, acc2Len: 0.6, acc2Vol: 0.8,
    rock: { gtr: 0.6, snare: SN3, ...RK([null, 'taiko:e_slow'], [null, 'taiko:e_half'], ['heave', 'taiko:e_half'], ['hold', 'taiko:e_drive'], [null, 'taiko:e_half'], ['heave', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.7, { n: 2 }), F('A', 'piano', 0.88, { duet: 'cello' }), F('A2', 'lead', 0.9, { duet: 'piano' }), F('B', 'lead2', 1, { duet: 'strings' }), F('C', 'cello', 0.8), F('A3', 'lead', 1, { duet: 'piano' })] }),
  'boss:mukjeok': ROCK({ tonic: 55, mode: 'minor', prog: 'minor', rhy: 'oblivion2', bpm: 104, acc2: 'inkrain8', acc2Ins: 'piano', acc2Oct: 0, acc2Len: 0.6, acc2Vol: 0.8, padVol: 0.7,
    rock: { gtr: 0.55, snare: { B: [3], A3: [3] }, ...RK([null, 'taiko:e_slow'], [null, 'taiko:e_slow'], [null, 'taiko:e_half'], ['whole', 'taiko:e_half'], [null, 'taiko:e_slow'], ['hold', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.65, { n: 2 }), F('A', 'shakuhachi', 0.88, { duet: 'cello' }), F('A2', 'piano', 0.88, { duet: 'shakuhachi' }), F('B', 'lead', 1, { duet: 'shakuhachi' }), F('C', 'piano', 0.75), F('A3', 'lead2', 1, { duet: 'shakuhachi' })] }),
  'boss:gapgwi': ROCK({ tonic: 66, mode: 'phryg', prog: 'metal', rhy: 'epic2', bpm: 126, acc2: 'ostinato', acc2Ins: 'koto', acc2Oct: -7, acc2Len: 0.4, acc2Vol: 0.8,
    rock: { gtr: 0.7, snare: SN3, ...RK([null, 'taiko:e_slow'], ['pulse8', 'taiko:e_drive'], ['heave', 'taiko:e_drive'], ['pulse8', 'taiko:e_drive'], [null, 'taiko:e_half'], ['heave', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.75, { n: 2 }), F('A', 'fiddle', 0.88, { duet: 'cello' }), F('A2', 'lead', 0.9, { duet: 'koto' }), F('B', 'lead2', 1, { duet: 'fiddle' }), F('C', 'koto', 0.8), F('A3', 'lead', 1, { duet: 'fiddle' })] }),
  'boss:baekya': ROCK({ tonic: 66, mode: 'major', prog: 'major', rhy: 'lament', bpm: 96, lead: 'choir', lead2: 'strings', acc2: 'slow3', acc2Ins: 'harp', acc2Oct: 0, acc2Len: 1.5, acc2Vol: 0.8,
    pad: 'sustain', padIns: 'strings', padVol: 0.85, bell: 0.7, bellIns: 'tubular', bellOct: 0, gong: ['tubular', -7, 0.6], crash: false,
    rock: { gtr: 0.5, snare: { B: [3], A3: [3] }, ...RK([null, 'taiko:e_slow'], [null, 'taiko:e_slow'], [null, 'taiko:e_half'], ['whole', 'taiko:e_half'], [null, 'taiko:e_slow'], ['whole', 'taiko:e_half']) },
    form: [F('drop', 0, 0.65, { n: 2 }), F('A', 'lead', 0.88, { duet: 'strings' }), F('A2', 'strings', 0.9, { duet: 'choir' }), F('B', 'lead', 1, { duet: 'strings' }), F('C', 'harp', 0.75, { duet: 'flute' }), F('A3', 'lead2', 1, { duet: 'choir' })] }),
  'boss:dohaesu': ROCK({ tonic: 58, mode: 'minor', prog: 'epic', rhy: 'epic2', bpm: 118, acc2: 'wave3', acc2Ins: 'harp', acc2Oct: 0, acc2Len: 0.6, acc2Vol: 0.6,
    rock: { gtr: 0.65, snare: SN3, ...RK([null, 'taiko:e_slow'], ['heave', 'taiko:e_half'], ['pulse8', 'taiko:e_drive'], ['hold', 'taiko:e_drive'], [null, 'taiko:e_half'], ['pulse8', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.7, { n: 2 }), F('A', 'lead', 0.88, { duet: 'cello' }), F('A2', 'marimba', 0.85, { duet: 'strings' }), F('B', 'lead2', 1, { duet: 'strings' }), F('C', 'cello', 0.8), F('A3', 'lead', 1, { duet: 'choir' })] }),
  'boss:ttangul': ROCK({ tonic: 62, mode: 'todi', prog: 'minor', rhy: 'lament', bpm: 92, acc2: 'drone', acc2Ins: 'sitar', acc2Oct: -7, acc2Len: 2, acc2Vol: 0.7, gong: ['tubular', -14, 0.8],
    rock: { gtr: 0.7, snare: { B: [3], A3: [3] }, ...RK([null, 'taiko:e_slow'], ['heave', 'taiko:e_slow'], ['heave', 'taiko:e_half'], ['hold', 'taiko:e_half'], [null, 'taiko:e_slow'], ['heave', 'taiko:e_half']) },
    form: [F('drop', 0, 0.7, { n: 2 }), F('A', 'lead', 0.88, { oct: -7, duet: 'cello' }), F('A2', 'shanai', 0.88, { duet: 'sitar' }), F('B', 'lead2', 1, { duet: 'shanai' }), F('C', 'sitar', 0.8), F('A3', 'lead', 1, { oct: -7, duet: 'choir' })] }),
  'boss:cheonhyeong': ROCK({ tonic: 62, mode: 'hijaz', prog: 'minor', rhy: 'epic2', bpm: 110, acc2: 'jhala', acc2Ins: 'oud', acc2Oct: -7, acc2Len: 0.35, acc2Vol: 0.7,
    rock: { gtr: 0.6, snare: SN3, ...RK([null, 'taiko:e_slow'], [null, 'taiko:e_half'], ['heave', 'taiko:e_half'], ['hold', 'taiko:e_drive'], [null, 'taiko:e_half'], ['heave', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.7, { n: 2 }), F('A', 'oboe', 0.88, { duet: 'cello' }), F('A2', 'dulcimer', 0.85, { duet: 'oud' }), F('B', 'lead2', 1, { duet: 'oboe' }), F('C', 'oud', 0.8), F('A3', 'lead', 1, { duet: 'oboe' })] }),
  'boss:sugyeja': ROCK({ tonic: 65, mode: 'minor', prog: 'epic', rhy: 'epic2', bpm: 122, acc2: 'ostinato', acc2Ins: 'harp', acc2Oct: -7, acc2Len: 0.45, acc2Vol: 0.7,
    rock: { gtr: 0.65, snare: SN3, ...RK([null, 'taiko:e_slow'], ['pulse8', 'taiko:e_half'], ['heave', 'taiko:e_drive'], ['hold', 'taiko:e_drive'], [null, 'taiko:e_half'], ['pulse8', 'taiko:e_drive']) },
    form: [F('drop', 0, 0.75, { n: 2 }), F('A', 'flute', 0.88, { duet: 'strings' }), F('A2', 'lead', 0.9, { duet: 'flute' }), F('B', 'lead2', 1, { duet: 'strings' }), F('C', 'harp', 0.8), F('A3', 'lead', 1, { duet: 'flute' })] }),
};
const NOTE_PC = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const nmid = x => { const m = /^([A-G])([#b]?)(-?\d)$/.exec(x); return m ? 12 * (+m[3] + 1) + NOTE_PC[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0) : null; };
const melBars = str => !str ? null : str.split('|').map(b => { let pos = 0; const out = []; b.trim().split(/\s+/).filter(Boolean).forEach(tok => { const [n, d] = tok.split(':'), len = +d; if (n !== 'r') out.push([pos, len, nmid(n)]); pos += len; }); return out; });
const chordOf = def => { const [r, rest] = def.split('|'), ns = rest.trim().split(/\s+/).map(nmid); return { root: NOTE_PC[r[0]] + (r[1] === '#' ? 1 : r[1] === 'b' ? -1 : 0), bass: ns[0], up: ns.slice(1) }; };
function buildScore(sc) {
  const C = Object.fromEntries(Object.entries(sc.chords).map(([k, v]) => [k, chordOf(v)]));
  const bars = [];
  sc.form.forEach((name, fi) => {
    const sec = sc.sections[name], tr = sec.tr || 0, n = sec.chords.length, mv = x => (x || []).map(([a, b2, m]) => [a, b2, m + tr]);
    const mel = melBars(sec.mel), harm = (sec.harm || []).map(h => ({ ...h, bars: melBars(h.mel) }));
    sec.chords.forEach((ck, i) => { const c0 = C[ck], chord = tr ? { root: (c0.root + tr) % 12, bass: c0.bass + tr, up: c0.up.map(x => x + tr) } : c0;
      bars.push({ sec: name, sx: sec, chord, mel: mv(mel?.[i]), harm: harm.map(h => ({ ins: h.ins, o: h.o || 0, vm: h.vm ?? 0.6, mel: mv(h.bars?.[i]) })), i, n, last: i === n - 1, first: i === 0, fi }); });
  });
  const ls = sc.form.indexOf(sc.loop || sc.form[1] || sc.form[0]);
  return { bars, loopStart: Math.max(0, bars.findIndex(b => b.fi === ls)) };
}
const kKick = (t, v) => { toneHit(t, 0.7 * v, 120, 42, 0.3); if (buffers.taiko) playNote('taiko', 43, t, 0.25, 0.55 * v); noiseHit(t, 0.12 * v, 'highpass', 2500, 0.01, 0.7, 0); };
const kSnare = (t, v) => { noiseHit(t, 0.3 * v, 'bandpass', 1700, 0.24, 0.45, 0.35); noiseHit(t, 0.12 * v, 'highpass', 4500, 0.12, 0.5, 0.2); if (buffers.tom) playNote('tom', 58, t, 0.15, 0.5 * v); };
const kHat = (t, v) => noiseHit(t, 0.035 * v, 'bandpass', 9500, 0.03, 0.9, 0.03);
const kTom = (t, v, m) => { if (buffers.tom) playNote('tom', m, t, 0.3, 0.75 * v); };
const kJingle = (t, v) => playNote('sleigh', 84 + (Math.random() * 0.6 - 0.3), t, 0.75, v * 0.9);
function scoreTrack(tr, b, p, t, beat, I) {
  const mb = p.meter, c = b.chord;
  if (tr.every && b.i % tr.every) return;
  if (tr.only === 'last' && !b.last) return;
  if (tr.only === 'first' && !b.first) return;
  const v0 = I * (tr.v ?? 0.5);
  switch (tr.k) {
    case 'pad': c.up.forEach(n => playNote(tr.ins, n + (tr.o || 0), t + 0.02, mb * beat, v0, { swell: true })); break;
    case 'bass': (tr.p || [[0, mb]]).forEach(([pos, len, v, o]) => playNote(tr.ins, c.bass + (tr.o ?? -12) + (o || 0), t + pos * beat, len * beat * 0.95, v0 * (v ?? 1), { expr: true })); break;
    case 'arp': { const pool = [...c.up, ...c.up.map(n => n + 12), ...c.up.map(n => n + 24)]; tr.p.forEach(([pos, len, i, v]) => { if (pos < mb) playNote(tr.ins, pool[i % pool.length] + (tr.o || 0), t + pos * beat, len * beat, v0 * (v ?? 1)); }); break; }
    case 'top': tr.p.forEach(([pos, len, v]) => playNote(tr.ins, c.up[c.up.length - 1] + (tr.o || 0), t + pos * beat, len * beat, v0 * (v ?? 1))); break;
    case 'drum': (b.last && tr.fill ? tr.fill : tr.p).forEach(([pos, v, k]) => { if (pos < mb) playDrum(t + pos * beat, v0 * v, k, null); }); break;
    case 'kit': {
      const P = b.last && tr.fill ? { ...tr, ...tr.fill } : tr;
      (P.kk || []).forEach(x => x < mb && kKick(t + x * beat, v0 * (P.kv ?? 1)));
      (P.ss || []).forEach(x => x < mb && kSnare(t + x * beat, v0));
      if (P.hh) for (let x = 0; x < mb - 1e-6; x += P.hh) kHat(t + x * beat, v0 * (x % 1 ? 0.6 : 1));
      (P.tt || []).forEach(([x, m]) => x < mb && kTom(t + x * beat, v0, m));
      break;
    }
    case 'jingle': (b.last && tr.fill ? tr.fill : tr.p).forEach(([pos, v]) => { if (pos < mb) kJingle(t + pos * beat, v0 * (v ?? 1)); }); break;
    case 'gtr': {
      const riff = RIFF[b.last && tr.lastRiff ? tr.lastRiff : tr.riff] || RIFF.hit, M = MODES[p.mode] || MODES.minor;
      let base = 40 + ((c.root - 4 + 12) % 12); if (base > 47) base -= 12;
      const deg0 = M.indexOf(((c.root - p.tonic) % 12 + 12) % 12);
      const step = d => { if (deg0 < 0 || !d) return 0; const a = deg0 + d, o = Math.floor(a / 7); return M[((a % 7) + 7) % 7] + 12 * o - M[deg0]; };
      const fifth = c.up.some(n => (n - c.root + 120) % 12 === 6) && !c.up.some(n => (n - c.root + 120) % 12 === 7) ? 6 : 7;
      riff.filter(([pos]) => pos < mb).forEach(([pos, len, d, k]) => {
        const m = base + step(d), when = t + pos * beat, dur = len * beat, mute = k === 'm' || k === 'a';
        const v = v0 * (k === 'a' ? 1 : k === 'm' ? 0.78 : 0.9), o = mute ? { lp: 1400 } : {}, d2 = mute ? dur * 0.6 : dur * 0.97;
        const ns = k === 's' || k === 't' ? [m + 12] : [m, m + fifth].concat(k === 'o' ? [m + 12] : []);
        ns.forEach((n, i) => { playNote('eguitar', n, when, d2, v * (i ? 0.8 : 1), o); if (!mute || pos % 0.5 === 0) playNote('eguitarR', n, when + 0.009, d2, v * (i ? 0.75 : 0.92), o); });
        if (tr.bass !== false && (pos % 0.5 === 0 || k === 'o')) playNote('ebass', base - 12 + (k === 's' || k === 't' ? 0 : step(d)), when, k === 'o' ? dur * 0.9 : Math.min(dur, beat * 0.5) * 0.85, v0 * 1.1);
      });
      break;
    }
  }
}
function playScoreBar(p, S, b, t, beat) {
  soft = 0; gmul = p.gain || 1;
  const sx = b.sx, rp = sx.ramp ? sx.ramp[0] + (sx.ramp[1] - sx.ramp[0]) * b.i / Math.max(1, b.n - 1) : 1, I = (sx.v ?? 0.9) * (b.i >= b.n / 2 ? 1.05 : 1) * rp, mb = p.meter;
  (sx.tracks || []).forEach(tr => scoreTrack(tr, b, p, t, beat, I));
  if (b.mel.length) {
    const leads = [[sx.lead, 0, 1], ...(sx.dbl || [])];
    b.mel.forEach(([pos, len, m]) => leads.forEach(([ins, o, vm]) => {
      const sus = INS[ins]?.sus, dur = len * beat;
      playNote(ins, m + o, t + pos * beat + (o ? 0.008 : 0), dur * 0.97, I * (sx.lv ?? 0.62) * vm * (pos === 0 ? 1.06 : 1) * (LEAD_GAIN[ins] || 1), { expr: sus && dur > 0.4, vib: sus && dur > 0.8 && ins !== 'strings', att: ins === 'strings' ? 0.1 : undefined, slide: sx.slide && len >= 2 && Math.random() < 0.3 ? 1 : 0 });
    }));
  }
  (b.harm || []).forEach(h => h.mel.forEach(([pos, len, m]) => { const dur = len * beat, sus = INS[h.ins]?.sus; playNote(h.ins, m + h.o, t + pos * beat + 0.006, dur * 0.97, I * (sx.lv ?? 0.62) * h.vm * (LEAD_GAIN[h.ins] || 1), { expr: sus && dur > 0.4, vib: sus && dur > 0.8 && h.ins !== 'strings', att: h.ins === 'strings' ? 0.1 : undefined }); }));
  if (b.first && sx.crash) rCrash(t, 0.7);
  if (b.last && sx.swell) swell(t + (mb - Math.min(mb, 2)) * beat, Math.min(mb, 2) * beat, 0.6);
}
const SCORES = {
  'festival:snow': { meter: 3, bpm: 126, tonic: 53, mode: 'major', gain: 1.1,
    chords: { F: 'F|F2 A3 C4 F4', Dm: 'D|D2 A3 D4 F4', Dm7: 'D|D2 A3 C4 F4', Bb: 'Bb|Bb1 F3 Bb3 D4', Bbmaj7: 'Bb|Bb1 F3 A3 D4', C: 'C|C2 G3 C4 E4', C7: 'C|C2 G3 Bb3 E4', Am: 'A|A1 E3 A3 C4', Gm7: 'G|G1 F3 Bb3 D4', 'F/A': 'F|A1 F3 A3 C4', 'F/C': 'F|C2 A3 C4 F4' },
    sections: (() => {
      const bell1 = { k: 'jingle', v: 0.5, p: [[0, 1]] };
      const bell3 = { k: 'jingle', v: 0.55, p: [[0, 1], [1, 0.55], [2, 0.7]], fill: [[0, 1], [1, 0.6], [1.5, 0.5], [2, 0.8], [2.5, 0.7]] };
      const waltzB = { k: 'bass', ins: 'cello', v: 0.42, p: [[0, 1, 1]] };
      const waltzP = { k: 'arp', ins: 'piano', o: -12, v: 0.22, p: [1, 2].flatMap(x => [[x, 0.7, 1, 0.9], [x, 0.7, 2, 0.8], [x, 0.7, 3, 0.7]]) };
      const harp = { k: 'arp', ins: 'harp', v: 0.22, p: [[0, 1, 0], [0.5, 1, 1], [1, 1, 2], [1.5, 1, 3], [2, 1, 4], [2.5, 1, 3]] };
      const sparkle = { k: 'arp', ins: 'glock', o: 12, v: 0.16, every: 2, p: [[1.5, 1, 4], [2, 1, 3], [2.5, 1, 2]] };
      const melA = 'C5:2 A4:1 | F5:2 E5:1 | D5:1.5 C5:0.5 Bb4:1 | G4:3 | A4:2 C5:1 | E5:2 C5:1 | D5:1 Bb4:1 G4:1 | C5:2 E4:1';
      const melA2 = 'C5:2 A4:1 | F5:2 E5:1 | D5:1.5 C5:0.5 Bb4:1 | G4:3 | A4:2 C5:1 | E5:2 C5:1 | Bb4:1 A4:1 G4:1 | F4:3';
      const cntA2 = 'F4:3 | A4:3 | F4:3 | E4:3 | F4:3 | A4:3 | D4:3 | C4:3';
      const melB = 'C5:1.5 D5:0.5 C5:1 | A4:3 | C5:1.5 D5:0.5 C5:1 | A4:3 | G5:2 G5:1 | E5:3 | F5:2 F5:1 | C5:3';
      const melQ = 'A4:1 A4:1 A4:1 | A4:3 | D5:1 Bb4:1 F4:1 | G4:2 E4:1';
      return {
        intro: { chords: ['F', 'Bbmaj7', 'F', 'C7'], v: 0.7, tracks: [bell3, { k: 'arp', ins: 'glock', v: 0.26, p: [[0, 1, 4], [1, 1, 3], [2, 1, 2]] }, { k: 'pad', ins: 'strings', v: 0.18 }, { k: 'top', ins: 'tubular', v: 0.35, only: 'first', p: [[0, 3]] }] },
        A: { chords: ['F', 'Dm', 'Bb', 'C', 'F', 'Am', 'Gm7', 'C7'], lead: 'flute', lv: 0.55, dbl: [['harp', 0, 0.35]], mel: melA, tracks: [bell1, waltzB, waltzP, { k: 'pad', ins: 'strings', v: 0.16 }, sparkle] },
        B: { chords: ['F', 'Dm7', 'Bbmaj7', 'F/A', 'Gm7', 'C7', 'Bb', 'F'], lead: 'glock', lv: 0.42, dbl: [['piano', 0, 0.5]], mel: melB, tracks: [bell1, waltzB, harp, { k: 'pad', ins: 'choir', v: 0.2 }] },
        A2: { chords: ['F', 'Dm', 'Bb', 'C', 'F', 'Am', 'Gm7', 'F'], lead: 'strings', lv: 0.55, dbl: [['flute', 12, 0.25]], mel: melA2, harm: [{ ins: 'cello', o: -12, vm: 0.45, mel: cntA2 }], v: 1.05, tracks: [bell3, waltzB, waltzP, harp, { k: 'pad', ins: 'choir', v: 0.18 }, sparkle] },
        Q: { chords: ['F', 'Dm', 'Bb', 'C7'], lead: 'glock', lv: 0.45, dbl: [['flute', 0, 0.4]], mel: melQ, tracks: [bell3, waltzB, waltzP, { k: 'top', ins: 'tubular', v: 0.3, only: 'last', p: [[0, 3]] }] },
      };
    })(),
    form: ['intro', 'A', 'B', 'A2', 'Q'], loop: 'A' },
  'boss:baekya': { meter: 3, bpm: 88, tonic: 62, mode: 'major',
    chords: { D: 'D|D2 A3 D4 F#4', 'A/C#': 'A|C#3 A3 C#4 E4', Bm: 'B|B2 B3 D4 F#4', 'F#m/A': 'F#|A2 A3 C#4 F#4', G: 'G|G2 B3 D4 G4', 'D/F#': 'D|F#2 A3 D4 F#4', Em7: 'E|E2 B3 D4 G4', A: 'A|A2 A3 C#4 E4', Asus: 'A|A2 A3 D4 E4', 'D/A': 'D|A2 A3 D4 F#4', Em: 'E|E2 B3 E4 G4', 'F#m': 'F#|F#2 A3 C#4 F#4', 'G/D': 'G|D2 B3 D4 G4', B7: 'B|B2 A3 D#4 F#4' },
    sections: (() => {
      const harp3 = { k: 'arp', ins: 'harp', v: 0.34, p: [[0, 1, 0], [0.5, 1, 1], [1, 1, 2], [1.5, 1, 3], [2, 1, 2], [2.5, 1, 1]] };
      const str8 = { k: 'arp', ins: 'strings', o: -12, v: 0.32, p: [[0, 0.5, 0, 1], [0.5, 0.5, 1, 0.6], [1, 0.5, 2, 0.8], [1.5, 0.5, 1, 0.6], [2, 0.5, 2, 0.8], [2.5, 0.5, 3, 0.6]] };
      return {
        intro: { chords: ['D', 'G/D', 'D', 'Asus'], v: 0.7, tracks: [{ k: 'pad', ins: 'strings', v: 0.32 }, harp3, { k: 'bass', ins: 'cello', v: 0.45, p: [[0, 3]] }, { k: 'top', ins: 'tubular', v: 0.5, only: 'first', p: [[0, 3]] }, { k: 'top', ins: 'tinkle', o: 12, v: 0.4, every: 2, p: [[1, 2]] }] },
        A: { chords: ['D', 'A/C#', 'Bm', 'F#m/A', 'G', 'D/F#', 'Em7', 'A'], lead: 'choir', lv: 0.7, mel: 'F#4:2 A4:1 | E4:2 A4:1 | D4:1 F#4:1 B4:1 | A4:3 | B4:2 D5:1 | A4:2 F#4:1 | G4:1 F#4:1 E4:1 | E4:3',
          tracks: [{ k: 'pad', ins: 'strings', v: 0.28 }, harp3, { k: 'bass', ins: 'cello', v: 0.5, p: [[0, 3]] }, { k: 'top', ins: 'tinkle', o: 12, v: 0.35, every: 2, p: [[0, 2]] }, { k: 'drum', v: 0.45, every: 2, p: [[0, 1, 'big']] }] },
        B: { chords: ['Bm', 'G', 'D', 'A', 'Bm', 'G', 'Em', 'Asus'], lead: 'strings', lv: 0.68, dbl: [['cello', -12, 0.45]], mel: 'F#5:2 E5:1 | D5:3 | A4:2 D5:1 | C#5:3 | D5:1 E5:1 F#5:1 | G5:2 F#5:1 | E5:2 D5:1 | E5:3',
          tracks: [{ k: 'pad', ins: 'choir', v: 0.42 }, str8, harp3, { k: 'bass', ins: 'cello', v: 0.55, p: [[0, 2], [2, 1, 0.7]] }, { k: 'top', ins: 'tubular', v: 0.45, every: 4, p: [[0, 3]] }, { k: 'drum', v: 0.7, p: [[0, 1, 'big'], [1, 0.3, 'small'], [2, 0.5, 'mid']], fill: [[0, 1, 'big'], [1, 0.6, 'mid'], [1.5, 0.6, 'mid'], [2, 0.8, 'big'], [2.5, 0.9, 'big']] }] },
        D: { chords: ['G', 'A', 'Bm', 'G', 'Em', 'F#m', 'G', 'B7'], lead: 'strings', lv: 0.7, ramp: [0.75, 1.25], swell: true, dbl: [['choir', -12, 0.5], ['flute', 12, 0.3]], mel: 'B4:3 | C#5:3 | D5:3 | D5:2 E5:1 | E5:3 | F#5:3 | G5:3 | F#5:2 D#5:1',
          tracks: [{ k: 'pad', ins: 'choir', v: 0.4 }, { ...str8, v: 0.4 }, { k: 'arp', ins: 'piano', v: 0.28, p: [[0, 0.5, 0], [0.5, 0.5, 1], [1, 0.5, 2], [1.5, 0.5, 3], [2, 0.5, 4], [2.5, 0.5, 5]] }, { k: 'bass', ins: 'cello', v: 0.6, p: [[0, 1], [1, 1, 0.7], [2, 1, 0.8]] },
            { k: 'drum', v: 0.8, p: [[0, 1, 'big'], [1, 0.45, 'mid'], [2, 0.55, 'mid'], [2.5, 0.45, 'small']], fill: [[0, 0.8, 'mid'], [0.25, 0.5, 'small'], [0.5, 0.6, 'mid'], [0.75, 0.6, 'small'], [1, 0.7, 'mid'], [1.25, 0.7, 'small'], [1.5, 0.8, 'mid'], [1.75, 0.8, 'small'], [2, 0.9, 'big'], [2.25, 0.9, 'mid'], [2.5, 1, 'big'], [2.75, 1, 'big']] }] },
        C: { chords: ['G', 'A', 'F#m', 'Bm', 'G', 'A', 'D', 'D'], tr: 2, lead: 'choir', lv: 0.85, v: 1.1, crash: true, dbl: [['strings', 0, 0.75], ['flute', 12, 0.35]],
          mel: 'B4:2 D5:1 | C#5:2 E5:1 | F#5:3 | D5:2 B4:1 | B4:1 D5:1 G5:1 | E5:2 C#5:1 | D5:3 | D5:3',
          harm: [{ ins: 'choir', vm: 0.6, mel: 'G4:2 B4:1 | A4:2 C#5:1 | C#5:3 | B4:2 F#4:1 | G4:1 B4:1 D5:1 | C#5:2 A4:1 | A4:3 | F#4:3' }, { ins: 'strings', o: -12, vm: 0.5, mel: 'G4:2 B4:1 | A4:2 C#5:1 | C#5:3 | B4:2 F#4:1 | G4:1 B4:1 D5:1 | C#5:2 A4:1 | A4:3 | F#4:3' }],
          tracks: [{ k: 'pad', ins: 'strings', v: 0.42 }, { k: 'pad', ins: 'choir', o: -12, v: 0.32 }, { ...str8, v: 0.38 }, { k: 'arp', ins: 'harp', v: 0.38, p: [[0, 1, 0], [0.5, 1, 1], [1, 1, 2], [1.5, 1, 3], [2, 1, 4], [2.5, 1, 3]] }, { k: 'bass', ins: 'cello', v: 0.7, p: [[0, 3]] },
            { k: 'top', ins: 'tubular', v: 0.6, p: [[0, 3]] }, { k: 'top', ins: 'glock', o: 12, v: 0.25, p: [[1, 1], [2, 1]] }, { k: 'drum', v: 0.95, p: [[0, 1, 'big'], [1, 0.45, 'mid'], [2, 0.7, 'big'], [2.5, 0.4, 'small']], fill: [[0, 1, 'big'], [0.5, 0.5, 'mid'], [1, 0.7, 'mid'], [1.5, 0.7, 'mid'], [2, 0.9, 'big'], [2.5, 1, 'big']] }] },
        E: { chords: ['D', 'G/D', 'D', 'D'], tr: 2, v: 0.7, tracks: [{ k: 'pad', ins: 'choir', v: 0.35 }, { k: 'pad', ins: 'strings', v: 0.3 }, harp3, { k: 'bass', ins: 'cello', v: 0.45, p: [[0, 3]] }, { k: 'top', ins: 'tubular', v: 0.45, only: 'first', p: [[0, 3]] }] },
      };
    })(),
    form: ['intro', 'A', 'B', 'D', 'C', 'E'], loop: 'intro' },
  'boss:mukjeok': { meter: 7, bpm: 250, tonic: 55, mode: 'minor',
    chords: { Gm: 'G|G2 G3 Bb3 D4', Ab: 'Ab|Ab2 Ab3 C4 Eb4', D: 'D|D2 F#3 A3 D4', Eb: 'Eb|Eb2 G3 Bb3 Eb4', Cm: 'C|C3 G3 C4 Eb4', Bb: 'Bb|Bb2 F3 Bb3 D4', 'F#dim': 'F#|F#2 A3 C4 Eb4' },
    sections: (() => {
      const ost = { k: 'arp', ins: 'koto', v: 0.42, p: [[0, 1, 0, 1], [1, 1, 2, 0.5], [2, 1, 1, 0.85], [3, 1, 2, 0.5], [4, 1, 0, 0.9], [5, 1, 1, 0.5], [6, 1, 2, 0.5]] };
      const cel8 = { k: 'bass', ins: 'cello', o: -12, v: 0.5, p: [[0, 1, 1], [1, 1, 0.5], [2, 1, 0.85], [3, 1, 0.5], [4, 1, 0.9], [5, 1, 0.5], [6, 1, 0.6]] };
      const drone = { k: 'bass', ins: 'cello', v: 0.45, p: [[0, 7]] };
      const dr = (v, extra = []) => ({ k: 'drum', v, p: [[0, 1, 'big'], [2, 0.5, 'mid'], [4, 0.75, 'big'], ...extra], fill: [[0, 1, 'big'], [2, 0.7, 'mid'], [3, 0.6, 'mid'], [4, 0.85, 'big'], [5, 0.85, 'mid'], [6, 1, 'big']] });
      const melA = 'D5:2 Eb5:2 D5:3 | C5:2 Eb5:2 Ab4:3 | Bb4:2 A4:2 G4:3 | F#4:4 A4:3 | G4:2 Bb4:2 Eb5:3 | Eb5:4 C5:3 | Bb4:2 A4:2 G4:3 | A4:4 F#4:3';
      return {
        intro: { chords: ['Gm', 'Gm'], v: 0.75, tracks: [ost, drone, { k: 'arp', ins: 'piano', o: 12, v: 0.3, p: [[2, 2, 5], [4, 3, 4]] }, { k: 'drum', v: 0.6, only: 'last', p: [[4, 0.6, 'mid'], [5, 0.7, 'mid'], [6, 0.9, 'big']] }] },
        A: { chords: ['Gm', 'Ab', 'Gm', 'D', 'Eb', 'Ab', 'Gm', 'D'], lead: 'shakuhachi', lv: 0.66, slide: true, mel: melA,
          tracks: [ost, drone, { k: 'arp', ins: 'piano', o: 12, v: 0.25, every: 2, p: [[2, 2, 5], [4, 3, 6]] }, dr(0.65)] },
        B: { chords: ['Cm', 'Ab', 'Bb', 'F#dim', 'Cm', 'Eb', 'Ab', 'D'], lead: 'piano', lv: 0.62, dbl: [['strings', -12, 0.55]], mel: 'G5:2 G5:2 Eb5:3 | C6:4 Ab5:3 | F5:4 D5:3 | A5:4 Eb5:3 | G5:2 Eb5:2 C5:3 | Bb5:4 G5:3 | Ab5:2 Eb5:2 C5:3 | F#5:4 D5:3', swell: true,
          tracks: [ost, cel8, { k: 'pad', ins: 'choir', o: -12, v: 0.36 }, { k: 'arp', ins: 'marimba', o: -12, v: 0.45, p: [[0, 2, 0], [2, 2, 0], [4, 3, 0]] }, dr(0.8, [[5, 0.35, 'small'], [6, 0.45, 'mid']])] },
        D: { chords: ['Cm', 'Ab', 'Bb', 'D', 'Cm', 'Ab', 'F#dim', 'D'], lead: 'fiddle', lv: 0.66, v: 1.05, crash: true, swell: true, ramp: [0.9, 1.2], dbl: [['shakuhachi', 0, 0.5], ['strings', -12, 0.45]],
          mel: 'Eb5:2 G5:2 C6:3 | C6:4 Eb5:3 | D5:2 F5:2 Bb5:3 | A5:4 F#5:3 | G5:2 C6:2 Eb6:3 | Eb6:4 C6:3 | C6:2 A5:2 F#5:3 | F#5:4 A5:3',
          harm: [{ ins: 'choir', o: -12, vm: 0.55, mel: 'C5:2 Eb5:2 G5:3 | Ab5:4 C5:3 | Bb4:2 D5:2 F5:3 | F#5:4 D5:3 | Eb5:2 G5:2 C6:3 | C6:4 Ab5:3 | A5:2 F#5:2 C5:3 | D5:4 F#5:3' }],
          tracks: [ost, cel8, { k: 'pad', ins: 'choir', v: 0.4 }, { k: 'gtr', riff: 'whole', v: 0.45, bass: false }, { k: 'top', ins: 'tubular', v: 0.5, every: 2, p: [[0, 7]] }, dr(1, [[1, 0.35, 'small'], [3, 0.4, 'small'], [5, 0.5, 'mid'], [6, 0.6, 'mid']])] },
        A2: { chords: ['Gm', 'Ab', 'Gm', 'D', 'Eb', 'Ab', 'Gm', 'D'], lead: 'shakuhachi', lv: 0.7, slide: true, v: 1, dbl: [['strings', 0, 0.5]], mel: melA,
          tracks: [ost, cel8, { k: 'arp', ins: 'marimba', o: -12, v: 0.45, p: [[0, 2, 0], [2, 2, 0], [4, 3, 0]] }, { k: 'pad', ins: 'strings', v: 0.3 }, dr(0.85, [[6, 0.45, 'mid']])] },
        C: { chords: ['Gm', 'Gm', 'Ab', 'D'], lead: 'shakuhachi', lv: 0.6, slide: true, v: 0.75, mel: 'G4:7 | r:4 Bb4:3 | C5:4 Eb5:3 | D5:7',
          tracks: [{ k: 'arp', ins: 'piano', o: 12, v: 0.3, p: [[0, 2, 5, 0.5], [2, 2, 6, 0.4], [4, 3, 4, 0.5]] }, { k: 'pad', ins: 'choir', v: 0.4 }, drone, { k: 'top', ins: 'tinkle', o: 12, v: 0.4, p: [[2, 2], [4, 3]] }, { k: 'drum', v: 0.6, only: 'last', p: [[0, 0.6, 'big'], [4, 0.6, 'mid'], [5, 0.7, 'mid'], [6, 0.9, 'big']] }] },
      };
    })(),
    form: ['intro', 'A', 'B', 'D', 'A2', 'C'], loop: 'A' },
  'raid:main': { meter: 12, bpm: 330, tonic: 64, mode: 'minor', gain: 0.7,
    chords: { Eq: 'E|E2 B2 E3 A3 B3', Dq: 'D|D2 A2 D3 G3 A3', Aq: 'A|A1 E3 A3 D4 E4', Gq: 'G|G1 D3 G3 A3 D4' },
    sections: (() => {
      const gaya = { k: 'arp', ins: 'koto', v: 0.42, p: [0, 1, 2, 1, 2, 3, 2, 3, 4, 3, 2, 1].map((n, x) => [x, 0.9, n + 1, x % 3 ? 0.55 : 1]) };
      const janggu = { k: 'kit', v: 0.8, kk: [0, 6], ss: [], hh: 0, tt: [[0, 47], [2, 60], [3, 55], [5, 60], [6, 47], [8, 60], [9, 55], [11, 60]], fill: { kk: [0, 6, 9], tt: [[0, 47], [3, 55], [6, 47], [7, 60], [8, 60], [9, 55], [9.5, 60], [10, 60], [10.5, 60], [11, 55], [11.5, 55]] } };
      const kkwaeng = { k: 'arp', ins: 'agogo', o: 12, v: 0.22, p: [0, 2, 3, 5, 6, 8, 9, 11].map((x, n) => [x, 0.3, 0, n % 2 ? 0.55 : 1]) };
      const buk = { k: 'drum', v: 0.85, p: [[0, 1, 'big'], [6, 0.8, 'big'], [9, 0.5, 'mid']], fill: [[0, 1, 'big'], [3, 0.7, 'mid'], [6, 0.85, 'big'], [8, 0.7, 'mid'], [9, 0.9, 'big'], [10, 0.9, 'big'], [11, 1, 'big']] };
      const jing = { k: 'top', ins: 'tubular', o: -24, v: 0.6, every: 2, p: [[0, 12]] };
      const bass = { k: 'bass', ins: 'cello', o: 0, v: 0.5, p: [[0, 3, 1], [3, 2, 0.6], [6, 3, 0.9], [9, 2, 0.6, 7]] };
      const pull = { k: 'arp', ins: 'koto', o: -12, v: 0.4, p: [0, 3, 6, 9].flatMap(x => [[x, 1.5, 0], [x, 1.5, 1], [x, 1.5, 2]]) };
      const PROG = ['Eq', 'Eq', 'Dq', 'Eq', 'Aq', 'Gq', 'Dq', 'Eq'];
      return {
        intro: { chords: ['Eq', 'Eq', 'Dq', 'Eq'], v: 0.75, ramp: [0.7, 1.15], tracks: [{ k: 'bass', ins: 'cello', v: 0.55, p: [[0, 12]] }, { k: 'arp', ins: 'koto', v: 0.36, p: [[0, 3, 1], [3, 3, 2], [6, 3, 3], [9, 3, 2]] }, { ...jing, every: 4 }, { ...buk, only: 'last' }] },
        A: { chords: PROG, tracks: [gaya, bass, janggu, kkwaeng, buk, jing] },
        A2: { chords: PROG, tracks: [gaya, pull, bass, janggu, kkwaeng, buk, jing, { k: 'pad', ins: 'strings', o: -12, v: 0.32 }] },
        B: { chords: ['Aq', 'Aq', 'Gq', 'Gq', 'Dq', 'Dq', 'Eq', 'Eq'], v: 1.05, swell: true, tracks: [gaya, pull, bass, { ...janggu, v: 0.9 }, kkwaeng, buk, { ...jing, every: 1 }, { k: 'pad', ins: 'choir', o: -12, v: 0.5 }, { k: 'pad', ins: 'strings', o: -12, v: 0.34 }] },
        C: { chords: ['Eq', 'Aq', 'Dq', 'Eq'], v: 0.7, tracks: [{ k: 'bass', ins: 'cello', v: 0.5, p: [[0, 12]] }, { k: 'arp', ins: 'koto', v: 0.34, p: [[0, 3, 1], [3, 3, 2], [6, 3, 3], [9, 3, 2]] }, { k: 'pad', ins: 'choir', o: -12, v: 0.34 }, jing, { ...janggu, v: 0.55, only: 'last' }] },
      };
    })(),
    form: ['intro', 'A', 'A2', 'B', 'C'], loop: 'A' },
  'raid:hanul': { meter: 4, bpm: 144, tonic: 59, mode: 'phryg', gain: 0.65,
    chords: { Bq: 'B|B1 F#3 B3 E4 F#4', Cq: 'C|C2 G3 C4 D4 G4', Aq: 'A|A1 E3 A3 D4 E4', Gq: 'G|G1 D3 G3 A3 D4' },
    sections: (() => {
      const polos = { k: 'arp', ins: 'marimba', v: 0.42, p: Array.from({ length: 16 }, (_, k) => [k / 4, 0.28, [0, 1, 2, 1, 3, 2, 1, 2][k % 8], k % 2 ? 0.55 : 0.85]) };
      const sangsih = { k: 'arp', ins: 'glock', v: 0.24, p: Array.from({ length: 8 }, (_, k) => [k / 2 + 0.25, 0.25, [3, 2, 4, 3, 2, 3, 4, 2][k], 0.8]) };
      const sitar = { k: 'arp', ins: 'sitar', o: -12, v: 0.36, p: [0, 0.5, 1, 1.75, 2, 2.5, 3, 3.5].flatMap((x, n) => n % 4 === 3 ? [] : [[x, 0.45, 0, n % 4 ? 0.6 : 1], [x, 0.45, 1, n % 4 ? 0.5 : 0.85]]) };
      const pedal = { k: 'bass', ins: 'cello', v: 0.5, p: [[0, 0.75, 1], [0.75, 0.75, 0.7], [1.5, 0.5, 0.8], [2, 0.75, 1], [2.75, 0.75, 0.7], [3.5, 0.5, 0.8, 7]] };
      const kendang = { k: 'kit', v: 0.8, kk: [0, 2], ss: [], hh: 0, tt: [[0, 47], [0.5, 60], [0.75, 60], [1, 55], [1.5, 47], [2, 47], [2.5, 60], [3, 55], [3.25, 60], [3.5, 55], [3.75, 60]], fill: { kk: [0, 2, 3], tt: [[0, 47], [1, 55], [1.5, 55], [2, 47], [2.25, 55], [2.5, 55], [2.75, 60], [3, 47], [3.25, 55], [3.5, 60], [3.75, 60]] } };
      const gong = { k: 'top', ins: 'tubular', o: -24, v: 0.6, every: 2, p: [[0, 4]] };
      const big = { k: 'drum', v: 0.8, p: [[0, 1, 'big'], [1.5, 0.5, 'mid'], [2, 0.85, 'big'], [3, 0.5, 'mid']], fill: [[0, 1, 'big'], [1, 0.7, 'mid'], [2, 0.85, 'big'], [2.5, 0.85, 'big'], [3, 0.9, 'big'], [3.5, 1, 'big']] };
      const oud = { k: 'arp', ins: 'oud', v: 0.38, p: [0, 0.75, 1.5, 2.5, 3].flatMap(x => [[x, 0.5, 0], [x, 0.5, 1], [x, 0.5, 2]]) };
      const PROG = ['Bq', 'Bq', 'Cq', 'Bq', 'Aq', 'Aq', 'Cq', 'Bq'];
      return {
        intro: { chords: ['Bq', 'Bq', 'Cq', 'Bq'], v: 0.75, ramp: [0.7, 1.1], tracks: [{ k: 'bass', ins: 'cello', v: 0.55, p: [[0, 4]] }, { k: 'arp', ins: 'sitar', o: -12, v: 0.32, p: [[0, 2, 0], [1, 2, 1], [2, 2, 2], [3, 1, 1]] }, { ...gong, every: 4 }, { ...kendang, v: 0.6, only: 'last' }] },
        A: { chords: PROG, tracks: [polos, sitar, pedal, kendang, gong] },
        A2: { chords: PROG, crash: false, tracks: [polos, sangsih, sitar, pedal, kendang, gong, { k: 'pad', ins: 'choir', o: -12, v: 0.38 }] },
        B: { chords: ['Cq', 'Bq', 'Aq', 'Bq', 'Cq', 'Bq', 'Gq', 'Aq'], v: 1.05, swell: true, tracks: [polos, sangsih, oud, pedal, kendang, big, gong, { k: 'pad', ins: 'choir', o: -12, v: 0.5 }, { k: 'pad', ins: 'strings', o: -12, v: 0.3 }] },
        C: { chords: ['Bq', 'Aq', 'Bq', 'Cq'], v: 0.75, tracks: [{ k: 'bass', ins: 'cello', v: 0.5, p: [[0, 4]] }, { k: 'arp', ins: 'kalimba', v: 0.35, p: [[0, 1, 2], [0.75, 1, 3], [1.5, 1, 4], [2.5, 1, 3], [3, 1, 2]] }, { k: 'pad', ins: 'choir', o: -12, v: 0.36 }, { ...gong, every: 1 }, { ...kendang, v: 0.55, only: 'last' }] },
      };
    })(),
    form: ['intro', 'A', 'A2', 'B', 'C'], loop: 'A' },
  'boss:gwiheo': { meter: 4, bpm: 72, tonic: 62, mode: 'minor', gain: 1.2,
    chords: { Dm: 'D|D2 A3 D4 F4', 'Dm/C': 'D|C2 A3 D4 F4', Bb: 'Bb|Bb2 F3 Bb3 D4', A: 'A|A2 E3 A3 C#4', 'Gm/Bb': 'G|Bb2 G3 Bb3 D4', F: 'F|F2 F3 A3 C4', Gm: 'G|G2 G3 Bb3 D4' },
    sections: (() => {
      const harp = { k: 'arp', ins: 'harp', v: 0.32, p: [[0, 1, 5], [0.5, 1, 4], [1, 1, 3], [1.5, 1, 2], [2, 1, 1], [2.5, 1, 2], [3, 1, 3], [3.5, 1, 4]] };
      const slow = { k: 'drum', v: 0.7, p: [[0, 1, 'big'], [2, 0.65, 'big']], fill: [[0, 1, 'big'], [2, 0.7, 'big'], [3, 0.6, 'mid'], [3.33, 0.7, 'mid'], [3.66, 0.85, 'big']] };
      const pulse = { k: 'bass', ins: 'cello', o: 0, v: 0.48, p: [[0, 0.75, 1], [0.75, 0.75, 0.6], [1.5, 0.5, 0.7], [2, 0.75, 0.9], [2.75, 0.75, 0.6], [3.5, 0.5, 0.7]] };
      const trem = { k: 'arp', ins: 'strings', o: -12, v: 0.22, p: Array.from({ length: 16 }, (_, k) => [k / 4, 0.26, [0, 1, 2][Math.floor(k / 6) % 3], k % 4 ? 0.6 : 1]) };
      const stab = { k: 'arp', ins: 'strings', o: -12, v: 0.42, p: [0, 1.5, 2, 3.5].flatMap(x => [[x, 0.6, 0], [x, 0.6, 1], [x, 0.6, 2]]) };
      const gong = { k: 'top', ins: 'tubular', o: -24, v: 0.5, every: 4, p: [[0, 4]] };
      const LAM = ['Dm', 'Dm/C', 'Bb', 'A', 'Dm', 'Dm/C', 'Gm/Bb', 'A'];
      return {
        intro: { chords: ['Dm', 'Dm/C', 'Bb', 'A'], v: 0.7, tracks: [{ k: 'pad', ins: 'choir', o: -12, v: 0.38 }, { k: 'bass', ins: 'cello', v: 0.55, p: [[0, 4]] }, harp, { ...gong, only: 'first' }, { ...slow, only: 'last' }] },
        A: { chords: LAM, tracks: [{ k: 'pad', ins: 'choir', o: -12, v: 0.42 }, { k: 'pad', ins: 'cello', o: -12, v: 0.3 }, harp, pulse, slow, gong] },
        B: { chords: ['Bb', 'F', 'Gm', 'A', 'Bb', 'F', 'Gm', 'A'], v: 1.05, crash: true, swell: true, tracks: [{ k: 'pad', ins: 'choir', o: -12, v: 0.55 }, { k: 'pad', ins: 'choir', v: 0.28 }, stab, { ...harp, v: 0.36 }, pulse, { k: 'gtr', riff: 'whole', v: 0.5 }, { k: 'drum', v: 0.9, p: [[0, 1, 'big'], [1.5, 0.45, 'mid'], [2, 0.8, 'big'], [3, 0.5, 'mid'], [3.5, 0.55, 'mid']], fill: [[0, 1, 'big'], [1, 0.6, 'mid'], [2, 0.8, 'big'], [2.5, 0.8, 'big'], [3, 0.9, 'big'], [3.5, 1, 'big']] }, { ...gong, every: 2 }] },
        A2: { chords: LAM, tracks: [{ k: 'pad', ins: 'choir', o: -12, v: 0.44 }, trem, harp, pulse, { k: 'gtr', riff: 'hold', v: 0.42 }, { k: 'drum', v: 0.8, p: [[0, 1, 'big'], [1.5, 0.45, 'mid'], [2, 0.75, 'big'], [3.5, 0.5, 'mid']], fill: slow.fill }, gong] },
        C: { chords: ['Dm', 'Bb', 'Gm', 'A'], v: 0.65, tracks: [{ k: 'pad', ins: 'choir', o: -12, v: 0.4 }, { k: 'bass', ins: 'cello', v: 0.45, p: [[0, 4]] }, { k: 'top', ins: 'tinkle', v: 0.35, p: [[1, 1], [3, 1]] }, { ...slow, only: 'last' }] },
      };
    })(),
    form: ['intro', 'A', 'B', 'A2', 'C'], loop: 'A' },
  'boss:gapgwi': { meter: 6, bpm: 320, tonic: 57, mode: 'minor', gain: 0.85,
    chords: { Am: 'A|A2 A3 C4 E4', E: 'E|E2 G#3 B3 E4', Dm: 'D|D2 A3 D4 F4', C: 'C|C2 G3 C4 E4', G: 'G|G2 G3 B3 D4', F: 'F|F2 A3 C4 F4' },
    sections: (() => {
      const oompa = { k: 'bass', ins: 'cello', v: 0.55, p: [[0, 1.5, 1], [3, 1.5, 0.8, 7]] };
      const stab = { k: 'arp', ins: 'marimba', v: 0.38, p: [[1, 0.8, 0], [1, 0.8, 1], [2, 0.8, 0], [2, 0.8, 1], [4, 0.8, 1], [4, 0.8, 2], [5, 0.8, 1], [5, 0.8, 2]] };
      const gaya = { k: 'arp', ins: 'koto', v: 0.4, p: [0, 1, 2, 3, 2, 1].map((n, x) => [x, 0.8, n, x % 3 ? 0.55 : 1]) };
      const sting = { k: 'arp', ins: 'fiddle', o: -12, v: 0.26, p: [[0, 1.2, 0], [0, 1.2, 1], [0, 1.2, 2], [3, 1.2, 0], [3, 1.2, 1], [3, 1.2, 2]] };
      const kit = { k: 'kit', v: 0.75, kk: [0, 3], ss: [1.5, 4.5], hh: 1, fill: { kk: [0], ss: [3, 3.5, 4, 4.5, 5, 5.5] } };
      const glock = { k: 'top', ins: 'glock', v: 0.32, p: [[0, 1], [3, 1]] };
      const AP = ['Am', 'E', 'Am', 'E', 'Dm', 'Am', 'E', 'Am'], BP = ['C', 'G', 'Am', 'E', 'F', 'C', 'Dm', 'E'];
      return {
        intro: { chords: ['Am', 'E', 'Am', 'E'], v: 0.75, tracks: [oompa, stab, glock, { ...kit, only: 'last' }] },
        A: { chords: AP, tracks: [oompa, stab, gaya, kit, glock] },
        B: { chords: BP, tracks: [oompa, stab, gaya, sting, kit, { k: 'pad', ins: 'choir', o: -12, v: 0.34 }] },
        A2: { chords: AP, v: 1.05, crash: true, tracks: [oompa, stab, gaya, sting, { k: 'gtr', riff: 'six', v: 0.42 }, { ...kit, v: 0.9, hh: 0.5 }, glock, { k: 'pad', ins: 'choir', o: -12, v: 0.4 }] },
        C: { chords: ['Dm', 'Am', 'Dm', 'E'], v: 0.8, tracks: [oompa, { k: 'arp', ins: 'xylophone', v: 0.3, p: [[0, 1, 1], [1.5, 1, 2], [3, 1, 1], [4.5, 1, 2]] }, glock, { ...kit, v: 0.55, ss: [] }] },
      };
    })(),
    form: ['intro', 'A', 'B', 'A2', 'C'], loop: 'A' },
  'boss:dohaesu': { meter: 6, bpm: 216, tonic: 60, mode: 'minor', gain: 1.35,
    chords: { Cm: 'C|C2 G3 C4 Eb4', Ab: 'Ab|Ab2 Ab3 C4 Eb4', Eb: 'Eb|Eb2 G3 Bb3 Eb4', Bb: 'Bb|Bb2 F3 Bb3 D4', Fm: 'F|F2 F3 Ab3 C4', G: 'G|G2 G3 B3 D4', Gm: 'G|G2 G3 Bb3 D4' },
    sections: (() => {
      const roll = { k: 'arp', ins: 'cello', o: -12, v: 0.42, p: [[0, 1, 0, 1], [1, 1, 1, 0.6], [2, 1, 2, 0.75], [3, 1, 3, 0.9], [4, 1, 2, 0.6], [5, 1, 1, 0.7]] };
      const wave = { k: 'arp', ins: 'marimba', v: 0.36, p: [0, 1, 2, 3, 4, 5].map(x => [x, 0.9, [1, 2, 3, 4, 3, 2][x], x % 3 ? 0.55 : 0.95]) };
      const kal = { k: 'arp', ins: 'kalimba', v: 0.26, p: [[0.5, 1, 4], [2.5, 1, 5], [3.5, 1, 4], [5.5, 1, 3]] };
      const surge = { k: 'drum', v: 0.85, p: [[0, 1, 'big'], [2, 0.4, 'mid'], [3, 0.8, 'big'], [5, 0.5, 'mid']], fill: [[0, 1, 'big'], [1, 0.6, 'mid'], [2, 0.7, 'mid'], [3, 0.9, 'big'], [4, 0.9, 'big'], [5, 1, 'big']] };
      const stab = { k: 'arp', ins: 'strings', o: -12, v: 0.42, p: [0, 3].flatMap(x => [[x, 2.5, 0], [x, 2.5, 1], [x, 2.5, 2]]) };
      const AP = ['Cm', 'Ab', 'Eb', 'Bb', 'Cm', 'Ab', 'Fm', 'G'];
      return {
        intro: { chords: ['Cm', 'Ab', 'Cm', 'G'], v: 0.7, ramp: [0.7, 1.1], swell: true, tracks: [roll, { k: 'pad', ins: 'strings', o: -12, v: 0.38 }, { k: 'bass', ins: 'cello', v: 0.5, p: [[0, 6]] }, { ...surge, only: 'last' }] },
        A: { chords: AP, tracks: [roll, wave, { k: 'pad', ins: 'choir', o: -12, v: 0.4 }, { k: 'bass', ins: 'cello', v: 0.45, p: [[0, 3], [3, 3, 0.8]] }, surge] },
        B: { chords: ['Ab', 'Bb', 'Gm', 'Cm', 'Ab', 'Bb', 'G', 'G'], v: 1.05, crash: true, swell: true, tracks: [roll, wave, kal, stab, { k: 'pad', ins: 'choir', o: -12, v: 0.55 }, { k: 'pad', ins: 'choir', v: 0.26 }, { k: 'gtr', riff: 'six', v: 0.48 }, surge, { k: 'top', ins: 'tubular', o: -12, v: 0.45, every: 2, p: [[0, 6]] }] },
        A2: { chords: AP, tracks: [roll, wave, kal, { k: 'pad', ins: 'choir', o: -12, v: 0.44 }, { k: 'pad', ins: 'strings', o: -12, v: 0.32 }, { ...surge, v: 0.75 }] },
        C: { chords: ['Cm', 'Ab', 'Fm', 'G'], v: 0.65, tracks: [roll, { k: 'pad', ins: 'choir', o: -12, v: 0.4 }, { k: 'bass', ins: 'cello', v: 0.5, p: [[0, 6]] }, { ...surge, only: 'last' }] },
      };
    })(),
    form: ['intro', 'A', 'B', 'A2', 'C'], loop: 'A' },
  'boss:ttangul': { meter: 5, bpm: 92, tonic: 64, mode: 'minor', gain: 0.8,
    chords: { Em: 'E|E2 E4 G4 B4', F: 'F|F2 F4 A4 C5', C: 'C|C3 E4 G4 C5', D: 'D|D3 D4 F#4 A4', Am: 'A|A2 E4 A4 C5', B: 'B|B2 D#4 F#4 B4' },
    sections: (() => {
      const kit5 = { k: 'kit', v: 0.9, kk: [0, 0.75, 2.5, 3.25], ss: [1.5, 4], hh: 1, fill: { kk: [0, 2.5], ss: [3.5, 3.75, 4, 4.25, 4.5, 4.75] } };
      const boom = { k: 'drum', v: 0.9, p: [[0, 1, 'big'], [2.5, 0.85, 'big']], fill: [[0, 1, 'big'], [2.5, 0.9, 'big'], [3.5, 0.8, 'mid'], [4, 0.9, 'big'], [4.5, 1, 'big']] };
      const gong = { k: 'top', ins: 'tubular', o: -24, v: 0.55, every: 2, p: [[0, 5]] };
      return {
        intro: { chords: ['Em', 'Em', 'F', 'Em'], v: 0.75, tracks: [{ k: 'top', ins: 'tubular', o: -24, v: 0.7, p: [[0, 5]] }, { k: 'bass', ins: 'cello', v: 0.6, p: [[0, 5]] }, boom, { k: 'gtr', riff: 'whole', v: 0.45, only: 'last', bass: false }] },
        A: { chords: ['Em', 'Em', 'F', 'Em', 'C', 'D', 'Em', 'Em'], tracks: [{ k: 'gtr', riff: 'stomp5', v: 0.7 }, kit5, boom, gong, { k: 'bass', ins: 'cello', o: 0, v: 0.55, p: [[0, 1, 1], [1, 0.5, 0.6], [1.5, 1, 0.8], [2.5, 1, 1], [3.5, 0.5, 0.6], [4, 1, 0.8, -2]] }, { k: 'pad', ins: 'choir', o: -12, v: 0.42 }] },
        B: { chords: ['Am', 'F', 'C', 'B', 'Am', 'F', 'B', 'B'], v: 1.05, crash: true, swell: true, tracks: [{ k: 'gtr', riff: 'stomp5', v: 0.75 }, kit5, boom, { k: 'bass', ins: 'cello', o: 0, v: 0.55, p: [[0, 1, 1], [1, 0.5, 0.6], [1.5, 1, 0.8], [2.5, 1, 1], [3.5, 0.5, 0.6], [4, 1, 0.8, -2]] }, { k: 'arp', ins: 'strings', o: -12, v: 0.45, p: [0, 2.5, 4].flatMap(x => [[x, 0.8, 0], [x, 0.8, 1], [x, 0.8, 2]]) }, { k: 'pad', ins: 'choir', o: -12, v: 0.55 }, { k: 'top', ins: 'tubular', o: -12, v: 0.5, every: 2, p: [[0, 5]] }] },
        A2: { chords: ['Em', 'Em', 'F', 'Em', 'C', 'D', 'Em', 'Em'], tracks: [{ k: 'gtr', riff: 'stomp5', v: 0.75 }, { ...kit5, hh: 0.5 }, boom, gong, { k: 'bass', ins: 'cello', o: 0, v: 0.55, p: [[0, 1, 1], [1, 0.5, 0.6], [1.5, 1, 0.8], [2.5, 1, 1], [3.5, 0.5, 0.6], [4, 1, 0.8, -2]] }, { k: 'arp', ins: 'strings', o: -12, v: 0.45, p: [0, 2.5, 4].flatMap(x => [[x, 0.8, 0], [x, 0.8, 1], [x, 0.8, 2]]) }, { k: 'pad', ins: 'choir', o: -12, v: 0.45 }] },
        C: { chords: ['Em', 'F', 'Em', 'B'], v: 0.7, tracks: [{ k: 'top', ins: 'tubular', o: -24, v: 0.6, p: [[0, 5]] }, { k: 'bass', ins: 'cello', v: 0.55, p: [[0, 5]] }, { k: 'pad', ins: 'choir', o: -12, v: 0.4 }, boom] },
      };
    })(),
    form: ['intro', 'A', 'B', 'A2', 'C'], loop: 'A' },
  'boss:cheonhyeong': { meter: 4, bpm: 100, tonic: 62, mode: 'phryg', gain: 0.7,
    chords: { D: 'D|D2 A3 D4 F#4', Eb: 'Eb|Eb2 G3 Bb3 Eb4', Gm: 'G|G2 G3 Bb3 D4', Cm: 'C|C2 G3 C4 Eb4' },
    sections: (() => {
      const oud = { k: 'arp', ins: 'oud', v: 0.44, p: [[0, 0.5, 0, 1], [0.5, 0.5, 0, 0.5], [0.75, 0.5, 1, 0.5], [1.5, 0.5, 2, 0.8], [2, 0.5, 0, 0.9], [3, 0.5, 1, 0.7], [3.5, 0.5, 2, 0.6]] };
      const maqsum = { k: 'kit', v: 0.72, kk: [0, 1.5, 2], ss: [], hh: 0.5, tt: [[0, 47], [0.5, 60], [1.5, 60], [2, 47], [3, 60], [3.5, 60]], fill: { tt: [[0, 47], [1, 60], [1.5, 60], [2, 47], [2.5, 60], [3, 60], [3.25, 60], [3.5, 60], [3.75, 60]] } };
      const dul = { k: 'arp', ins: 'dulcimer', v: 0.34, p: [0, 1.5, 2.5].flatMap(x => [[x, 0.6, 1], [x, 0.6, 2], [x, 0.6, 3]]) };
      const drone = { k: 'bass', ins: 'cello', v: 0.5, p: [[0, 2], [2, 2, 0.8]] };
      const AP = ['D', 'D', 'Eb', 'D', 'Cm', 'Gm', 'Eb', 'D'];
      return {
        intro: { chords: ['D', 'Eb', 'D', 'D'], v: 0.7, tracks: [oud, { k: 'bass', ins: 'cello', v: 0.5, p: [[0, 4]] }, { k: 'pad', ins: 'choir', o: -12, v: 0.32 }, { ...maqsum, only: 'last' }] },
        A: { chords: AP, tracks: [oud, maqsum, drone, { k: 'pad', ins: 'choir', o: -12, v: 0.38 }] },
        B: { chords: ['Gm', 'Cm', 'D', 'D', 'Eb', 'Cm', 'D', 'D'], v: 1.05, crash: true, swell: true, tracks: [oud, dul, { ...maqsum, v: 0.85, kk: [0, 1, 1.5, 2, 3] }, drone, { k: 'pad', ins: 'choir', o: -12, v: 0.52 }, { k: 'pad', ins: 'strings', o: -12, v: 0.34 }, { k: 'drum', v: 0.75, p: [[0, 1, 'big'], [2, 0.7, 'big']] }] },
        A2: { chords: AP, tracks: [oud, dul, maqsum, drone, { k: 'pad', ins: 'choir', o: -12, v: 0.42 }, { k: 'pad', ins: 'strings', o: -12, v: 0.28 }] },
        C: { chords: ['Eb', 'D', 'Eb', 'D'], v: 0.75, tracks: [{ k: 'bass', ins: 'cello', v: 0.45, p: [[0, 4]] }, { k: 'pad', ins: 'choir', o: -12, v: 0.38 }, { k: 'arp', ins: 'oud', v: 0.3, p: [[0, 1, 0], [1.5, 1, 1], [3, 1, 2]] }, { k: 'top', ins: 'tinkle', v: 0.3, p: [[2, 1]] }] },
      };
    })(),
    form: ['intro', 'A', 'B', 'A2', 'C'], loop: 'A' },
  'boss:sugyeja': { meter: 4, bpm: 96, tonic: 65, mode: 'minor', gain: 0.72,
    chords: { Fm: 'F|F2 F4 Ab4 C5', Db: 'Db|Db3 F4 Ab4 Db5', Ab: 'Ab|Ab2 Eb4 Ab4 C5', Eb: 'Eb|Eb3 Eb4 G4 Bb4', Bbm: 'Bb|Bb2 F4 Bb4 Db5', C: 'C|C3 E4 G4 C5', F: 'F|F2 F4 A4 C5', Bb: 'Bb|Bb2 F4 Bb4 D5', Dm: 'D|D3 F4 A4 D5' },
    sections: (() => {
      const santur = { k: 'arp', ins: 'dulcimer', o: -12, v: 0.4, p: Array.from({ length: 8 }, (_, k) => [k / 2, 0.6, [0, 2, 1, 2, 0, 2, 1, 3][k], k % 2 ? 0.6 : 1]) };
      const pull = { k: 'bass', ins: 'cello', v: 0.52, p: [[0, 1.5, 1], [1.5, 0.5, 0.6], [2, 2, 0.8]] };
      const tbl = { k: 'kit', v: 0.62, kk: [0, 2.5], ss: [], hh: 0, tt: [[0, 47], [0.75, 60], [1, 55], [1.5, 60], [2.5, 47], [3, 55], [3.5, 60]], fill: { tt: [[0, 47], [1, 55], [1.5, 55], [2, 47], [2.5, 55], [3, 55], [3.25, 55], [3.5, 47], [3.75, 47]] } };
      const sitar = { k: 'arp', ins: 'sitar', o: -12, v: 0.3, p: [[0, 1.5, 0], [0, 1.5, 1], [2, 1.5, 0], [2, 1.5, 1]] };
      const AP = ['Fm', 'Db', 'Ab', 'Eb', 'Fm', 'Db', 'Bbm', 'C'];
      return {
        intro: { chords: ['Fm', 'Db', 'Fm', 'C'], v: 0.7, tracks: [santur, { k: 'pad', ins: 'strings', o: -12, v: 0.34 }, { k: 'bass', ins: 'cello', v: 0.5, p: [[0, 4]] }, { k: 'top', ins: 'tubular', o: -12, v: 0.45, only: 'first', p: [[0, 4]] }] },
        A: { chords: AP, tracks: [santur, sitar, pull, tbl, { k: 'pad', ins: 'choir', o: -12, v: 0.4 }] },
        B: { chords: ['Db', 'Eb', 'Fm', 'Fm', 'Db', 'Eb', 'C', 'C'], v: 1.05, crash: true, swell: true, tracks: [santur, sitar, pull, { ...tbl, v: 0.8 }, { k: 'pad', ins: 'choir', o: -12, v: 0.55 }, { k: 'pad', ins: 'choir', v: 0.26 }, { k: 'pad', ins: 'strings', o: -12, v: 0.34 }, { k: 'drum', v: 0.75, p: [[0, 1, 'big'], [2, 0.6, 'big']], fill: [[0, 1, 'big'], [2, 0.7, 'big'], [3, 0.8, 'big'], [3.5, 0.9, 'big']] }, { k: 'top', ins: 'tubular', o: -12, v: 0.45, every: 2, p: [[0, 4]] }] },
        A2: { chords: AP, tracks: [santur, sitar, pull, tbl, { k: 'pad', ins: 'choir', o: -12, v: 0.44 }, { k: 'pad', ins: 'strings', o: -12, v: 0.28 }] },
        C: { chords: ['F', 'Bb', 'Dm', 'C', 'F', 'Bb', 'C', 'F'], v: 0.7,
          tracks: [{ k: 'arp', ins: 'harp', v: 0.34, p: [[0, 1, 0], [0.5, 1, 1], [1, 1, 2], [1.5, 1, 3], [2, 1, 2], [2.5, 1, 1], [3, 1, 2], [3.5, 1, 3]] }, { k: 'pad', ins: 'choir', o: -12, v: 0.44 }, { k: 'pad', ins: 'strings', o: -12, v: 0.32 }, { k: 'bass', ins: 'cello', v: 0.45, p: [[0, 4]] }, { k: 'top', ins: 'tinkle', v: 0.3, every: 2, p: [[2, 2]] }] },
      };
    })(),
    form: ['intro', 'A', 'B', 'A2', 'C'], loop: 'A' },
};
const hand = (v, tt, kk = [], fill = null) => ({ k: 'kit', v, kk, ss: [], hh: 0, tt, ...(fill ? { fill: { kk, tt: fill } } : {}) });
const padT = (ins, v, o = -12) => ({ k: 'pad', ins, o, v });
const bassT = (v, p, o = -12) => ({ k: 'bass', ins: 'cello', o, v, p });
const gongT = (v, every, len, o = -24) => ({ k: 'top', ins: 'tubular', o, v, every, p: [[0, len]] });
const strum = (ins, v, xs, len, o = 0) => ({ k: 'arp', ins, o, v, p: xs.flatMap(x => [[x, len, 0], [x, len, 1], [x, len, 2]]) });
const run = (ins, v, idx, step, len, o = 0, acc = 4) => ({ k: 'arp', ins, o, v, p: idx.map((n, k) => [k * step, len, n, k % acc ? 0.55 : 1]) });
const REGION_SCORES = {
  bulssi: (() => {
    const chords = { Fm: 'F|F2 C3 F3 Ab3 C4', Db: 'Db|Db2 Ab2 Db3 F3 Ab3', Ab: 'Ab|Ab2 Eb3 Ab3 C4 Eb4', Bbm: 'Bb|Bb1 F3 Bb3 Db4 F4' };
    const G = ['Fm', 'Fm', 'Db', 'Fm', 'Bbm', 'Db', 'Ab', 'Fm'];
    const field = { meter: 4, bpm: 84, tonic: 53, mode: 'minor', gain: 2.2, chords, sections: {
      A: { chords: G, tracks: [run('glock', 0.26, [1, 2, 3, 2, 1, 2, 3, 4], 0.5, 0.45, 0, 2), run('vibes', 0.3, [0, 2, 1, 2], 1, 1.2, -12, 2), gongT(0.5, 4, 4), bassT(0.4, [[0, 4]]), padT('choir', 0.22)] },
      B: { chords: ['Bbm', 'Db', 'Fm', 'Fm', 'Bbm', 'Ab', 'Db', 'Fm'], tracks: [run('glock', 0.28, [3, 2, 1, 2, 3, 4, 3, 2], 0.5, 0.45, 0, 2), run('vibes', 0.32, [0, 1, 2, 1], 1, 1.2, -12, 2), gongT(0.5, 2, 4), bassT(0.42, [[0, 2], [2, 2, 0.7]]), padT('strings', 0.22)] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 4, bpm: 132, tonic: 53, mode: 'minor', gain: 0.68, chords, sections: {
      A: { chords: G, tracks: [run('glock', 0.34, Array.from({ length: 16 }, (_, k) => [1, 2, 3, 2][k % 4] + (k >= 8 ? 1 : 0)), 0.25, 0.3, 0, 4), run('vibes', 0.39, [0, 2, 1, 2, 0, 2, 1, 3], 0.5, 0.5, 12, 2), hand(0.56, [[0, 47], [0.75, 60], [1, 55], [1.5, 60], [2, 47], [2.5, 60], [3, 55], [3.25, 60], [3.5, 55]], [0, 2], [[0, 47], [1, 55], [1.5, 55], [2, 47], [2.5, 55], [3, 47], [3.25, 55], [3.5, 60], [3.75, 60]]), gongT(0.55, 2, 4), bassT(0.45, [[0, 1], [1, 0.5, 0.6], [1.5, 1, 0.8], [2.5, 1.5, 0.9]], 0), padT('choir', 0.32, 12)] },
      B: { chords: ['Bbm', 'Db', 'Fm', 'Fm', 'Bbm', 'Ab', 'Db', 'Fm'], v: 1.05, tracks: [run('glock', 0.36, Array.from({ length: 16 }, (_, k) => [3, 2, 1, 2][k % 4] + (k >= 8 ? 1 : 0)), 0.25, 0.3, 0, 4), strum('vibes', 0.39, [0, 1.5, 3], 1, 12), hand(0.64, [[0, 47], [0.5, 60], [0.75, 60], [1, 55], [1.5, 47], [2, 47], [2.5, 60], [3, 55], [3.5, 47], [3.75, 60]], [0, 2]), { k: 'drum', v: 0.52, p: [[0, 1, 'big'], [2, 0.7, 'big']] }, gongT(0.55, 1, 4), bassT(0.45, [[0, 4]]), padT('choir', 0.42, 12), padT('strings', 0.25, 12)] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  jaebit: (() => {
    const chords = { Db: 'Db|Db3 Ab3 Db4 F4 Ab4', Bbm: 'Bb|Bb2 F3 Bb3 Db4 F4', Gb: 'Gb|Gb2 Db4 Gb4 Bb4 Db5', Ab5: 'Ab|Ab2 Eb3 Ab3 Eb4 Ab4', Fm: 'F|F3 C4 F4 Ab4 C5' };
    const G = ['Db', 'Bbm', 'Gb', 'Ab5', 'Db', 'Fm', 'Gb', 'Ab5'];
    const gambang = run('xylophone', 0.3, [0, 1, 2, 3, 2, 1], 1, 0.9, 0, 3);
    const drops = { k: 'arp', ins: 'kalimba', v: 0.28, p: [[1.5, 1.2, 4, 0.8], [4.5, 1.2, 3, 0.6]] };
    const bonang = { k: 'arp', ins: 'marimba', o: 12, v: 0.24, p: [[0, 1, 0], [0, 1, 2], [3, 1, 1], [3, 1, 3]] };
    const field = { meter: 6, bpm: 210, tonic: 56, mode: 'major', gain: 1.3, chords, sections: {
      A: { chords: G, tracks: [gambang, drops, bonang, bassT(0.34, [[0, 3], [3, 3, 0.7]], 0), hand(0.3, [[2, 60], [5, 60]])] },
      B: { chords: ['Gb', 'Db', 'Bbm', 'Ab5', 'Gb', 'Db', 'Fm', 'Ab5'], tracks: [run('xylophone', 0.3, [3, 2, 1, 2, 3, 4], 1, 0.9, 0, 3), drops, bonang, padT('strings', 0.16, 12), bassT(0.34, [[0, 6]], 0), hand(0.32, [[0, 55], [2, 60], [5, 60]])] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 6, bpm: 300, tonic: 56, mode: 'major', gain: 0.64, chords, sections: {
      A: { chords: G, tracks: [gambang, drops, bonang, hand(0.38, [[0, 47], [1, 60], [2, 60], [3, 55], [4, 60], [5, 60]], [0, 3], [[0, 47], [1, 60], [2, 55], [3, 47], [4, 55], [4.5, 60], [5, 55], [5.5, 60]]), bassT(0.45, [[0, 1.5, 1], [3, 1.5, 0.8, 7]], 0)] },
      B: { chords: ['Gb', 'Db', 'Bbm', 'Ab5', 'Gb', 'Db', 'Fm', 'Ab5'], v: 1.05, tracks: [run('xylophone', 0.42, [3, 2, 1, 2, 3, 4], 1, 0.8, 0, 3), drops, bonang, strum('kalimba', 0.31, [0, 3], 1.5), hand(0.42, [[0, 47], [1, 60], [1.5, 60], [2, 55], [3, 47], [4, 60], [4.5, 60], [5, 55]], [0, 3]), { k: 'drum', v: 0.3, p: [[0, 1, 'big'], [3, 0.6, 'mid']] }, padT('strings', 0.2, 12), bassT(0.42, [[0, 6]], 0)] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  nunmaru: (() => {
    const chords = { Cm: 'C|C2 G2 C3 Eb3 G3', Ab: 'Ab|Ab1 Eb2 Ab2 C3 Eb3', Eb: 'Eb|Eb2 Bb2 Eb3 G3 Bb3', Bb: 'Bb|Bb1 F2 Bb2 D3 F3', Fm: 'F|F2 C3 F3 Ab3 C4' };
    const G = ['Cm', 'Cm', 'Ab', 'Eb', 'Cm', 'Fm', 'Bb', 'Cm'];
    const bowl = { k: 'top', ins: 'tinkle', o: 12, v: 0.3, every: 2, p: [[0, 4]] };
    const field = { meter: 4, bpm: 46, tonic: 60, mode: 'minor', gain: 1.38, chords, sections: {
      A: { chords: G, tracks: [padT('choir', 0.36), padT('panflute', 0.18, 0), bassT(0.45, [[0, 4]]), bowl, gongT(0.4, 4, 4)] },
      B: { chords: ['Ab', 'Eb', 'Bb', 'Cm', 'Ab', 'Eb', 'Fm', 'Cm'], tracks: [padT('choir', 0.4), padT('strings', 0.2), bassT(0.45, [[0, 4]]), { ...bowl, every: 1, p: [[2, 2]] }, run('harp', 0.16, [0, 1, 2, 3], 1, 1.5, -12, 4)] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 4, bpm: 92, tonic: 60, mode: 'minor', gain: 1.28, chords, sections: {
      A: { chords: G, tracks: [padT('choir', 0.42), { k: 'drum', v: 0.64, p: [[0, 1, 'big'], [1.5, 0.5, 'mid'], [2, 0.8, 'big'], [3, 0.55, 'mid']], fill: [[0, 1, 'big'], [1, 0.7, 'mid'], [2, 0.85, 'big'], [2.5, 0.85, 'big'], [3, 0.9, 'big'], [3.5, 1, 'big']] }, bassT(0.5, [[0, 1.5], [1.5, 0.5, 0.6], [2, 2, 0.85]], 0), strum('strings', 0.42, [0, 1.5, 2], 0.8, -12), bowl, gongT(0.5, 2, 4)] },
      B: { chords: ['Ab', 'Eb', 'Bb', 'Cm', 'Ab', 'Eb', 'Fm', 'Cm'], v: 1.05, tracks: [padT('choir', 0.52), padT('choir', 0.24, 0), strum('strings', 0.49, [0, 1, 1.5, 2, 3], 0.6, -12), { k: 'drum', v: 0.71, p: [[0, 1, 'big'], [1, 0.6, 'mid'], [1.5, 0.6, 'mid'], [2, 0.9, 'big'], [3, 0.7, 'big'], [3.5, 0.7, 'mid']], fill: [[0, 1, 'big'], [1, 0.8, 'big'], [2, 0.9, 'big'], [2.5, 0.9, 'big'], [3, 1, 'big'], [3.5, 1, 'big']] }, bassT(0.5, [[0, 4]]), gongT(0.55, 1, 4)] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  dalmaji: (() => {
    const chords = { D: 'D|D3 A3 D4 F#4 A4', Eb: 'Eb|Eb3 Bb3 Eb4 G4 Bb4', 'F#m': 'F#|F#3 C#4 F#4 A4 C#5', Gm: 'G|G2 D4 G4 Bb4 D5' };
    const G = ['D', 'Eb', 'D', 'Gm', 'D', 'Eb', 'F#m', 'D'];
    const tanpura = { k: 'arp', ins: 'sitar', o: 0, v: 0.26, p: [[0, 1.5, 1], [1, 1.5, 2], [2, 1.5, 2], [3, 1.5, 0]] };
    const tabla = hand(0.6, [[0, 47], [0.5, 60], [0.75, 60], [1, 55], [1.5, 60], [2, 60], [2.5, 47], [3, 60], [3.5, 55], [3.75, 60]]);
    const field = { meter: 4, bpm: 96, tonic: 62, mode: 'major', gain: 1.43, chords, sections: {
      A: { chords: G, tracks: [tanpura, strum('sitar', 0.26, [0, 1.5, 2.5], 0.8, 0), tabla, bassT(0.42, [[0, 4]]), padT('strings', 0.18, 0)] },
      B: { chords: ['Gm', 'D', 'Eb', 'D', 'Gm', 'F#m', 'Eb', 'D'], tracks: [tanpura, run('dulcimer', 0.24, [0, 1, 2, 3, 2, 1, 2, 3], 0.5, 0.5, 0, 2), tabla, bassT(0.42, [[0, 2], [2, 2, 0.7]]), padT('choir', 0.24, 0)] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 4, bpm: 132, tonic: 62, mode: 'major', gain: 1.04, chords, sections: {
      A: { chords: G, tracks: [run('sitar', 0.42, Array.from({ length: 16 }, (_, k) => (k % 4 === 0 ? [0, 1, 2, 1][k / 4] : 2)), 0.25, 0.3, 0, 4), hand(0.42, [[0, 47], [0.25, 60], [0.5, 60], [0.75, 55], [1, 47], [1.5, 60], [2, 47], [2.25, 60], [2.5, 55], [3, 47], [3.5, 60], [3.75, 60]], [0, 2]), bassT(0.5, [[0, 1], [1, 0.5, 0.6], [1.5, 1, 0.8], [2.5, 1.5, 0.9]], 0), padT('choir', 0.32, 0)] },
      B: { chords: ['Gm', 'D', 'Eb', 'D', 'Gm', 'F#m', 'Eb', 'D'], v: 1.05, tracks: [run('sitar', 0.42, Array.from({ length: 16 }, (_, k) => (k % 4 === 0 ? [0, 2, 1, 2][k / 4] : 3)), 0.25, 0.3, 0, 4), strum('dulcimer', 0.42, [0, 0.75, 1.5, 2.5, 3], 0.5, 0), hand(0.47, [[0, 47], [0.25, 60], [0.5, 55], [0.75, 60], [1, 47], [1.25, 60], [1.5, 55], [2, 47], [2.5, 60], [2.75, 60], [3, 47], [3.25, 55], [3.5, 60], [3.75, 60]], [0, 2]), { k: 'drum', v: 0.33, p: [[0, 1, 'big'], [2, 0.7, 'big']] }, padT('choir', 0.44, 0), bassT(0.5, [[0, 4]])] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  goimteo: (() => {
    const chords = { Dm: 'D|D3 A3 D4 F4 A4', Bb: 'Bb|Bb2 F3 Bb3 D4 F4', Dm2: 'D|D3 A3 D4 F4 A4 D5', 'Bb/D': 'Bb|D3 F3 Bb3 D4 F4' };
    const G = ['Dm', 'Dm', 'Bb', 'Dm', 'Dm2', 'Bb/D', 'Bb', 'Dm'];
    const drone = { k: 'arp', ins: 'sitar', o: 0, v: 0.24, p: [[0, 2.5, 0], [1.5, 2.5, 1], [3, 1.5, 0]] };
    const field = { meter: 4, bpm: 54, tonic: 62, mode: 'minor', gain: 1.56, chords, sections: {
      A: { chords: G, tracks: [drone, bassT(0.5, [[0, 4]]), padT('choir', 0.32, 0), gongT(0.5, 2, 4), { k: 'top', ins: 'tubular', o: -12, v: 0.22, every: 4, p: [[2, 2]] }] },
      B: { chords: ['Bb', 'Dm', 'Bb/D', 'Dm', 'Bb', 'Dm', 'Bb', 'Dm2'], tracks: [drone, bassT(0.5, [[0, 4]]), padT('choir', 0.38, 0), padT('strings', 0.2, 0), gongT(0.5, 2, 4)] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 4, bpm: 96, tonic: 62, mode: 'minor', gain: 1.01, chords, sections: {
      A: { chords: G, tracks: [strum('sitar', 0.44, [0, 0.75, 1.5, 2, 2.75, 3.5], 0.45, 0), bassT(0.55, [[0, 0.75, 1], [0.75, 0.75, 0.7], [1.5, 0.5, 0.8], [2, 2, 1]], 0), { k: 'drum', v: 0.68, p: [[0, 1, 'big'], [0.75, 0.5, 'mid'], [2, 0.85, 'big'], [3.5, 0.6, 'mid']], fill: [[0, 1, 'big'], [1, 0.8, 'big'], [2, 0.9, 'big'], [2.5, 0.9, 'big'], [3, 1, 'big'], [3.5, 1, 'big']] }, padT('choir', 0.38, 0), gongT(0.55, 2, 4)] },
      B: { chords: ['Bb', 'Dm', 'Bb/D', 'Dm', 'Bb', 'Dm', 'Bb', 'Dm2'], v: 1.05, tracks: [strum('sitar', 0.47, [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], 0.4, 0), strum('strings', 0.44, [0, 1.5, 2, 3.5], 0.6, 0), bassT(0.55, [[0, 4]]), { k: 'drum', v: 0.75, p: [[0, 1, 'big'], [0.75, 0.6, 'mid'], [1.5, 0.7, 'big'], [2, 0.9, 'big'], [3, 0.8, 'big'], [3.5, 0.7, 'mid']] }, padT('choir', 0.5, 0), gongT(0.6, 1, 4)] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  gureum: (() => {
    const chords = { Em: 'E|E3 B3 E4 G4 B4', D: 'D|D3 A3 D4 F#4 A4', A: 'A|A2 E3 A3 C#4 E4', G: 'G|G2 D3 G3 B3 D4', Bm: 'B|B2 F#3 B3 D4 F#4' };
    const G = ['Em', 'D', 'Em', 'A', 'Em', 'G', 'D', 'Em'];
    const field = { meter: 3, bpm: 72, tonic: 64, mode: 'dorian', gain: 1.38, chords, sections: {
      A: { chords: G, tracks: [padT('choir', 0.38, 0), run('oud', 0.3, [0, 1, 2], 1, 0.9, 0, 3), bassT(0.45, [[0, 3]]), padT('fiddle', 0.12, 0)] },
      B: { chords: ['G', 'D', 'Em', 'Bm', 'G', 'D', 'A', 'Em'], tracks: [padT('choir', 0.42, 0), padT('choir', 0.18, 12), run('oud', 0.3, [0, 2, 1, 2, 3, 2], 0.5, 0.6, 0, 2), bassT(0.45, [[0, 3]])] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 6, bpm: 330, tonic: 64, mode: 'dorian', gain: 0.81, chords, sections: {
      A: { chords: G, tracks: [run('oud', 0.44, [0, 1, 2, 1, 2, 3], 1, 0.8, 0, 3), padT('choir', 0.4, 0), hand(0.6, [[0, 47], [2, 60], [3, 55], [4, 60], [5, 60]], [0, 3], [[0, 47], [1, 60], [2, 60], [3, 47], [4, 55], [4.5, 60], [5, 55], [5.5, 60]]), bassT(0.5, [[0, 1.5, 1], [3, 1.5, 0.8, 7]], 0)] },
      B: { chords: ['G', 'D', 'Em', 'Bm', 'G', 'D', 'A', 'Em'], v: 1.05, tracks: [run('oud', 0.44, [0, 1, 2, 1, 2, 3], 1, 0.8, 0, 3), strum('fiddle', 0.29, [0, 3], 1.2, 0), padT('choir', 0.5, 0), padT('choir', 0.22, 12), hand(0.68, [[0, 47], [1, 60], [2, 60], [3, 47], [4, 55], [5, 60]], [0, 3]), { k: 'drum', v: 0.49, p: [[0, 1, 'big'], [3, 0.7, 'big']] }, bassT(0.5, [[0, 6]])] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  pulbaram: (() => {
    const chords = { D: 'D|D2 A2 D3 F#3 A3', Eb: 'Eb|Eb2 Bb2 Eb3 G3 Bb3', Cm: 'C|C2 G2 C3 Eb3 G3', Gm: 'G|G1 D2 G2 Bb2 D3' };
    const G = ['D', 'D', 'Eb', 'D', 'Cm', 'Gm', 'Eb', 'D'];
    const santur = run('dulcimer', 0.28, [0, 1, 2, 3, 2, 1, 2, 3], 0.5, 0.6, -12, 2);
    const field = { meter: 4, bpm: 80, tonic: 62, mode: 'phryg', gain: 1.15, chords, sections: {
      A: { chords: G, tracks: [santur, bassT(0.42, [[0, 4]]), padT('strings', 0.18), hand(0.45, [[0, 47], [2.5, 55]])] },
      B: { chords: ['Gm', 'Cm', 'D', 'D', 'Eb', 'Cm', 'D', 'D'], tracks: [santur, strum('oud', 0.26, [0, 1.5, 3], 0.8, -12), bassT(0.42, [[0, 2], [2, 2, 0.7]]), padT('choir', 0.24), hand(0.5, [[0, 47], [1.5, 60], [2.5, 55]])] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 4, bpm: 120, tonic: 62, mode: 'phryg', gain: 0.68, chords, sections: {
      A: { chords: G, tracks: [run('dulcimer', 0.54, Array.from({ length: 16 }, (_, k) => [0, 1, 2, 1][k % 4] + (k >= 8 ? 1 : 0)), 0.25, 0.35, 12, 4), hand(0.6, [[0, 47], [0.5, 60], [1, 47], [1.5, 47], [2, 55], [3, 60]], [0, 1, 1.5], [[0, 47], [1, 47], [1.5, 47], [2, 55], [2.5, 60], [3, 55], [3.25, 60], [3.5, 55], [3.75, 60]]), bassT(0.5, [[0, 1], [1, 0.5, 0.7], [1.5, 0.5, 0.7], [2, 2, 0.9]], 0), padT('choir', 0.3, 12)] },
      B: { chords: ['Gm', 'Cm', 'D', 'D', 'Eb', 'Cm', 'D', 'D'], v: 1.05, tracks: [run('dulcimer', 0.54, Array.from({ length: 16 }, (_, k) => [3, 2, 1, 2][k % 4]), 0.25, 0.35, 12, 4), strum('oud', 0.61, [0, 0.75, 1.5, 2.5, 3], 0.5, 12), hand(0.71, [[0, 47], [0.5, 60], [1, 47], [1.5, 47], [2, 55], [2.5, 60], [3, 55], [3.5, 60]], [0, 1, 1.5]), { k: 'drum', v: 0.49, p: [[0, 1, 'big'], [1, 0.7, 'big'], [2, 0.6, 'mid']] }, padT('choir', 0.44, 12), padT('strings', 0.24, 12), bassT(0.5, [[0, 4]])] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  bamul: (() => {
    const chords = { Gm: 'G|G1 D2 G2 Bb2 D3', F: 'F|F1 C2 F2 A2 C3', C: 'C|C2 G2 C3 E3 G3', Dm: 'D|D2 A2 D3 F3 A3', Bb: 'Bb|Bb1 F2 Bb2 D3 F3' };
    const G = ['Gm', 'F', 'Gm', 'C', 'Gm', 'Bb', 'F', 'Gm'];
    const drip = { k: 'arp', ins: 'kalimba', v: 0.26, p: [[0.5, 1, 4, 0.8], [1.75, 1, 3, 0.5], [2.5, 1, 5, 0.6], [3.5, 1, 4, 0.4]] };
    const rawap = run('rawap', 0.3, [0, 2, 1, 2], 1, 0.8, -12, 2);
    const field = { meter: 4, bpm: 76, tonic: 55, mode: 'dorian', gain: 2.16, chords, sections: {
      A: { chords: G, tracks: [rawap, drip, bassT(0.42, [[0, 4]]), hand(0.4, [[0, 47], [2, 55], [3.5, 60]])] },
      B: { chords: ['Bb', 'F', 'C', 'Gm', 'Bb', 'F', 'Dm', 'Gm'], tracks: [run('rawap', 0.3, [0, 1, 2, 1, 0, 2, 1, 2], 0.5, 0.5, -12, 2), drip, padT('fiddle', 0.12), bassT(0.42, [[0, 2], [2, 2, 0.7]]), hand(0.45, [[0, 47], [1.5, 60], [2, 55], [3.5, 60]])] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 4, bpm: 116, tonic: 55, mode: 'dorian', gain: 1.3, chords, sections: {
      A: { chords: G, tracks: [run('rawap', 0.44, [0, 1, 2, 1, 0, 2, 1, 2], 0.5, 0.45, 12, 2), drip, hand(0.4, [[0, 47], [0.5, 60], [0.75, 60], [1.5, 55], [2, 47], [2.75, 60], [3, 55], [3.5, 60]], [0, 2]), bassT(0.5, [[0, 1.5], [1.5, 0.5, 0.6], [2, 2, 0.85]], 0), padT('choir', 0.28, 12)] },
      B: { chords: ['Bb', 'F', 'C', 'Gm', 'Bb', 'F', 'Dm', 'Gm'], v: 1.05, tracks: [run('rawap', 0.44, Array.from({ length: 16 }, (_, k) => [0, 1, 2, 1][k % 4]), 0.25, 0.3, 12, 4), strum('fiddle', 0.26, [0, 1.5, 3], 0.9, 12), hand(0.45, [[0, 47], [0.5, 60], [0.75, 60], [1, 55], [1.5, 55], [2, 47], [2.5, 60], [2.75, 60], [3, 55], [3.5, 60]], [0, 2]), { k: 'drum', v: 0.3, p: [[0, 1, 'big'], [2, 0.6, 'mid']] }, padT('choir', 0.4, 12), bassT(0.5, [[0, 4]])] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  neoul: (() => {
    const chords = { F: 'F|F3 C4 F4 A4 C5', Bb: 'Bb|Bb2 F3 Bb3 D4 F4', C: 'C|C3 G3 C4 E4 G4', Dm: 'D|D3 A3 D4 F4 A4', Gm: 'G|G2 D3 G3 Bb3 D4' };
    const G = ['F', 'Bb', 'F', 'C', 'Dm', 'Bb', 'Gm', 'C'];
    const field = { meter: 3, bpm: 92, tonic: 65, mode: 'major', gain: 1.32, chords, sections: {
      A: { chords: G, tracks: [run('harp', 0.28, [0, 1, 2, 3, 2, 1], 0.5, 0.8, 0, 2), { k: 'arp', ins: 'oud', o: 0, v: 0.26, p: [[1, 0.8, 1], [1, 0.8, 2], [2, 0.8, 1], [2, 0.8, 2]] }, bassT(0.4, [[0, 1.5], [1.5, 1.5, 0.6, 7]]), hand(0.38, [[0, 47], [1, 60], [2, 60]])] },
      B: { chords: ['Bb', 'C', 'F', 'Dm', 'Bb', 'C', 'Gm', 'C'], tracks: [run('harp', 0.28, [3, 2, 1, 2, 1, 0], 0.5, 0.8, 0, 2), run('marimba', 0.2, [1, 2, 3], 1, 0.8, 0, 3), padT('strings', 0.18, 0), bassT(0.4, [[0, 3]]), hand(0.4, [[0, 47], [1.5, 60], [2, 55]])] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 6, bpm: 300, tonic: 65, mode: 'major', gain: 0.54, chords, sections: {
      A: { chords: G, tracks: [run('harp', 0.39, [0, 1, 2, 3, 2, 1], 1, 0.8, 0, 3), strum('oud', 0.39, [1, 2, 4, 5], 0.7, 0), hand(0.6, [[0, 47], [2, 60], [3, 55], [4.5, 60], [5, 60]], [0, 3], [[0, 47], [1, 60], [2, 60], [3, 47], [4, 55], [4.5, 55], [5, 60], [5.5, 60]]), bassT(0.5, [[0, 1.5, 1], [3, 1.5, 0.8, 7]], 0), padT('choir', 0.28, 0)] },
      B: { chords: ['Bb', 'C', 'F', 'Dm', 'Bb', 'C', 'Gm', 'C'], v: 1.05, tracks: [run('marimba', 0.39, [0, 1, 2, 3, 2, 1], 1, 0.7, 0, 3), strum('oud', 0.42, [0, 1, 2, 3, 4, 5], 0.6, 0), hand(0.68, [[0, 47], [1, 60], [2, 55], [3, 47], [4, 60], [5, 55]], [0, 3]), { k: 'drum', v: 0.45, p: [[0, 1, 'big'], [3, 0.7, 'big']] }, padT('choir', 0.4, 0), padT('strings', 0.22, 0), bassT(0.5, [[0, 6]])] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
  haeoreum: (() => {
    const chords = { A: 'A|A1 E2 A2 C#3 E3', G: 'G|G1 D2 G2 B2 D3', D: 'D|D2 A2 D3 F#3 A3', Em: 'E|E2 B2 E3 G3 B3', 'F#m': 'F#|F#1 C#2 F#2 A2 C#3' };
    const G = ['A', 'G', 'A', 'D', 'A', 'Em', 'G', 'A'];
    const ching = { k: 'top', ins: 'tinkle', o: 12, v: 0.18, p: [[1, 0.5], [3, 0.5]] };
    const field = { meter: 4, bpm: 84, tonic: 57, mode: 'mixo', gain: 1.95, chords, sections: {
      A: { chords: G, tracks: [run('xylophone', 0.22, [0, 1, 2, 3, 2, 1, 2, 3], 0.5, 0.4, -12, 2), { k: 'arp', ins: 'dulcimer', o: -12, v: 0.22, p: [[0, 1.5, 0], [0, 1.5, 2], [2, 1.5, 1], [2, 1.5, 3]] }, ching, bassT(0.4, [[0, 4]]), hand(0.38, [[0, 47], [2, 55]])] },
      B: { chords: ['D', 'A', 'G', 'A', 'D', 'F#m', 'G', 'A'], tracks: [run('xylophone', 0.22, [3, 2, 1, 2, 3, 4, 3, 2], 0.5, 0.4, -12, 2), run('dulcimer', 0.2, Array.from({ length: 8 }, (_, k) => k % 2 ? 2 : 1), 0.5, 0.45, -12, 2), ching, padT('strings', 0.18), bassT(0.4, [[0, 2], [2, 2, 0.7]])] },
    }, form: ['A', 'B'], loop: 'A' };
    const battle = { meter: 4, bpm: 132, tonic: 57, mode: 'mixo', gain: 1.09, chords, sections: {
      A: { chords: G, tracks: [run('xylophone', 0.39, Array.from({ length: 16 }, (_, k) => [0, 1, 2, 3, 2, 1, 2, 3][k % 8]), 0.25, 0.28, 12, 4), ching, hand(0.4, [[0, 47], [0.5, 60], [1, 55], [1.5, 60], [2, 47], [2.5, 60], [3, 55], [3.5, 60], [3.75, 60]], [0, 2]), bassT(0.5, [[0, 1], [1, 0.5, 0.6], [1.5, 1, 0.8], [2.5, 1.5, 0.9]], 0), padT('choir', 0.28, 12)] },
      B: { chords: ['D', 'A', 'G', 'A', 'D', 'F#m', 'G', 'A'], v: 1.05, tracks: [run('xylophone', 0.39, Array.from({ length: 16 }, (_, k) => [3, 2, 1, 2][k % 4] + (k >= 8 ? 1 : 0)), 0.25, 0.28, 12, 4), strum('dulcimer', 0.39, [0, 0.75, 1.5, 2.5, 3], 0.5, 12), { ...ching, p: [[0, 0.5], [1, 0.5], [2, 0.5], [3, 0.5]] }, hand(0.45, [[0, 47], [0.5, 60], [0.75, 60], [1, 55], [1.5, 60], [2, 47], [2.5, 60], [2.75, 60], [3, 55], [3.5, 60]], [0, 2]), { k: 'drum', v: 0.3, p: [[0, 1, 'big'], [2, 0.6, 'mid']] }, padT('choir', 0.4, 12), bassT(0.5, [[0, 4]])] },
    }, form: ['A', 'B'], loop: 'A' };
    return { field, battle };
  })(),
};
const scoreIns = sc => [...new Set(Object.values(sc.sections).flatMap(x => [x.lead, ...(x.dbl || []).map(d => d[0]), ...(x.harm || []).map(h => h.ins), ...(x.tracks || []).flatMap(tr => tr.k === 'gtr' ? ['eguitar', 'eguitarR', 'ebass'] : tr.k === 'drum' ? ['taiko'] : tr.k === 'kit' ? ['taiko', 'tom'] : tr.k === 'jingle' ? ['sleigh'] : [tr.ins])]).filter(k => k && INS[k]))];
function fightOf(key) {
  if (SCORES[key]) { const sc = SCORES[key]; return { ...PROFILES.capital, battle: true, score: sc, meter: sc.meter, bpm: sc.bpm, tonic: sc.tonic, mode: sc.mode, gain: sc.gain || 1, form: [], drum: null }; }
  const f = FIGHT[key] || FIGHT['raid:main'];
  return { ...PROFILES.capital, battle: true, meter: 4, drumIn: null, soft: 0, lit: null, snap: null, bassIns: 'ebass', ...f, gain: f.gain || 1, acc: null, accIns: null };
}
function noiseHit(t, v, type, f, dec, q = 0.7, send = 0.12) {
  if (!noiseBuf || v <= 0) return;
  const n = ctx.createBufferSource(), fl = ctx.createBiquadFilter(), g = ctx.createGain();
  n.buffer = noiseBuf; fl.type = type; fl.frequency.value = f; fl.Q.value = q;
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(Math.max(0.0002, v * gmul), t + 0.002); g.gain.exponentialRampToValueAtTime(0.0001, t + dec);
  n.connect(fl); fl.connect(g); toBgm(g, send); n.start(t, Math.random() * 1.5); n.stop(t + dec + 0.05);
}
function toneHit(t, v, f0, f1, dec, type = 'sine', send = 0.05) {
  const o = ctx.createOscillator(), g = ctx.createGain(); o.type = type;
  o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + Math.min(dec, 0.1));
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(Math.max(0.0002, v * gmul), t + 0.003); g.gain.exponentialRampToValueAtTime(0.0001, t + dec);
  o.connect(g); toBgm(g, send); o.start(t); o.stop(t + dec + 0.05);
}
const rKick = (t, v) => { toneHit(t, 0.95 * v, 150, 44, 0.34); noiseHit(t, 0.18 * v, 'highpass', 3000, 0.012, 0.7, 0); };
const rSnare = (t, v) => { noiseHit(t, 0.42 * v, 'bandpass', 1900, 0.19, 0.6, 0.18); toneHit(t, 0.3 * v, 220, 175, 0.09, 'triangle', 0.1); };
const rHat = (t, v, open) => noiseHit(t, 0.07 * v, 'highpass', 8200, open ? 0.24 : 0.035, 0.7, 0.04);
const rCrash = (t, v) => { noiseHit(t, 0.2 * v, 'highpass', 5200, 1.7, 0.5, 0.25); noiseHit(t, 0.1 * v, 'bandpass', 9500, 1.2, 0.5, 0.2); };
const oSnare = (t, v) => { noiseHit(t, 0.38 * v, 'bandpass', 1500, 0.32, 0.5, 0.45); toneHit(t, 0.18 * v, 190, 150, 0.14, 'triangle', 0.3); };
function swell(t, len, v) {
  if (!noiseBuf) return;
  const n = ctx.createBufferSource(), fl = ctx.createBiquadFilter(), g = ctx.createGain();
  n.buffer = noiseBuf; fl.type = 'highpass'; fl.frequency.setValueAtTime(2500, t); fl.frequency.linearRampToValueAtTime(7000, t + len);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(Math.max(0.0002, 0.16 * v * gmul), t + len); g.gain.exponentialRampToValueAtTime(0.0001, t + len + 0.05);
  n.connect(fl); fl.connect(g); toBgm(g, 0.3); n.start(t, Math.random()); n.stop(t + len + 0.1);
}
const rTom = (t, v, f) => toneHit(t, 0.6 * v, f, f * 0.62, 0.26, 'sine', 0.12);
function playRock(p, S, bar, t, beat) {
  const R = p.rock, sec = bar.sec, mb = p.meter, inten = Math.min(1.1, bar.inten * 1.05);
  const human = () => (Math.random() - 0.5) * 0.012;
  const rk = bar.last && sec === 'drop' && R.riff.drop ? 'rise' : sec in R.riff ? R.riff[sec] : R.riff.A, riff = rk ? RIFF[rk] || RIFF.drive8 : [];
  const r0 = S.midi(bar.chord, p.tonic);
  const g0 = p.tonic - 12; let base = r0; while (base > g0 + 5) base -= 12; while (base < g0 - 6) base += 12;
  const at = d => base + (S.midi(bar.chord + d, p.tonic) - r0);
  riff.filter(([pos]) => pos < mb).forEach(([pos, len, d, k]) => {
    const m = at(d), when = t + pos * beat, dur = len * beat;
    const mute = k === 'm' || k === 'a', v = (k === 'a' ? 0.95 : k === 'm' ? 0.72 : k === 't' ? 0.6 : 0.85) * inten * (R.gtr ?? 1);
    const o = mute ? { lp: 1500 } : {};
    const d2 = mute ? dur * 0.55 : dur * 0.96;
    if (k === 't' || k === 's') {
      playNote('eguitar', m + 12, when + human(), d2, v);
      if (k === 's' || pos % 0.5 === 0) playNote('eguitarR', m + 12, when + 0.008 + human(), d2, v * 0.9);
    } else {
      [m, m + 7].concat(k === 'o' ? [m + 12] : []).forEach((n, i) => {
        playNote('eguitar', n, when + human(), d2, v * (i ? 0.8 : 1), o);
        if (!mute || pos % 0.5 === 0) playNote('eguitarR', n, when + 0.01 + human(), d2, v * (i ? 0.75 : 0.95), o);
      });
    }
    if (pos % 0.5 === 0 || k === 'o') playNote('ebass', (k === 't' || k === 's' ? base : m) - 12, when, (k === 'o' ? dur * 0.9 : Math.min(dur, beat * 0.5) * 0.8), 0.75 * inten);
  });
  if (!riff.length) { playNote('cello', base - 12, t, mb * beat, 0.6 * inten, { swell: true }); playNote('cello', base, t, mb * beat, 0.35 * inten, { swell: true }); }
  const kk = R.kit[sec] || R.kit.A;
  if (typeof kk === 'string' && kk.startsWith('taiko:')) {
    const set = DRUM[kk.slice(6)] || DRUM.r_epic, hits = (bar.last ? set.fill : barNo % 2 ? set.alt : set.main).filter(([pos]) => pos < mb);
    hits.forEach(([pos, v, k]) => playDrum(t + pos * beat + human(), v * (0.75 + 0.3 * inten), k, null));
    const sn = (R.snare || {})[sec]; if (sn) sn.filter(x => x < mb).forEach(x => oSnare(t + x * beat, 0.8 * inten));
    if (bar.pi === 0 && !(bar.pj > 0) && R.crash !== false && sec !== 'C') rCrash(t, 0.55);
    if (bar.last && R.swell !== false) swell(t + (mb - 1.5) * beat, 1.5 * beat, 0.5);
    return;
  }
  const kit = RKIT[bar.last ? 'build' : kk] || RKIT.rock, dv = 0.65 + 0.35 * inten;
  kit.k.filter(x => x < mb).forEach(x => rKick(t + x * beat + human() * 0.4, (kit.kv || 0.9) * dv * (x % 1 ? 0.85 : 1)));
  kit.s.filter(x => x < mb).forEach((x, i, a) => rSnare(t + x * beat + human() * 0.4, (kit.sv || 1) * dv * (bar.last && a.length > 2 ? 0.55 + 0.45 * i / a.length : 1)));
  for (let x = 0; x < mb - 1e-6; x += kit.h) rHat(t + x * beat, dv * (x % 1 ? 0.7 : 1), kit.h >= 1 && x % 2 === 1);
  if (bar.last) [[3, 196], [3.25, 165], [3.5, 131], [3.75, 98]].forEach(([x, f]) => rTom(t + x * beat, dv * 0.8, f));
  if (bar.pi === 0 && !(bar.pj > 0)) rCrash(t, dv);
}
export const FIGHT_KEYS = Object.keys(FIGHT);
const bshape = p => !!(p.battle || p.bshape);
function battleOf(p) {
  const b = p.bt || {};
  return { ...p, battle: true, meter: 4, rhy: 'battle', acc: 'battle', bass: 'battle', drumIn: null, pad: 'light', accIns: null, counter: p.counter, ...b,
    bpm: Math.min(140, b.bpm || Math.max(Math.round(p.bpm * 1.4), 100)), form: b.form || [F('A', 'lead', 0.85), F('B', 'lead2', 0.95)] };
}
function profile(battle = inBattle()) {
  if (scene.fight && FIGHT[scene.fight]) return fightOf(scene.fight);
  const fs = !battle && !scene.fight && SCORES[scene.fest];
  if (fs) return { ...PROFILES.capital, battle: false, score: fs, meter: fs.meter, bpm: fs.bpm, tonic: fs.tonic, mode: fs.mode, gain: fs.gain || 1, form: [], drum: null, safe: true };
  const rs = REGION_SCORES[scene.territory];
  if (rs) { const sc = battle ? rs.battle : rs.field; return { ...PROFILES[scene.territory], battle, score: sc, meter: sc.meter, bpm: sc.bpm * (scene.safe && !battle ? 0.94 : 1) * (env.phase === 'night' ? 0.96 : 1), tonic: sc.tonic, mode: sc.mode, gain: sc.gain || 1, form: [], drum: null, safe: scene.safe && !battle }; }
  let p = { ...(PROFILES[scene.territory] || PROFILES.capital) };
  if (p.lit && !scene.wn && !scene.safe && (!p.litWhen || scene.flow === p.litWhen)) p = { ...p, ...p.lit, isLit: true };
  if (p.litWhen && scene.flow === 's1' && !battle && !scene.safe) p.bpm *= 0.92;
  if (battle) p = battleOf(p);
  if (scene.safe && !battle && p.mix) p = { ...p, ...p.mix };
  if (scene.safe && !battle) { p.bpm *= 0.94; p.drum = null; p.safe = true; }
  if (env.phase === 'night') p.bpm *= 0.96;
  return p;
}
const insOf = p => p.score ? scoreIns(p.score) : [...new Set([...(p.rock ? ['eguitar', 'eguitarR', 'ebass', 'cello', ...(Object.values(p.rock.kit).some(k => String(k).startsWith('taiko:')) ? ['taiko'] : [])] : []), p.lead, p.lead2, p.counter, p.arp, p.accIns, p.acc2 ? p.acc2Ins : null, p.bassIns || 'cello', p.pad === 'none' ? null : p.padIns || 'strings', p.bell > 0 ? p.bellIns || 'bell' : null, ...kitIns(p), p.gong?.[0],
  ...p.form.flatMap(f => [f.ins && INS[f.ins] ? f.ins : null, f.echo, f.duet, f.trem ? p.tremIns || 'koto' : null])].filter(k => k && INS[k]))];

function seeded(str) { let h = 2166136261; for (const ch of str) h = Math.imul(h ^ ch.charCodeAt(0), 16777619); return () => { h = Math.imul(h ^ (h >>> 15), 2246822507) ^ Math.imul(h ^ (h >>> 13), 3266489909); h >>>= 0; return h / 4294967296; }; }

function makeSong(p, key, loop) {
  const M = snapMode(MODES[p.mode], SNAP[p.snap]), prog0 = PROG[p.prog || (p.mode === 'major' ? 'major' : 'minor')];
  const prog = p.mode === 'phryg' ? Object.fromEntries(Object.entries(prog0).map(([k, v]) => [k, v.map(c => c.map(x => (x === 4 ? 1 : x)))])) : prog0;
  const theme = seeded(key), vary = seeded(`${key}:${loop}`);
  const pick = (r, a) => a[Math.floor(r() * a.length)];
  const mod7 = d => ((d % 7) + 7) % 7;
  const midi = (d, base = p.tonic) => base + 12 * Math.floor(d / 7) + M[mod7(d)];
  const chordTones = c => [mod7(c), mod7(c + 2), mod7(c + 4)];
  const LO = 2, HI = 13, RS = RHY[p.rhy] || RHY.calm, beats = p.meter;
  const phrase = (r, chords, o = {}) => {
    const R = k => pick(r, RS[k]);
    const rh = o.rhythm || [R('move'), R('mid'), R('move'), R('end')];
    const slots = []; rh.forEach((bar, bi) => { let pos = 0; bar.forEach(x => { if (typeof x === 'string') { pos += Number(x.slice(1)); return; } slots.push({ bi, pos, len: x }); pos += x; }); });
    const N = slots.length, start = o.start ?? pick(r, [5, 6, 7, 7, 8, 9]), peak = o.peak ?? (2 + Math.floor(r() * 3));
    let cur = start;
    const bars = [[], [], [], []];
    slots.forEach((s, i) => {
      const target = start + Math.round(peak * Math.sin(Math.PI * Math.min(1, i / Math.max(1, N - 1)) * 0.95));
      if (i > 0) {
        const dir = Math.sign(target - cur) || (r() < 0.5 ? 1 : -1), x = r();
        const size = x < 0.1 ? 0 : x < 0.55 ? 1 : x < 0.8 ? 2 : x < 0.93 ? 3 + Math.floor(r() * 2) : 5;
        cur += (r() < 0.82 ? dir : -dir) * size;
      }
      const chord = chords[s.bi];
      const strong = s.pos === 0 || (beats === 4 && s.pos === 2);
      if ((s.len >= 1 || (strong && r() < 0.7)) && !chordTones(chord).includes(mod7(cur))) {
        const up = target >= cur ? 1 : -1, c = [up, -up, 2 * up, -2 * up].map(x => cur + x).find(d => chordTones(chord).includes(mod7(d)));
        if (c != null) cur = c;
      }
      if (i === N - 1 && o.end != null) { const e = o.end; cur = [e - 7, e, e + 7].reduce((a, b) => Math.abs(b - cur) < Math.abs(a - cur) ? b : a); }
      cur = Math.max(LO, Math.min(HI, cur));
      const orn = s.len >= 1.5 && i < N - 1 ? (r() < 0.35 ? 'slide' : r() < 0.25 ? 'grace' : '') : '';
      bars[s.bi].push([s.pos, cur, s.len, orn]);
    });
    return { bars, rhythm: rh, chords };
  };
  const variant = (ph, r) => {
    const bars = ph.bars.map(b => b.map(n => [...n]));
    const flat = bars.flatMap((b, bi) => b.map((n, ni) => [bi, ni])).slice(0, -1);
    for (let k = 0; k < 2 && flat.length; k++) { const [bi, ni] = pick(r, flat); const n = bars[bi][ni]; if (n[2] < 1) n[1] = Math.max(LO, Math.min(HI, n[1] + (r() < 0.5 ? 1 : -1))); }
    const longs = flat.filter(([bi, ni]) => bars[bi][ni][2] >= 2);
    if (longs.length && r() < 0.6) { const [bi, ni] = pick(r, longs); const n = bars[bi][ni]; const nb = [n[0] + n[2] - 0.5, n[1] + (r() < 0.5 ? 1 : -1), 0.5, '']; n[2] -= 0.5; bars[bi].splice(ni + 1, 0, nb); }
    bars.forEach(b => b.forEach(n => { if (n[2] >= 1.5) n[3] = r() < 0.3 ? 'slide' : r() < 0.2 ? 'grace' : ''; }));
    return { ...ph, bars };
  };
  const period = (r, o = {}) => {
    const c1 = o.c1 || pick(r, prog.ante), c2 = o.c2 || pick(r, prog.cons);
    const a = phrase(r, c1, { start: o.start, end: o.end1 ?? pick(r, [4, 2, 1]), peak: o.peak });
    const b = phrase(r, c2, { start: o.start2 ?? a.bars[0][0]?.[1], end: o.end2 ?? 7, peak: o.peak, rhythm: [a.rhythm[0], pick(r, RS.mid), pick(r, RS.move), pick(r, RS.end)] });
    return [a, b];
  };

  const A = period(theme);
  const src = {
    A, A2: A.map(ph => variant(ph, vary)),
    B: bshape(p) ? period(vary, { start: 9, peak: 3 }) : period(vary, { c1: pick(vary, prog.bA), c2: pick(vary, prog.bC), start: 9 + Math.floor(vary() * 2), peak: 3, end1: 6, end2: 4 }),
    C: period(vary, { c1: pick(vary, prog.bA), start: 3, peak: 2, end1: 4 }),
    A3: [A[0], variant(A[1], vary)],
  };
  const bars = [];
  let loopStart = 0, seenMain = false;
  p.form.forEach(f => {
    if (f.n) {
      for (let i = 0; i < f.n; i++) bars.push({ pi: i, last: i === f.n - 1, sec: f.s, chord: f.s === 'bridge' && i === f.n - 1 ? (p.mode === 'major' ? 4 : 6) : A[0].chords[f.s === 'bridge' ? 3 : i % 4], mel: [], inten: f.v + i * 0.04, hint: f.s === 'intro' && i === f.n - 1 ? A[0].bars[0] : null });
      if (!seenMain) loopStart = bars.length;
      return;
    }
    seenMain = true;
    const lead = p[f.ins] || f.ins;
    src[f.s].forEach((ph, pj) => ph.bars.forEach((b, i) => bars.push({ sec: f.s, chord: ph.chords[i], mel: b, lead, oct: f.oct || 0, inten: f.v, echo: f.echo, duet: f.duet, trem: f.trem, last: i === 3, pi: i, pj })));
  });
  if (loopStart === bars.length) loopStart = 0;
  return { bars, loopStart: bshape(p) ? 0 : loopStart, midi, mod7, chordTones };
}

const DYN = [0.84, 0.95, 1.08, 0.86];
const LEAD_GAIN = { strings: 1.9, cello: 1.05, piano: 1.1 };
function playBar(p, S, bar, t, beat) {
  const { midi, mod7, chordTones } = S, mb = p.meter;
  soft = p.soft || 0; gmul = p.gain || 1;
  const dyn = (DYN[bar.pi ?? 0] ?? 1) * (bar.pj ? 1.04 : 1);
  const inten = bar.inten * (p.safe ? 0.85 : 1) * dyn;
  const human = () => (Math.random() - 0.5) * 0.02, hv = v => v * (0.9 + Math.random() * 0.2);
  const root = bar.chord, tones = chordTones(root), tri = [root, root + 2, root + 4];
  const lead7 = p.mode === 'minor' && mod7(root) === 4;
  const hm = (d, base) => midi(d, base) + (lead7 && mod7(d) === 6 ? 1 : 0);
  const near = d => [d, d - 1, d + 1, d - 2, d + 2].find(x => tones.includes(mod7(x))) ?? d;
  const melEnd = bar.mel.length ? bar.mel[bar.mel.length - 1] : null;
  const oct = bar.oct || 0, lg = LEAD_GAIN[bar.lead] || 1;
  const sus = INS[bar.lead]?.sus;
  bar.mel.forEach(([pos, d, len, orn], i) => {
    const m = hm(d + oct), prev = bar.mel[i - 1], at = t + pos * beat + human();
    const acc = pos === 0 ? 1.08 : pos % 1 ? 0.88 : 1;
    playNote(bar.lead, m, at, len * beat * 0.98, hv((0.95 * inten + 0.05) * acc * lg),
      { slide: orn === 'slide' ? (['fiddle', 'sitar', 'shanai'].includes(bar.lead) ? 2 : 1) : (bar.lead === 'fiddle' && prev && Math.abs(prev[1] - d) === 1 && Math.random() < 0.3 ? 1 : 0), grace: orn === 'grace' ? 2 : 0,
        att: bar.lead === 'strings' ? 0.12 : undefined, expr: sus && len * beat > 0.45, vib: sus && len * beat > 0.9 && bar.lead !== 'strings' });
    if (bar.duet && bar.duet !== bar.lead && len >= 0.5) {
      const dd = [2, 3, 4, 5].map(x => d - x).find(x => tones.includes(mod7(x)));
      if (dd != null) playNote(bar.duet, hm(dd + oct + (bar.duet === 'strings' && oct === 0 ? -7 : 0)), at + 0.012, len * beat * 0.98, hv(0.5 * inten * (LEAD_GAIN[bar.duet] || 1)), { expr: true, att: bar.duet === 'strings' ? 0.15 : undefined });
    }
    if (bar.echo && pos + 1 < mb && tones.includes(mod7(d))) playNote(bar.echo, hm(d - 7), t + (pos + 1) * beat + human(), Math.min(len, 1.5) * beat, hv(0.36 * inten), { expr: true });
  });
  const answer = !bar.echo && !bshape(p) && melEnd && melEnd[2] >= 1.5 && melEnd[0] <= mb - 1.5 && (bar.sec !== 'A' || (bar.last && Math.random() < 0.5));
  if (answer) {
    const src = (S.bars.find(b => b.sec === 'A')?.mel || []).slice(0, 3);
    let at = melEnd[0] + 0.5;
    src.forEach(([, d], i) => { if (at < mb) { const dn = i === src.length - 1 ? near(d) : d; playNote(p.counter, hm(dn - 7), t + at * beat + human(), (i === src.length - 1 ? 1.5 : 0.5) * beat, hv(0.48 * inten), { expr: true }); at += i === src.length - 1 ? 1.5 : 0.5; } });
  }
  if (bar.hint) bar.hint.forEach(([pos, d, len]) => playNote(p.counter, hm(near(d) - 7), t + pos * beat, len * beat, 0.4, { expr: true }));
  const accIns = p.accIns || p.arp, accBase = d => hm(d + (p.accOct ?? (accIns === 'strings' ? -14 : -7)), p.tonic);
  const pat = p.rock ? [] : (ACC[p.acc] || ACC.calm).filter(([pos]) => pos < mb);
  const accVol = (answer ? 0.5 : 1) * (['intro', 'bridge', 'drop'].includes(bar.sec) ? 0.55 : 0.4) * inten * (accIns === 'strings' ? 0.9 : 1);
  const accLen = p.acc === 'drone' ? 3 : p.acc === 'raindrop' ? 1.5 : p.acc === 'sitar' ? 0.8 : p.acc === 'wave3' ? 0.55 : p.acc === 'anvil' || p.acc === 'kotekan' ? 0.32 : p.acc === 'tango' ? 1.3 : p.acc === 'tango8' ? 0.7 : p.acc === 'sparse' || p.acc === 'eerie' || p.acc === 'slow3' ? 2 : p.acc === 'fast' ? 0.3 : p.acc === 'ostinato' || p.acc === 'battle' || p.acc === 'flowing' || p.acc === 'shimmer' || p.acc === 'dance3' ? 0.6 : 1;
  pat.forEach(([pos, step, v], i) => playNote(accIns, accBase(root + step), t + pos * beat + human(), (p.accLen ?? accLen) * beat, hv(accVol * v * (1 - 0.15 * (i / Math.max(1, pat.length - 1))))));
  if (p.acc2 && p.acc2Ins) (ACC[p.acc2] || []).filter(([pos]) => pos < mb).forEach(([pos, step, v]) => playNote(p.acc2Ins, hm(root + step + (p.acc2Oct ?? -7), p.tonic), t + pos * beat + human(), (p.acc2Len ?? 0.4) * beat, hv(accVol * v * (p.acc2Vol ?? 1))));
  if (bar.trem) { const n = mb * 4; for (let k = 0; k < n; k++) playNote(p.tremIns || 'koto', hm(tri[k % 3]), t + k * beat / 4, beat / 2, hv((k % 4 ? 0.16 : 0.28) * inten * (0.7 + 0.5 * Math.sin(Math.PI * k / n)))); }
  const bI = p.bassIns || 'cello', bO = p.bassOct ?? (p.tonic < 53 ? -7 : -14), bass = midi(root + bO, p.tonic), five = midi(root + 4 + bO, p.tonic), bv = 0.75 * inten + 0.05;
  if (!p.rock && (bar.sec !== 'intro' || p.bass === 'pedal' || p.bass === 'long' || p.bass === 'tango')) {
    switch (p.bass) {
      case 'battle': [[0, 1], [1.5, .7], [2, .9], [3, .7]].forEach(([pos, v]) => playNote(bI, bass, t + pos * beat, 0.45 * beat, hv(0.6 * v))); break;
      case 'drive': for (let k = 0; k < mb * 2; k++) playNote(bI, k === 4 ? five : bass, t + k * beat / 2, 0.42 * beat, hv((k % 2 ? 0.42 : 0.68) * (0.6 + inten * 0.5))); break;
      case 'march': [[0, bass, 1], [1.5, bass, .6], [2, five, .85], [3, bass, .6]].forEach(([pos, m, v]) => playNote(bI, m, t + pos * beat, 0.8 * beat, hv(v * bv))); break;
      case 'tango': [[0, bass, 1], [1.5, five, .72], [3, bass, .85]].forEach(([pos, m, v]) => playNote(bI, m, t + pos * beat, (pos === 3 ? 0.9 : 1.4) * beat, hv(v * bv), { expr: true })); if (!bar.last && p.battle) playNote(bI, bass - 1, t + 3.5 * beat, 0.45 * beat, hv(0.5 * bv)); break;
      case 'waltz': playNote(bI, bass, t, 0.9 * beat, hv(bv)); break;
      case 'tanpura': { const lo = midi(bO, p.tonic), sa = midi(bO + 7, p.tonic), pa = midi(bO + 4, p.tonic); [[0, pa, .7], [1, sa, .55], [2, sa, .55], [3, lo, .85]].filter(([pos]) => pos < mb).forEach(([pos, m, v]) => playNote(bI, m, t + pos * beat, 1.6 * beat, hv(v * bv))); break; }
      case 'gongan': playNote(bI, bass, t, mb * beat, hv(bv)); if (mb === 4) playNote(bI, five, t + 2 * beat, 2 * beat, hv(0.6 * bv)); break;
      case 'pedal': playNote(bI, midi(-14, p.tonic), t, mb * beat, hv(0.6 * inten + 0.1), { swell: true }); break;
      case 'half': playNote(bI, bass, t, 2 * beat, hv(bv), { expr: true }); playNote(bI, five, t + 2 * beat, (mb - 2) * beat, hv(0.85 * bv), { expr: true }); break;
      default: playNote(bI, bass, t, mb * beat, hv(bv), { swell: true });
    }
  }
  const padOn = p.pad === 'none' ? false : p.pad === 'sustain' || p.pad === 'open' || bshape(p) ? true
    : p.pad === 'light' ? bar.sec === 'B' || bar.sec === 'C'
    : ['A2', 'B', 'C'].includes(bar.sec) || (bar.sec === 'A3' && !bar.last);
  if (padOn && bar.sec !== 'drop' && !(bar.lead === 'strings' && bar.mel.length)) {
    const pv = (bar.sec === 'B' ? 0.6 : p.pad === 'sustain' ? 0.32 : 0.44) * inten;
    const notes = p.pad === 'open' ? [root, root + 4, root + 7] : tri;
    notes.forEach(d => playNote(p.padIns || 'strings', hm(d + (p.padOct ?? -7), p.tonic), t + 0.05, mb * beat, hv(pv * (p.padVol ?? 1)), { swell: true }));
  }
  if (p.bell > 0 && (bar.mel.length || bar.sec === 'intro') && Math.random() < p.bell * (bar.sec === 'B' ? 1.4 : 0.6) && (bar.sec === 'intro' || barNo % (bshape(p) ? 2 : 4) === 0)) playNote(p.bellIns || 'bell', hm(root + (p.bellOct ?? 7), p.tonic), t + (bshape(p) ? 0 : Math.min(2, mb - 1) * beat), 2 * beat, 0.55);
  if (p.gong && bar.pi === 0 && (bar.pj ?? 0) === 0 && bar.sec !== 'bridge') playNote(p.gong[0], midi(p.gong[1] ?? -14, p.tonic), t, mb * beat, hv((p.gong[2] ?? 0.7) * (0.6 + 0.4 * inten)));
  if (p.drum && (!p.drumIn || p.drumIn.includes(bar.sec) || bar.sec === 'drop')) {
    const set = DRUM[p.drum]; if (set) {
      const hits = (bar.last ? set.fill : barNo % 2 ? set.alt : set.main).filter(([pos]) => pos < mb);
      const dv = (bshape(p) ? 0.95 : 0.6 + 0.35 * inten) * (p.drumVol ?? 1);
      if (p.drum !== 'pulse' || barNo % 2 === 0 || bar.last) hits.forEach(([pos, v, k]) => playDrum(t + pos * beat + human() * 0.5, hv(v * dv), k, p.kit));
    }
  }
  if (p.rock) playRock(p, S, bar, t, beat);
}

function phrase() {
  if (!playing || !ctx || away) return;
  if (held) { phraseTimer = setTimeout(phrase, 1000); return; }
  const p = profile(), need = insOf(p), key = scene.fight && FIGHT[scene.fight] ? `fight:${scene.fight}` : p.score && scene.fest && SCORES[scene.fest] === p.score ? `fest:${scene.fest}` : `${scene.territory || 'capital'}:${p.mode}:${p.battle ? 'battle' : 'field'}${p.mix && p.safe ? ':mix' : ''}`;
  if (need.some(k => !buffers[k])) { need.forEach(loadIns); phraseTimer = setTimeout(phrase, 400); return; }
  if (key !== songKey || !song || !!p.isLit !== songLit) { song = p.score ? buildScore(p.score) : makeSong(p, key, 0); songKey = key; songLit = !!p.isLit; barNo = 0; loopNo = 0; }
  if (barNo >= song.bars.length) { loopNo++; if (!p.score) song = makeSong(p, key, loopNo); barNo = song.loopStart; }
  const beat = 60 / p.bpm, barDur = p.meter * beat;
  if (nextAt < now() + 0.05) nextAt = now() + 0.15;
  const t = nextAt;
  if (p.score) playScoreBar(p, song, song.bars[barNo], t, beat); else playBar(p, song, song.bars[barNo], t, beat);
  barNo++; nextAt = t + barDur;
  phraseTimer = setTimeout(phrase, Math.max(50, (nextAt - now() - 0.35) * 1000));
}
function updateDrone() {
  if (!ctx) return;
  const key = `${scene.territory}:${inBattle()}:${scene.fight || ''}`;
  if (droneKey === key) return;
  droneKey = key;
  if (!playing) return;
  const fk = scene.fight; scene.fight = null;
  const both = [...new Set([...insOf(profile(false)), ...insOf(profile(true)), ...(fk && FIGHT[fk] ? insOf(fightOf(fk)) : [])])];
  scene.fight = fk;
  keepOnly(both); both.forEach(loadIns);
}
function startMusic() { if (playing || !ensureCtx()) return; playing = true; ctx.resume?.(); droneKey = ''; updateDrone(); nextAt = 0; phraseTimer = setTimeout(phrase, 300); }
function stopMusic() { playing = false; clearTimeout(phraseTimer); droneKey = ''; }

const layers = {};
function loopLayer(name, build) {
  if (layers[name]) return layers[name];
  const g = ctx.createGain(); g.gain.value = 0.0001; g.connect(ambBus);
  layers[name] = { g, nodes: build(g) };
  return layers[name];
}
function setLayer(name, level, build) {
  if (!ctx) return;
  if (level <= 0 && !layers[name]) return;
  const L = loopLayer(name, build);
  L.g.gain.setTargetAtTime(Math.max(0.0001, level), now(), 1.5);
}
const UNDER = new Set(['underworld', 'abyss', 'gwiheo', 'goimteo']);
const ambMat = {};
const BUILD = Object.fromEntries(Object.keys(AMB).map(k => [k, g => { ambMat.noise = noiseBuf; ambMat.brown = brownBuf; return AMB[k](ctx, g, ambMat); }]));
let critterTimer = null;
function critters() {
  clearTimeout(critterTimer);
  if (away || yielded) return;
  if (!ctx || !sound.ambOn || held) { critterTimer = setTimeout(critters, 4000); return; }
  const under = UNDER.has(scene.territory);
  const t = now() + 0.05, ph = env.phase, w = env.weather;
  const quiet = w === 'rain' || w === 'drizzle' || w === 'snow' || w === 'wind';
  if (!under && (ph === 'dawn' || ph === 'noon') && !quiet && Math.random() < (ph === 'dawn' ? 0.6 : 0.3)) {
    bird(ctx, ambBus, t); if (ph === 'dawn' && Math.random() < 0.35) bird(ctx, ambBus, t + 0.4 + Math.random() * 0.6, 0.55);
  }
  if (!under && (ph === 'dusk' || ph === 'night') && w !== 'snow' && w !== 'rain') {
    const v = (ph === 'night' ? 1 : 0.65) * (w === 'drizzle' ? 0.5 : 1);
    cricket(ctx, ambBus, t, v); if (Math.random() < 0.5) cricket(ctx, ambBus, t + 0.12 + Math.random() * 0.2, v * 0.55);
    if (ph === 'night' && Math.random() < 0.04) owl(ctx, ambBus, t + 1);
  }
  if ((w === 'fog' || under) && Math.random() < 0.3) drip(ctx, ambBus, t);
  const gap = ph === 'dusk' || ph === 'night' ? 450 + Math.random() * 800 : 1500 + Math.random() * 3500;
  critterTimer = setTimeout(critters, gap);
}
function updateAmbience() {
  if (!ctx) return;
  const w = env.weather, under = UNDER.has(scene.territory);
  setLayer('rain', w === 'rain' ? 0.38 : 0, BUILD.rain);
  setLayer('drizzle', w === 'drizzle' ? (under ? 0.3 : 0.55) : 0, BUILD.drizzle);
  setLayer('wind', w === 'wind' ? 0.5 * (under ? 0.4 : 1) : 0, BUILD.wind);
  setLayer('water', w === 'fog' || under ? 0.14 : w === 'rain' ? 0.06 : w === 'drizzle' ? 0.01 : 0, BUILD.water);
  setLayer('hiss', w === 'snow' ? 0.006 : 0, BUILD.hiss);
  setLayer('mist', w === 'bloodmist' ? 0.05 : 0, BUILD.mist);
}

let toBus = null, alarmBus = null;
function tone(freq, dur, vol = 0.1, type = 'sine', at = 0, glide) {
  const t0 = now() + at, o = ctx.createOscillator(), g = ctx.createGain(); o.type = type; o.frequency.setValueAtTime(freq, t0);
  if (glide) o.frequency.exponentialRampToValueAtTime(glide, t0 + dur);
  envGain(g, t0, vol, Math.min(0.012, dur / 4), dur); o.connect(g); g.connect(toBus || sfxBus); o.start(t0); o.stop(t0 + dur + 0.05);
}
const seq = (notes, step, dur, vol, type = 'sine') => notes.forEach((f, i) => tone(f, dur, vol, type, i * step));
const CLIPS = ['hit1', 'hit2', 'hit3', 'slash', 'magic', 'arrow'], CLIP_VOL = 0.12, clipBuf = {}, clipLoad = {};
function loadClip(k) {
  if (clipBuf[k]) return Promise.resolve(clipBuf[k]);
  if (!clipLoad[k]) clipLoad[k] = fetch(`assets/audio/sfx/${k}.mp3`).then(r => r.ok ? r.arrayBuffer() : Promise.reject(r.status))
    .then(b => new Promise((res, rej) => ctx.decodeAudioData(b, res, rej))).then(b => (clipBuf[k] = b)).catch(() => { clipLoad[k] = null; return null; });
  return clipLoad[k];
}
function clip(k, at = 0, vol = 1) {
  const b = clipBuf[k]; if (!b) { loadClip(k); return false; }
  const src = ctx.createBufferSource(), g = ctx.createGain(); src.buffer = b; g.gain.value = CLIP_VOL * vol;
  src.connect(g); g.connect(toBus || sfxBus); src.start(now() + at); return true;
}
const BLADE_JOBS = new Set(['artificer', 'analyst', 'spearman', 'bloodknight']), MAGIC_JOBS = new Set(['exorcist', 'sealmaster', 'medic', 'formation']);
const ARROW_JOBS = new Set(['scout', 'tamer']);
export const hitSfx = (job, crit) => MAGIC_JOBS.has(job) ? (crit ? 'magic_crit' : 'magic') : BLADE_JOBS.has(job) ? (crit ? 'slash_crit' : 'slash') : ARROW_JOBS.has(job) ? (crit ? 'arrow_crit' : 'arrow') : crit ? 'crit' : 'hit';
let hitBus = null;
function hbus() {
  if (toBus) return toBus;
  if (!hitBus || hitBus.context !== ctx) {
    const sh = ctx.createWaveShaper(), c = new Float32Array(1024);
    for (let i = 0; i < 1024; i++) { const x = i / 511.5 - 1; c[i] = Math.tanh(2.4 * x) / Math.tanh(2.4); }
    sh.curve = c;
    const cp = ctx.createDynamicsCompressor(); cp.threshold.value = -16; cp.ratio.value = 6; cp.attack.value = 0.001; cp.release.value = 0.09; cp.knee.value = 4;
    const out = ctx.createGain(); out.gain.value = 0.5;
    hitBus = ctx.createGain(); hitBus.connect(sh); sh.connect(cp); cp.connect(out); out.connect(sfxBus);
  }
  return hitBus;
}
function sN(at, v, type, f, dec, q = 0.8, f2, att = 0.001) {
  if (!noiseBuf) return;
  const t = now() + at, n = ctx.createBufferSource(), fl = ctx.createBiquadFilter(), g = ctx.createGain();
  n.buffer = noiseBuf; fl.type = type; fl.frequency.setValueAtTime(f, t); fl.Q.value = q;
  if (f2) fl.frequency.exponentialRampToValueAtTime(f2, t + dec);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(v, t + att); g.gain.exponentialRampToValueAtTime(0.0001, t + att + dec);
  n.connect(fl); fl.connect(g); g.connect(hbus()); n.start(t, Math.random() * 1.5); n.stop(t + att + dec + 0.05);
}
function sT(at, v, f0, f1, dec, type = 'sine', att = 0.002) {
  const t = now() + at, o = ctx.createOscillator(), g = ctx.createGain(); o.type = type;
  o.frequency.setValueAtTime(f0, t); if (f1 && f1 !== f0) o.frequency.exponentialRampToValueAtTime(f1, t + Math.min(dec, 0.12));
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(v, t + att); g.gain.exponentialRampToValueAtTime(0.0001, t + att + dec);
  o.connect(g); g.connect(hbus()); o.start(t); o.stop(t + att + dec + 0.05);
}
const thump = (at, k = 1) => { sN(at, 0.9 * k, 'highpass', 3600, 0.025); sN(at, 0.95 * k, 'bandpass', 1600, 0.1, 0.9); sN(at + 0.002, 1.1 * k, 'bandpass', 720, 0.24, 0.8, 440); sN(at + 0.03, 0.35 * k, 'bandpass', 2600, 0.14, 1.4); sT(at + 0.002, 0.42 * k, 380, 240, 0.12, 'triangle'); sT(at + 0.002, 0.32 * k, 150, 70, 0.12); };
const sparkle = (at, n, spread, k = 1) => { for (let i = 0; i < n; i++) { const d = at + Math.pow(Math.random(), 1.6) * spread, f = 2600 + Math.random() * 4600; sT(d, (0.05 + Math.random() * 0.06) * k * (1 - (d - at) / (spread * 1.4)), f, f * (0.995 + Math.random() * 0.01), 0.05 + Math.random() * 0.1, 'sine', 0.001); } };

const SFX = {
  tap: () => { tone(880, 0.045, 0.07, 'sine', 0, 660); tone(1760, 0.02, 0.012, 'triangle'); }, tick: () => tone(980, 0.03, 0.05), nav: () => { tone(620, 0.07, 0.07, 'sine', 0, 720); tone(1240, 0.03, 0.01, 'triangle'); },
  step: () => tone(420, 0.06, 0.06, 'sine', 0, 360), confirm: () => seq([660, 880], 0.06, 0.08, 0.06),
  coin: () => seq([1250, 1660], 0.06, 0.09, 0.05, 'triangle'),
  craft: () => { tone(330, 0.12, 0.09, 'sine', 0, 220); tone(990, 0.05, 0.04, 'sine', 0.1); },
  travel: () => tone(440, 0.18, 0.07, 'sine', 0, 560), depart: () => seq([392, 523], 0.09, 0.14, 0.07),
  arrive: () => seq([523, 659, 784], 0.07, 0.18, 0.06), reward: () => seq([659, 784, 988, 1319], 0.06, 0.12, 0.05, 'triangle'),
  equip: () => seq([1000, 1300], 0.04, 0.05, 0.05), heal: () => tone(520, 0.24, 0.06, 'sine', 0, 780),
  search: () => seq([880, 1040], 0.035, 0.03, 0.035), find: () => seq([880, 1320], 0.07, 0.12, 0.06),
  gather: () => tone(700, 0.08, 0.06, 'sine', 0, 920), encounter: () => { tone(220, 0.16, 0.08); tone(233, 0.16, 0.06, 'sine', 0.02); },
  hit: () => { if (!clip(Math.random() < 0.5 ? 'hit1' : 'hit2')) { thump(0); sT(0.01, 0.09, 2400, 2360, 0.16, 'triangle'); } },
  crit: () => { if (clip('hit3', 0, 0.6)) return; thump(0, 1.15); sT(0, 0.95, 120, 42, 0.32); sN(0, 0.5, 'highpass', 5200, 0.06); thump(0.055, 0.6); sT(0.02, 0.13, 2900, 2860, 0.3, 'triangle'); sT(0.02, 0.08, 4300, 4260, 0.26); },
  hurt: () => { sN(0, 0.5, 'lowpass', 2400, 0.03); sN(0.002, 0.95, 'bandpass', 330, 0.16, 1, 210); sT(0.002, 0.8, 150, 52, 0.18); sN(0.05, 0.25, 'bandpass', 900, 0.09, 1.5); },
  guard: () => { sN(0, 0.7, 'highpass', 4200, 0.02); [[820, 0.22], [1310, 0.16], [2050, 0.12], [3110, 0.08]].forEach(([f, v]) => sT(0.003, v, f, f * 0.99, 0.34, 'triangle')); sN(0.002, 0.45, 'bandpass', 700, 0.08, 1.2); },
  slash: () => { if (clip('slash')) return; sN(0, 0.45, 'bandpass', 7000, 0.11, 0.9, 2600, 0.05); sN(0, 0.2, 'highpass', 9000, 0.1, 0.7, null, 0.04); thump(0.11, 0.9); sT(0.12, 0.14, 3200, 3150, 0.22, 'triangle'); sT(0.12, 0.08, 5100, 5050, 0.18); },
  arrow: () => { if (!clip('arrow')) { SFX.hit(); return; } clip(Math.random() < 0.5 ? 'hit1' : 'hit2', 0.14, 0.85); },
  arrow_crit: () => { if (!clip('arrow', 0, 1)) { SFX.crit(); return; } clip('hit3', 0.14, 0.55); },
  slash_crit: () => { if (!clip('slash', 0, 1)) SFX.slash(); clip('hit3', 0.2, 0.45); },
  magic_crit: () => { if (!clip('magic', 0, 1.4)) { SFX.magic(); return; } clip('hit3', 0.22, 0.5); },
  magic: () => { if (clip('magic', 0, 1.4)) { clip('hit2', 0.22, 0.75); return; } sN(0, 0.35, 'bandpass', 6500, 0.05, 1.5); sN(0.004, 0.55, 'bandpass', 780, 0.14, 1.1, 500); sT(0.004, 0.45, 260, 120, 0.14); sparkle(0.01, 26, 0.55); sT(0.03, 0.06, 1568, 1568, 0.5); sT(0.03, 0.045, 2349, 2349, 0.45); },
  victory: () => seq([523, 659, 784, 1046], 0.08, 0.18, 0.06, 'triangle'), defeat: () => seq([392, 330, 262], 0.12, 0.22, 0.06),
  ding: () => { seq([1047, 1319, 1568], 0.1, 0.4, 0.08); tone(2093, 0.5, 0.025, 'sine', 0.2); },
  pick: () => { tone(2600, 0.018, 0.09, 'square'); tone(1047, 0.09, 0.14, 'triangle', 0.02); tone(1568, 0.22, 0.13, 'triangle', 0.09); tone(3136, 0.18, 0.03, 'sine', 0.09); },
  chime: () => tone(660, 0.2, 0.05), error: () => seq([240, 200], 0.1, 0.1, 0.06), repair: () => { tone(900, 0.04, 0.05); tone(700, 0.05, 0.05, 'sine', 0.07); },
};
export function playSfx(kind) {
  if (POPWIN || !sound.sfxOn || away || !ensureCtx()) return;
  try { (SFX[kind] || SFX.tap)(); } catch {}
}
export const ALARMS = [['whisper', '귓속말', '귓속말이 오면'], ['mention', '내 이름 부르기', '채팅에서 누가 @내 이름을 쓰면'], ['stamina', '탐색력 가득', '탐색력이 가득 차면'],
  ['rest_short', '잠깐 쉬기 가능', '잠깐 쉬기를 다시 할 수 있게 되면(10분)'], ['rest_full', '푹 쉬기 가능', '푹 쉬기를 다시 할 수 있게 되면(30분)'], ['exp', '원정 귀환', '원정대가 돌아오면'], ['idle', '자율 활동 끝', '자율 활동이 끝나 보상을 받을 수 있으면']];
let alarmReady = false;
const ALARM_TEXT = { stamina: '탐색력이 가득 찼습니다.', rest_short: '잠깐 쉬기를 다시 할 수 있습니다.', rest_full: '푹 쉬기를 다시 할 수 있습니다.', idle: '자율 활동이 끝났습니다. 캐릭터 › 자율에서 보상을 받으세요.' };
export const alarmOn = kind => sound.alarm?.[kind] !== false;
export function setAlarm(kind, on) { sound.alarm = { ...(sound.alarm || {}), [kind]: !!on }; saveSound(); }
export function playAlarm(kind, key) {
  if (POPWIN && !alarmReady) { alarmReady = true; loadSound(); }
  if (kind && !alarmOn(kind)) return;
  if (/^rest_/.test(kind || '')) { let l = 0; try { l = Number(localStorage.getItem('yh-alarm:rest-any') || 0); } catch {} if (Date.now() - l < 10000) return; try { localStorage.setItem('yh-alarm:rest-any', String(Date.now())); } catch {} }
  if (key) try { const k = 'yh-alarm:' + key; if (localStorage.getItem(k)) return; localStorage.setItem(k, String(Date.now())); setTimeout(() => { try { localStorage.removeItem(k); } catch {} }, 60000); } catch {}
  if (ALARM_TEXT[kind] && !POPWIN) toast(ALARM_TEXT[kind], 'ok');
  if (away || !ensureCtx()) return;
  try {
    ctx.resume?.();
    if (!alarmBus) { alarmBus = ctx.createGain(); alarmBus.connect(master); }
    alarmBus.gain.value = Math.max(0.25, sound.sfx ?? 0.55) * 0.5;
    toBus = alarmBus; SFX.ding();
  } catch {} finally { toBus = null; }
}
const armed = new Map();
export function armAlarm(kind, name, at) {
  const id = kind + ':' + name, t = at ? new Date(at).getTime() : 0, old = armed.get(id);
  if (old?.at === t) return;
  if (old) clearTimeout(old.timer);
  armed.delete(id);
  const left = t - Date.now();
  if (!t || left <= 0 || left > 2 ** 31 - 1) return;
  armed.set(id, { at: t, timer: setTimeout(() => { armed.delete(id); playAlarm(kind, id + ':' + t); }, left + 300) });
}
export const SFX_SAMPLES = [['confirm', '확인'], ['pick', '행동 고름'], ['find', '발견'], ['hit', '타격'], ['arrow', '화살'], ['slash', '칼'], ['magic', '술법'], ['crit', '치명타'], ['coin', '거래'], ['craft', '제작'], ['travel', '출발'], ['reward', '보상'], ['error', '오류']];

function paintWn() {
  if (!ctx || !wnLow) return;
  const t = ctx.currentTime, on = !!scene.wn;
  wnLow.frequency.setTargetAtTime(on ? 420 : 15000, t, 1.2);
  wnHigh.gain.setTargetAtTime(on ? 5 : 0, t, 1.2);
}
export function setScene(part) {
  const before = `${scene.territory}:${scene.safe}:${inBattle()}:${!!scene.wn}:${scene.fight || ''}:${scene.fest || ''}:${scene.flow || ''}`;
  Object.assign(scene, part);
  if ('wn' in part) { scene.wn = !!part.wn; paintWn(); }
  if (before === `${scene.territory}:${scene.safe}:${inBattle()}:${!!scene.wn}:${scene.fight || ''}:${scene.fest || ''}:${scene.flow || ''}`) return;
  updateDrone(); updateAmbience();
}
export function setEnabled(key, value) {
  sound[key] = value; saveSound();
  if (!ensureCtx()) return;
  ctx.resume?.();
  if (key === 'bgmOn') musicOk() ? startMusic() : stopMusic();
  applyVolumes(); updateAmbience();
}
export function setVolume(key, value) { sound[key] = value; saveSound(); ensureCtx(); applyVolumes(); }

function soundLink() {
  if (POPWIN || !('BroadcastChannel' in window)) return;
  const id = Math.random().toString(36).slice(2), bc = new BroadcastChannel('yh-sound');
  let last = 0;
  const claim = () => {
    if (Date.now() - last < 3000 && !yielded) return; last = Date.now();
    try { bc.postMessage({ t: 'claim', id }); } catch {}
    if (yielded) { yielded = false; if (ctx) { applyVolumes(); if (musicOk()) startMusic(); updateAmbience(); critters(); } }
  };
  bc.onmessage = e => {
    if (e.data?.t !== 'claim' || e.data.id === id || yielded) return;
    yielded = true; stopMusic(); clearTimeout(critterTimer); applyVolumes();
  };
  claim();
  document.addEventListener('pointerdown', claim, { capture: true });
  document.addEventListener('keydown', claim, { capture: true });
  window.addEventListener('focus', claim);
}
export function initSound() {
  if (POPWIN) { document.addEventListener('pointerdown', () => { if (!alarmReady) { alarmReady = true; loadSound(); } if (ensureCtx()) { ctx.resume?.(); applyVolumes(); } }, { once: true }); return; }
  loadSound();
  on('changed', ({ name }) => { const m = SFX_ACTS.find(([re]) => re.test(name)); const k = m ? m[1] : 'confirm'; if (k) playSfx(k); });
  let expTimer = null;
  const setExp = e => { clearTimeout(expTimer); const left = e?.ends_at ? new Date(e.ends_at) - Date.now() : 0; if (left > 0) expTimer = setTimeout(() => setExp(null), Math.min(left + 500, 2 ** 31 - 1)); setScene({ exp: left > 0 }); };
  on('expedition', setExp);
  on('env', e => { if (!e) return; env = { weather: e.weather?.key || 'clear', phase: e.phase?.key || 'noon' }; if (e.territory_id) scene.territory = e.territory_id; updateDrone(); updateAmbience(); });
  window.addEventListener('yh-sfx', e => playSfx(e.detail));
  window.addEventListener('yh-cutscene', e => { held = !!e.detail; applyVolumes(); });
  document.addEventListener('click', e => {
    const b = e.target.closest('button, [role="button"], a[href], summary, .chip, .facility, .path, .act, input[type="checkbox"], input[type="radio"]');
    if (!b || b.disabled || b.closest('[data-nosfx]')) return;
    if (b.closest('.battle') || b.id === 'search') return;
    playSfx(b.closest('.tabbar, .topnav') ? 'nav' : 'tap');
  }, { capture: true });
  const unlock = () => { if (!ensureCtx()) return; ctx.resume?.(); applyVolumes(); if (musicOk()) startMusic(); if (!yielded) { updateAmbience(); critters(); } };
  soundLink();
  document.addEventListener('pointerdown', unlock, { once: true });
  document.addEventListener('keydown', unlock, { once: true });
  if (MOBILE) {
    const leave = () => {
      if (away) return; away = true;
      clearTimeout(phraseTimer); clearTimeout(critterTimer);
      keepOnly([]);
      if (ctx) { master.gain.setValueAtTime(0, ctx.currentTime); ctx.suspend?.().catch(() => {}); }
    };
    const back = () => {
      if (!away || document.hidden) return; away = false;
      if (!ctx) return;
      const wake = () => { master.gain.setTargetAtTime(masterLevel(), ctx.currentTime, 0.2); if (playing) { clearTimeout(phraseTimer); phraseTimer = setTimeout(phrase, 400); } critters(); };
      Promise.resolve(ctx.resume?.()).then(wake, wake);
    };
    document.addEventListener('visibilitychange', () => (document.hidden ? leave() : back()));
    window.addEventListener('pagehide', leave);
    window.addEventListener('pageshow', back);
    document.addEventListener('pointerdown', () => { if (ctx && !away && ctx.state !== 'running') ctx.resume?.(); });
  }
}
