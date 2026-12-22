create or replace function public.world_snowfest_rules()
returns jsonb language plpgsql immutable set search_path to '' as $f$
begin
  return '{"name": "눈맞이축제", "hanja": "迎雪祭", "tree": "설등나무", "region": "hq_yard", "place": "야행국 본부 정청", "start": "2026-12-24", "end": "2026-12-31",
    "rewards": [{"n": 1, "kind": "pet", "id": "nm_snow_baby", "name": "아기 눈사람"}, {"n": 4, "kind": "mount", "id": "nm_bell_deer", "name": "방울 눈사슴"}],
    "bgm": "festival:snow", "scene": "snowfest", "cap": 40,
    "intro": "섣달 그믐 무렵 첫눈을 맞으며 한 해를 보내는 축제입니다. 정청 마당에 선 설등나무에 등불과 방울을 하나씩 달아, 올해 내린 눈송이들이 길을 잃지 않고 내려앉게 돕습니다.",
    "lore": ["옛사람들은 섣달 끝에 내리는 첫눈을 「눈어미」가 보낸다고 믿었다. 눈어미는 하늘 끝 흰 들에서 한 해 내내 눈송이를 지어 두는 할미인데, 송이마다 그해 사람들이 서로를 부른 목소리가 하나씩 담긴다고 했다.",
      "눈어미는 해가 저무는 그믐 무렵이 되면 지어 둔 눈을 방울 사슴이 끄는 수레에 싣고 땅으로 내려보냈다. 밤이 깊고 땅이 어두우면 눈송이들은 어디에 내려앉아야 할지 몰라 허공을 헤매다 녹아 버렸다. 그러면 그해 불린 이름들도 아무 데도 닿지 못한 채 흩어진다고 했다.",
      "어느 해 섣달 그믐, 한 마을 사람들이 겨울에도 잎을 떨구지 않는 늘푸른나무에 작은 등불을 걸었다. 바람이 불 때마다 소리가 나도록 가지 끝에 방울도 달았다. 불빛을 보고 방울 소리를 들은 눈송이들이 그 마을로 내려앉았고, 이듬해 그 마을에는 아픈 사람도, 길 잃은 사람도 없었다고 한다.",
      "그 뒤로 사람들은 해마다 첫눈 무렵이면 푸른 나무에 등불과 방울을 달고 「여기 우리가 있다」고 알렸다. 정청은 이 나무를 설등나무라 부르며 본부 마당에 한 그루를 세운다. 조사원들은 하루에 장식 하나씩을 걸고, 그 아래에서 서로의 이름을 한 번씩 불러 준다."]}'::jsonb;
end $f$;

create table if not exists public.world_snowfest_days (
  owner_id uuid not null,
  day date not null,
  at timestamptz not null default now(),
  primary key (owner_id, day)
);
create index if not exists idx_world_snowfest_days_day on public.world_snowfest_days (day, at desc);
alter table public.world_snowfest_days enable row level security;
revoke all on public.world_snowfest_days from public, anon, authenticated;

insert into public.world_pet_species(pet_id, pet_name, grade, kind, likes, how, sort, egg)
values ('nm_snow_baby', '아기 눈사람', 3, 'ward', 'treat_rice', '눈맞이축제 설등나무에 처음 장식을 단다', 105, false)
on conflict (pet_id) do nothing;
insert into public.world_pet_sources(source, pet_id) values ('event:snowfest', 'nm_snow_baby') on conflict do nothing;

insert into public.world_mount_catalog(mount_id, mount_name, speed_multiplier, unlock_level, unlock_reputation, price, description, tier, passenger_capacity, fare_tokens, fare_free, acquire_method)
values ('nm_bell_deer', '방울 눈사슴', 2.00, 1, 0, 0, '눈어미의 수레를 끌던 사슴 가운데 막내. 목에 단 금방울이 걸음마다 짤랑이고, 지나간 자리에 잔눈이 흩날린다.', '영물', 2, 1, false, 'event')
on conflict (mount_id) do nothing;

do $$
declare d text := pg_get_functiondef('public.world_scene_folks(jsonb)'::regprocedure);
  o1 text := $a$public.world_scene_folks(p_rows jsonb)$a$;
  o2 text := $b$cap int := (public.world_scene_rules() ->> 'cap')::int;$b$;
begin
  if (length(d) - length(replace(d, o1, ''))) <> length(o1) or (length(d) - length(replace(d, o2, ''))) <> length(o2) then raise exception 'scene_folks anchor not found once'; end if;
  execute replace(replace(d, o1, 'public.world_scene_folks(p_rows jsonb, p_cap integer)'), o2, $c$cap int := coalesce(p_cap, (public.world_scene_rules() ->> 'cap')::int);$c$);
end $$;
revoke all on function public.world_scene_folks(jsonb, integer) from public, anon, authenticated;

create or replace function public.world_snowfest_view()
returns jsonb language plpgsql stable security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_snowfest_rules(); today date := (now() at time zone 'Asia/Seoul')::date;
  c public.world_characters%rowtype; n int; done boolean; here boolean; nxt jsonb; cnt int; fk jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  select count(*) into cnt from public.world_snowfest_days where day = today;
  select count(*), coalesce(bool_or(day = today), false) into n, done from public.world_snowfest_days where owner_id = uid;
  here := c.location = ru ->> 'place';
  select x into nxt from jsonb_array_elements(ru -> 'rewards') x where (x ->> 'n')::int > n order by (x ->> 'n')::int limit 1;
  fk := public.world_scene_folks(
      (case when here and not done then jsonb_build_array(jsonb_build_object('id', uid, 'role', 'watch')) else '[]'::jsonb end)
      || coalesce((select jsonb_agg(jsonb_build_object('id', d.owner_id, 'n', jsonb_build_object('hung', 1)) order by (d.owner_id = uid) desc, d.at desc)
                     from (select * from public.world_snowfest_days where day = today order by (owner_id = uid) desc, at desc limit (ru ->> 'cap')::int) d), '[]'::jsonb), (ru ->> 'cap')::int);
  fk := jsonb_set(fk, '{more}', to_jsonb(greatest(0, cnt + (case when here and not done then 1 else 0 end) - jsonb_array_length(fk -> 'list'))));
  return jsonb_build_object('now', now(), 'rules', ru, 'today', today,
    'status', case when today < (ru ->> 'start')::date then 'soon' when today > (ru ->> 'end')::date then 'done' else 'live' end,
    'here', here, 'done', done, 'n', n, 'next', nxt, 'count', cnt, 'folks', fk);
end $f$;

create or replace function public.world_snowfest_hang()
returns jsonb language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_snowfest_rules(); today date := (now() at time zone 'Asia/Seoul')::date;
  c public.world_characters%rowtype; n int; r jsonb; got jsonb := '[]'::jsonb;
begin
  perform public.world_seal_guard();
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_travel_guard('장식 달기');
  if today < (ru ->> 'start')::date or today > (ru ->> 'end')::date then raise exception '% 12월 24일부터 31일까지 열립니다.', public.world_josa(ru ->> 'name', '은', '는'); end if;
  select * into c from public.world_characters where owner_id = uid for update;
  if c.location is distinct from ru ->> 'place' then raise exception '%에 있어야 %에 장식을 달 수 있습니다.', ru ->> 'place', ru ->> 'tree'; end if;
  if c.downed_at is not null then raise exception '쓰러진 채로는 장식을 달 수 없습니다.'; end if;
  insert into public.world_snowfest_days(owner_id, day) values (uid, today) on conflict do nothing;
  if not found then raise exception '오늘은 이미 장식을 달았습니다. 내일 다시 달 수 있습니다.' using hint = 'snowfest_done'; end if;
  select count(*) into n from public.world_snowfest_days where owner_id = uid;
  for r in select x from jsonb_array_elements(ru -> 'rewards') x where (x ->> 'n')::int = n loop
    if r ->> 'kind' = 'pet' then
      perform public.world_pet_grant(uid, r ->> 'id', 'event:snowfest', false);
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (uid, 'reward', (ru ->> 'name') || ' · ' || (r ->> 'name'), '설등나무 아래 굴려 둔 눈덩이가 등불을 받고 깨어나 동무가 되었습니다. 캐릭터 › 별채에서 만날 수 있습니다.', jsonb_build_object('pet_id', r ->> 'id', 'snowfest', true));
    elsif r ->> 'kind' = 'mount' then
      insert into public.world_owned_mounts(owner_id, mount_id) values (uid, r ->> 'id') on conflict do nothing;
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (uid, 'reward', (ru ->> 'name') || ' · ' || (r ->> 'name'), '방울 소리를 따라 내려온 막내 사슴이 곁에 머물게 되었습니다. 이동 화면의 「가진 탈것」에서 탈 수 있습니다.', jsonb_build_object('mount_id', r ->> 'id', 'snowfest', true));
    end if;
    got := got || jsonb_build_array(r);
  end loop;
  return public.world_snowfest_view() || jsonb_build_object('got', got);
end $f$;

revoke all on function public.world_snowfest_rules() from public, anon, authenticated;
grant execute on function public.world_snowfest_rules() to authenticated;
revoke all on function public.world_snowfest_view() from public, anon, authenticated;
grant execute on function public.world_snowfest_view() to authenticated;
revoke all on function public.world_snowfest_hang() from public, anon, authenticated;
grant execute on function public.world_snowfest_hang() to authenticated;

do $$
declare d text := pg_get_functiondef('public.world_character_purge(uuid)'::regprocedure);
  o text := $a$  delete from public.world_mentor_posts where owner_id = p_uid;$a$;
begin
  if (length(d) - length(replace(d, o, ''))) <> length(o) then raise exception 'purge anchor not found once'; end if;
  execute replace(d, o, o || E'\n  delete from public.world_snowfest_days where owner_id = p_uid;');
end $$;

update public.world_app_meta set value = '20261223000000' where key = 'db_version';
