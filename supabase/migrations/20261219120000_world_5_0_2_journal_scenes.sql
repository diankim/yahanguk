do $m$
declare src text := pg_get_functiondef('public.world_quest_journal()'::regprocedure);
  o1 text := $o$coalesce(sn.n, 0)::int nst, sn.sc$o$;
  o2 text := $o$left join (select s.quest_id, count(*) n, jsonb_agg(jsonb_build_array(s.step, s.title, s.goal) order by s.step) sc from public.world_quest_steps s group by s.quest_id) sn on sn.quest_id = x.quest_id$o$;
  o3 text := $o$      'scenes', (select coalesce(jsonb_agg(jsonb_build_object('step', (e ->> 0)::int, 'title', e -> 1,
                   'goal', case when (e ->> 0)::int <= stp + 1 then e -> 2 else 'null'::jsonb end, 'done', (e ->> 0)::int <= stp) order by k), '[]'::jsonb)
                   from jsonb_array_elements(q.sc) with ordinality t(e, k)),
$o$;
begin
  if position(o1 in src) = 0 or position(o2 in src) = 0 or position(o3 in src) = 0 then raise exception 'world_quest_journal: 고칠 곳을 못 찾음'; end if;
  execute replace(replace(replace(src, o1, 'coalesce(sn.n, 0)::int nst'), o2, 'left join (select s.quest_id, count(*) n from public.world_quest_steps s group by s.quest_id) sn on sn.quest_id = x.quest_id'), o3, '');
end $m$;

do $m$
declare src text := pg_get_functiondef('public.world_quest_journal()'::regprocedure);
  o1 text := $o$    arr := arr || jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'summary', q.summary,$o$;
  o2 text := $o$from public.world_quest_replays rp where rp.owner_id = uid and rp.quest_id = q.quest_id) end);$o$;
begin
  if position(o1 in src) = 0 or position(o2 in src) = 0 then raise exception 'world_quest_journal: 고칠 곳(2)을 못 찾음'; end if;
  execute replace(replace(src, o1, $n$    arr := arr || jsonb_strip_nulls(jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'summary', q.summary,$n$), o2, $n$from public.world_quest_replays rp where rp.owner_id = uid and rp.quest_id = q.quest_id) end));$n$);
end $m$;

create or replace function public.world_quest_scenes(p_quest text default null)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; q public.world_quests%rowtype; dn text[]; gs int; n int; stp int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  dn := public.world_quest_done_ids(uid);
  if p_quest is null then
    return coalesce((select jsonb_object_agg(s.quest_id, string_agg_t) from (
      select s.quest_id, string_agg(s.title || ' ' || coalesce(s.goal, ''), ' ' order by s.step) string_agg_t
        from public.world_quest_steps s where s.quest_id = any (dn) group by s.quest_id) s), '{}'::jsonb);
  end if;
  select * into q from public.world_quests where quest_id = p_quest and active and (job_key is null or job_key = c.job_key) and (faction_key is null or faction_key = c.faction_key);
  if not found then return '[]'::jsonb; end if;
  n := (select count(*) from public.world_quest_steps where quest_id = q.quest_id);
  if q.quest_id = any (dn) then stp := n;
  else
    select g.step into gs from public.world_quest_progress g where g.owner_id = uid and g.quest_id = q.quest_id;
    stp := least(coalesce(gs, 0), n);
    if stp < 1 and coalesce(q.cat, '') like '외전·%' and not (q.after <@ dn) then return '[]'::jsonb; end if;
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('step', s.step, 'title', s.title,
            'goal', case when s.step <= stp + 1 then to_jsonb(s.goal) else 'null'::jsonb end, 'done', s.step <= stp) order by s.step), '[]'::jsonb)
            from public.world_quest_steps s where s.quest_id = q.quest_id);
end $f$;
revoke all on function public.world_quest_scenes(text) from public, anon;
grant execute on function public.world_quest_scenes(text) to authenticated;
update public.world_app_meta set value = '20261219120000' where key = 'db_version';
