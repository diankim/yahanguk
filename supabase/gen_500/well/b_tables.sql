alter table public.world_bijang_runs add column if not exists kind text not null default 'bijang';
alter table public.world_bijang_runs add column if not exists well jsonb not null default '{}'::jsonb;
alter table public.world_bijang_runs alter column map_id drop not null;
alter table public.world_bijang_members add column if not exists well jsonb not null default '{}'::jsonb;
create index if not exists world_bijang_runs_well_live on public.world_bijang_runs(party_id) where kind = 'well' and status <> 'end';

create table if not exists public.world_well_state (
  owner_id uuid primary key,
  lap jsonb not null default '{}'::jsonb,
  box jsonb not null default '[]'::jsonb,
  laps int not null default 0,
  deep int not null default 0,
  best jsonb not null default '{}'::jsonb,
  dash int not null default 0,
  relics jsonb not null default '[]'::jsonb,
  tokens int not null default 0,
  aura_next int not null default 0,
  marks jsonb not null default '[]'::jsonb,
  got jsonb not null default '{}'::jsonb,
  bought jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now());
alter table public.world_well_state add column if not exists got jsonb not null default '{}'::jsonb;
alter table public.world_well_state add column if not exists bought jsonb not null default '[]'::jsonb;
alter table public.world_well_state add column if not exists blade int not null default 0;
alter table public.world_well_state add column if not exists armor int not null default 0;
create table if not exists public.world_well_records (
  week date not null, owner_id uuid not null, size smallint not null, floor int not null, at timestamptz not null default now(),
  primary key (week, owner_id, size));
create index if not exists idx_world_well_records_week on public.world_well_records(week, size, floor desc);
create table if not exists public.world_well_marks (
  id bigserial primary key, floor int not null, owner_id uuid not null, name text not null, words text not null,
  at timestamptz not null default now(), vote_day date, votes int not null default 0, voters uuid[] not null default '{}');
create index if not exists idx_world_well_marks_floor on public.world_well_marks(floor, at desc);
create index if not exists idx_world_well_marks_owner on public.world_well_marks(owner_id);
do $d$ declare t text; x text; begin
  foreach t in array array['world_well_state', 'world_well_records', 'world_well_marks'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    for x in select rolname from pg_roles where rolname like 'fn\_owner%' loop
      execute format('grant select, insert, update, delete on public.%I to %I', t, x);
    end loop;
  end loop;
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' loop
    execute format('grant usage on sequence public.world_well_marks_id_seq to %I', x);
  end loop;
end $d$;
