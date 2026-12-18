const R = 95, STEPS = 40;
const CUTS = {
  hidden_bazaar: [[381, 539, 393, 551]],
  patrol_office: [[330, 546, 400, 546]],
  ledger_cellar: [[393, 551, 368, 612], [368, 612, 372, 650]],
  old_ferry_market: [[334, 548, 348, 562], [348, 562, 353, 603], [353, 603, 324, 652]],
};

const GROW = { pd_shore: 1.8, gr_ledge: 1.5, dm_field: 1.8, nm_snow: 1.5, dm_bridge: 1.5, rb_spring: 1.5, rb_salt: 1.5, dm_city: 1.5, dm_archive: 1.5, bu_ledge: 1.5, bs_crack: 1.1, bs_geo: 1.1 };

function seedOf(id) {
  let h = 0;
  for (const ch of id) h = (h * 131 + ch.charCodeAt(0)) >>> 0;
  return h;
}
function blob(id, x, y) {
  const s = seedOf(id), g = GROW[id] || 1, pts = [];
  for (let k = 0; k < STEPS; k++) {
    const a = 2 * Math.PI * k / STEPS;
    const w = 1 + 0.18 * Math.sin(a * 3 + s % 7) + 0.10 * Math.sin(a * 5 + s % 11) + 0.06 * Math.sin(a * 9 + s % 5);
    pts.push([x + Math.cos(a) * R * g * w, y + Math.sin(a) * R * g * w]);
  }
  return pts;
}
function clip(poly, a, b, c) {
  const out = [];
  for (let k = 0; k < poly.length; k++) {
    const p = poly[k], q = poly[(k + 1) % poly.length];
    const fp = a * p[0] + b * p[1] - c, fq = a * q[0] + b * q[1] - c;
    if (fp <= 0) out.push(p);
    if ((fp < 0) !== (fq < 0) && fp !== fq) { const t = fp / (fp - fq); out.push([p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t]); }
  }
  return out;
}

export function buildCells(regions) {
  const cells = new Map();
  for (const r of regions) {
    let poly = blob(r.region_id, r.world_x, r.world_y);
    for (const o of regions) {
      if (o === r) continue;
      const a = o.world_x - r.world_x, b = o.world_y - r.world_y;
      poly = clip(poly, a, b, (o.world_x ** 2 + o.world_y ** 2 - r.world_x ** 2 - r.world_y ** 2) / 2);
    }
    for (const [x1, y1, x2, y2] of CUTS[r.region_id] || []) {
      let a = y2 - y1, b = x1 - x2, c = a * x1 + b * y1;
      if (a * r.world_x + b * r.world_y > c) { a = -a; b = -b; c = -c; }
      poly = clip(poly, a, b, c);
    }
    cells.set(r.region_id, poly);
  }
  const edges = [];
  for (const r of regions) {
    const poly = cells.get(r.region_id);
    for (let k = 0; k < poly.length; k++) {
      const p = poly[k], q = poly[(k + 1) % poly.length];
      if (Math.hypot(p[0] - q[0], p[1] - q[1]) < 0.5) continue;
      let nb = null;
      for (const o of regions) {
        if (o === r) continue;
        const a = o.world_x - r.world_x, b = o.world_y - r.world_y, c = (o.world_x ** 2 + o.world_y ** 2 - r.world_x ** 2 - r.world_y ** 2) / 2;
        const n = Math.hypot(a, b);
        if (Math.abs(a * p[0] + b * p[1] - c) / n < 0.5 && Math.abs(a * q[0] + b * q[1] - c) / n < 0.5) { nb = o.region_id; break; }
      }
      if (nb && nb < r.region_id) continue;
      edges.push({ a: r.region_id, b: nb, p, q });
    }
  }
  return { cells, edges };
}

export function centroid(poly) {
  let x = 0, y = 0, A = 0;
  for (let k = 0; k < poly.length; k++) {
    const [x0, y0] = poly[k], [x1, y1] = poly[(k + 1) % poly.length], f = x0 * y1 - x1 * y0;
    A += f; x += (x0 + x1) * f; y += (y0 + y1) * f;
  }
  return A ? [x / (3 * A), y / (3 * A)] : poly[0];
}

export const FACTION_COLORS = {
  night_office: '#3e5f9a', north_league: '#6f8193', mandate_court: '#a68a3c', river_alliance: '#2f8a80',
  red_moon_cult: '#9a3a3e', black_lotus: '#6a4c8c', southern_remnant: '#c2571f', null: '#4a4a4f',
};
const FACTION_GRAYS = {
  night_office: '#3a3a3a', north_league: '#8a8a8a', mandate_court: '#b4b4b4', river_alliance: '#5e5e5e',
  red_moon_cult: '#262626', black_lotus: '#727272', southern_remnant: '#9e9e9e', null: '#d0d0d0',
};
const mono = () => typeof document !== 'undefined' && document.documentElement.dataset.theme === 'heukbaek';
export const FACTION_SEAL = { night_office: '夜', red_moon_cult: '月', black_lotus: '蓮', north_league: '北', river_alliance: '水', southern_remnant: '火', mandate_court: '天' };
export function factionColor(id) { const t = mono() ? FACTION_GRAYS : FACTION_COLORS; return t[id] || t.null; }
