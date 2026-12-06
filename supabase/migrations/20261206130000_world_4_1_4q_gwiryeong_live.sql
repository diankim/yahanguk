create or replace function public.world_gwiryeong_full()
 returns boolean
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare ru jsonb := public.world_gwiryeong_rules();
begin
  return (select count(*) from public.world_gwiryeong_plants p where p.ended is null)
    >= greatest(1, (select count(distinct s.owner_id) from public.world_character_statuses s where s.status_key = 'yohwa')::int / (ru ->> 'cap_div')::int);
end $function$;

update public.world_patch_notes set body = body || $pn$
- [귀령초] 서버 전체로 나오는 수를 그동안 나온 수가 아니라 지금 남아 있는 귀령초 수로 셉니다. 요화를 푸는 데 쓰였거나 시든 귀령초는 더 이상 자리를 차지하지 않습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261206130000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
