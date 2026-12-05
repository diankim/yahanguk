do $m$
declare d text := pg_get_functiondef('public.world_project_brief(uuid)'::regprocedure);
  a text := E'  for x, v in select e.key, e.value from jsonb_each(public.world_project_rules() -> ''projects'') e loop';
  b text := E'  if public.world_project_day_pts(p_uid, today) < (public.world_project_rules() -> ''pay'' ->> ''day_cap'')::int then\n' || a;
  e1 text := E'  end loop;\n  return jsonb_build_object(''here''';
  e2 text := E'  end loop;\n  end if;\n  return jsonb_build_object(''here''';
begin
  if position(a in d) = 0 or position(e1 in d) = 0 then raise exception 'world_project_brief shape changed'; end if;
  d := replace(replace(d, a, b), e1, e2);
  execute d;
end $m$;

update public.world_patch_notes set body = body || $pn$
- [알림 점] 권역 인연·연담·사업에서 오늘 받을 수 있는 몫을 다 채운 날에는 빨간 점·「보고 가능」 표시·채집터 「사업」 칩이 뜨지 않습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205170000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
