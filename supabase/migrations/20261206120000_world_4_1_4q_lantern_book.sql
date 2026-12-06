create or replace function pg_temp.yh_sub(p_sig text, p_pairs text[]) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_sig::regprocedure); i int;
begin
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    if (length(d) - length(replace(d, p_pairs[2*i-1], ''))) / length(p_pairs[2*i-1]) <> 1 then
      raise exception '% shape changed at piece %', p_sig, i;
    end if;
    d := replace(d, p_pairs[2*i-1], p_pairs[2*i]);
  end loop;
  execute d;
end $f$;

alter table public.world_lantern_book add column if not exists dup int not null default 0;

select pg_temp.yh_sub('public.world_lantern_rules()', array[
  $a$'body_max', 60,$a$, $a$'body_max', 60, 'dup_open', 2,$a$
]);

select pg_temp.yh_sub('public.world_lantern_catch()', array[
  $a$  k text; opened boolean := false; n int;$a$,
  $a$  k text; opened boolean := false; n int; nk text; dn int;$a$,
  $a$  if not k = any(bk) then bk := bk || k; opened := true; end if;$a$,
  $a$  if not k = any(bk) then bk := bk || k; opened := true; nk := k;
  else
    update public.world_lantern_book set dup = dup + 1 where owner_id = uid returning dup into dn;
    if dn >= coalesce((ru ->> 'dup_open')::int, 2) then
      select (s.v ->> 'key') || ':' || (c.v ->> 'key') into nk
        from jsonb_array_elements(ru -> 'shapes') s(v), jsonb_array_elements(ru -> 'colors') c(v)
       where not ((s.v ->> 'key') || ':' || (c.v ->> 'key')) = any(bk) order by random() limit 1;
      if nk is not null then bk := bk || nk; opened := true; update public.world_lantern_book set dup = 0 where owner_id = uid; end if;
    end if;
  end if;$a$,
  $a$'opened', opened, 'look', k,$a$,
  $a$'opened', opened, 'look', k, 'new_look', nk,$a$
]);

update public.world_patch_notes set body = body || $pn$
- [등불 편지] 이미 열린 모양·색의 등불을 두 번 건질 때마다 등불첩에서 아직 열리지 않은 등 하나가 열립니다(지금까지는 모두 같은 등만 떠돌아 다른 등이 열리지 않았습니다).
$pn$ where note_id = '4.0.0';

do $c$ begin
  if (public.world_lantern_rules() ->> 'dup_open')::int <> 2 then raise exception 'lantern rules not applied'; end if;
end $c$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261206120000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
