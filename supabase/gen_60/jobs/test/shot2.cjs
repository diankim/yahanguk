const { chromium } = require('playwright');
const OUT = '/tmp/claude-0/s/784368830391/scratchpad/r60b';
const BASE = 'http://localhost:8772/supabase/gen_60/jobs/test';
const jobs = [['banyo', 0], ['monk', 3], ['diviner', 0], ['gunner', 3], ['painter', 4]];
(async () => {
  const b = await chromium.launch();
  const errs = [];
  const page = async (vw, vh) => { const ctx = await b.newContext({ viewport: { width: vw, height: vh }, deviceScaleFactor: 2 }); const p = await ctx.newPage();
    p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push('console: ' + m.text().slice(0, 200)); });
    await p.route('**/*supabase.co/**', r => r.fulfill({ status: 200, contentType: 'application/json', body: 'null' })); return [ctx, p]; };
  for (const [job, n] of jobs) for (const crit of [false, true]) {
    const [ctx, p] = await page(760, 760);
    await p.route('**/rpc/world_battle_action', async r => {
      const s = await p.evaluate(() => window.SNAP);
      const bt = { ...s.battle, hp: s.battle.hp - 88, turn: s.battle.turn + 1, log: [...s.battle.log, '「공격」 88 피해.'] };
      if (job === 'painter') bt.fx = { ink: { '00000000-0000-0000-0000-0000000000aa': { n: Math.min(5, n + 1), t: 4, u: 4 } } };
      return r.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ damage: crit ? 140 : 88, crit, taken: 0, battle: bt, gap_ms: bt.gap_ms, me: { health: 82, mental: 90, spiritual_power: 55, erosion: 12 }, lines: [] }) });
    });
    await p.goto(`http://localhost:8772/supabase/gen_60/jobs/test/h.html?job=${job}&n=${n}`);
    await p.waitForFunction(() => window.ready, null, { timeout: 30000 }); await p.waitForTimeout(500);
    await p.click('.act[data-a="attack"]'); await p.waitForTimeout(job === 'monk' ? 320 : 200);
    await p.screenshot({ path: `${OUT}/jobs2_field_${job}${crit ? '_crit' : ''}.png`, clip: { x: 0, y: 0, width: 760, height: 520 } });
    await ctx.close();
  }
  for (const [job, extra] of [['monk', 1], ['monk', 0], ['painter', 0], ['gunner', 0], ['banyo', 0], ['diviner', 0]]) {
    const [ctx, p] = await page(900, 520);
    await p.goto(`${BASE}/h2.html?mode=party&job=${job}&extra=${extra}`);
    await p.waitForFunction(() => window.ready, null, { timeout: 30000 }); await p.waitForTimeout(300);
    await p.evaluate(() => window.go());
    const tag = `jobs2_party_${job}${extra ? '_extra' : ''}`;
    await p.waitForTimeout(job === 'monk' ? 260 : 200); await p.screenshot({ path: `${OUT}/${tag}_1.png` });
    if (job === 'monk') { await p.waitForTimeout(500); await p.screenshot({ path: `${OUT}/${tag}_2.png` }); }
    await ctx.close();
  }
  {
    const [ctx, p] = await page(900, 900);
    await p.goto(`${BASE}/h2.html?mode=color`);
    await p.waitForFunction(() => window.ready, null, { timeout: 30000 }); await p.waitForTimeout(300);
    await p.evaluate(() => window.go('atk', false)); await p.waitForTimeout(450);
    await p.screenshot({ path: `${OUT}/jobs2_painter_color.png`, fullPage: true });
    await p.evaluate(() => { document.getElementById('lay').innerHTML = ''; window.go('skill', true); }); await p.waitForTimeout(380);
    await p.screenshot({ path: `${OUT}/jobs2_painter_skill_crit.png`, fullPage: true });
    await ctx.close();
  }
  await b.close();
  console.log(errs.join('\n') || 'no errors');
})();
