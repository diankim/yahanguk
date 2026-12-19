alter table public.world_kin add column if not exists rooms integer[];
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_housing_roam(text,integer[],text,uuid)'::regprocedure);
  n := replace(d, $a$if p_what not in ('pet', 'look') then$a$, $a$if p_what not in ('pet', 'look', 'kin') then$a$);
  n := replace(n, $a$  if p_what = 'look' then
    update public.world_housing set look_rooms = rs, updated_at = now() where owner_id = home;
  else$a$, $a$  if p_what = 'look' then
    update public.world_housing set look_rooms = rs, updated_at = now() where owner_id = home;
  elsif p_what = 'kin' then
    update public.world_kin set rooms = rs, updated_at = now() where owner_id = uid and npc is not null and ended_at is null;
    if not found then raise exception '맺은 백년지기가 없습니다.'; end if;
  else$a$);
  if n = d or position($a$elsif p_what = 'kin'$a$ in n) = 0 or position($a$'look', 'kin'$a$ in n) = 0 then raise exception 'roam kin patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_kin_home(uuid,uuid)'::regprocedure);
  n := replace(d, $a$'room', public.world_housing_room_eff(p_home, k.room), 'mine'$a$, $a$'room', public.world_housing_room_eff(p_home, k.room), 'rooms', to_jsonb(k.rooms), 'mine'$a$);
  if n = d then raise exception 'kin_home patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_kin_room_set(integer)'::regprocedure);
  n := replace(d, $a$update public.world_kin set room = p_room, updated_at = now()$a$, $a$update public.world_kin set room = p_room, rooms = null, updated_at = now()$a$);
  if n = d then raise exception 'kin_room_set patch failed'; end if;
  execute n;
end $$;
update public.world_app_meta set value = '20261220000000' where key = 'db_version';
