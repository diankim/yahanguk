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
update public.world_patch_notes set body = body || E'\n## 12월 16일 업데이트\n\n- [세력] 세력을 떠나면 캐릭터 › 세력의 대세력 칸에 다시 가입할 수 있을 때까지 남은 시간이 보입니다.\n- [화면] 단추나 칸을 여러 번 누를 때 글자가 드래그되어 선택되지 않게 했습니다. 채팅·귓속말·알림·서신·패치노트·제보 글은 예전처럼 드래그해 복사할 수 있습니다.\n- [싸움 화면] 파티 칸의 차례·끝·이김·쓰러짐·달아남·빠짐을 글자 대신 아이콘으로 보이고, 순번 동그라미 숫자의 흰 테를 없앴습니다.\n' where note_id = '4.0.0';
insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261216010000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
