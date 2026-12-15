import { YARD as Y0 } from './yard/draft.js';
import { YARD as Y1 } from './yard/g1.js';
import { YARD as Y2 } from './yard/g2.js';
import { YARD as Y3 } from './yard/g3.js';
import { YARD as Y4 } from './yard/g4.js';
import { YARD as Y5 } from './yard/g5.js';
import { YARD as Y6 } from './yard/g6.js';
import { YARD as Y7 } from './yard/g7.js';
import { WELL_YARD } from './yard/well.js';
import { BEAST_YARD } from './yard/g8.js';
import { VILLAGE_YARD } from './yard/village.js';
import { YARD_META, YARD_BOTH, YARD_FENCES, YARD_GROUNDS } from './yard/meta.js';
import { GROUNDS } from './scenery.js';

const FENCE_C = { stone: ['#968f82', '#aaa294'], brush: ['#8e6e48', '#a2825a'], earth: ['#b89670', '#c8a880'], bamboo: ['#60804a', '#78a05a'], rail: ['#80603e', '#96744c'] };
const ALL = { ...Y0, ...Y1, ...Y2, ...Y3, ...Y4, ...Y5, ...Y6, ...Y7 };
export const YARD_FUR = Object.fromEntries([...Object.entries(YARD_META).filter(([k]) => ALL[k]).map(([k, m]) => [k, { layer: 'floor', ...ALL[k], grade: m.grade, cat: '마당', yard: 'only', ...(m.pet ? { pet: m.pet } : {}) }]),
  ...Object.entries(WELL_YARD).map(([k, d]) => [k, { layer: 'floor', ...d, grade: 4, cat: '마당', yard: 'only' }]),
  ...Object.entries(BEAST_YARD).map(([k, d]) => [k, { layer: 'floor', ...d, grade: 3, cat: '마당', yard: 'only' }]),
  ...Object.entries(VILLAGE_YARD).map(([k, d]) => [k, { layer: 'floor', ...d, grade: k === 'y_v_all' ? 4 : 3, cat: '마당', yard: 'only' }])]);
export const YARD_PAPER = Object.fromEntries(Object.entries(YARD_FENCES).map(([k, f]) => [k, { name: f.name, grade: 2, c: FENCE_C[f.scene][0], l: FENCE_C[f.scene][1], yard: 'only', scene: f.scene }]));
export const YARD_GROUND = Object.fromEntries(Object.entries(YARD_GROUNDS).map(([k, g]) => [k, { name: g.name, grade: 2, a: GROUNDS[g.scene].c[1], b: GROUNDS[g.scene].c[0], pat: 'stone', yard: 'only', scene: g.scene }]));
export { YARD_BOTH };
