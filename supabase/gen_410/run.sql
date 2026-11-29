select fight_id as f, leader_id as u from world_gw_fights where status = 'fight' order by start_at desc limit 1 \gset
select set_config('yh.tf', :'f', false), set_config('yh.tu', :'u', false) \gset x_
do $d$ declare f uuid := current_setting('yh.tf')::uuid; u uuid := current_setting('yh.tu')::uuid; i int := 0; st text;
begin
  loop
    select status into st from world_gw_fights where fight_id = f;
    exit when st <> 'fight' or i > 400;
    update world_gw_members set act = '{"a":"attack"}'::jsonb where fight_id = f and owner_id = u and out_rounds = 0 and act is null;
    update world_gw_fights set round_ends_at = now() - interval '1 second' where fight_id = f;
    perform world_gw_resolve(f);
    i := i + 1;
  end loop;
end $d$;
select status, round, hp, max_hp from world_gw_fights where fight_id = :'f';
select name, bot is not null bot, hp, falls, acts, dmg, heal, items_used from world_gw_members where fight_id = :'f' order by joined_at;
select kind, count(*) from world_gw_log where fight_id = :'f' group by 1 order by 2 desc;
select round, kind, left(text, 90) from world_gw_log where fight_id = :'f' and kind in ('bad','miss','skill') order by id limit 25;
