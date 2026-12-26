do $$
declare src text := pg_get_functiondef('public.world_gather_codex_snapshot()'::regprocedure);
begin
  if position('min(g.cat) as cat' in src) = 0 then raise exception 'codex: it 줄을 못 찾음'; end if;
  src := replace(src, 'it as (select g.item_id, min(g.cat) as cat, min(g.lv) as lv from sp g group by g.item_id),',
    'cc as (select u.x as item_id, s3.category as cat, count(*) as k, min(s3.min_level) as lv from public.world_gathering_spots s3 cross join lateral unnest(s3.loot_items) u(x) where s3.active group by u.x, s3.category),
      it as (select c.item_id, (array_agg(c.cat order by c.k desc, c.cat))[1] as cat, min(c.lv) as lv, jsonb_agg(c.cat order by c.k desc, c.cat) as cats from cc c group by c.item_id),');
  src := replace(src, '''desc'', ic.description, ''cat'', it.cat, ''level'', it.lv,', '''desc'', ic.description, ''cat'', it.cat, ''cats'', it.cats, ''level'', it.lv,');
  if position('''cats'', it.cats' in src) = 0 then raise exception 'codex: cats 줄을 못 넣음'; end if;
  execute src;
end $$;
