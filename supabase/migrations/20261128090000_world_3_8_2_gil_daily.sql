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

create table if not exists public.world_gil_daily (
  owner_id uuid not null references public.world_characters(owner_id) on delete cascade,
  day date not null,
  gil bigint not null,
  at timestamptz not null default now(),
  primary key (owner_id, day)
);
alter table public.world_gil_daily enable row level security;
revoke all on public.world_gil_daily from public, anon, authenticated;
create index if not exists idx_world_gil_daily_day on public.world_gil_daily(day);

do $d$
declare o text;
begin
  select pg_get_userbyid(p.proowner) into o from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'world_housekeeping';
  execute format('grant select, insert, update, delete on public.world_gil_daily to %I', o);
  select pg_get_userbyid(p.proowner) into o from pg_proc p where p.oid = 'public.world_character_purge(uuid)'::regprocedure;
  execute format('grant select, delete on public.world_gil_daily to %I', o);
end $d$;

select pg_temp.yh_fix('world_housekeeping', array[
$a$  delete from public.world_drawing_made where made_at < now() - interval '2 days';$a$,
$a$  delete from public.world_drawing_made where made_at < now() - interval '2 days';
  insert into public.world_gil_daily(owner_id, day, gil, at)
  select c.owner_id, (now() at time zone 'Asia/Seoul')::date, c.gil, now() from public.world_characters c
  on conflict (owner_id, day) do update set gil = excluded.gil, at = excluded.at;
  delete from public.world_gil_daily where day < (now() at time zone 'Asia/Seoul')::date - 120;$a$
]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
$a$  delete from public.world_quest_replays where owner_id = p_uid;$a$,
$a$  delete from public.world_quest_replays where owner_id = p_uid;
  delete from public.world_gil_daily where owner_id = p_uid;$a$
]);

insert into public.world_gil_daily(owner_id, day, gil, at)
select c.owner_id, (now() at time zone 'Asia/Seoul')::date, c.gil, now() from public.world_characters c
on conflict (owner_id, day) do nothing;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261128090000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
