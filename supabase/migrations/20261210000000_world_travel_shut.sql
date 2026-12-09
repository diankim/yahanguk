do $m$
declare d text; o text;
begin
  d := pg_get_functiondef('public.world_travel_plan(uuid,text,integer)'::regprocedure);
  o := $a$  nn := cardinality(ids);$a$;
  if position(o in d) = 0 then raise exception 'world_travel_plan shape changed (nn)'; end if;
  d := replace(d, o, o || $a$
  sh := public.world_region_shut(p_uid);
  SELECT coalesce(array_agg(k), '{}') INTO dsh FROM jsonb_object_keys(public.world_domain_rules()) k WHERE NOT public.world_domain_open(p_uid, k);$a$);
  o := $a$CONTINUE WHEN v IS NULL OR done[v] OR (lv[v] > p_lv);$a$;
  if position(o in d) = 0 then raise exception 'world_travel_plan shape changed (continue)'; end if;
  d := replace(d, o, $a$CONTINUE WHEN v IS NULL OR done[v] OR (lv[v] > p_lv) OR (v <> ti AND (ids[v] = ANY (sh) OR terr[v] = ANY (dsh)));$a$);
  o := $a$DECLARE c public.world_characters%rowtype;$a$;
  if position(o in d) = 0 then raise exception 'world_travel_plan shape changed (declare)'; end if;
  d := replace(d, o, $a$DECLARE sh text[]; dsh text[]; c public.world_characters%rowtype;$a$);
  o := $a$레벨이 모자란 지역이 길을 막고 있습니다.$a$;
  if position(o in d) = 0 then raise exception 'world_travel_plan shape changed (msg)'; end if;
  d := replace(d, o, $a$레벨이 모자라거나 아직 열리지 않은 지역이 길을 막고 있습니다.$a$);
  execute d;
end $m$;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 9일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 9일' || E' 업데이트\n' else '' end
  || $n$- [이동] 아직 열리지 않은 지역은 지나가는 길로도 쓰지 않습니다(지도에 보이는 길과 같게).
$n$ where note_id = '4.0.0' and position('[이동] 아직 열리지 않은 지역은 지나가는' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261210000000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
