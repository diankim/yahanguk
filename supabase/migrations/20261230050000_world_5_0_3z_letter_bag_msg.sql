do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_letter_claim(bigint)'::regprocedure);
  a := $a$'가방이 가득 찼습니다. 가방을 비운 뒤 받으세요. (% / %칸)', public.world_bag_count(inv, uid), lim;$a$;
  b := $b$'가방이 가득 찼습니다. 가방을 비운 뒤 받으세요. (% / %칸)', public.world_bag_count(inv, uid) - (lim - c.bag_capacity - case when c.major_faction_id = 'river_alliance' then 6 else 0 end), c.bag_capacity + case when c.major_faction_id = 'river_alliance' then 6 else 0 end;$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'letter bag msg'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_app_meta set value = '20261230050000' where key = 'db_version';
