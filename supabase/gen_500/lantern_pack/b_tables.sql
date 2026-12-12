create table if not exists public.world_mentor_gifts (
  id bigserial primary key,
  buyer_id uuid not null,
  pack text not null,
  feast_id bigint,
  recv_id uuid,
  refund int not null default 0,
  status text not null default 'wait' check (status in ('wait', 'sent', 'back')),
  created_at timestamptz not null default now(),
  done_at timestamptz
);
create index if not exists idx_world_mentor_gifts_buyer on public.world_mentor_gifts(buyer_id);
create index if not exists idx_world_mentor_gifts_recv on public.world_mentor_gifts(recv_id);
create index if not exists idx_world_mentor_gifts_wait on public.world_mentor_gifts(id) where status = 'wait';
create table if not exists public.world_mentor_gift_day (
  owner_id uuid not null,
  day date not null,
  buys int not null default 0,
  feasts int not null default 0,
  recv int not null default 0,
  recv_feast int not null default 0,
  primary key (owner_id, day)
);
do $g$
declare t text;
begin
  foreach t in array array['world_mentor_gifts', 'world_mentor_gift_day'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to fn_owner_field', t);
  end loop;
  revoke all on sequence public.world_mentor_gifts_id_seq from public, anon, authenticated;
  grant usage on sequence public.world_mentor_gifts_id_seq to fn_owner_field;
end $g$;
