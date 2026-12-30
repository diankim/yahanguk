create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_fix('world_home_rule_count', array[
  $x$when 'yard' then (select coalesce((rooms -> '3' ->> 'size')::int, 0) from public.world_housing where owner_id = p_owner)$x$,
  $x$when 'yard' then (select coalesce((rooms -> '3' ->> 'size')::int, 0) from public.world_housing where owner_id = public.world_housing_home(p_owner))$x$,
  $x$when 'size' then (select max(size) from public.world_housing where owner_id = p_owner)$x$,
  $x$when 'size' then (select max(size) from public.world_housing where owner_id in (p_owner, public.world_housing_home(p_owner)))$x$,
  $x$when 'visits' then (select max(visits_total) from public.world_housing where owner_id = p_owner)$x$,
  $x$when 'visits' then (select max(visits_total) from public.world_housing where owner_id in (p_owner, public.world_housing_home(p_owner)))$x$,
  $x$when 'guest' then (select count(distinct writer_id) from public.world_housing_guestbook where owner_id = p_owner and writer_id <> p_owner)$x$,
  $x$when 'guest' then (select count(distinct writer_id) from public.world_housing_guestbook where owner_id = public.world_housing_home(p_owner) and writer_id not in (p_owner, public.world_housing_home(p_owner)))$x$]);

select pg_temp.yh_fix('world_title_award_check(uuid,text)', array[
  $x$  BEGIN PERFORM public.world_cosmetic_award_check(p_owner_id, p_event_type); EXCEPTION WHEN others THEN NULL; END; RETURN got;$x$,
  $x$  BEGIN PERFORM public.world_cosmetic_award_check(p_owner_id, p_event_type); EXCEPTION WHEN others THEN NULL; END;
  IF p_event_type = 'home' AND coalesce(current_setting('yh.home_mate', true), '') = '' THEN
    PERFORM set_config('yh.home_mate', '1', true);
    PERFORM public.world_title_award_check(x, 'home') FROM (SELECT CASE WHEN s.home_id = p_owner_id THEN s.mate_id ELSE s.home_id END x FROM public.world_housing_shared s WHERE s.home_id = p_owner_id OR s.mate_id = p_owner_id) m WHERE m.x IS NOT NULL;
    PERFORM set_config('yh.home_mate', '', true);
  END IF;
  RETURN got;$x$]);

select public.world_title_award_check(s.mate_id, 'home'), public.world_title_award_check(s.home_id, 'home') from public.world_housing_shared s;

update public.world_app_meta set value = '20261230080000' where key = 'db_version';
