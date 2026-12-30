do $f$
declare src text; n int;
  r text[][] := array[
    array[$a$here jsonb := '[]'::jsonb; near boolean := false;$a$, $b$here jsonb := '[]'::jsonb; near boolean := false; opn jsonb;$b$],
    array[$a$      and coalesce((public.world_meisho_when(x.meisho_id) ->> 'open')::boolean, false));
$a$, $b$      and coalesce((public.world_meisho_when(x.meisho_id) ->> 'open')::boolean, false));
    select jsonb_agg(jsonb_build_object('node_id', x.node_id, 'name', x.meisho_name, 'close_at', w2.w ->> 'close_at') order by x.sort) into opn
      from public.world_meisho x join public.world_meisho_finds f on f.meisho_id = x.meisho_id and f.owner_id = p_uid
      cross join lateral (select public.world_meisho_when(x.meisho_id) as w) w2
     where x.region_id = p_region and x.active and public.world_meisho_seen(p_uid, x.meisho_id) and coalesce((w2.w ->> 'open')::boolean, false);
$b$],
    array[$a$and not near and sense is null and nxt is null then$a$, $b$and not near and sense is null and nxt is null and opn is null then$b$],
    array[$a$'sense', sense, 'next', nxt);$a$, $b$'sense', sense, 'next', nxt, 'open', opn);$b$]];
  i int;
begin
  src := pg_get_functiondef('public.world_meisho_field(uuid,text,uuid)'::regprocedure);
  for i in 1 .. array_length(r, 1) loop
    n := (length(src) - length(replace(src, r[i][1], ''))) / length(r[i][1]);
    if n <> 1 then raise exception 'meisho tree % (%)', i, n; end if;
    src := replace(src, r[i][1], r[i][2]);
  end loop;
  execute src;
end $f$;
update public.world_app_meta set value = '20261230040000' where key = 'db_version';
