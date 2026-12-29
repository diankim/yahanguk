alter table public.world_raids drop constraint if exists world_raids_boss_key_check;
alter table public.world_raids add constraint world_raids_boss_key_check check (boss_key in ('shadow', 'neol', 'pasu') or boss_key like 'isle\_%');
alter table public.world_raid_locks drop constraint if exists world_raid_locks_kind_check;
alter table public.world_raid_locks add constraint world_raid_locks_kind_check check (kind = any (@@LOCK_KINDS@@));
alter table public.world_raid_locks drop constraint if exists world_raid_locks_pkey;
alter table public.world_raid_locks add constraint world_raid_locks_pkey primary key (region_id, kind);

create or replace function public.world_raid_boss_key_rules(p_key text)
 returns jsonb language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
begin
  return case
  when p_key = 'neol' then (public.world_shadow_rules() - 'name' - 'mk2' - 'from' - 'to') || public.world_neol_rules()
  when p_key = 'pasu' then (public.world_shadow_rules() - 'name' - 'mk2' - 'from' - 'to') || (public.world_pasu_rules() - 'pairs' - 'notice')
  when p_key like 'isle\_%' then (public.world_shadow_rules() - 'name' - 'mk2' - 'from' - 'to') || (public.world_isle_rules() -> 'fight_base') || coalesce(public.world_isle_rules() -> 'fights' -> p_key, '{}'::jsonb)
  else public.world_shadow_rules() end;
end $f$;

create or replace function public.world_raid_news(p_key text)
 returns text language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
begin
  return case when p_key = 'neol' then public.world_neol_rules() ->> 'news' when p_key = 'pasu' then public.world_pasu_rules() ->> 'news'
  when p_key like 'isle\_%' then public.world_isle_rules() ->> 'news' else '그림자 소식' end;
end $f$;

create or replace function public.world_raid_special(p_raid uuid, p_uid uuid, p_act text, p_arg text)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare bk text; n int;
begin
  select boss_key into bk from public.world_raids where raid_id = p_raid;
  if p_act = 'bell' then
    if bk <> 'pasu' then raise exception '이 싸움에는 종이 없습니다.' using hint = 'no_act'; end if;
    n := nullif(regexp_replace(coalesce(p_arg, ''), '[^0-9]', '', 'g'), '')::int;
    if n is null or n not between 1 and 4 then raise exception '몇 번째 종을 칠지 고르세요.' using hint = 'bell_n'; end if;
  elsif p_act in ('high', 'side', 'echo') then
    if bk <> 'isle_final' then raise exception '지금은 할 수 없는 행동입니다.' using hint = 'no_act'; end if;
  end if;
  update public.world_raid_members set fx = fx || jsonb_build_object('sp', jsonb_build_object('a', p_act, 'n', n, 't', round(extract(epoch from now())::numeric, 2)))
   where raid_id = p_raid and owner_id = p_uid;
end $f$;

select pg_temp.yh_share('public.world_raid_boss_key_rules(text)');
select pg_temp.yh_share('public.world_raid_news(text)');
select pg_temp.yh_share('public.world_raid_special(uuid, uuid, text, text)');
