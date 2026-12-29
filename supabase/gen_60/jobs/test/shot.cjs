const { chromium } = require('playwright');
const OUT = '/tmp/claude-0/s/784368830391/scratchpad/r60night';
const jobs = [['banyo', 0], ['monk', 3], ['diviner', 0], ['gunner', 3], ['painter', 4]];
(async () => {
  const b = await chromium.launch();
  const errs = [];
  for (const [job, n] of jobs) {
    const ctx = await b.newContext({ viewport: { width: 760, height: 760 }, deviceScaleFactor: 2 });
    const p = await ctx.newPage();
    p.on('pageerror', e => errs.push(job + ': ' + e.message));
    p.on('console', m => { if (m.type() === 'error') errs.push(job + ' console: ' + m.text().slice(0, 200)); });
    await p.route('**/*supabase.co/**', async r => {
      const u = r.request().url();
      if (u.includes('/rpc/world_battle_action')) {
        const s = await p.evaluate(() => window.SNAP);
        const bt = { ...s.battle, hp: s.battle.hp - 88, turn: s.battle.turn + 1, log: [...s.battle.log, '「공격」 88 피해.'] };
        if (job === 'painter') bt.fx = { ink: { '00000000-0000-0000-0000-0000000000aa': { n: Math.min(5, n + 1), t: 4, u: 4 } } };
        return r.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ damage: 88, crit: false, taken: 0, battle: bt, gap_ms: bt.gap_ms, me: { health: 82, mental: 90, spiritual_power: 55, erosion: 12 }, lines: [] }) });
      }
      return r.fulfill({ status: 200, contentType: 'application/json', body: 'null' });
    });
    await p.goto('http://localhost:8771/h.html?job=' + job + '&n=' + n);
    await p.waitForFunction(() => window.ready, null, { timeout: 30000 });
    await p.waitForTimeout(600);
    await p.screenshot({ path: `${OUT}/jobs_${job}_idle.png`, fullPage: true });
    await p.click('.act[data-a="attack"]');
    await p.waitForTimeout(job === 'monk' ? 300 : 180);
    await p.screenshot({ path: `${OUT}/jobs_${job}_attack.png`, fullPage: true });
    await ctx.close();
  }
  await b.close();
  console.log(errs.join('\n') || 'no errors');
})();
