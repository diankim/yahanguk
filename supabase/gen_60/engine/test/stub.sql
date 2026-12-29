do $$ begin
  if not exists (select 1 from pg_roles where rolname='fn_owner_field') then create role fn_owner_field; end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then create role service_role; end if;
  if not exists (select 1 from pg_roles where rolname='anon') then create role anon; end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated; end if;
end $$;
create table public.world_quest_progress(owner_id uuid, quest_id text, done_at timestamptz, primary key (owner_id, quest_id));
create table public.world_kin(owner_id uuid primary key, npc text, ended_at timestamptz);
