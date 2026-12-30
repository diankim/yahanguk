do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_quest_report(text)'::regprocedure);
  a := $a$  if coalesce((s.need ->> 'gil')::int, 0) > 0 then
    perform public.world_quest_fee($a$;
  b := $b$  if p_quest = 'hs_byeolchae' and exists (select 1 from public.world_housing h where h.owner_id in (uid, public.world_housing_home(uid))) then s.need := s.need - 'gil'; end if;
  if coalesce((s.need ->> 'gil')::int, 0) > 0 then
    perform public.world_quest_fee($b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'house quest fee'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_app_meta set value = '20261230100000' where key = 'db_version';
