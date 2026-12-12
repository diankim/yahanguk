create table if not exists public.world_village_houses (
  id bigserial primary key, seq int not null unique, village text not null, round int not null, kind text not null,
  nature text not null, job text not null, look int not null default 0, name text not null,
  slots jsonb not null, opened_at timestamptz not null default now(), moved_at timestamptz, left_at timestamptz);
create index if not exists idx_world_village_houses_village on public.world_village_houses (village, moved_at);
create index if not exists idx_world_village_houses_open on public.world_village_houses (seq) where moved_at is null;
create table if not exists public.world_village_contrib (
  house_id bigint not null references public.world_village_houses(id), owner_id uuid not null,
  got jsonb not null default '{}'::jsonb, day date, day_got jsonb not null default '{}'::jsonb, items jsonb not null default '{}'::jsonb,
  share numeric, updated_at timestamptz not null default now(), primary key (house_id, owner_id));
create index if not exists idx_world_village_contrib_owner on public.world_village_contrib (owner_id);
create table if not exists public.world_village_bonds (
  owner_id uuid not null, house_id bigint not null references public.world_village_houses(id), aff int not null default 0, stage int not null default 0,
  talk_day date, gift_day date, ask jsonb, ask_day date, last_at timestamptz, primary key (owner_id, house_id));
create index if not exists idx_world_village_bonds_house on public.world_village_bonds (house_id);
create table if not exists public.world_village_me (
  owner_id uuid primary key, day date, house_id bigint references public.world_village_houses(id), mem jsonb not null default '[]'::jsonb, talks int not null default 0);
create index if not exists idx_world_village_me_house on public.world_village_me (house_id);
create table if not exists public.world_village_lines (k text primary key, lines text[] not null);
do $d$ declare t text; begin
  foreach t in array array['world_village_houses', 'world_village_contrib', 'world_village_bonds', 'world_village_me', 'world_village_lines'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
  end loop;
end $d$;
revoke all on sequence public.world_village_houses_id_seq from public, anon, authenticated;
