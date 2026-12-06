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

select pg_temp.yh_sub('public.world_project_view(text)', array[
  $a$'own_cap', case when rw = 'merit' then (r -> 'pay' ->> 'own_cap')::int end),$a$,
  $a$'own_cap', case when c.major_faction_id is not null and public.world_project_role(uid, 'f:' || c.major_faction_id) = 'member' then (r -> 'pay' ->> 'own_cap')::int end,
      'own', coalesce((select case when x.day = today then x.day_pts else 0 end from public.world_project_contrib x where x.project_key = 'f:' || c.major_faction_id and x.owner_id = uid), 0)),$a$
]);

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261206140000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
