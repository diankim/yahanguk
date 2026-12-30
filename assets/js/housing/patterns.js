const rgb = h => { const n = parseInt(String(h).slice(1), 16); return [n >> 16 & 255, n >> 8 & 255, n & 255]; };
const pack = (r, g, b) => (255 << 24 | b << 16 | g << 8 | r) >>> 0;
const sh = (h, k) => { const [r, g, b] = rgb(h); const f = c => Math.max(0, Math.min(255, Math.round(c * k))); return pack(f(r), f(g), f(b)); };
const hash = (x, y) => { let h = x * 374761393 + y * 668265263; h = (h ^ (h >>> 13)) * 1274126177; return ((h ^ (h >>> 16)) >>> 0) / 4294967295; };
const mix = (a, b, k) => { const [r1, g1, b1] = rgb(a), [r2, g2, b2] = rgb(b); const f = (p, q) => Math.round(p + (q - p) * k); return '#' + [f(r1, r2), f(g1, g2), f(b1, b2)].map(n => n.toString(16).padStart(2, '0')).join(''); };
const C = (hex, side, k = 1) => sh(hex, (side ? .84 : 1) * k);
const TOP = 75, BOT = 4;
const hz = z => Math.max(0, Math.min(1, (z - BOT) / (TOP - BOT)));
const star = (dx, dz, r) => { const a = Math.atan2(dz, dx), d = Math.hypot(dx, dz); return d < r * (0.55 + 0.45 * Math.abs(Math.cos(a * 2.5))); };

export const WALL_PAT = {
  wainscot(pp, side, t, z, wc, wl, wd, x, y) {
    if (z < 6) return C(pp.f, side, .82);
    if (z < 30) { if (z > 28.6) return C(pp.f, side, 1.12); if (((t * 2.5) % 1) < .06) return C(pp.f, side, .86); return C(pp.f, side); }
    if (z < 31.4) return C(pp.f, side, .78);
    return hash(x, y) < .02 ? wl[side] : wc[side];
  },
  clean(pp, side, t, z, wc, wl, wd, x, y) {
    if (z < 9) return C(pp.f || pp.l, side, .92);
    if (z >= 9 && z < 10.2) return wd[side];
    if (z > 27 && z < 28.4) return C(pp.f || pp.l, side, .95);
    return hash(x, y) < .025 ? wl[side] : wc[side];
  },
  panel(pp, side, t, z, wc, wl, wd) {
    const q = (t * 2) % 1;
    if (q < .05 || z < 7 || (z > 70 && z < 71.2)) return wd[side];
    if (q < .12 || q > .93 || (z > 9 && z < 10.2) || (z > 64 && z < 65.2)) return wl[side];
    return wc[side];
  },
  dots(pp, side, t, z, wc, wl) {
    const row = Math.floor((z - 4) / 9), off = row % 2 ? .5 : 0, dx = (((t * 3 + off) % 1) - .5) * 5.33, dz = (((z - 4) % 9) - 4.5) * .8;
    const d = Math.hypot(dx, dz);
    if (d < 2.3) return C(pp.f, side);
    if (d < 2.9) return wl[side];
    return wc[side];
  },
  gingham(pp, side, t, z, wc, wl, wd) {
    const a = ((t * 5) % 1) < .45, b = ((z - 4) % 7) < 3.1;
    if (a && b) return C(pp.f, side);
    if (a || b) return wl[side];
    return wc[side];
  },
  stars(pp, side, t, z, wc, wl, wd, x, y) {
    const cx = Math.floor(t * 2.4), cz = Math.floor((z - 4) / 12), rx = hash(cx, cz), rz = hash(cz + 31, cx);
    const dx = (((t * 2.4) % 1) - (.25 + rx * .5)) * 6.67, dz = (((z - 4) % 12) - (3 + rz * 6));
    if (hash(cx + 7, cz + 3) < .7 && star(dx, dz, 3)) return C(hash(cx, cz + 9) < .5 ? pp.f : (pp.g || pp.f), side);
    return hash(x, y) < .02 ? wl[side] : wc[side];
  },
  concrete(pp, side, t, z, wc, wl, wd, x, y) {
    if (((t * 1) % 1) < .025 || ((z - 4) % 36) < .9) return wd[side];
    const hx = (t * 2) % 1, hzv = ((z - 4) % 18);
    if (Math.hypot((hx - .5) * 16, hzv - 9) < 1.1) return C(pp.c, side, .55);
    const n = hash(x >> 1, y >> 1);
    return n < .18 ? wl[side] : n > .9 ? C(pp.c, side, .9) : wc[side];
  },
  slatwall(pp, side, t, z, wc, wl, wd, x, y) {
    const q = (t * 8) % 1;
    if (q < .18) return C(pp.c, side, .55);
    return Math.floor(t * 8) % 3 === 0 ? wl[side] : (hash(x, y >> 2) < .08 ? wl[side] : wc[side]);
  },
  subway(pp, side, t, z, wc, wl, wd, x, y) {
    const row = Math.floor((z - 4) / 5), off = row % 2 ? .5 : 0;
    if (((z - 4) % 5) < .9 || (((t * 4 + off) % 1) < .07)) return C(pp.f || pp.l, side);
    return ((z - 4) % 5) > 3.6 ? C(pp.c, side, .95) : wc[side];
  },
  shore(pp, side, t, z) {
    const k = hz(z), wv = Math.sin(t * Math.PI * 3) * 1.3;
    if (z < 18 + wv) { const s = Math.sin(t * 9 + z * .7) > .85 ? 1.08 : 1; return C(pp.sand, side, s * (z < 12 ? .95 : 1)); }
    if (z < 20 + wv) return C('#f4f1e6', side);
    if (z < 38) { const r = ((z + Math.sin(t * Math.PI * 6) * 1.2) % 4); return C(mix(pp.sea, pp.sea2, (z - 20) / 18), side, r < .7 ? 1.18 : 1); }
    const sun = Math.hypot((t - 2.4) * 16, z - 52);
    if (sun < 5 && side === 0) return C('#f6e3a6', side);
    return C(mix(pp.sky, pp.sky2, (k - .45) / .55), side);
  },
  deepsea(pp, side, t, z, wc, wl, wd, x, y) {
    const k = hz(z), base = mix(pp.c, pp.l, k);
    const bx = (t * 3) % 1, col = Math.floor(t * 3), rise = (z + hash(col, 3) * 60) % 26;
    if (hash(col, 1) < .55 && Math.abs(Math.hypot((bx - .5) * 5.33, rise - 13) - 1.7) < .55) return C('#cfeaf2', side);
    if (z < 26) { const sx = (t * 5) % 1, sw = .5 + Math.sin(z * .35 + Math.floor(t * 5)) * .18; if (Math.abs(sx - sw) < .07 && hash(Math.floor(t * 5), 9) < .6) return C(pp.f, side); }
    const ray = ((t * 1.3 + z * .02) % 1);
    if (z > 50 && ray < .06) return C(base, side, 1.12);
    return C(base, side, hash(x >> 1, y >> 1) < .06 ? 1.06 : 1);
  },
  forest(pp, side, t, z, wc, wl, wd, x, y) {
    const px = t * 16, lv = (cx, cz, k) => hash(Math.floor(px / cx) + k, Math.floor(z / cz) + k * 7);
    const bush = 24 + Math.sin(t * 5.3) * 5 + Math.sin(t * 13.1) * 2.5;
    if (z < bush) {
      const n = lv(2, 2, 1), fern = Math.sin(px * 1.7 + z * .9) > .55 && z > bush - 9;
      if (fern) return C(pp.l, side, 1.18);
      if (z > bush - 1.4) return C(pp.l, side, 1.1);
      return C(n < .3 ? pp.f2 || '#2f5a2c' : n < .75 ? pp.c : pp.l, side, z < 9 ? .8 : 1);
    }
    const ti = Math.floor(t * 1.4), tr = (t * 1.4) % 1, cxp = .3 + hash(ti, 2) * .4;
    if (Math.abs(tr - cxp) < .045 && z < 46 && hash(ti, 5) < .7) return C(pp.f, side, Math.abs(tr - cxp) < .02 ? 1.12 : .9);
    const canopy = 40 + Math.sin(t * 3.7 + 1) * 6 + Math.sin(t * 9.3) * 3;
    if (z > canopy) {
      const n = lv(3, 3, 2), m = lv(2, 2, 5);
      if (n > .93 && z > 64) return C(pp.sky || '#cfe3d2', side);
      if (m > .86) return C(pp.l, side, 1.15);
      return C(n < .35 ? pp.f2 || '#2f5a2c' : n < .7 ? pp.c : pp.l, side);
    }
    const n = lv(2, 2, 9);
    return C(mix(pp.c, pp.f2 || '#2f5a2c', .55), side, n < .2 ? .85 : n > .9 ? 1.15 : 1);
  },
  leaves(pp, side, t, z, wc, wl, wd, x, y) {
    const row = Math.floor((z - 4) / 11), off = row % 2 ? .5 : 0, cx = Math.floor(t * 2 + off);
    const dx = (((t * 2 + off) % 1) - .5) * 8, dz = (((z - 4) % 11) - 5.5) * .7, a = hash(cx, row) * Math.PI;
    const u = dx * Math.cos(a) + dz * Math.sin(a), v = -dx * Math.sin(a) + dz * Math.cos(a);
    if ((u * u) / 16 + (v * v) / 4 < 1) return Math.abs(v) < .45 ? C(pp.f, side, .75) : C(hash(cx + 1, row) < .5 ? pp.f : (pp.g || pp.f), side);
    return hash(x, y) < .02 ? wl[side] : wc[side];
  },
  sky(pp, side, t, z) {
    const k = hz(z), base = mix(pp.c, pp.l, k);
    const row = Math.floor((z - 4) / 22), off = row % 2 ? .55 : 0, dx = (((t * .6 + off) % 1) - .5) * 26.7, dz = ((z - 4) % 22) - 11;
    const cl = Math.hypot(dx * .55, dz * 1.4) < 4.2 || Math.hypot((dx + 4) * .6, (dz + 1.5) * 1.5) < 3.2 || Math.hypot((dx - 4) * .6, (dz + 1.5) * 1.5) < 3;
    if (cl) return C(dz > 1.2 ? '#e7eef6' : '#ffffff', side);
    return C(base, side);
  },
  sunset(pp, side, t, z) {
    const k = hz(z);
    const sun = Math.hypot((t - 1.6) * 16, z - 22);
    if (z < 14) return C(mix(pp.sea || '#40304a', pp.sea2 || '#5b3f58', (z - 4) / 10), side, ((z + Math.sin(t * 9)) % 3) < .6 ? 1.3 : 1);
    if (sun < 8 && side === 0) return C(sun < 6 ? '#ffd58a' : '#ffb067', side);
    const band = k < .35 ? mix(pp.c, pp.l, k / .35) : mix(pp.l, pp.g, (k - .35) / .65);
    return C(band, side, ((z * 3 + t * 2) % 11) < .5 ? 1.06 : 1);
  },
  nightsky(pp, side, t, z, wc, wl, wd, x, y) {
    const k = hz(z), base = mix(pp.c, pp.l, k);
    const moon = Math.hypot((t - 2.2) * 16, z - 58);
    if (moon < 6 && side === 0) return Math.hypot((t - 2.2) * 16 + 2.4, z - 59.5) < 5 ? C(base, side) : C('#f4ecc8', side);
    const h = hash(x, y);
    if (h < .012 && z > 14) return C(h < .004 ? '#ffffff' : '#c8d2f0', side);
    if (z < 10) return C(pp.f || pp.c, side, .7);
    return C(base, side);
  },
  pillars(pp, side, t, z, wc, wl, wd, x, y) {
    const q = t % 1, col = q > .82 || q < .02;
    if (z > 66) { if (z > 72) return C(pp.f, side, .85); if (z < 67.2) return C(pp.f, side, .7); return C(pp.f, side, ((t * 8) % 1) < .1 ? .8 : 1.05); }
    if (col) {
      const cq = q < .5 ? q + 1 : q, w = (cq - .82) / .2;
      if (z < 9 || z > 61) return C(pp.g || '#d8cfbd', side, z < 9 ? .9 : 1);
      return C(pp.g || '#d8cfbd', side, w < .15 ? .78 : w < .4 ? 1.08 : w > .85 ? .82 : 1);
    }
    if (z < 9) return wd[side];
    if (Math.abs(q - .82) < .015 || Math.abs(q - .02) < .015) return wd[side];
    return hash(x, y) < .03 ? wl[side] : wc[side];
  },
  breath(pp, side, t, z, wc, wl, wd) {
    if (z < 10) return ((t * 6) % 1) < .5 ? C(pp.f, side, .9) : wd[side];
    if (z < 11.4) return C(pp.f, side);
    const row = Math.floor((z - 11) / 16), off = row % 2 ? .5 : 0, dx = (((t * 1.5 + off) % 1) - .5) * 10.7, dz = ((z - 11) % 16) - 4, r = Math.hypot(dx, dz * 1.3);
    if (dz > -1 && r < 1.4) return C(pp.f, side);
    if (dz > -1 && r > 2.6 && r < 7.2 && (r % 2.2) < .9) return wl[side];
    return wc[side];
  },
};

export const FLOOR_PAT = {
  stagger(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const row = Math.floor(gy * 1.5), off = row % 2 ? .5 : 0, cx = Math.floor(gx + off), tu = (gx + off) % 1, tv = (gy * 1.5) % 1;
    if (tu < .03 || tv < .05) return sh(gg.c || gg.a, .84);
    const h = hash(cx, row);
    if (hash(x, y >> 1) < .05) return h < .5 ? gd : gl;
    return h < .35 ? gb : ga;
  },
  tile(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const tu = (gx * 1) % 1, tv = (gy * 1) % 1;
    if (tu < .03 || tv < .03) return sh(gg.c || gg.a, .82);
    return hash(Math.floor(gx), Math.floor(gy)) < .3 ? gb : (hash(x, y) < .04 ? gl : ga);
  },
  terrazzo(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const h = hash(x, y);
    if (h < .05) return sh(gg.c, 1);
    if (h < .09) return sh(gg.d || gg.c, 1);
    if (h < .12) return gd;
    return hash(x >> 2, y >> 2) < .5 ? ga : gb;
  },
  sand(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const r = Math.sin((gx * 2.2 + gy * .9) * Math.PI + Math.sin(gy * 3) * .6);
    if (r > .92) return gl;
    if (r < -.95) return gd;
    return hash(x, y) < .14 ? gb : ga;
  },
  water(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const r = Math.sin(gx * 4.1 + Math.sin(gy * 2.3) * 1.4) + Math.sin(gy * 3.7 + gx * .8);
    if (r > 1.55) return sh(gg.c || '#e8f6f8', 1);
    if (r > 1.1) return gl;
    return r < -1.2 ? gb : ga;
  },
  grass(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const h = hash(x, y >> 1);
    if (h < .07) return gl;
    if (h > .93) return gd;
    if (hash(Math.floor(gx * 3), Math.floor(gy * 3)) < .06 && hash(x, y) < .4) return sh(gg.c || '#f2e27a', 1);
    return hash(x >> 2, y >> 1) < .5 ? ga : gb;
  },
  moss(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    if (u < .06 || v < .06) return gd;
    const m = hash(Math.floor(gx * 3), Math.floor(gy * 3)) + hash(x >> 1, y >> 1) * .5;
    return m > .95 ? sh(gg.c || '#6e8f4a', 1) : m > .8 ? sh(gg.c || '#6e8f4a', .82) : (hash(Math.floor(gx), Math.floor(gy)) < .5 ? ga : gb);
  },
  cloudf(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const cx = (gx * .8) % 1, cy = (gy * .8) % 1, ci = Math.floor(gx * .8), cj = Math.floor(gy * .8);
    const d = Math.hypot((cx - .5) * 2, (cy - .5) * 3) - hash(ci, cj) * .3;
    if (d < .45) return sh(gg.c || '#ffffff', d < .25 ? 1 : .94);
    return hash(x, y) < .03 ? gl : ga;
  },
  pebble(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const s = 3, px = gx * s, py = gy * s, ix = Math.floor(px), iy = Math.floor(py);
    const ox = .3 + hash(ix, iy) * .4, oy = .3 + hash(iy + 5, ix) * .4, d = Math.hypot((px % 1) - ox, (py % 1) - oy);
    if (d < .3) return hash(ix, iy + 2) < .33 ? gb : hash(ix + 3, iy) < .5 ? gl : ga;
    if (d < .36) return gd;
    return sh(gg.c || gg.b, .7);
  },
  dots(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const px = (gx * 3) % 1, py = (gy * 3) % 1, off = Math.floor(gy * 3) % 2 ? .5 : 0, d = Math.hypot(((px + off) % 1) - .5, py - .5);
    if (d < .17) return sh(gg.c, 1);
    return ga;
  },
  sanddrift(gg, gx, gy, u, v, x, y, ga, gb, gd, gl) {
    const w = gx * .9 + gy * .55 + Math.sin(gy * 2.6 + gx * .7) * .18, r = ((w * 3.2) % 1 + 1) % 1;
    if (r < .1) return gd;
    if (r < .18) return gl;
    if (hash(Math.floor(gx * 6), Math.floor(gy * 6)) < .015) return sh(gg.c, 1);
    return Math.floor(w * 3.2) % 3 ? ga : gb;
  },
};
