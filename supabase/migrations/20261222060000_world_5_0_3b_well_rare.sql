do $m$
declare d text; o text; n text;
begin
  d := pg_get_functiondef('public.world_event_char_apply()'::regprocedure);
  o := $o$then rare := public.world_outfit_rules() ->> 'box'; end if;$o$;
  n := $o$then rare := public.world_outfit_rules() ->> 'box'; end if;
  if k = 'combat' and coalesce((p ->> 'well')::boolean, false) then rare := null; end if;$o$;
  if position(o in d) = 0 then raise exception 'anchor box'; end if;
  if position($o$(p ->> 'well')::boolean, false) then rare := null$o$ in d) > 0 then raise exception 'already'; end if;
  execute replace(d, o, n);
end $m$;

update public.world_patch_notes set body = body || E'\n- [깊은 우물] 우물 속 요괴에게서 희귀 전리품과 옷 꾸러미가 나오던 것을 막았습니다.'
 where note_id = '5.0.0' and position('우물 속 요괴에게서 희귀 전리품' in body) = 0;
