create or replace function pg_temp.yh_fix_all(p_fn regprocedure, p_old text, p_new text, p_n int) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_fn); n int;
begin
  n := (length(d) - length(replace(d, p_old, ''))) / length(p_old);
  if n <> p_n then raise exception 'yh_fix_all % : % 번 나옴(기대 %) — %', p_fn, n, p_n, left(p_old, 60); end if;
  execute replace(d, p_old, p_new);
end $f$;
select pg_temp.yh_fix_all('public.world_faction_snapshot()'::regprocedure,
  $o$if c.major_faction_id is null then return jsonb_build_object('faction_id', null); end if;$o$,
  $n$if c.major_faction_id is null then
    return jsonb_build_object('faction_id', null,
      'rejoin_at', (select max(e.created_at) + interval '12 hours' from public.world_events e
                     where e.actor_id = uid and e.event_type = 'faction' and e.payload ->> 'left' = 'true' and e.created_at > now() - interval '12 hours'));
  end if;$n$, 1);
update public.world_patch_notes set body = body || E'\n## 12월 16일 업데이트\n\n- [세력] 세력을 떠나면 캐릭터 › 세력의 대세력 칸에 다시 가입할 수 있을 때까지 남은 시간이 보입니다.\n' where note_id = '4.0.0';
insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261216010000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
