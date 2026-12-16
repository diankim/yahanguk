create or replace function public.world_mb_on(p_boss text)
 returns boolean language sql immutable set search_path = ''
as $f$ select coalesce(public.world_boss_rules() -> p_boss ->> 'engine', '') = 'mb' $f$;

create or replace function public.world_mb_step(p_rb jsonb, p_cell integer, p_dir text)
 returns integer language plpgsql immutable set search_path = ''
as $f$
declare base int := coalesce((p_rb -> 'sub' ->> 'base')::int, 100); s boolean := p_cell > base; w int; h int; i int; x int; y int; t int; tx int; ty int; dx int; dy int;
begin
  if p_cell is null then return null; end if;
  if s then w := (p_rb -> 'sub' ->> 'w')::int; h := (p_rb -> 'sub' ->> 'h')::int; i := p_cell - base - 1;
  else w := (p_rb ->> 'w')::int; h := (p_rb ->> 'h')::int; i := p_cell - 1; end if;
  x := i % w; y := i / w;
  if p_dir in ('N', 'S', 'E', 'W') then dx := case p_dir when 'E' then 1 when 'W' then -1 else 0 end; dy := case p_dir when 'S' then 1 when 'N' then -1 else 0 end;
  else
    t := substr(p_dir, 2)::int - 1; tx := t % (p_rb ->> 'w')::int; ty := t / (p_rb ->> 'w')::int;
    if s then return null; end if;
    dx := sign(tx - x); dy := sign(ty - y);
    if abs(tx - x) >= abs(ty - y) then dy := 0; else dx := 0; end if;
    if left(p_dir, 1) = 'A' then dx := -dx; dy := -dy; if dx = 0 and dy = 0 then return null; end if; end if;
    if dx = 0 and dy = 0 then return null; end if;
  end if;
  x := x + dx; y := y + dy;
  if x < 0 or y < 0 or x >= w or y >= h then return null; end if;
  return case when s then base else 0 end + y * w + x + 1;
end $f$;

create or replace function public.world_mb_kind(p_rb jsonb, p_b jsonb, p_cell integer)
 returns text language plpgsql immutable set search_path = ''
as $f$
declare k text;
begin
  if p_cell is null then return 'off'; end if;
  if coalesce(p_rb -> 'block', '[]'::jsonb) @> to_jsonb(p_cell) then return 'block'; end if;
  for k in select jsonb_object_keys(coalesce(p_rb -> 'fall', '{}'::jsonb)) loop
    if p_rb -> 'fall' -> k -> 'cells' @> to_jsonb(p_cell) then return 'fall:' || k; end if;
  end loop;
  if coalesce(p_b -> 'gone', '[]'::jsonb) @> to_jsonb(p_cell) then return 'fall:' || coalesce(p_rb ->> 'gone_fall', 'out'); end if;
  return 'floor';
end $f$;

create or replace function public.world_mb_nb(p_rb jsonb, p_b jsonb, p_cell integer)
 returns integer[] language sql immutable set search_path = ''
as $f$ select coalesce(array_agg(z order by z), '{}') from (select public.world_mb_step(p_rb, p_cell, d) z from unnest(array['N', 'S', 'E', 'W']) d) v
  where z is not null and (public.world_mb_kind(p_rb, p_b, z) = 'floor'
    or (public.world_mb_kind(p_rb, p_b, z) like 'fall:%' and coalesce((p_rb -> 'fall' -> substr(public.world_mb_kind(p_rb, p_b, z), 6) ->> 'enter')::boolean, false))) $f$;

create or replace function public.world_mb_dist(p_rb jsonb, p_a integer, p_b integer)
 returns integer language sql immutable set search_path = ''
as $f$ select case when p_a is null or p_b is null or (p_a > coalesce((p_rb -> 'sub' ->> 'base')::int, 100)) <> (p_b > coalesce((p_rb -> 'sub' ->> 'base')::int, 100)) then 99
  when p_a > coalesce((p_rb -> 'sub' ->> 'base')::int, 100) then abs((p_a - (p_rb -> 'sub' ->> 'base')::int - 1) / (p_rb -> 'sub' ->> 'w')::int - (p_b - (p_rb -> 'sub' ->> 'base')::int - 1) / (p_rb -> 'sub' ->> 'w')::int)
    + abs((p_a - (p_rb -> 'sub' ->> 'base')::int - 1) % (p_rb -> 'sub' ->> 'w')::int - (p_b - (p_rb -> 'sub' ->> 'base')::int - 1) % (p_rb -> 'sub' ->> 'w')::int)
  else abs((p_a - 1) / (p_rb ->> 'w')::int - (p_b - 1) / (p_rb ->> 'w')::int) + abs((p_a - 1) % (p_rb ->> 'w')::int - (p_b - 1) % (p_rb ->> 'w')::int) end $f$;

create or replace function public.world_mb_hurt_mul(p_fight uuid, p_uid uuid)
 returns numeric language plpgsql stable security definer set search_path = pg_catalog, public
as $f$
declare rb jsonb := public.world_boss_fight_rules(p_fight) -> 'board'; f public.world_gw_fights%rowtype; m public.world_gw_members%rowtype; v numeric := 1;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found then return 1; end if;
  if m.pos is not null and coalesce((f.board -> 'mark' ->> m.pos::text)::int, -1) >= f.round then v := v * (1 + coalesce((rb ->> 'mark_hurt')::numeric, 20) / 100.0); end if;
  v := v * (1 + coalesce(m.gval, 0) * coalesce((rb -> 'stack' ->> 'hurt')::numeric, 0) / 100.0);
  v := v * (1 + jsonb_array_length(coalesce(f.board -> 'mimic' -> 'atk', '[]'::jsonb)) * coalesce((rb -> 'mimic' ->> 'atk')::numeric, 0) / 100.0);
  return v;
end $f$;

create or replace function public.world_mb_dmg(p_fight uuid, p_uid uuid, p_raw numeric, p_round integer, p_why text, p_guardable boolean)
 returns integer language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare m public.world_gw_members%rowtype; f public.world_gw_fights%rowtype; br jsonb := public.world_boss_fight_rules(p_fight);
begin
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found or m.out_rounds > 0 or m.rest then return 0; end if;
  select * into f from public.world_gw_fights where fight_id = p_fight;
  return public.world_gw_hurt(p_fight, p_uid, round(p_raw * coalesce((br -> 'board' ->> 'mech_mul')::numeric, 1) * (1 + coalesce((br ->> 'enrage')::numeric, 0) * f.enrage)
    * public.world_mb_hurt_mul(p_fight, p_uid) * (1 - coalesce((m.stats ->> 'solo_guard')::numeric, 0) / 100.0)
    * case when p_guardable and coalesce(m.act ->> 'a', 'guard') in ('guard', 'brace') then 0.5 else 1 end)::int, p_round, p_why);
end $f$;

create or replace function public.world_mb_fall(p_fight uuid, p_uid uuid, p_kind text, p_round integer, p_why text)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; fk jsonb := rb -> 'fall' -> p_kind; m public.world_gw_members%rowtype;
  f public.world_gw_fights%rowtype; story boolean; to_c int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid for update;
  if not found or m.out_rounds > 0 then return; end if;
  story := f.mode = 'story';
  if fk is null or coalesce(fk ->> 'to', 'out') = 'out' then
    if story or (fk ->> 'hp') is not null then
      perform public.world_gw_say(p_fight, p_round, 'bad', m.name || ' — ' || p_why || ' ' || coalesce(fk ->> 'near', '떨어질 뻔했다가 간신히 버텼습니다.'));
      perform public.world_gw_hurt(p_fight, p_uid, coalesce((fk ->> 'hp')::int, (rb ->> 'fall_hp')::int, 40), p_round, p_why);
      to_c := (select c from jsonb_array_elements_text(rb -> 'start') s(c0), lateral (select c0::int c) z order by public.world_mb_dist(rb, c, m.pos), c limit 1);
      update public.world_gw_members set prev = pos::text, pos = to_c where fight_id = p_fight and owner_id = p_uid;
      perform public.world_gw_pushed(p_fight, p_uid, p_round);
      return;
    end if;
    update public.world_gw_members set out_rounds = 9999, rest = false, falls = falls + 1 where fight_id = p_fight and owner_id = p_uid;
    update public.world_gw_fights set board = jsonb_set(coalesce(board, '{}'::jsonb), '{fell}', coalesce(board -> 'fell', '[]'::jsonb) || to_jsonb(p_uid::text)) where fight_id = p_fight;
    perform public.world_gw_pushed(p_fight, p_uid, p_round);
    perform public.world_gw_say(p_fight, p_round, 'bad', m.name || ' — ' || p_why || ' ' || coalesce(fk ->> 'lost', '떨어졌습니다.') || ' 이 싸움에는 다시 돌아올 수 없습니다.');
    return;
  end if;
  if story then perform public.world_gw_hurt(p_fight, p_uid, coalesce((rb ->> 'fall_hp')::int, 40), p_round, p_why); select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid; end if;
  if fk ->> 'to' = 'inside' then
    update public.world_gw_members set prev = pos::text, pos = null, out_rounds = 9000, rest = false, act = null where fight_id = p_fight and owner_id = p_uid;
  else
    to_c := (rb -> 'sub' ->> 'start')::int;
    update public.world_gw_members set prev = pos::text, pos = to_c, rest = false where fight_id = p_fight and owner_id = p_uid;
  end if;
  update public.world_gw_fights set board = jsonb_set(coalesce(board, '{}'::jsonb), '{inside}', coalesce(board -> 'inside', '{}'::jsonb)
    || jsonb_build_object(p_uid::text, jsonb_build_object('k', p_kind, 'left', case when story then coalesce((fk ->> 'story_rounds')::int, 2) else (fk ->> 'rounds')::int end,
      'w', f.mode = 'ultimate' and coalesce(f.board ->> 'wipe', '') = 'on'))) where fight_id = p_fight;
  perform public.world_gw_pushed(p_fight, p_uid, p_round);
  perform public.world_gw_say(p_fight, p_round, 'bad', m.name || ' — ' || p_why || ' ' || (fk ->> 'say'));
end $f$;

create or replace function public.world_mb_free(p_fight uuid, p_uid uuid, p_round integer, p_by text)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare rb jsonb := public.world_boss_fight_rules(p_fight) -> 'board'; f public.world_gw_fights%rowtype; m public.world_gw_members%rowtype; k text; fk jsonb; c int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  k := f.board -> 'inside' -> p_uid::text ->> 'k';
  if k is null then return; end if;
  fk := rb -> 'fall' -> k;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  select z into c from jsonb_array_elements_text(fk -> 'back') with ordinality v(z0, o), lateral (select z0::int z) zz
   where public.world_mb_kind(rb, f.board, z) = 'floor' order by (select count(*) from public.world_gw_members y where y.fight_id = p_fight and y.pos = z), o limit 1;
  update public.world_gw_members set pos = coalesce(c, (rb -> 'start' ->> 0)::int), prev = null, out_rounds = 0, rest = false where fight_id = p_fight and owner_id = p_uid;
  update public.world_gw_fights set board = jsonb_set(board, '{inside}', (board -> 'inside') - p_uid::text) where fight_id = p_fight;
  perform public.world_gw_say(p_fight, p_round, 'good', m.name || ' — ' || coalesce(p_by, '') || (fk ->> 'freed'));
end $f$;

create or replace function public.world_mb_begin(p_fight uuid, p_n integer)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; x record; k int := 0; s text;
begin
  for x in select owner_id from public.world_gw_members where fight_id = p_fight order by joined_at, owner_id loop
    update public.world_gw_members set gval = 0, pos = (rb -> 'start' ->> (k % jsonb_array_length(rb -> 'start')))::int, prev = null where fight_id = p_fight and owner_id = x.owner_id;
    k := k + 1;
  end loop;
  update public.world_gw_fights set board = coalesce(board, '{}'::jsonb) || jsonb_build_object('hz', '[]'::jsonb, 'hid', 0, 'seq', 0, 'fell', '[]'::jsonb, 'cut', 0,
    'gone', '[]'::jsonb, 'mark', '{}'::jsonb, 'inside', '{}'::jsonb, 'heave', '[]'::jsonb, 'pin', '[]'::jsonb, 'anch', '[]'::jsonb, 'mimic', '{}'::jsonb, 'stop', '[]'::jsonb) where fight_id = p_fight;
  for s in select jsonb_array_elements_text(br -> 'say' -> 'begin') loop perform public.world_gw_say(p_fight, 0, 'phase', s); end loop;
end $f$;

create or replace function public.world_mb_round(p_fight uuid)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare f public.world_gw_fights%rowtype; br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb; b jsonb; nr int; ph int; tell text := ''; n int; na int; alive uuid[];
  hz jsonb := '[]'; h jsonb; cur jsonb; mechs text[]; story boolean; len int := 5; hid int; c int; cells int[]; i int; due boolean := false; aoe boolean := false;
  cuts jsonb; cut int; mk text; sp jsonb; e jsonb; g jsonb; groups jsonb; pool int[]; who uuid; uk text; ins jsonb; lost uuid[] := '{}'; sub boolean; w int; wgo boolean := false;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  rb := br -> 'board'; b := coalesce(f.board, '{}'::jsonb); nr := f.round + 1; story := f.mode = 'story';
  ph := case when f.hp * 4 > f.max_hp * 3 then 1 when f.hp * 2 > f.max_hp then 2 when f.hp * 4 > f.max_hp then 3 else 4 end;
  update public.world_gw_members set out_rounds = 9999, rest = false where fight_id = p_fight and owner_id::text in (select jsonb_array_elements_text(coalesce(b -> 'fell', '[]'::jsonb)));
  ins := coalesce(b -> 'inside', '{}'::jsonb);
  for uk in select jsonb_object_keys(ins) loop
    if (ins -> uk ->> 'left')::int <= 0 then lost := lost || uk::uuid;
    else ins := jsonb_set(ins, array[uk, 'left'], to_jsonb((ins -> uk ->> 'left')::int - 1)); end if;
  end loop;
  b := b || jsonb_build_object('inside', ins);
  update public.world_gw_fights set board = b where fight_id = p_fight;
  foreach who in array lost loop
    uk := ins -> who::text ->> 'k';
    if story then perform public.world_mb_free(p_fight, who, nr, '');
    elsif f.mode = 'ultimate' and coalesce((ins -> who::text ->> 'w')::boolean, false) then
      perform public.world_ug_wipe(p_fight, nr, br -> 'say' ->> 'wipe_lost');
      return;
    else
      update public.world_gw_fights set board = jsonb_set(board, '{inside}', (board -> 'inside') - who::text) where fight_id = p_fight;
      update public.world_gw_members set out_rounds = 0 where fight_id = p_fight and owner_id = who;
      perform public.world_mb_fall(p_fight, who, 'out:' || uk, nr, coalesce(rb -> 'fall' -> uk ->> 'late', ''));
      if rb -> 'fall' -> uk -> 'lost' is not null then
        select job_key into mk from public.world_gw_members where fight_id = p_fight and owner_id = who;
        mk := case when mk in ('artificer', 'bloodknight') then 'guard' when mk in ('medic', 'formation') then 'heal' else 'atk' end;
        update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * coalesce((rb -> 'fall' -> uk -> 'lost' ->> 'regain')::numeric, 0) / 100.0)::int),
          board = jsonb_set(board, array['mimic', mk], coalesce(board -> 'mimic' -> mk, '[]'::jsonb) || to_jsonb(who::text)) where fight_id = p_fight returning * into f;
        perform public.world_gw_say(p_fight, nr, 'boss', rb -> 'mimic' -> 'say' ->> mk);
      end if;
    end if;
  end loop;
  select * into f from public.world_gw_fights where fight_id = p_fight;
  b := f.board;
  select count(*) into n from public.world_gw_members where fight_id = p_fight;
  select coalesce(array_agg(owner_id order by random()), '{}') into alive from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and pos is not null;
  na := coalesce(array_length(alive, 1), 0);
  hid := coalesce((b ->> 'hid')::int, 0);
  cur := public.world_dh_seq(p_fight, f.hp, f.max_hp);
  mechs := array(select jsonb_array_elements_text(cur -> 'm'));
  if (cur ->> 'i')::int <> coalesce((b ->> 'seq')::int, 0) then
    b := b || jsonb_build_object('seq', (cur ->> 'i')::int);
    if cur -> 'on' -> 'gone' is not null then
      b := b || jsonb_build_object('gone_perm', coalesce(b -> 'gone_perm', '[]'::jsonb) || (cur -> 'on' -> 'gone'), 'gone', coalesce(b -> 'gone', '[]'::jsonb) || (cur -> 'on' -> 'gone'));
      update public.world_gw_fights set board = b where fight_id = p_fight;
      for who, c in select owner_id, pos from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and pos::text in (select jsonb_array_elements_text(cur -> 'on' -> 'gone')) loop
        i := public.world_mb_step(rb, c, coalesce(cur -> 'on' ->> 'push', 'W'));
        if i is not null and public.world_mb_kind(rb, b, i) = 'floor' then
          update public.world_gw_members set prev = pos::text, pos = i where fight_id = p_fight and owner_id = who;
          perform public.world_gw_say(p_fight, nr, 'bad', (select name from public.world_gw_members where fight_id = p_fight and owner_id = who) || ' — ' || coalesce(cur -> 'on' ->> 'push_say', '발밑이 무너져 옆 칸으로 물러났습니다.'));
        else
          perform public.world_mb_fall(p_fight, who, coalesce(rb ->> 'gone_fall', 'out'), nr, coalesce(cur ->> 'why', ''));
        end if;
      end loop;
      select board into b from public.world_gw_fights where fight_id = p_fight;
      b := b || jsonb_build_object('seq', (cur ->> 'i')::int);
    end if;
    if cur ->> 'say' is not null then perform public.world_gw_say(p_fight, nr, 'phase', cur ->> 'say'); end if;
  end if;
  if not story and f.mode <> 'ultimate' then
    cuts := br -> 'dps' -> 'cuts'; cut := coalesce((b ->> 'cut')::int, 0);
    if cuts is not null and cut < jsonb_array_length(cuts) and nr > (cuts ->> cut)::int then
      if f.hp * 4 > f.max_hp * (3 - cut) then
        update public.world_gw_fights set enrage = enrage + coalesce((br -> 'dps' ->> 'cut_enrage')::int, 1) where fight_id = p_fight;
        perform public.world_gw_say(p_fight, nr, 'bad', br -> 'say' ->> 'cut_bad');
      else
        perform public.world_gw_say(p_fight, nr, 'good', br -> 'say' ->> 'cut_good');
      end if;
      b := b || jsonb_build_object('cut', cut + 1);
    end if;
  end if;
  for h in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) loop
    hz := hz || jsonb_build_array(h || jsonb_build_object('left', (h ->> 'left')::int - 1));
  end loop;
  wgo := f.mode = 'ultimate' and b ->> 'wipe' = 'go';
  if wgo then
    mechs := array(select jsonb_array_elements_text(rb -> 'wipe'));
    hz := '[]';
    b := b || jsonb_build_object('wipe', 'on', 'gone', coalesce(b -> 'gone_perm', '[]'::jsonb), 'skip', '[]'::jsonb, 'boost', 0);
    perform public.world_gw_say(p_fight, nr, 'wm', br -> 'say' ->> 'wipe');
  elsif f.mode = 'ultimate' and b ->> 'wipe' = 'on' then
    mechs := array(select z from unnest(mechs) z where coalesce(rb -> 'wipe_easy', '[]'::jsonb) ? z);
  end if;
  if na > 0 then
    foreach mk in array mechs loop
      sp := rb -> 'mechs' -> mk;
      if sp ? 'duo' and (select count(*) from public.world_gw_members where fight_id = p_fight) = 2 then sp := sp || (sp -> 'duo'); end if;
      if sp is null or sp ->> 'type' = 'passive' then continue; end if;
      if not wgo and nr % (sp ->> 'every')::int <> (sp ->> 'off')::int then continue; end if;
      if sp ->> 'type' = 'engulf' then
        select owner_id into who from public.world_gw_members where fight_id = p_fight and owner_id = any (alive) and pos <= coalesce((rb -> 'sub' ->> 'base')::int, 100)
          order by (stats ->> 'pres')::numeric desc, random() limit 1;
        if who is not null then
          update public.world_gw_fights set board = b where fight_id = p_fight;
          perform public.world_mb_fall(p_fight, who, sp ->> 'fall', nr, sp ->> 'why');
          select board into b from public.world_gw_fights where fight_id = p_fight;
          alive := array_remove(alive, who); na := na - 1;
        end if;
        continue;
      end if;
      if exists (select 1 from jsonb_array_elements(hz) z where z ->> 'key' = mk) and not coalesce((sp ->> 'stack')::boolean, false) then continue; end if;
      if sp ->> 'type' = 'pair' and na < 2 then continue; end if;
      e := jsonb_build_object('key', mk, 'type', sp ->> 'type', 'left', (sp ->> 'left')::int);
      if sp ->> 'type' = 'zone' then
        pool := array(select jsonb_array_elements_text(coalesce(rb -> (sp ->> 'from'), '[]'::jsonb))::int);
        if cardinality(pool) = 0 then pool := array(select z from generate_series(1, (rb ->> 'w')::int * (rb ->> 'h')::int) z where public.world_mb_kind(rb, b, z) = 'floor'); end if;
        pool := array(select z from unnest(pool) z where not exists (select 1 from jsonb_array_elements(hz) e2, jsonb_array_elements(coalesce(e2 -> 'groups', '[]'::jsonb)) gg
            where e2 ->> 'type' = 'point' and abs((e2 ->> 'left')::int - (sp ->> 'left')::int) <= 1 and gg @> to_jsonb(z))
          and not exists (select 1 from unnest(mechs) m2, jsonb_array_elements(coalesce(rb -> 'mechs' -> m2 -> 'groups', '[]'::jsonb)) gg
            where rb -> 'mechs' -> m2 ->> 'type' = 'point' and gg @> to_jsonb(z)));
        cells := '{}';
        for i in 1 .. least(na, (sp ->> 'cells')::int) loop
          select pos into c from public.world_gw_members where fight_id = p_fight and owner_id = alive[i];
          if c = any (pool) and not (c = any (cells)) then cells := cells || c; end if;
        end loop;
        while cardinality(cells) < (sp ->> 'cells')::int and exists (select 1 from unnest(pool) z where not (z = any (cells))) loop
          select z into c from unnest(pool) z where not (z = any (cells)) order by random() limit 1;
          cells := cells || c;
        end loop;
        e := e || jsonb_build_object('cells', to_jsonb(cells));
      elsif sp ->> 'type' = 'line' then
        w := (rb ->> 'w')::int;
        select pos into c from public.world_gw_members where fight_id = p_fight and owner_id = alive[1];
        if c is null or c > coalesce((rb -> 'sub' ->> 'base')::int, 100) then c := 1 + floor(random() * w * (rb ->> 'h')::int)::int; end if;
        cells := array(select z from generate_series(((c - 1) / w) * w + 1, ((c - 1) / w) * w + w) z where public.world_mb_kind(rb, b, z) = 'floor');
        e := e || jsonb_build_object('cells', to_jsonb(cells), 'row', (c - 1) / w);
      elsif sp ->> 'type' = 'pair' then
        e := e || jsonb_build_object('a', alive[1], 'b', alive[2]);
      elsif sp ->> 'type' = 'tank' then
        select owner_id into who from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and pos is not null
          order by (stats ->> 'pres')::numeric desc, random() limit 1;
        e := e || jsonb_build_object('t', who);
      elsif sp ->> 'type' = 'point' then
        groups := '[]';
        for i in 1 .. coalesce((sp ->> 'n')::int, 1) loop
          if sp -> 'groups' is not null then g := sp -> 'groups' -> (i - 1);
          else
            g := '[]';
            for uk in select jsonb_array_elements_text(coalesce(sp -> 'picks' -> (i - 1), sp -> 'pick')) loop
              select z into c from (select jsonb_array_elements_text(rb -> uk)::int z) v
               where public.world_mb_kind(rb, b, z) = 'floor' and not exists (select 1 from jsonb_array_elements(groups) gg, jsonb_array_elements(gg) q where (q #>> '{}')::int = z)
                 and (not coalesce((sp ->> 'adj')::boolean, false) or i = 1 or (sp -> 'picks' -> (i - 1)) is distinct from (sp -> 'picks' -> (i - 2))
                   or public.world_mb_dist(rb, z, (groups -> (i - 2) ->> 0)::int) = 1)
                 and not (g @> to_jsonb(z))
               order by case when uk = 'back' and coalesce((sp ->> 'adj')::boolean, false) and (sp -> 'picks' -> i) is distinct from (sp -> 'picks' -> (i - 1))
                   and not exists (select 1 from jsonb_array_elements_text(coalesce(rb -> 'sub' -> 'gates', '[]'::jsonb)) gt where public.world_mb_dist(rb, z, gt::int) = 1) then 1 else 0 end, random() limit 1;
              if c is not null then g := g || to_jsonb(c); end if;
            end loop;
          end if;
          groups := groups || jsonb_build_array(g);
        end loop;
        if coalesce((sp ->> 'seq')::boolean, false) then
          for i in 0 .. jsonb_array_length(groups) - 1 loop
            hid := hid + 1;
            hz := hz || jsonb_build_array(jsonb_build_object('id', hid, 'key', mk, 'type', 'point', 'left', (sp ->> 'left')::int + i, 'groups', jsonb_build_array(groups -> i), 'no', i + 1)
              || case when wgo then '{"wipe": true}'::jsonb else '{}'::jsonb end);
          end loop;
          tell := tell || case when tell <> '' then ' ' else '' end || (sp ->> 'tell');
          continue;
        end if;
        e := e || jsonb_build_object('groups', groups);
      elsif sp ->> 'type' = 'sweep' then
        e := e || jsonb_build_object('dir', sp ->> 'dir');
      elsif sp ->> 'type' = 'gone' then
        e := e || jsonb_build_object('cells', sp -> 'cells');
      end if;
      hid := hid + 1;
      hz := hz || jsonb_build_array(e || jsonb_build_object('id', hid) || case when wgo then '{"wipe": true}'::jsonb else '{}'::jsonb end);
      tell := tell || case when tell <> '' then ' ' else '' end || coalesce(sp ->> 'tell', '');
    end loop;
    aoe := coalesce((rb ->> 'aoe_every')::int, 0) > 0 and 'aoe' = any (mechs) and nr % (rb ->> 'aoe_every')::int = 0;
  end if;
  if exists (select 1 from jsonb_array_elements(hz) z where (z ->> 'left')::int <= 0) then due := true; end if;
  if tell = '' then tell := br -> 'say' ->> 'idle'; end if;
  b := b || jsonb_build_object('hz', hz, 'hid', hid);
  if jsonb_typeof(rb -> 'sub' -> 'gates') = 'array' then
    b := b || jsonb_build_object('gate', case when coalesce((rb -> 'sub' ->> 'open')::boolean, false) then rb -> 'sub' -> 'gates'
      else jsonb_build_array(rb -> 'sub' -> 'gates' -> ((nr / coalesce((rb -> 'sub' ->> 'gate_every')::int, 3)) % jsonb_array_length(rb -> 'sub' -> 'gates'))) end);
  end if;
  update public.world_gw_fights set phase = ph, round = nr, cycle = f.cycle + 1, board = b,
    mech = jsonb_build_object('k', 'normal', 'phase_name', br -> 'phases' ->> ((cur ->> 'i')::int), 'aoe', aoe, 'tell', tell, 'mechs', to_jsonb(mechs)),
    round_ends_at = now() + make_interval(secs => case when not story then case when due then 10 else len end when n = 1 then 86400 else (br ->> 'round_s')::int end), updated_at = now()
   where fight_id = p_fight;
  update public.world_gw_members set act = null where fight_id = p_fight;
  perform public.world_gw_say(p_fight, nr, case when due then 'warn' else 'tell' end, tell);
end $f$;

create or replace function public.world_mb_push(p_fight uuid, p_uid uuid, p_dir text, p_n integer, p_round integer, p_why text)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare rb jsonb := public.world_boss_fight_rules(p_fight) -> 'board'; f public.world_gw_fights%rowtype; m public.world_gw_members%rowtype; n int := p_n; c int; nx int; i int; k text; pv text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found or m.out_rounds > 0 or m.rest or m.pos is null then return; end if;
  if coalesce(m.act ->> 'a', 'guard') = 'brace' then n := n - 1; end if;
  pv := case when public.world_gw_pushed_at(p_fight, p_uid) is distinct from p_round then m.pos::text else m.prev end;
  c := m.pos;
  for i in 1 .. greatest(0, n) loop
    nx := public.world_mb_step(rb, c, p_dir);
    k := public.world_mb_kind(rb, f.board, nx);
    if k in ('off', 'block') then exit; end if;
    if k like 'fall:%' then
      update public.world_gw_members set prev = pv, pos = nx where fight_id = p_fight and owner_id = p_uid;
      perform public.world_mb_fall(p_fight, p_uid, substr(k, 6), p_round, p_why);
      return;
    end if;
    c := nx;
  end loop;
  update public.world_gw_members set prev = pv, pos = c where fight_id = p_fight and owner_id = p_uid;
  if c <> m.pos then perform public.world_gw_pushed(p_fight, p_uid, p_round); end if;
end $f$;

create or replace function public.world_mb_steps(p_fight uuid, p_round integer)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; f public.world_gw_fights%rowtype; b jsonb; x record; t int; left_cells int[] := '{}';
  heave int[]; pin text[]; newpin text[] := '{}'; na int; nb_ int; ok boolean; anch uuid[] := '{}'; grown boolean; dry int[]; base int; gate int[]; k text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  b := coalesce(f.board, '{}'::jsonb);
  heave := array(select jsonb_array_elements_text(coalesce(b -> 'heave', '[]'::jsonb))::int);
  pin := array(select jsonb_array_elements_text(coalesce(b -> 'pin', '[]'::jsonb)));
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and act ? 'm' and pos is not null order by joined_at, owner_id loop
    if x.owner_id::text = any (pin) then
      perform public.world_gw_say(p_fight, p_round, 'miss', x.name || ' — ' || coalesce(rb -> 'stack' ->> 'pin_say', '발이 묶여 옮겨 서지 못했습니다.'));
      continue;
    end if;
    t := (x.act ->> 'm')::int;
    if t = any (public.world_mb_nb(rb, b, x.pos)) then
      update public.world_gw_members set prev = pos::text, pos = t where fight_id = p_fight and owner_id = x.owner_id;
      left_cells := left_cells || x.pos::int;
      k := public.world_mb_kind(rb, b, t);
      if k like 'fall:%' then
        update public.world_gw_fights set board = b where fight_id = p_fight;
        perform public.world_mb_fall(p_fight, x.owner_id, substr(k, 6), p_round, coalesce(rb -> 'fall' -> substr(k, 6) ->> 'enter_why', ''));
        select board into b from public.world_gw_fights where fight_id = p_fight;
        continue;
      end if;
      if jsonb_typeof(rb -> 'heave') = 'object' and t = any (heave) and t <= base then
        perform public.world_mb_dmg(p_fight, x.owner_id, (rb -> 'heave' ->> 'raw')::numeric, p_round, rb -> 'heave' ->> 'why', false);
        newpin := newpin || x.owner_id::text;
        perform public.world_gw_say(p_fight, p_round, 'bad', x.name || ' — ' || (rb -> 'heave' ->> 'say'));
      end if;
    end if;
  end loop;
  if jsonb_typeof(rb -> 'sides') = 'object' then
    select count(*) filter (where pos::text in (select jsonb_array_elements_text(rb -> 'sides' -> 'a'))), count(*) filter (where pos::text in (select jsonb_array_elements_text(rb -> 'sides' -> 'b')))
      into na, nb_ from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and act ->> 'a' in ('attack', 'coop');
    b := b || jsonb_build_object('ob', case when na > 0 and nb_ > 0 then 1 else coalesce((rb -> 'sides' ->> 'mul')::numeric, 0.5) end);
  end if;
  if jsonb_typeof(rb -> 'hold') = 'object' then
    dry := array(select jsonb_array_elements_text(rb -> 'hold' -> 'cells')::int);
    anch := array(select owner_id from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and act ->> 'a' = 'hold' and pos = any (dry));
    loop
      grown := false;
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'hold' and not (y.owner_id = any (anch)) loop
        if exists (select 1 from public.world_gw_members z where z.fight_id = p_fight and z.owner_id = any (anch) and public.world_mb_dist(rb, z.pos, x.pos) = 1) then anch := anch || x.owner_id; grown := true; end if;
      end loop;
      exit when not grown;
    end loop;
    b := b || jsonb_build_object('anch', to_jsonb(anch));
    base := coalesce((rb -> 'sub' ->> 'base')::int, 100);
    if exists (select 1 from public.world_gw_members z where z.fight_id = p_fight and z.owner_id = any (anch) and z.pos::text in (select jsonb_array_elements_text(rb -> 'hold' -> 'reach'))) then
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.pos > base and y.act ->> 'a' = 'hold' and b -> 'inside' ? y.owner_id::text loop
        update public.world_gw_fights set board = b where fight_id = p_fight;
        perform public.world_mb_free(p_fight, x.owner_id, p_round, rb -> 'hold' ->> 'by');
        select board into b from public.world_gw_fights where fight_id = p_fight;
      end loop;
    end if;
  end if;
  gate := array(select jsonb_array_elements_text(coalesce(b -> 'gate', '[]'::jsonb))::int);
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.pos = any (gate) and b -> 'inside' ? y.owner_id::text loop
    update public.world_gw_fights set board = b where fight_id = p_fight;
    perform public.world_mb_free(p_fight, x.owner_id, p_round, '');
    select board into b from public.world_gw_fights where fight_id = p_fight;
  end loop;
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'call' and y.pos is not null loop
    k := b -> 'inside' -> (x.act ->> 't') ->> 'k';
    if k is null or rb -> 'fall' -> k -> 'free' ->> 'act' is distinct from 'call' then
      perform public.world_gw_say(p_fight, p_round, 'miss', x.name || ' — 부를 사람이 없습니다.'); continue;
    end if;
    if not (rb -> (rb -> 'fall' -> k -> 'free' ->> 'at') @> to_jsonb(x.pos)) then
      perform public.world_gw_say(p_fight, p_round, 'miss', x.name || ' — ' || (rb -> 'fall' -> k -> 'free' ->> 'where')); continue;
    end if;
    update public.world_gw_fights set board = b where fight_id = p_fight;
    perform public.world_mb_free(p_fight, (x.act ->> 't')::uuid, p_round, x.name || '이(가) 이름을 불러 ');
    select board into b from public.world_gw_fights where fight_id = p_fight;
  end loop;
  b := b || jsonb_build_object('heave', case when jsonb_typeof(rb -> 'heave') = 'object' then to_jsonb(left_cells) else '[]'::jsonb end, 'pin', to_jsonb(newpin));
  update public.world_gw_fights set board = b where fight_id = p_fight;
end $f$;

create or replace function public.world_mb_on_attack(p_fight uuid, p_uid uuid, p_round integer, p_d numeric)
 returns numeric language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare rb jsonb := public.world_boss_fight_rules(p_fight) -> 'board'; f public.world_gw_fights%rowtype; m public.world_gw_members%rowtype; d numeric := p_d;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if m.pos > coalesce((rb -> 'sub' ->> 'base')::int, 100) then return 0; end if;
  if jsonb_typeof(rb -> 'far') = 'object' and rb -> 'far' -> 'cells' @> to_jsonb(m.pos) then d := d * (rb -> 'far' ->> 'mul')::numeric; end if;
  d := d * coalesce((f.board ->> 'ob')::numeric, 1);
  if coalesce((m.fx -> 'stifle' ->> 'u')::int, 0) >= p_round then d := d * (m.fx -> 'stifle' ->> 'd')::numeric; end if;
  d := d * power(1 - coalesce((rb -> 'mimic' ->> 'guard')::numeric, 0) / 100.0, jsonb_array_length(coalesce(f.board -> 'mimic' -> 'guard', '[]'::jsonb)));
  return d;
end $f$;

create or replace function public.world_mb_mech(p_fight uuid, p_round integer, p_broke boolean, p_delayed boolean, p_freed uuid[])
 returns numeric language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; f public.world_gw_fights%rowtype; b jsonb; x record; h jsonb; sp jsonb; keep jsonb := '[]';
  extra numeric := 0; cells int[]; g jsonb; okn int; ng int; gatk numeric := 0; nm text; doers uuid[]; ok boolean; d int; anch uuid[]; stop int[]; base int; a int; c int; q jsonb; rep int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  b := f.board; base := coalesce((rb -> 'sub' ->> 'base')::int, 100);
  anch := array(select jsonb_array_elements_text(coalesce(b -> 'anch', '[]'::jsonb))::uuid);
  stop := array(select jsonb_array_elements_text(coalesce(b -> 'stop', '[]'::jsonb))::int);
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'press' loop
    if not exists (select 1 from jsonb_array_elements(b -> 'hz') e, jsonb_array_elements(coalesce(e -> 'groups', '[]'::jsonb)) gg where (e ->> 'left')::int <= 0 and gg @> to_jsonb(x.pos)) then
      perform public.world_gw_say(p_fight, p_round, 'miss', x.name || ' — ' || coalesce(br -> 'say' ->> 'press_miss', '지금은 그 칸에서 할 일이 없습니다.'));
    end if;
  end loop;
  for h in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) order by (value ->> 'type') = 'sweep', value ->> 'id' loop
    if (h ->> 'left')::int > 0 then keep := keep || jsonb_build_array(h); continue; end if;
    sp := rb -> 'mechs' -> (h ->> 'key');
    if h ->> 'type' = 'zone' then
      cells := array(select jsonb_array_elements_text(h -> 'cells')::int);
      perform public.world_gw_say(p_fight, p_round, 'boss', replace(sp ->> 'hit', '{c}', array_to_string(cells, '·')));
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos = any (cells) loop
        perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric * case when p_broke then 0.5 else 1 end, p_round, sp ->> 'why', true);
        if f.mode = 'ultimate' then perform public.world_ug_weak_add(p_fight, x.owner_id, p_round); end if;
      end loop;
      if coalesce((sp ->> 'mark')::boolean, false) then
        select coalesce(board -> 'mark', '{}'::jsonb) into q from public.world_gw_fights where fight_id = p_fight;
        b := b || jsonb_build_object('mark', q || (select jsonb_object_agg(z::text, p_round + 1) from unnest(cells) z));
        update public.world_gw_fights set board = jsonb_set(board, '{mark}', b -> 'mark') where fight_id = p_fight;
      end if;
    elsif h ->> 'type' = 'line' then
      cells := array(select jsonb_array_elements_text(h -> 'cells')::int);
      perform public.world_gw_say(p_fight, p_round, 'boss', sp ->> 'hit');
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos = any (cells) loop
        perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric, p_round, sp ->> 'why', true);
        if f.mode = 'ultimate' then perform public.world_ug_weak_add(p_fight, x.owner_id, p_round); end if;
        if x.owner_id = any (anch) then anch := array_remove(anch, x.owner_id); perform public.world_gw_say(p_fight, p_round, 'bad', x.name || ' — ' || coalesce(sp ->> 'unhold', '잡은 손이 풀렸습니다.')); end if;
        if coalesce(x.act ->> 'a', '') = 'brace' and coalesce((sp ->> 'brace_stop')::boolean, false) then
          stop := stop || x.pos::int;
          perform public.world_gw_say(p_fight, p_round, 'good', x.name || ' — ' || (sp ->> 'stop_say'));
        elsif sp ->> 'push' is not null then
          perform public.world_mb_push(p_fight, x.owner_id, sp ->> 'push', 1, p_round, sp ->> 'why');
        end if;
      end loop;
    elsif h ->> 'type' = 'tank' then
      select * into x from public.world_gw_members y where y.fight_id = p_fight and y.owner_id = (h ->> 't')::uuid;
      if found and x.out_rounds = 0 and not x.rest and x.pos is not null then
        perform public.world_gw_say(p_fight, p_round, 'boss', replace(sp ->> 'hit', '{n}', x.name));
        perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric * case when coalesce(x.act ->> 'a', 'guard') in ('guard', 'brace') then 0.5 else 1 end, p_round, sp ->> 'why', true);
        if sp ->> 'push' is not null and not (x.owner_id = any (anch)) then perform public.world_mb_push(p_fight, x.owner_id, sp ->> 'push', 1, p_round, sp ->> 'why'); end if;
      end if;
    elsif h ->> 'type' = 'pair' then
      select pos into a from public.world_gw_members where fight_id = p_fight and owner_id = (h ->> 'a')::uuid;
      select pos into c from public.world_gw_members where fight_id = p_fight and owner_id = (h ->> 'b')::uuid;
      if (sp ->> 'mode' = 'split' and not ((rb -> 'sides' -> 'a' @> to_jsonb(a) and rb -> 'sides' -> 'b' @> to_jsonb(c)) or (rb -> 'sides' -> 'b' @> to_jsonb(a) and rb -> 'sides' -> 'a' @> to_jsonb(c))))
         or (coalesce(sp ->> 'mode', 'apart') = 'apart' and public.world_mb_dist(rb, a, c) <= (sp ->> 'dist')::int)
         or (sp ->> 'mode' = 'near' and public.world_mb_dist(rb, a, c) > (sp ->> 'dist')::int) then
        perform public.world_gw_say(p_fight, p_round, 'bad', sp ->> 'bad');
        for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.owner_id in ((h ->> 'a')::uuid, (h ->> 'b')::uuid) and y.out_rounds = 0 loop
          perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric, p_round, sp ->> 'why', false);
          if jsonb_typeof(rb -> 'stack') = 'object' then
            update public.world_gw_members set gval = coalesce(gval, 0) + 1 where fight_id = p_fight and owner_id = x.owner_id returning gval into a;
            if a >= (rb -> 'stack' ->> 'pin_at')::int then
              update public.world_gw_members set gval = 0 where fight_id = p_fight and owner_id = x.owner_id;
              update public.world_gw_fights set board = jsonb_set(board, '{pin}', coalesce(board -> 'pin', '[]'::jsonb) || to_jsonb(x.owner_id::text)) where fight_id = p_fight;
              perform public.world_gw_say(p_fight, p_round, 'bad', x.name || ' — ' || (rb -> 'stack' ->> 'full_say'));
            end if;
          end if;
        end loop;
      else
        perform public.world_gw_say(p_fight, p_round, 'good', sp ->> 'good');
      end if;
    elsif h ->> 'type' = 'point' then
      okn := 0; ng := 0; doers := '{}';
      for g in select * from jsonb_array_elements(h -> 'groups') loop
        ng := ng + 1;
        if (select bool_and(exists (select 1 from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'press' and y.pos = (qq #>> '{}')::int))
            from jsonb_array_elements(g) qq) then
          okn := okn + 1;
          doers := doers || array(select y.owner_id from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'press' and g @> to_jsonb(y.pos));
        end if;
      end loop;
      ok := case when coalesce(sp ->> 'need', 'all') = 'all' then okn = ng else okn > 0 end;
      select string_agg(y.name, '·'), coalesce(sum(coalesce((y.stats ->> 'attack')::numeric, 0)), 0) into nm, gatk
        from public.world_gw_members y where y.fight_id = p_fight and y.owner_id = any (doers);
      if okn > 0 then extra := extra + round(gatk * coalesce((sp ->> 'hit_mul')::numeric, 0)); end if;
      if ok and okn > 0 then
        perform public.world_gw_say(p_fight, p_round, 'good', nm || ' — ' || (sp ->> 'ok'));
        if sp -> 'clear' is not null then
          keep := coalesce((select jsonb_agg(e) from jsonb_array_elements(keep) e where not (sp -> 'clear' ? (e ->> 'key'))), '[]'::jsonb);
          b := b || jsonb_build_object('skip', sp -> 'clear');
        end if;
      else
        perform public.world_gw_say(p_fight, p_round, 'bad', sp ->> 'fail');
        if coalesce((h ->> 'wipe')::boolean, false) and sp -> 'soft' is not null
           and not exists (select 1 from public.world_gw_members y, jsonb_array_elements(h -> 'groups') gg, jsonb_array_elements(gg) qq
                            where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos is not null and public.world_mb_dist(rb, y.pos, (qq #>> '{}')::int) <= 1) then
          perform public.world_gw_say(p_fight, p_round, 'bad', sp -> 'soft' ->> 'say');
          for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null loop
            perform public.world_gw_hurt(p_fight, x.owner_id, (sp -> 'soft' ->> 'hurt')::int, p_round, coalesce(sp -> 'soft' ->> 'why', sp ->> 'why', ''));
          end loop;
          update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * (sp -> 'soft' ->> 'regain')::numeric / 100.0)::int) where fight_id = p_fight;
        elsif coalesce((h ->> 'wipe')::boolean, false) then
          perform public.world_ug_wipe(p_fight, p_round, br -> 'say' ->> 'wipe_fail');
          return extra;
        end if;
        if (sp ->> 'regain')::numeric > 0 then
          update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * (sp ->> 'regain')::numeric / 100.0)::int) where fight_id = p_fight;
        end if;
        if (sp ->> 'raw')::numeric > 0 then
          for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos is not null loop
            perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric * case when p_broke then 0.5 else 1 end, p_round, sp ->> 'why', false);
          end loop;
        end if;
        if sp ->> 'boost' is not null then b := b || jsonb_build_object('boost', coalesce((b ->> 'boost')::int, 0) + 1); end if;
      end if;
    elsif h ->> 'type' = 'gone' then
      select board into q from public.world_gw_fights where fight_id = p_fight;
      b := b || jsonb_build_object('gone_perm', coalesce(q -> 'gone_perm', '[]'::jsonb) || (h -> 'cells'), 'gone', coalesce(q -> 'gone', '[]'::jsonb) || (h -> 'cells'));
      update public.world_gw_fights set board = board || jsonb_build_object('gone_perm', b -> 'gone_perm', 'gone', b -> 'gone') where fight_id = p_fight;
      perform public.world_gw_say(p_fight, p_round, 'boss', sp ->> 'hit');
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos::text in (select jsonb_array_elements_text(h -> 'cells')) loop
        perform public.world_mb_fall(p_fight, x.owner_id, coalesce(rb ->> 'gone_fall', 'out'), p_round, sp ->> 'why');
      end loop;
    elsif h ->> 'type' = 'check' then
      select string_agg(y.name, '·') into nm from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos is not null
        and not (y.owner_id = any (anch)) and not (rb -> (sp ->> 'cells') @> to_jsonb(y.pos));
      if nm is null then perform public.world_gw_say(p_fight, p_round, 'good', sp ->> 'ok');
      else
        perform public.world_gw_say(p_fight, p_round, 'bad', nm || ' — ' || (sp ->> 'fail'));
        if coalesce((h ->> 'wipe')::boolean, false) then perform public.world_ug_wipe(p_fight, p_round, br -> 'say' ->> 'wipe_fail'); return extra; end if;
      end if;
    elsif h ->> 'type' = 'sweep' then
      if coalesce(b -> 'skip', '[]'::jsonb) ? (h ->> 'key') then
        perform public.world_gw_say(p_fight, p_round, 'good', coalesce(sp ->> 'skipped', ''));
        b := b || jsonb_build_object('skip', (b -> 'skip') - (h ->> 'key'));
      else
        if sp ->> 'hit' is not null then perform public.world_gw_say(p_fight, p_round, 'boss', sp ->> 'hit'); end if;
        if sp ->> 'ungone' is not null then
          b := b || jsonb_build_object('gone', coalesce(b -> 'gone_perm', '[]'::jsonb));
          update public.world_gw_fights set board = jsonb_set(board, '{gone}', b -> 'gone') where fight_id = p_fight;
        end if;
        for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos is not null and y.pos <= base order by y.joined_at loop
          if x.owner_id = any (anch) then continue; end if;
          if coalesce(rb -> 'grip', '[]'::jsonb) ? coalesce(x.act ->> 'a', '') then continue; end if;
          if x.pos = any (stop) then stop := array_remove(stop, x.pos::int); continue; end if;
          if sp -> 'safe' is not null and rb -> (sp ->> 'safe') @> to_jsonb(x.pos) then continue; end if;
          perform public.world_mb_push(p_fight, x.owner_id, h ->> 'dir', coalesce((sp ->> 'n')::int, 1) + coalesce((b ->> 'boost')::int, 0), p_round, sp ->> 'why');
          if (sp ->> 'raw')::numeric > 0 then perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric, p_round, sp ->> 'why', true); end if;
        end loop;
        b := b || jsonb_build_object('boost', 0);
        select board -> 'gone' into q from public.world_gw_fights where fight_id = p_fight;
        b := b || jsonb_build_object('gone', q);
        if sp ->> 'eat' is not null and (f.mode <> 'story' or coalesce((sp ->> 'story_eat')::boolean, false)) and (select (seq_i) from (select coalesce((b ->> 'seq')::int, 0) seq_i) z) >= (sp ->> 'eat_from')::int then
          b := b || jsonb_build_object('gone', coalesce(b -> 'gone', '[]'::jsonb) || (rb -> (sp ->> 'eat')));
          update public.world_gw_fights set board = jsonb_set(board, '{gone}', b -> 'gone') where fight_id = p_fight;
          perform public.world_gw_say(p_fight, p_round, 'boss', sp ->> 'eat_say');
          for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos::text in (select jsonb_array_elements_text(rb -> (sp ->> 'eat'))) loop
            perform public.world_mb_fall(p_fight, x.owner_id, coalesce(rb ->> 'gone_fall', 'out'), p_round, sp ->> 'why');
          end loop;
        end if;
        if sp -> 'then' is not null then
          keep := keep || jsonb_build_array(jsonb_build_object('id', (b ->> 'hid')::int * 100 + (h ->> 'id')::int, 'key', sp ->> 'then', 'type', 'sweep', 'dir', rb -> 'mechs' -> (sp ->> 'then') ->> 'dir', 'left', 1));
        end if;
        rep := coalesce((h ->> 'rep')::int, (sp ->> 'rep')::int, 1);
        if rep > 1 then keep := keep || jsonb_build_array(h || jsonb_build_object('left', 1, 'rep', rep - 1)); end if;
      end if;
    end if;
  end loop;
  select board into q from public.world_gw_fights where fight_id = p_fight;
  update public.world_gw_fights set board = q || jsonb_build_object('hz', keep, 'anch', to_jsonb(anch), 'stop', to_jsonb(stop), 'skip', coalesce(b -> 'skip', '[]'::jsonb), 'boost', coalesce(b -> 'boost', '0'::jsonb))
   where fight_id = p_fight;
  if q ->> 'wipe' = 'on' and not exists (select 1 from jsonb_array_elements(keep) e where coalesce((e ->> 'wipe')::boolean, false)) then
    update public.world_gw_fights set board = board || '{"wipe": "done"}'::jsonb where fight_id = p_fight;
    perform public.world_gw_say(p_fight, p_round, 'good', br -> 'say' ->> 'wipe_done');
  end if;
  if jsonb_typeof(rb -> 'stack') = 'object' and p_round % coalesce((rb -> 'stack' ->> 'decay')::int, 4) = 0 then
    update public.world_gw_members set gval = greatest(0, coalesce(gval, 0) - 1) where fight_id = p_fight and coalesce(gval, 0) > 0;
  end if;
  return extra;
end $f$;

create or replace function public.world_mb_after(p_fight uuid, p_round integer)
 returns boolean language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; f public.world_gw_fights%rowtype; hl int; sx jsonb; x record; c int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  if f.status <> 'fight' then return true; end if;
  sx := rb -> 'fall' -> 'inside' -> 'spit';
  if sx is not null and exists (select 1 from public.world_gw_members where fight_id = p_fight and out_rounds = 9000)
     and not exists (select 1 from public.world_gw_members where fight_id = p_fight and out_rounds = 0) then
    perform public.world_gw_say(p_fight, p_round, 'boss', sx ->> 'say');
    for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 9000 order by y.joined_at loop
      select z into c from jsonb_array_elements_text(rb -> 'fall' -> 'inside' -> 'back') with ordinality v(z0, o), lateral (select z0::int z) zz
       where public.world_mb_kind(rb, f.board, z) = 'floor' order by (select count(*) from public.world_gw_members y where y.fight_id = p_fight and y.pos = z), o limit 1;
      update public.world_gw_members set pos = coalesce(c, (rb -> 'start' ->> 0)::int), prev = null, out_rounds = 0, rest = false,
        hp = greatest(1, hp - (sx ->> 'hurt')::int), fx = fx || jsonb_build_object('stifle', jsonb_build_object('u', p_round + (sx ->> 'rounds')::int, 'd', (sx ->> 'deal')::numeric))
       where fight_id = p_fight and owner_id = x.owner_id;
      update public.world_gw_fights set board = jsonb_set(board, '{inside}', coalesce(board -> 'inside', '{}'::jsonb) - x.owner_id::text) where fight_id = p_fight;
      select * into f from public.world_gw_fights where fight_id = p_fight;
    end loop;
    update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * (sx ->> 'regain')::numeric / 100.0)::int) where fight_id = p_fight;
  end if;
  if not exists (select 1 from public.world_gw_members where fight_id = p_fight and out_rounds < 9999) then
    if f.mode = 'ultimate' then perform public.world_ug_wipe(p_fight, p_round, br -> 'say' ->> 'all_lost'); return true; end if;
    perform public.world_gw_say(p_fight, p_round, 'bad', br -> 'say' ->> 'all_lost');
    perform public.world_gw_settle(p_fight, false);
    return true;
  end if;
  if f.mode = 'ultimate' and jsonb_typeof(rb -> 'wipe') = 'array' and coalesce(f.board ->> 'wipe', '') = '' and f.hp * 4 <= f.max_hp then
    update public.world_gw_fights set board = board || '{"wipe": "go"}'::jsonb where fight_id = p_fight;
  end if;
  hl := jsonb_array_length(coalesce(f.board -> 'mimic' -> 'heal', '[]'::jsonb));
  if hl > 0 then
    update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * hl * coalesce((rb -> 'mimic' ->> 'heal')::numeric, 0) / 100.0)::int) where fight_id = p_fight;
  end if;
  update public.world_gw_members set hp = greatest(1, hp - coalesce((rb -> 'fall' -> (f.board -> 'inside' -> owner_id::text ->> 'k') ->> 'drain')::int, 0))
   where fight_id = p_fight and f.board -> 'inside' ? owner_id::text;
  if not coalesce((f.board ->> 'low')::boolean, false) and f.hp > 0 and f.hp * 100 < f.max_hp * 10 then
    perform public.world_gw_say(p_fight, p_round, 'boss', br -> 'say' ->> 'low');
    update public.world_gw_fights set board = board || '{"low": true}'::jsonb where fight_id = p_fight;
  end if;
  return false;
end $f$;

create or replace function public.world_mb_view(p_fight uuid, p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; b jsonb; cur jsonb;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  b := coalesce(f.board, '{}'::jsonb);
  cur := public.world_dh_seq(p_fight, f.hp, f.max_hp);
  return jsonb_build_object('engine', 'mb',
    'phase_name', br -> 'phases' ->> ((cur ->> 'i')::int), 'phases', br -> 'phases', 'mechs', cur -> 'm', 'mech_names', br -> 'mech_names', 'btn', br -> 'btn',
    'grid', jsonb_build_object('w', rb -> 'w', 'h', rb -> 'h', 'sub', rb -> 'sub', 'block', rb -> 'block', 'fall', (select coalesce(jsonb_object_agg(k, rb -> 'fall' -> k -> 'cells'), '{}'::jsonb)
      from jsonb_object_keys(coalesce(rb -> 'fall', '{}'::jsonb)) k where rb -> 'fall' -> k ? 'cells'), 'tags', rb -> 'tags'),
    'gone', coalesce(b -> 'gone', '[]'::jsonb), 'mark', coalesce(b -> 'mark', '{}'::jsonb), 'heave', coalesce(b -> 'heave', '[]'::jsonb), 'pin', coalesce(b -> 'pin', '[]'::jsonb),
    'anch', coalesce(b -> 'anch', '[]'::jsonb), 'inside', coalesce(b -> 'inside', '{}'::jsonb), 'gate', coalesce(b -> 'gate', '[]'::jsonb), 'fell', coalesce(b -> 'fell', '[]'::jsonb),
    'mimic', coalesce(b -> 'mimic', '{}'::jsonb), 'ob', b -> 'ob', 'wipe', b ->> 'wipe', 'stop', coalesce(b -> 'stop', '[]'::jsonb),
    'stacks', (select coalesce(jsonb_object_agg(x.owner_id::text, coalesce(x.gval, 0)), '{}'::jsonb) from public.world_gw_members x where x.fight_id = p_fight),
    'stack_max', rb -> 'stack' -> 'max', 'my_pos', me.pos,
    'moves', case when me.pos is not null and f.status = 'fight' and me.out_rounds = 0 then to_jsonb(public.world_mb_nb(rb, b, me.pos)) else '[]'::jsonb end,
    'cut', case when f.mode <> 'story' and br -> 'dps' -> 'cuts' is not null then jsonb_build_object('i', coalesce((b ->> 'cut')::int, 0), 'cuts', br -> 'dps' -> 'cuts',
      'next', (br -> 'dps' -> 'cuts' ->> coalesce((b ->> 'cut')::int, 0))::int) end,
    'hz', (select coalesce(jsonb_agg(e || jsonb_build_object('cells', case
        when e ->> 'type' in ('zone', 'line') then e -> 'cells'
        when e ->> 'type' = 'point' then (select coalesce(jsonb_agg(q), '[]'::jsonb) from jsonb_array_elements(e -> 'groups') g, jsonb_array_elements(g) q)
        when e ->> 'type' = 'pair' then (select coalesce(jsonb_agg(y.pos), '[]'::jsonb) from public.world_gw_members y where y.fight_id = p_fight and y.owner_id::text in (e ->> 'a', e ->> 'b') and y.pos is not null)
        when e ->> 'type' = 'tank' then (select coalesce(jsonb_agg(y.pos), '[]'::jsonb) from public.world_gw_members y where y.fight_id = p_fight and y.owner_id::text = e ->> 't' and y.pos is not null)
        else '[]'::jsonb end)), '[]'::jsonb) from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e));
end $f$;

create or replace function public.world_mb_settle(p_fight uuid, p_won boolean)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare r jsonb := public.world_boss_fight_rules(p_fight); s jsonb := r -> 'say'; f public.world_gw_fights%rowtype; m record; today date := (now() at time zone 'Asia/Seoul')::date;
  rec public.world_gw_records%rowtype; n int; solo boolean; flawless boolean; is_first boolean; xp int; msg text; lv int; v_gil int; v_got text; v_n int; bid text; nm text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  if f.status not in ('fight', 'wait') then return; end if;
  update public.world_gw_fights set status = case when p_won then 'won' else 'failed' end, ended_at = now(), updated_at = now(), hp = case when p_won then 0 else hp end where fight_id = p_fight;
  select count(*), coalesce(sum(falls), 0) = 0 into n, flawless from public.world_gw_members where fight_id = p_fight;
  solo := n = 1; bid := f.boss_id; nm := r ->> 'name';
  for m in select * from public.world_gw_members where fight_id = p_fight and bot is null loop
    if f.mode = 'story' then
      update public.world_characters set health = greatest(1, m.hp), updated_at = now() where owner_id = m.owner_id;
      if p_won then
        insert into public.world_gw_records(owner_id, boss_id) values (m.owner_id, bid || '_story') on conflict do nothing;
        select * into rec from public.world_gw_records where owner_id = m.owner_id and boss_id = bid || '_story' for update;
        is_first := coalesce(rec.kills, 0) = 0;
        update public.world_gw_records set kills = kills + 1, last_kill_day = today, first_kill_at = coalesce(first_kill_at, now()) where owner_id = m.owner_id and boss_id = bid || '_story';
        v_gil := case when is_first then (r -> 'first' ->> 'gil')::int else 0 end;
        if v_gil > 0 then update public.world_characters set gil = gil + v_gil, updated_at = now() where owner_id = m.owner_id; end if;
        insert into public.world_notifications(user_id, kind, title, content, payload) values (m.owner_id, 'reward', s ->> 'win_title',
          case when is_first then (s ->> 'story_first') || ' ' || to_char(v_gil, 'FM999,999') || '전을 받았습니다. 이야기를 이어 가세요.' else s ->> 'story_again' end,
          jsonb_build_object('fight_id', p_fight, 'boss', bid, 'mode', 'story', 'first', is_first));
      else
        insert into public.world_notifications(user_id, kind, title, content, payload)
        values (m.owner_id, 'gw', s ->> 'fail_title', '이야기판은 밀려나도 잃는 것이 없습니다. 숨을 고르고 다시 서세요.', jsonb_build_object('fight_id', p_fight, 'boss', bid, 'mode', 'story'));
      end if;
      continue;
    end if;
    if p_won then
      update public.world_characters set health = greatest(1, m.hp), updated_at = now() where owner_id = m.owner_id;
      insert into public.world_gw_records(owner_id, boss_id) values (m.owner_id, bid) on conflict do nothing;
      select * into rec from public.world_gw_records where owner_id = m.owner_id and boss_id = bid for update;
      if rec.last_kill_day is distinct from today then
        is_first := coalesce(rec.kills, 0) = 0;
        update public.world_gw_records set kills = kills + 1, last_kill_day = today, first_kill_at = coalesce(first_kill_at, now()) where owner_id = m.owner_id and boss_id = bid;
        select level into lv from public.world_characters where owner_id = m.owner_id;
        xp := case when lv >= (r ->> 'xp_cap_lv')::int then 0
          else round(public.world_xp_need(lv) * case when is_first then (r -> 'first' ->> 'xp')::numeric else (r -> 'again' ->> 'xp')::numeric end) end;
        v_gil := case when is_first then (r -> 'first' ->> 'gil')::int else (r -> 'again' ->> 'gil')::int end;
        update public.world_characters set gil = gil + v_gil, updated_at = now() where owner_id = m.owner_id;
        if xp > 0 then xp := coalesce((public.world_grant_xp_got(m.owner_id, xp) ->> 'xp')::int, 0); end if;
        v_got := '';
        if is_first and r -> 'first' ->> 'mount' is not null then
          insert into public.world_owned_mounts(owner_id, mount_id) values (m.owner_id, r -> 'first' ->> 'mount') on conflict do nothing;
          v_got := v_got || ' · 탈것 「' || (r -> 'first' ->> 'mount_name') || '」';
        end if;
        if is_first and r -> 'first' ->> 'furniture_name' is not null then v_got := v_got || ' · 별채 가구 「' || (r -> 'first' ->> 'furniture_name') || '」'; end if;
        if r -> 'both' ->> 'name_style' is not null and exists (select 1 from public.world_gw_records g where g.owner_id = m.owner_id and g.boss_id = r -> 'both' ->> 'with' and g.kills > 0) then
          insert into public.world_faction_unlocks(owner_id, unlock_key) values (m.owner_id, r -> 'both' ->> 'name_style') on conflict do nothing;
          get diagnostics v_n = row_count;
          if v_n > 0 then v_got := v_got || ' · 이름 색 「' || (r -> 'both' ->> 'name_style_name') || '」'; end if;
        end if;
        msg := case when is_first then (s ->> 'first') || ' ' || to_char(v_gil, 'FM999,999') || '전' || case when xp > 0 then ' · 경험치 ' || xp else '' end || v_got || '을(를) 받았습니다.'
          else (s ->> 'again') || '(' || (coalesce(rec.kills, 0) + 1) || '번째). ' || v_gil || '전' || case when xp > 0 then ' · 경험치 ' || xp else '' end || v_got || '.' end;
        insert into public.world_notifications(user_id, kind, title, content, payload) values (m.owner_id, 'reward', s ->> 'win_title', msg, jsonb_build_object('fight_id', p_fight, 'first', is_first, 'boss', bid));
        insert into public.world_events(actor_id, actor_name, event_type, content, payload)
        values (m.owner_id, m.name, r ->> 'ev', m.name || (s ->> 'ev'),
                jsonb_build_object('fight_id', p_fight, 'boss', bid, 'first', is_first, 'solo', solo, 'flawless', flawless and n >= 2, 'members', n, 'kills', coalesce(rec.kills, 0) + 1));
      else
        insert into public.world_notifications(user_id, kind, title, content, payload) values (m.owner_id, 'reward', s ->> 'win_title', '오늘은 이미 처치를 인정받아 보상은 없습니다. 연습 삼아 몇 번이든 다시 설 수 있습니다.', jsonb_build_object('fight_id', p_fight, 'boss', bid));
      end if;
    else
      update public.world_item_durability d set durability = greatest(0, d.durability - ceil(public.world_item_max_durability(d.item_id) * (r -> 'fail' ->> 'dur')::numeric / 100.0)::int), updated_at = now()
        from public.world_character_equipment e where e.owner_id = m.owner_id and d.owner_id = m.owner_id and d.item_id = e.item_id;
      perform public.world_yohwa_overflow(m.owner_id, (select erosion from public.world_characters where owner_id = m.owner_id) + (r -> 'fail' ->> 'er')::int - 100);
      update public.world_characters set health = greatest(1, m.hp), erosion = least(100, erosion + (r -> 'fail' ->> 'er')::int),
             erosion_stage = case when least(100, erosion + (r -> 'fail' ->> 'er')::int) >= 80 then 4 when least(100, erosion + (r -> 'fail' ->> 'er')::int) >= 55 then 3
               when least(100, erosion + (r -> 'fail' ->> 'er')::int) >= 30 then 2 when least(100, erosion + (r -> 'fail' ->> 'er')::int) >= 10 then 1 else 0 end,
             updated_at = now() where owner_id = m.owner_id;
      insert into public.world_gw_records(owner_id, boss_id, last_fail_at) values (m.owner_id, bid, now()) on conflict (owner_id, boss_id) do update set last_fail_at = now();
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (m.owner_id, 'gw', s ->> 'fail_title', (s ->> 'fail') || ' 장착한 장비 내구도가 ' || (r -> 'fail' ->> 'dur') || '% 닳고 침식이 ' || (r -> 'fail' ->> 'er') || ' 올랐습니다. 바로 다시 도전할 수 있습니다.',
        jsonb_build_object('fight_id', p_fight, 'boss', bid));
    end if;
  end loop;
  perform public.world_gw_say(p_fight, f.round, case when p_won then 'win' else 'bad' end, case when p_won then s ->> 'end_win' else '도전이 끝났습니다.' end);
end $f$;
