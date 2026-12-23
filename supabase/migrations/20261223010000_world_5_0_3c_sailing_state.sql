create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
create or replace function public.world_sailing_to(p_uid uuid)
returns text language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select coalesce(public.world_trade_rules() -> 'ports' -> v.to_port ->> 'name', v.to_port)
    from public.world_trade_aboard a join public.world_trade_voyages v on v.voyage_id = a.voyage_id
   where a.owner_id = p_uid and v.status in ('sail', 'raid')
   order by v.voyage_id desc limit 1
$f$;
revoke all on function public.world_sailing_to(uuid) from public, anon, authenticated;
grant execute on function public.world_sailing_to(uuid) to fn_owner_social, fn_owner_field;

do $m$
declare d text; o text;
begin
  d := pg_get_functiondef('public.world_party_overview()'::regprocedure);
  o := $o$'traveling', c.travel_destination, 'downed'$o$;
  if position(o in d) = 0 then raise exception 'anchor party'; end if;
  execute replace(d, o, $o$'traveling', c.travel_destination, 'sailing', public.world_sailing_to(c.owner_id), 'downed'$o$);
  d := pg_get_functiondef('public.world_character_card(uuid)'::regprocedure);
  o := $o$'traveling', c.travel_arrives_at is not null and c.travel_arrives_at > now(),$o$;
  if position(o in d) = 0 then raise exception 'anchor card'; end if;
  execute replace(d, o, o || $o$ 'sailing', public.world_sailing_to(c.owner_id),$o$);
  d := pg_get_functiondef('public.world_friend_overview()'::regprocedure);
  o := $o$'traveling', c.travel_arrives_at is not null and c.travel_arrives_at > now())$o$;
  if position(o in d) = 0 then raise exception 'anchor friend'; end if;
  execute replace(d, o, $o$'traveling', c.travel_arrives_at is not null and c.travel_arrives_at > now(), 'sailing', public.world_sailing_to(c.owner_id))$o$);
end $m$;


do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;

update public.world_patch_notes set body = body || E'\n\n## 12월 23일 업데이트\n- [파티] 파티원·조사원 카드·친구 목록에 항해 중인 사람이 「항해 중」으로 보이도록 했습니다.'
 where note_id = '5.0.0' and position('## 12월 23일 업데이트' in body) = 0;
