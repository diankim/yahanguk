CREATE OR REPLACE FUNCTION public.world_quest_journal()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$

declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; q record; out jsonb := '[]'::jsonb; arr jsonb[] := '{}';
  here_id text; ok boolean; after_ok boolean; gate_ok boolean := true; a text; nsteps int; done boolean; stp int; status text; st jsonb; hidden int := 0; dn text[]; hbs jsonb[] := '{}'; vis text[] := '{}'; hb jsonb; allq text[]; prog text[]; avl text[]; ra text; ri int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  select region_id into here_id from public.world_map_regions where region_name = c.location limit 1;
  dn := public.world_quest_done_ids(uid);
  allq := array(select w.quest_id from public.world_quests w);
  prog := array(select g2.quest_id from public.world_quest_progress g2 where g2.owner_id = uid and g2.step >= 1);
  avl := array(select w.quest_id from public.world_quests w where w.active and c.level >= w.min_level and w.after <@ dn
                  and (w.job_key is null or w.job_key = c.job_key) and (w.faction_key is null or w.faction_key = c.faction_key)
                  and (w.open_req is null or public.world_quest_gate_ok(w.open_req)));
  for q in select x.*, g.step gstep, g.done_at, m.region_name, coalesce(sn.n, 0)::int nst, sn.sc
             from public.world_quests x left join public.world_quest_progress g on g.quest_id = x.quest_id and g.owner_id = uid
             left join public.world_map_regions m on m.region_id = x.region_id
             left join (select s.quest_id, count(*) n, jsonb_agg(jsonb_build_array(s.step, s.title, s.goal) order by s.step) sc from public.world_quest_steps s group by s.quest_id) sn on sn.quest_id = x.quest_id
            where x.active and (x.job_key is null or x.job_key = c.job_key) and (x.faction_key is null or x.faction_key = c.faction_key) order by (x.kind = 'main') desc, x.min_level, x.sort, x.quest_id loop
    nsteps := q.nst;
    done := q.quest_id = any (dn);
    stp := case when done then nsteps else least(coalesce(q.gstep, 0), nsteps) end;
    st := null;
    if done then status := 'done';
    elsif stp >= 1 then
      status := 'active';
      if stp < nsteps then st := public.world_quest_step_state(uid, q.quest_id); end if;
    else
      ok := c.level >= q.min_level; after_ok := q.after <@ dn;
      if not after_ok and q.kind <> 'main' then
        if coalesce(q.cat, '') like '외전·%' then continue; end if;
        if c.level < q.min_level or not (q.open_req is null or public.world_quest_gate_ok(q.open_req)) or exists (
            select 1 from unnest(q.after) p
             where p = any (allq) and not p = any (dn) and not p = any (prog) and not p = any (avl)) then
          ra := null;
          if coalesce(q.cat, '') like '연담·%' and c.level >= q.min_level and (q.open_req is null or public.world_quest_gate_ok(q.open_req)) then
            ra := (select x from unnest(q.after) x where not x = any (dn) limit 1);
            if (select w.cat from public.world_quests w where w.quest_id = ra) is not distinct from q.cat then ra := null; end if;
            for ri in 1 .. 12 loop
              exit when ra is null or ra = any (prog) or ra = any (avl);
              ra := (select x from public.world_quests w, unnest(w.after) x where w.quest_id = ra and not x = any (dn) limit 1);
            end loop;
            if ra is not null and not (ra = any (prog) or ra = any (avl)) then ra := null; end if;
          end if;
          if ra is not null then
            arr := arr || jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'min_level', q.min_level, 'status', 'locked', 'locked_reason', 'after',
              'after_q', (select jsonb_build_object('id', w.quest_id, 'title', w.title, 'region', m2.region_name, 'lv', w.min_level)
                from public.world_quests w left join public.world_map_regions m2 on m2.region_id = w.region_id where w.quest_id = ra));
            continue;
          end if;
          hidden := hidden + 1; hbs := hbs || jsonb_build_object('a', (select x from unnest(q.after) x where not x = any (dn) limit 1), 'cat', q.cat);
          continue;
        end if;
        arr := arr || jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'min_level', q.min_level, 'status', 'locked', 'locked_reason', 'after',
          'after_q', (select jsonb_build_object('id', w.quest_id, 'title', w.title, 'region', m2.region_name, 'lv', w.min_level)
            from public.world_quests w left join public.world_map_regions m2 on m2.region_id = w.region_id
           where w.quest_id = (select x from unnest(q.after) x where not x = any (dn) limit 1)));
        continue;
      end if;
      gate_ok := q.open_req is null or public.world_quest_gate_ok(q.open_req);
      status := case when ok and after_ok and gate_ok then 'available' else 'locked' end;
      if status = 'available' then st := public.world_quest_step_state(uid, q.quest_id); end if;
    end if;
    if status <> 'done' then vis := vis || q.quest_id::text; end if;
    arr := arr || jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'summary', q.summary,
      'region_id', q.region_id, 'region_name', q.region_name, 'min_level', q.min_level, 'chapter_id', q.chapter_id,
      'status', status, 'side', public.world_quest_is_side(q.kind, q.cat, q.quest_id), 'locked_reason', case when status = 'locked' then case when c.level < q.min_level then 'level' when not gate_ok then 'project' else 'after' end end,
      'open_text', case when status = 'locked' and not gate_ok then public.world_quest_gate_text(q.open_req) end,
      'step', stp, 'steps', nsteps, 'done_at', q.done_at, 'here', q.region_id = here_id,
      'has_epilogue', q.kind = 'main' and done and jsonb_array_length(coalesce(q.epilogue, '[]'::jsonb)) > 0,
      'scenes', (select coalesce(jsonb_agg(jsonb_build_object('step', (e ->> 0)::int, 'title', e -> 1,
                   'goal', case when (e ->> 0)::int <= stp + 1 then e -> 2 else 'null'::jsonb end, 'done', (e ->> 0)::int <= stp) order by k), '[]'::jsonb)
                   from jsonb_array_elements(q.sc) with ordinality t(e, k)),
      'cur', case when st is not null then st - 'title' end,
      'replay', case when done then (select jsonb_build_object('step', rp.step, 'cur', public.world_quest_step_state(uid, q.quest_id) - 'title')
      from public.world_quest_replays rp where rp.owner_id = uid and rp.quest_id = q.quest_id) end);
  end loop;
  out := to_jsonb(arr);
  select coalesce(jsonb_agg(jsonb_build_object('quest_id', g.a, 'title', wq.title, 'n', g.n, 'cats', to_jsonb(g.cats)) order by wq.min_level, g.a), '[]'::jsonb) into hb
    from (select h ->> 'a' a, count(*) n, array_agg(distinct coalesce(nullif(h ->> 'cat', ''), '보조')) cats
            from unnest(hbs) h where h ->> 'a' = any (vis) group by 1) g
    join public.world_quests wq on wq.quest_id = g.a;
  return jsonb_build_object('quests', out, 'hidden', hidden, 'hidden_by', hb, 'here_id', here_id, 'level', c.level, 'side_cap', public.world_quest_side_cap(uid));
end 
$function$;

update public.world_patch_notes set body = body || E'- [퀘스트] 일지에서 연담 이야기가 앞 퀘스트를 여럿 남겨 두고 있어도, 맨 먼저 해야 할 퀘스트를 가리키는 잠긴 칸으로 보이게 했습니다.\n' where note_id = '4.0.0';
insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261216030000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
