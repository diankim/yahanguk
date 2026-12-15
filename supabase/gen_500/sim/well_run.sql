create or replace function public.yh_w_untie(p_run uuid, p_pol text) returns int language plpgsql as $f$
declare t record; h record; n int := 0;
begin
  if p_pol = 'none' then return 0; end if;
  for t in select b.owner_id, c.key k from public.world_bijang_members b, jsonb_each(coalesce(b.well -> 'cur', '{}'::jsonb)) c
     where b.run_id = p_run and b.entered and b.well ->> 'out' is null and c.key in ('toad', 'bound', 'blind') loop
    for h in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and b.owner_id <> t.owner_id
       and not coalesce((b.well ->> 'untied')::boolean, false) and not coalesce(b.well -> 'cur', '{}'::jsonb) ?| array['toad', 'bound'] limit 1 loop
      if public.yh_w_follow(p_pol) and public.yh_w_try(h.owner_id, 'untie', jsonb_build_object('run', p_run, 'target', t.owner_id, 'k', t.k)) is null then n := n + 1; end if;
    end loop;
  end loop;
  return n;
end $f$;

create or replace function public.yh_w_room(p_run uuid, p_pol text) returns text language plpgsql as $f$
declare w jsonb; pz jsonb; k text; u uuid; m record; i int; g int; err text; tries int := 0; a int; b int; wt int; hand text[]; tl text; wrong int[] := '{}'; best boolean;
  ru jsonb := public.world_well_rules(); lead uuid; dirs text[] := array['left', 'right', 'up', 'down'];
begin
  loop
    tries := tries + 1;
    select r.well, r.leader_id into w, lead from public.world_bijang_runs r where r.run_id = p_run;
    pz := w -> 'pz'; k := pz ->> 'k';
    exit when w ->> 'phase' is distinct from k or tries > 40;
    best := p_pol <> 'none' and public.yh_w_follow(p_pol);
    select b.owner_id into u from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
     where b.run_id = p_run and b.entered and b.well ->> 'out' is null and not coalesce(b.well -> 'cur', '{}'::jsonb) ?| array['toad', 'heavy'] order by random() limit 1;
    if k = 'sluice' then
      if best then
        for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
          for i in 1 .. 2 loop
            exit when exists (select 1 from public.world_bijang_runs r, jsonb_each(r.well -> 'pz' -> 'heard') h where r.run_id = p_run and (h.value ->> 'step')::int = (r.well -> 'pz' ->> 'step')::int and h.value ->> 'gate' is not null and not (h.value ->> 'gate')::int = any(wrong));
            perform public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'listen'));
          end loop;
        end loop;
        select r.well -> 'pz' into pz from public.world_bijang_runs r where r.run_id = p_run;
        if coalesce((pz ->> 'lit')::boolean, false) then g := (pz -> 'sec' -> 'order' ->> (pz ->> 'step')::int)::int;
        else select (h.value ->> 'gate')::int into g from jsonb_each(pz -> 'heard') h where (h.value ->> 'step')::int = (pz ->> 'step')::int and h.value ->> 'gate' is not null and not (h.value ->> 'gate')::int = any(wrong) limit 1; end if;
        if g is null then select x into g from generate_series(1, 3) x where not x = any(wrong) order by random() limit 1; end if;
      else g := 1 + floor(random() * 3)::int; end if;
      if u is null or (best and not coalesce((pz ->> 'lit')::boolean, false) and (pz ->> 'rise')::int >= (ru -> 'num' ->> 'rise_max')::int - 1
          and not exists (select 1 from jsonb_each(pz -> 'heard') h where (h.value ->> 'step')::int = (pz ->> 'step')::int and h.value ->> 'gate' is not null and not (h.value ->> 'gate')::int = any(wrong))
          and (select count(*) from generate_series(1, (ru -> 'num' ->> 'gates')::int) x where not x = any(wrong)) > 1) then
        err := public.yh_w_try(lead, 'pz', jsonb_build_object('run', p_run, 'do', 'force')); return 'force'; end if;
      a := (pz ->> 'step')::int;
      err := public.yh_w_try(u, 'pz', jsonb_build_object('run', p_run, 'do', 'pull', 'n', g));
      select (r.well -> 'pz' ->> 'step')::int into b from public.world_bijang_runs r where r.run_id = p_run;
      if b is not distinct from a then wrong := wrong || g; else wrong := '{}'; end if;
    elsif k = 'tablet' then
      if best then
        for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
          perform public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'read'));
        end loop;
        select r.well -> 'pz' into pz from public.world_bijang_runs r where r.run_id = p_run;
        select b.owner_id into u from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
         where b.run_id = p_run and b.entered and b.well ->> 'out' is null and not coalesce(b.well -> 'cur', '{}'::jsonb) ?| array['toad', 'heavy'] order by c.willpower desc limit 1;
      end if;
      if u is null or (best and not coalesce((pz ->> 'lit')::boolean, false) and (w ->> 'floor')::int >= 101
         and (select count(*) from generate_series(1, jsonb_array_length(pz -> 'names')) x where not coalesce(pz -> 'gone', '[]'::jsonb) @> to_jsonb(x)) > 1) then
        err := public.yh_w_try(lead, 'pz', jsonb_build_object('run', p_run, 'do', 'skip')); return 'skip'; end if;
      if coalesce((pz ->> 'lit')::boolean, false) then g := (pz -> 'sec' ->> 'true')::int;
      else select x into g from generate_series(1, jsonb_array_length(pz -> 'names')) x where not (pz -> 'gone') @> to_jsonb(x) order by random() limit 1; end if;
      err := public.yh_w_try(u, 'pz', jsonb_build_object('run', p_run, 'do', 'call', 'n', g));
    elsif k = 'plates' then
      if not best then
        for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
          perform public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'stand', 'n', 1 + floor(random() * 2)::int));
        end loop;
        err := public.yh_w_try(coalesce(u, lead), 'pz', jsonb_build_object('run', p_run, 'do', 'press'));
        select r.well into w from public.world_bijang_runs r where r.run_id = p_run;
        if w ->> 'phase' = 'plates' then err := public.yh_w_try(lead, 'pz', jsonb_build_object('run', p_run, 'do', 'force')); return 'force'; end if;
        return 'press_none';
      end if;
      a := (pz -> 'need' ->> 0)::int - (pz -> 'lay' ->> 0)::int; b := (pz -> 'need' ->> 1)::int - (pz -> 'lay' ->> 1)::int;
      for m in select bb.owner_id, case when coalesce(bb.well -> 'cur', '{}'::jsonb) ? 'heavy' then 2 else 1 end wgt from public.world_bijang_members bb
         where bb.run_id = p_run and bb.entered and bb.well ->> 'out' is null order by 2 desc loop
        if a >= m.wgt then a := a - m.wgt; perform public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'stand', 'n', 1));
        elsif b >= m.wgt then b := b - m.wgt; perform public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'stand', 'n', 2));
        else perform public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'stand', 'n', 0)); end if;
      end loop;
      for m in select bb.owner_id, bb.well from public.world_bijang_members bb where bb.run_id = p_run and bb.entered and bb.well ->> 'out' is null loop
        exit when a <= 0 and b <= 0;
        hand := array(select jsonb_array_elements_text(coalesce(m.well -> 'hand', '[]'::jsonb)));
        if 'stake' = any(hand) and not coalesce(m.well -> 'used', '[]'::jsonb) ? 'stake' and (a >= 2 or b >= 2) then
          if public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'lay', 'n', case when a >= 2 then 1 else 2 end, 'tool', 'stake')) is null then
            if a >= 2 then a := a - 2; else b := b - 2; end if; end if;
        end if;
        foreach tl in array (select array_agg(x order by public.yh_w_toolrank(x) desc) from unnest(hand) x where x <> 'stake') loop
          exit when a <= 0 and b <= 0;
          if public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'lay', 'n', case when a > 0 then 1 else 2 end, 'tool', tl)) is null then
            if a > 0 then a := a - 1; else b := b - 1; end if; end if;
        end loop;
      end loop;
      if a <> 0 or b <> 0 then err := public.yh_w_try(lead, 'pz', jsonb_build_object('run', p_run, 'do', 'force')); return 'force'; end if;
      err := public.yh_w_try(coalesce(u, lead), 'pz', jsonb_build_object('run', p_run, 'do', 'press'));
      if err is not null then err := public.yh_w_try(lead, 'pz', jsonb_build_object('run', p_run, 'do', 'force')); return 'force'; end if;
      return 'press';
    elsif k = 'bridge' then
      select b.owner_id into u from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
       where b.run_id = p_run and b.entered and b.well ->> 'out' is null and not coalesce(pz -> 'done', '{}'::jsonb) ? b.owner_id::text order by c.agility desc limit 1;
      exit when u is null;
      if best then
        for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and pz -> 'done' ->> b.owner_id::text = 'ok' and not coalesce(pz -> 'helped', '{}'::jsonb) ? b.owner_id::text loop
          perform public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'help', 'target', u));
        end loop;
      end if;
      err := public.yh_w_try(u, 'pz', jsonb_build_object('run', p_run, 'do', 'cross'));
      if err is not null then return 'err:' || err; end if;
    elsif k = 'dark' then
      if best and not 'fog_dark' = any(array(select g2 ->> 'k' from jsonb_array_elements(ru -> 'tangles') g2 where g2 ->> 'a' = any(public.world_well_on(w)) and g2 ->> 'b' = any(public.world_well_on(w)))) then
        for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and not coalesce(b.well -> 'cur', '{}'::jsonb) ?| array['blind', 'toad', 'heavy'] loop
          for i in 1 .. 2 loop
            select r.well -> 'pz' into pz from public.world_bijang_runs r where r.run_id = p_run;
            select x into g from generate_series(1, (pz ->> 'n')::int) x where not (pz -> 'pulled') @> to_jsonb(x) and not (pz -> 'info') ? x::text order by random() limit 1;
            exit when g is null or exists (select 1 from jsonb_each_text(pz -> 'info') z where z.value = 'right')
              or (select c.health from public.world_characters c where c.owner_id = m.owner_id) <= 50;
            perform public.yh_w_try(m.owner_id, 'pz', jsonb_build_object('run', p_run, 'do', 'feel', 'n', g));
          end loop;
        end loop;
        select r.well -> 'pz' into pz from public.world_bijang_runs r where r.run_id = p_run;
        select x into g from generate_series(1, (pz ->> 'n')::int) x where not (pz -> 'pulled') @> to_jsonb(x)
          order by case pz -> 'info' ->> x::text when 'right' then 0 when 'safe' then 1 when 'trap' then 3 else 2 end, random() limit 1;
      else select x into g from generate_series(1, (pz ->> 'n')::int) x where not (pz -> 'pulled') @> to_jsonb(x) order by random() limit 1; end if;
      if u is null or (best and coalesce(pz -> 'info' ->> g::text, '') not in ('right', 'safe')
          and exists (select 1 from jsonb_array_elements(pz -> 'pulled') pl where (pz -> 'sec' -> 'traps') @> pl)) then
        err := public.yh_w_try(lead, 'pz', jsonb_build_object('run', p_run, 'do', 'force')); return 'force'; end if;
      err := public.yh_w_try(u, 'pz', jsonb_build_object('run', p_run, 'do', 'pull', 'n', g));
    elsif k = 'mirror' then
      select b.owner_id into u from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null
        and not coalesce(b.well -> 'cur', '{}'::jsonb) ?| array['toad', 'heavy'] order by (b.owner_id::text = coalesce(pz ->> 'last', '')), random() limit 1;
      if u is null then err := public.yh_w_try(lead, 'pz', jsonb_build_object('run', p_run, 'do', 'skip')); return 'skip'; end if;
      err := public.yh_w_try(u, 'pz', jsonb_build_object('run', p_run, 'do', 'step', 'dir', case when best then pz -> 'sec' -> 'seq' ->> (pz ->> 'step')::int else dirs[1 + floor(random() * 4)::int] end));
    end if;
  end loop;
  return 'done';
end $f$;

create or replace function public.yh_w_tools(p_run uuid, u uuid, p_pol text, p_floor_secs numeric) returns int language plpgsql as $f$
declare r public.world_bijang_runs%rowtype; w jsonb; mw jsonb; hand text[]; used jsonb; kn text[]; on_ text[]; k text; n int := 0; j text; hp int; tank boolean; arm jsonb; want boolean; boss boolean;
begin
  select * into r from public.world_bijang_runs where run_id = p_run;
  w := r.well; boss := coalesce((w ->> 'boss')::boolean, false);
  select well into mw from public.world_bijang_members where run_id = p_run and owner_id = u;
  select job_key, health into j, hp from public.world_characters where owner_id = u;
  tank := public.yh_bot_role(j) = 'tank';
  if p_pol = 'none' then return 0; end if;
  if r.status <> 'fight' and r.fight_id is null and mw ->> 'out' is null then
    for k in select b.owner_id::text from public.world_bijang_members b where b.run_id = p_run and b.well ->> 'out' = 'fallen' loop
      if (j = any(array(select jsonb_array_elements_text(public.world_well_rules() -> 'heal_jobs'))) and coalesce((mw ->> 'raised')::int, 0) <> (w ->> 'floor')::int)
         or coalesce(mw -> 'hand', '[]'::jsonb) ? 'feather' then
        if public.yh_w_try(u, 'raise', jsonb_build_object('run', p_run, 'uid', k)) is null then n := n + 1; end if;
        select well into mw from public.world_bijang_members where run_id = p_run and owner_id = u;
      end if;
    end loop;
  end if;
  if r.status = 'fight' and jsonb_typeof(w -> 'gm') = 'object' and not coalesce((w -> 'gm' ->> 'clear')::boolean, false) and w -> 'gm' -> 'list' ->> (w -> 'gm' ->> 'i')::int = 'name'
     and coalesce((w -> 'gm' ->> 'called')::int, 0) < (w -> 'gm' ->> 'at')::int and not coalesce(mw -> 'cur', '{}'::jsonb) ? 'toad'
     and (select f.round from public.world_pfights f where f.fight_id = r.fight_id) between (w -> 'gm' ->> 'at')::int and (w -> 'gm' ->> 'due')::int
     and (not ('fog' = any(public.world_well_on(w)) and not coalesce((w ->> 'shown')::boolean, false) and not coalesce((w ->> 'reveal')::boolean, false))
          or (select f.round from public.world_pfights f where f.fight_id = r.fight_id) >= (w -> 'gm' ->> 'due')::int)
     and public.yh_w_follow(p_pol) then
    if public.yh_w_try(u, 'call', jsonb_build_object('run', p_run)) is null then n := n + 1; end if;
  end if;
  hand := array(select jsonb_array_elements_text(coalesce(mw -> 'hand', '[]'::jsonb)));
  foreach k in array hand loop
    select r2.well into w from public.world_bijang_runs r2 where r2.run_id = p_run;
    select well into mw from public.world_bijang_members where run_id = p_run and owner_id = u;
    used := coalesce(mw -> 'used', '[]'::jsonb); arm := coalesce(mw -> 'arm', '{}'::jsonb);
    continue when used ? k;
    kn := public.yh_w_known(w); on_ := public.world_well_on(w);
    want := case k
      when 'lamp' then ('fog' = any(on_) and not coalesce((w ->> 'shown')::boolean, false)) or w ->> 'phase' = 'dark' or coalesce(mw -> 'cur', '{}'::jsonb) ? 'blind'
      when 'echo' then w ->> 'phase' in ('sluice', 'tablet') or 'blur' = any(kn) or ('fog' = any(on_) and not coalesce((w ->> 'shown')::boolean, false) and not coalesce((w ->> 'reveal')::boolean, false) and not 'lamp' = any(hand))
      when 'channel' then 'fast' = any(kn)
      when 'incense' then 'poison' = any(kn) or coalesce(mw -> 'cur', '{}'::jsonb) ? 'toad'
        or (r.status = 'fight' and jsonb_typeof(w -> 'gm') = 'object' and not coalesce((w -> 'gm' ->> 'clear')::boolean, false) and w -> 'gm' -> 'list' ->> (w -> 'gm' ->> 'i')::int = 'wash'
            and coalesce((w -> 'gm' ->> 'washed')::int, 0) < (w -> 'gm' ->> 'at')::int)
      when 'mirror' then w ->> 'phase' = 'mirror' or 'shadow' = any(kn) or (w ->> 'phase' = 'mimic' and not coalesce((w -> 'mimic' ->> 'lit')::boolean, false))
      when 'breath' then 'stagnant' = any(kn) and not tank
      when 'stake' then 'tide' = any(kn) or w ->> 'phase' = 'bridge'
      when 'feather' then not coalesce((arm ->> 'feather')::boolean, false)
      when 'bell' then boss and r.status = 'fight'
      when 'morph' then boss and r.status = 'fight' and not coalesce((arm ->> 'morph')::boolean, false) and public.yh_bot_role(j) = 'dps'
      when 'thread' then (w ->> 'phase' = 'trap' and not coalesce((w -> 'trap' ->> 'lit')::boolean, false)) or (w ->> 'phase' = 'bridge' and not coalesce((w -> 'pz' ->> 'lit')::boolean, false))
      when 'fan' then 'poison' = any(kn) or 'suffocate' = any(kn) or coalesce(mw -> 'cur', '{}'::jsonb) ? 'heavy'
      when 'water' then w ->> 'phase' in ('lock') or (w ->> 'phase' = 'trap' and not coalesce((w -> 'trap' ->> 'lit')::boolean, false) and not 'thread' = any(hand))
      when 'cake' then (hp < 45 and r.status = 'fight' and not 'reverse' = any(kn)) or coalesce(mw -> 'cur', '{}'::jsonb) ? 'small'
      when 'might' then boss and r.status = 'fight' and coalesce((mw -> 'buf' ->> 'might')::int, 0) < (w ->> 'floor')::int
      when 'steel' then boss and r.status = 'fight' and coalesce((mw -> 'buf' ->> 'steel')::int, 0) < (w ->> 'floor')::int
      when 'spring' then r.status = 'fight' and hp < 50 and not 'reverse' = any(kn) and coalesce((arm ->> 'spring')::int, 0) = 0
      when 'clearw' then (select count(*) from jsonb_array_elements_text(coalesce(w -> 'fx', '[]'::jsonb)) z
        where not coalesce((public.world_well_rules() -> 'floorfx' -> z ->> 'good')::boolean, false) and not coalesce(w -> 'off', '[]'::jsonb) ? z) >= 2
      when 'rope' then (hp < 35 and r.status = 'fight') or ('revive' = any(on_) and r.status = 'fight') or (w ->> 'phase' = 'bridge' and not coalesce((w -> 'pz' ->> 'lit')::boolean, false) and not coalesce((w -> 'pz' ->> 'tied')::boolean, false))
      else false end;
    if want and public.yh_w_follow(p_pol) then
      if public.yh_w_try(u, 'use', jsonb_build_object('run', p_run, 'tool', k)) is null then n := n + 1; end if;
    end if;
  end loop;
  return n;
end $f$;

create or replace function public.yh_w_burn(p_run uuid, p_pol text) returns int language plpgsql as $f$
declare w jsonb; kn text[]; k text; b record; seg int; hands text[];
begin
  if p_pol = 'none' then return 0; end if;
  select well into w from public.world_bijang_runs where run_id = p_run;
  if coalesce((w ->> 'boss')::boolean, false) then return 0; end if;
  seg := (w ->> 'floor')::int / 10;
  if coalesce((w ->> 'burn_seg')::int, -1) = seg then return 0; end if;
  kn := public.yh_w_known(w);
  hands := array(select jsonb_array_elements_text(m.well -> 'hand') from public.world_bijang_members m where m.run_id = p_run and m.entered and m.well ->> 'out' is null);
  select x into k from unnest(array['collapse', 'revive', 'suffocate', 'reverse', 'poison', 'drought', 'shadow', 'stagnant', 'tide', 'echo', 'blur', 'fast']) with ordinality z(x, o)
   where x = any(kn)
     and not (x = 'shadow' and 'mirror' = any(hands)) and not (x = 'poison' and ('incense' = any(hands) or 'fan' = any(hands)))
     and not (x = 'suffocate' and 'fan' = any(hands)) and not (x = 'fast' and 'channel' = any(hands)) and not (x = 'blur')
     and not (x = 'stagnant' and 'breath' = any(hands)) and not (x = 'tide' and 'stake' = any(hands))
   order by o limit 1;
  if k is null or not public.yh_w_follow(p_pol) then return 0; end if;
  for b in select m.owner_id from public.world_bijang_members m where m.run_id = p_run and m.entered and m.well ->> 'out' is null and coalesce((m.well ->> 'aura')::int, 0) >= 3 order by (m.well ->> 'aura')::int desc limit 1 loop
    if public.yh_w_try(b.owner_id, 'burn', jsonb_build_object('run', p_run, 'mech', k)) is null then return 1; end if;
  end loop;
  return 0;
end $f$;

create or replace function public.yh_w_pickact(na jsonb, skill_ok boolean, itm text, mo boolean) returns text language sql stable as $f$
  select x from jsonb_array_elements_text(na) with ordinality z(x, o)
   where x in ('guard', 'attack', 'call', 'back', 'hold', 'counter') or (x = 'skill' and skill_ok) or (x = 'item' and itm is not null and not mo)
   order by o limit 1
$f$;

create or replace function public.yh_w_choose(p_run uuid, fid uuid, u uuid, p_pol text) returns jsonb language plpgsql as $f$
declare w jsonb; f public.world_pfights%rowtype; c public.world_characters%rowtype; e public.world_active_encounters%rowtype; kn text[]; tg text[]; mw jsonb; act text := 'attack'; itm text;
  tank boolean; shown boolean; used jsonb; reverse_ boolean; skill_ok boolean; pf jsonb; gm jsonb; gk text; lockact boolean := false; see boolean;
  nd jsonb; nt text; na jsonb; dacts jsonb; mo boolean;
begin
  select well into w from public.world_bijang_runs where run_id = p_run;
  select * into f from public.world_pfights where fight_id = fid;
  select * into c from public.world_characters where owner_id = u;
  select * into e from public.world_active_encounters where owner_id = u;
  select well into mw from public.world_bijang_members where run_id = p_run and owner_id = u;
  tank := public.yh_bot_role(c.job_key) = 'tank';
  kn := public.yh_w_known(w);
  tg := array(select g ->> 'k' from jsonb_array_elements(public.world_well_rules() -> 'tangles') g where g ->> 'a' = any(kn) and g ->> 'b' = any(kn));
  shown := not ('fog' = any(public.world_well_on(w))) or coalesce((w ->> 'shown')::boolean, false);
  pf := coalesce(e.pfx, '{}'::jsonb);
  skill_ok := coalesce((pf ->> 'skill_ready')::int, 0) <= coalesce(e.turn_count, 0) + 1 and c.spiritual_power >= 30 and c.job_key <> 'medic';
  reverse_ := 'reverse' = any(kn) and p_pol <> 'none' and public.yh_w_follow(p_pol);
  itm := public.yh_w_heal_item(u, true);
  if 'seal' = any(kn) or coalesce(mw -> 'cur', '{}'::jsonb) ?| array['bound', 'toad'] or current_setting('yh.noitem', true) = (w ->> 'floor') then itm := null; end if;
  if 'mute' = any(kn) then skill_ok := false; end if;
  if c.health < 45 and itm is not null and not reverse_ and not coalesce((mw -> 'arm' ->> 'morph')::boolean, false) then act := 'item';
  elsif c.job_key = 'medic' and c.health < 60 and pf ->> 'med_used' is null and c.spiritual_power >= 25 and not reverse_ and not 'mute' = any(kn) then act := 'skill';
  elsif shown and f.target_id = u and coalesce(f.intent, '') like 'g!%' then act := 'guard';
  elsif p_pol <> 'none' and 'poison' = any(kn) and not coalesce((mw ->> 'cured')::boolean, false) and not 'poison_reverse' = any(tg) and itm is not null
        and c.health < 85 and not coalesce((mw -> 'arm' ->> 'morph')::boolean, false) and public.yh_w_follow(p_pol) then act := 'item';
  elsif p_pol <> 'none' and 'stagnant' = any(kn) and not tank and not coalesce((mw -> 'arm' ->> 'breath')::boolean, false) and f.target_id = u and c.health < 60 and (select count(*) from public.world_pfight_members pm where pm.fight_id = fid and pm.out_reason is null) > 1 and public.yh_w_follow(p_pol) then act := 'guard';
  elsif skill_ok then act := 'skill';
  end if;
  if act = 'item' and coalesce((mw -> 'arm' ->> 'morph')::boolean, false) then act := 'attack'; end if;
  gm := w -> 'gm';
  if p_pol <> 'none' and jsonb_typeof(gm) = 'object' and not coalesce((gm ->> 'clear')::boolean, false) and public.yh_w_follow(p_pol) then
    gk := gm -> 'list' ->> (gm ->> 'i')::int;
    see := not ('fog' = any(public.world_well_on(w)) and not coalesce((w ->> 'shown')::boolean, false) and not coalesce((w ->> 'reveal')::boolean, false)) or f.round >= (gm ->> 'due')::int - case when public.world_well_rules() -> 'gm' -> gk -> 'need' ->> 't' = 'seq' then 1 else 0 end;
    if see and gk = 'brace' and f.round = (gm ->> 'due')::int and not exists (select 1 from jsonb_each_text(coalesce(gm -> 'acts' -> (gm ->> 'due'), '{}'::jsonb)) v where v.value = 'guard') then
      act := 'guard'; lockact := true;
    elsif see and gk = 'still' and f.round = (gm ->> 'due')::int and act in ('attack', 'skill') then act := 'guard'; lockact := true;
    elsif see and gk = 'wash' and gm ->> 'tgt' = u::text and f.round between (gm ->> 'at')::int and (gm ->> 'due')::int and coalesce((gm ->> 'washed')::int, 0) < (gm ->> 'at')::int
      and itm is not null and not coalesce((mw -> 'arm' ->> 'morph')::boolean, false) and not coalesce(mw -> 'cur', '{}'::jsonb) ? 'bound' then act := 'item'; lockact := true;
    elsif see and gk = 'name' and f.round between (gm ->> 'at')::int and (gm ->> 'due')::int and coalesce((gm ->> 'called')::int, 0) < (gm ->> 'at')::int and not coalesce(mw -> 'cur', '{}'::jsonb) ? 'toad' then
      act := 'call'; lockact := true;
    elsif see and (public.world_well_rules() -> 'gm' -> gk) ? 'need' then
      nd := public.world_well_rules() -> 'gm' -> gk -> 'need';
      nt := nd ->> 't'; na := coalesce(nd -> 'acts', '[]'::jsonb); mo := coalesce((mw -> 'arm' ->> 'morph')::boolean, false);
      if nt in ('call', 'doom') and f.round between (gm ->> 'at')::int and (gm ->> 'due')::int and coalesce((gm ->> 'called')::int, 0) < (gm ->> 'at')::int and not coalesce(mw -> 'cur', '{}'::jsonb) ? 'toad' then
        act := 'call'; lockact := true;
      elsif nt = 'split' and f.round = (gm ->> 'due')::int then
        act := coalesce(public.yh_w_pickact(case when gm ->> 'tgt' = u::text then nd -> 'tgt' else nd -> 'rest' end, skill_ok, itm, mo), act); lockact := true;
      elsif nt = 'pair' and f.round = (gm ->> 'due')::int then
        act := coalesce(public.yh_w_pickact(case when gm ->> 'tgt' = u::text then nd -> 'tgt' else nd -> 'rest' end, skill_ok, itm, mo), act); lockact := true;
      elsif nt = 'seq' and f.round in ((gm ->> 'due')::int - 1, (gm ->> 'due')::int) then
        act := coalesce(public.yh_w_pickact(case when f.round < (gm ->> 'due')::int then nd -> 'first' else nd -> 'then' end, skill_ok, itm, mo), act); lockact := true;
      elsif nt = 'distinct' and f.round = (gm ->> 'due')::int then
        dacts := coalesce(gm -> 'acts' -> (gm ->> 'due'), '{}'::jsonb);
        act := coalesce((select x from unnest(array['attack', 'guard', 'back', 'hold', 'counter', 'call']) x where not exists (select 1 from jsonb_each_text(dacts) v where v.value = x) limit 1), act); lockact := true;
      elsif nt = 'tgt' and gm ->> 'tgt' = u::text and f.round between (gm ->> 'at')::int and (gm ->> 'due')::int then
        if not na ? act then act := coalesce(public.yh_w_pickact(na, skill_ok, itm, mo), act); end if; lockact := true;
      elsif nt = 'tgt_not' and gm ->> 'tgt' = u::text and f.round = (gm ->> 'due')::int then
        if na ? act then act := coalesce(public.yh_w_pickact('["attack", "skill", "item", "guard"]'::jsonb - array(select jsonb_array_elements_text(na)), skill_ok, itm, mo), act); end if; lockact := true;
      elsif f.round = (gm ->> 'due')::int and nt in ('any', 'none', 'all', 'half') then
        dacts := coalesce(gm -> 'acts' -> (gm ->> 'due'), '{}'::jsonb);
        if nt = 'any' then
          if not na ? act and not exists (select 1 from jsonb_each_text(dacts) v where na ? v.value) then act := coalesce(public.yh_w_pickact(na, skill_ok, itm, mo), act); end if;
        elsif nt = 'none' then
          if na ? act then act := coalesce(public.yh_w_pickact('["guard", "attack", "skill", "item"]'::jsonb - array(select jsonb_array_elements_text(na)), skill_ok, itm, mo), act); end if;
        elsif not na ? act then act := coalesce(public.yh_w_pickact(na, skill_ok, itm, mo), act);
        end if;
        lockact := true;
      elsif f.round < (gm ->> 'due')::int and na ? 'skill' and not na ? 'attack' and act = 'skill' and nt in ('any', 'half', 'all') then
        act := 'attack';
      end if;
    end if;
  end if;
  if not lockact and p_pol <> 'none' and ('blur' = any(kn) or ('blur' = any(public.world_well_on(w)) and f.round >= 2)) and not coalesce((w ->> 'called')::boolean, false)
     and not coalesce(mw -> 'cur', '{}'::jsonb) ? 'toad' and public.yh_w_follow(p_pol) then
    act := 'call'; lockact := true;
  end if;
  if not lockact and p_pol <> 'none' and public.yh_w_follow(p_pol) then
    nd := public.world_well_num(public.world_well_rules(), (w ->> 'floor')::int);
    if 'collapse' = any(kn) and f.round % (nd ->> 'collapse_every')::int = 0 then act := 'guard'; lockact := true;
    elsif 'suffocate' = any(kn) and f.round % (nd ->> 'breath_every')::int = 0 and act not in ('guard', 'item') then act := 'guard'; lockact := true;
    end if;
  end if;
  if not lockact and p_pol <> 'none' and 'echo' = any(kn) and public.yh_w_follow(p_pol) then
    used := coalesce(w -> 'acts' -> f.round::text, '[]'::jsonb);
    if used ? act and (act <> 'guard' or 'echo_fast' = any(tg)) then
      act := case when not used ? 'attack' then 'attack' when not used ? 'skill' and skill_ok then 'skill'
                  when not used ? 'item' and itm is not null and c.health < 95 and not reverse_ then 'item'
                  when not used ? 'guard' or not 'echo_fast' = any(tg) then 'guard' else 'attack' end;
    end if;
  end if;
  return jsonb_build_object('a', act, 'i', case when act = 'item' then itm end);
end $f$;

create or replace procedure public.yh_w_run(p_ids uuid[], p_pol text, p_seed float8, p_fresh boolean, p_tag text, p_cap int default 6000, inout res jsonb default null)
 language plpgsql as $f$
declare n int := array_length(p_ids, 1); u uuid; pid uuid; rid uuid; r public.world_bijang_runs%rowtype; w jsonb; f public.world_pfights%rowtype; it int := 0; err text;
  secs numeric := 0; fsecs numeric := 0; cur_floor int := -1; turns int := 0; floors int := 0; ch jsonb; m record; t0 jsonb; tok0 int; tok1 int; inv0 int; inv1 int;
  deaths jsonb := '[]'::jsonb; fmech jsonb := '{}'::jsonb; start_floor int; stall int := 0; last text; sig text; cnt jsonb := '{}'::jsonb; k text; hand text[]; best text; worst text; offer text[];
  mx jsonb; cell int; safe int[]; lit boolean; hint int; done_floor text := ''; ended text; tries int; dead_why text; fd jsonb; lastlog jsonb;
  mem jsonb := '{}'::jsonb; pend text; pend_hp int; hpnow int; ru jsonb := public.world_well_rules(); opener uuid; ohp int;
begin
  perform setseed(p_seed);
  perform set_config('yh.sim', '1', false);
  foreach u in array p_ids loop
    perform public.yh_w_reset(u, p_fresh);
    delete from public.world_party_members where owner_id = u;
  end loop;
  delete from public.world_parties where leader_id = any(p_ids) and not exists (select 1 from public.world_party_members pm where pm.party_id = world_parties.party_id);
  if n > 1 then
    insert into public.world_parties(leader_id) values (p_ids[1]) returning party_id into pid;
    for i in 1 .. n loop insert into public.world_party_members(party_id, owner_id, role) values (pid, p_ids[i], case when i = 1 then 'leader' else 'member' end); end loop;
  end if;
  select coalesce(sum(tokens), 0) into tok0 from public.world_well_state where owner_id = any(p_ids);
  select coalesce(sum(coalesce((inventory ->> 'banyo_salve')::int, 0) + coalesce((inventory ->> 'grand_pill')::int, 0) + coalesce((inventory ->> 'rejuv_pill')::int, 0)), 0) into inv0 from public.world_characters where owner_id = any(p_ids);
  hand := array(select k2 from public.world_well_state s, jsonb_array_elements_text(s.box) k2 where s.owner_id = p_ids[1] order by public.yh_w_toolrank(k2) limit 2);
  err := public.yh_w_try(p_ids[1], 'enter', jsonb_build_object('solo', n = 1, 'fresh', p_fresh, 'deep', coalesce(current_setting('yh.sim_deep', true), '') = '1', 'tools', to_jsonb(coalesce(hand, '{}')))
    || case when not exists (select 1 from public.world_characters c, jsonb_array_elements_text((public.world_hold_rules() -> 'shields') || (public.world_hold_rules() -> 'healers')) j
      where c.owner_id = any(p_ids) and c.job_key = j) then '{"stance": "hold"}'::jsonb else '{}'::jsonb end);
  if err is not null then res := jsonb_build_object('error', 'enter: ' || err); return; end if;
  select x.run_id into rid from public.world_bijang_runs x join public.world_bijang_members b on b.run_id = x.run_id and b.owner_id = p_ids[1] where x.kind = 'well' order by x.created_at desc limit 1;
  if n > 1 then
    for i in 2 .. n loop
      hand := array(select k2 from public.world_well_state s, jsonb_array_elements_text(s.box) k2 where s.owner_id = p_ids[i] order by public.yh_w_toolrank(k2) limit 2);
      err := public.yh_w_try(p_ids[i], 'join', jsonb_build_object('run', rid, 'fresh', p_fresh, 'tools', to_jsonb(coalesce(hand, '{}'))));
      if err is not null then res := jsonb_build_object('error', 'join: ' || err); return; end if;
    end loop;
    err := public.yh_w_try(p_ids[1], 'go', jsonb_build_object('run', rid));
    if err is not null then res := jsonb_build_object('error', 'go: ' || err); return; end if;
  end if;
  select (well ->> 'start')::int into start_floor from public.world_bijang_runs where run_id = rid;
  commit;
  loop
    it := it + 1;
    select * into r from public.world_bijang_runs where run_id = rid;
    w := r.well;
    exit when r.status = 'end';
    if it > p_cap then ended := 'cap'; exit; end if;
    if (w ->> 'floor')::int is distinct from cur_floor then
      if cur_floor >= 0 then floors := floors + 1; end if;
      cur_floor := (w ->> 'floor')::int; fsecs := 0;
      fmech := fmech || jsonb_build_object(cur_floor::text, jsonb_build_object('m', w -> 'mechs', 'boss', w -> 'boss', 'off', w -> 'off'));
      secs := secs + 12; commit;
    end if;
    sig := r.status || '|' || coalesce(w ->> 'phase', '') || '|' || coalesce(w ->> 'floor', '') || '|' || coalesce(r.fight_id::text, '') || '|' || coalesce((select round || ':' || coalesce(turn_id::text, '') || ':' || hp from public.world_pfights where fight_id = r.fight_id), '');
    select * into u from (select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.owner_id = r.leader_id desc limit 1) z;
    if u is null then ended := 'nobody'; exit; end if;
    if r.status = 'fight' then
      select * into f from public.world_pfights where fight_id = r.fight_id;
      if f.status = 'fight' and f.round > 400 then ended := 'long_fight'; res := coalesce(res, '{}') || jsonb_build_object('long_fight', jsonb_build_object('floor', w ->> 'floor', 'hp', f.hp, 'max', f.max_hp, 'mechs', w -> 'mechs')); exit; end if;
      if f.status = 'fight' and f.turn_id is not null then
        if done_floor not like '%' || r.fight_id::text || f.turn_id::text || ':' || f.round || ';%' then
          done_floor := right(done_floor, 2000) || r.fight_id::text || f.turn_id::text || ':' || f.round || ';';
          perform public.yh_w_burn(rid, p_pol);
          perform public.yh_w_tools(rid, f.turn_id, p_pol, fsecs);
        elsif (select health from public.world_characters where owner_id = f.turn_id) < 45 then
          perform public.yh_w_tools(rid, f.turn_id, p_pol, fsecs);
        end if;
        update public.world_bijang_runs set well = jsonb_set(well, '{at}', to_jsonb(now() - make_interval(secs => fsecs::float8))) where run_id = rid and well ? 'at';
        select * into f from public.world_pfights where fight_id = r.fight_id;
        if f.status = 'fight' and f.turn_id is not null then
          ch := public.yh_w_choose(rid, f.fight_id, f.turn_id, p_pol);
          cnt := cnt || jsonb_build_object('act_' || (ch ->> 'a'), coalesce((cnt ->> ('act_' || (ch ->> 'a')))::int, 0) + 1);
          err := public.yh_w_fact(f.turn_id, f.fight_id, ch ->> 'a', ch ->> 'i');
          if err is not null and ch ->> 'a' = 'item' then
            perform set_config('yh.noitem', w ->> 'floor', false);
            ch := public.yh_w_choose(rid, f.fight_id, f.turn_id, p_pol);
            err := public.yh_w_fact(f.turn_id, f.fight_id, ch ->> 'a', ch ->> 'i');
          end if;
          if err is not null then
            cnt := cnt || jsonb_build_object('fact_err', coalesce((cnt ->> 'fact_err')::int, 0) + 1);
            err := public.yh_w_fact(f.turn_id, f.fight_id, 'attack', null);
            if err is not null then err := public.yh_w_fact(f.turn_id, f.fight_id, 'guard', null); end if;
            if err is not null then res := coalesce(res, '{}') || jsonb_build_object('last_err', err); end if;
          end if;
          turns := turns + 1;
          secs := secs + case when 'fast' = any(public.world_well_on(w)) then 4 else 5 end;
          fsecs := fsecs + case when 'fast' = any(public.world_well_on(w)) then 4 else 5 end;
        end if;
      else
        err := public.yh_w_try(u, 'tick', jsonb_build_object('run', rid));
        perform public.yh_w_as(u); perform public.world_well_view(rid);
      end if;
    elsif w ->> 'phase' = 'trap' then
      for m in select b.owner_id, b.well from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
        perform public.yh_w_tools(rid, m.owner_id, p_pol, fsecs);
      end loop;
      for m in select b.owner_id, b.well from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
        select well into w from public.world_bijang_runs where run_id = rid;
        exit when w ->> 'phase' <> 'trap';
        continue when w -> 'trap' -> 'picks' ? m.owner_id::text;
        lit := coalesce((w -> 'trap' ->> 'lit')::boolean, false);
        hint := (m.well ->> 'hint')::int;
        safe := array(select c2 from generate_series(1, 5) c2 where not (lit and (w -> 'trap' -> 'cells') @> to_jsonb(c2)) and (hint is null or c2 <> hint or p_pol = 'none'));
        cell := safe[1 + floor(random() * array_length(safe, 1))::int];
        err := public.yh_w_try(m.owner_id, 'cell', jsonb_build_object('run', rid, 'n', cell));
      end loop;
      secs := secs + 8;
      select well into w from public.world_bijang_runs where run_id = rid;
      if w ->> 'phase' = 'trap' then
        update public.world_bijang_runs set well = jsonb_set(well, '{trap,ends}', to_jsonb(now() - interval '1 second')) where run_id = rid;
        err := public.yh_w_try(u, 'tick', jsonb_build_object('run', rid));
      end if;
    elsif w ->> 'phase' = 'lock' then
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
        perform public.yh_w_tools(rid, m.owner_id, p_pol, fsecs);
      end loop;
      select well into w from public.world_bijang_runs where run_id = rid;
      if w ->> 'phase' = 'lock' then
        if p_pol = 'none' or not public.yh_w_follow(p_pol) then
          err := public.yh_w_try(u, 'force', jsonb_build_object('run', rid));
        else
          tries := 0;
          loop
            select well into w from public.world_bijang_runs where run_id = rid;
            exit when w ->> 'phase' <> 'lock' or (w -> 'lock' ->> 'tries')::int >= 6;
            exit when w -> 'lock' ->> 'ends' is not null and fsecs + 5 > 90;
            select b.owner_id into u from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
              where b.run_id = rid and b.entered and b.well ->> 'out' is null order by c.perception desc, random() limit 1;
            err := public.yh_w_try(u, 'key', jsonb_build_object('run', rid));
            secs := secs + 5; fsecs := fsecs + 5; tries := tries + 1;
            exit when tries > 10;
          end loop;
          select * into r from public.world_bijang_runs where run_id = rid;
          if r.well ->> 'phase' = 'lock' and r.status <> 'fight' then
            if r.well -> 'lock' ->> 'ends' is not null and fsecs + 5 > 90 then
              update public.world_bijang_runs set well = jsonb_set(well, '{lock,ends}', to_jsonb(now() - interval '1 second')) where run_id = rid;
              err := public.yh_w_try(r.leader_id, 'tick', jsonb_build_object('run', rid));
            else
              err := public.yh_w_try(r.leader_id, 'force', jsonb_build_object('run', rid));
            end if;
          end if;
        end if;
      end if;
    elsif (public.world_well_rules() -> 'rooms') ? (w ->> 'phase') then
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
        perform public.yh_w_tools(rid, m.owner_id, p_pol, fsecs);
      end loop;
      perform public.yh_w_untie(rid, p_pol);
      k := public.yh_w_room(rid, p_pol);
      cnt := cnt || jsonb_build_object('room_' || (w ->> 'phase') || '_' || coalesce(k, '?'), coalesce((cnt ->> ('room_' || (w ->> 'phase') || '_' || coalesce(k, '?')))::int, 0) + 1);
      secs := secs + 20;
    elsif w ->> 'phase' = 'mimic' then
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
        perform public.yh_w_tools(rid, m.owner_id, p_pol, fsecs);
      end loop;
      select well into w from public.world_bijang_runs where run_id = rid;
      if p_pol <> 'none' and not coalesce((w -> 'mimic' ->> 'lit')::boolean, false) then
        for m in select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
          select well into w from public.world_bijang_runs where run_id = rid;
          exit when coalesce((w -> 'mimic' ->> 'lit')::boolean, false);
          if public.yh_w_follow(p_pol) then err := public.yh_w_try(m.owner_id, 'peek', jsonb_build_object('run', rid)); secs := secs + 4; end if;
        end loop;
      end if;
      select * into r from public.world_bijang_runs where run_id = rid; w := r.well;
      lit := coalesce((w -> 'mimic' ->> 'lit')::boolean, false);
      if p_pol = 'none' then k := 'open';
      elsif lit then k := case when (w -> 'mimic' ->> 'is')::boolean then 'skip' else 'open' end;
      elsif 'seal' = any(public.world_well_on(w)) and not exists (select 1 from public.world_bijang_members b, jsonb_array_elements_text(coalesce(b.well -> 'hand', '[]'::jsonb)) h
          where b.run_id = rid and b.entered and b.well ->> 'out' is null and h = 'clearw' and not coalesce(b.well -> 'used', '[]'::jsonb) ? 'clearw') then k := 'skip';
      else k := case when (select avg(c.health) from public.world_characters c join public.world_bijang_members b on b.owner_id = c.owner_id and b.run_id = rid and b.entered and b.well ->> 'out' is null) >= 60 then 'open' else 'skip' end;
      end if;
      cnt := cnt || jsonb_build_object('mimic_' || k || case when lit then '_lit' else '' end || case when (w -> 'mimic' ->> 'is')::boolean then '_is' else '_no' end,
        coalesce((cnt ->> ('mimic_' || k || case when lit then '_lit' else '' end || case when (w -> 'mimic' ->> 'is')::boolean then '_is' else '_no' end))::int, 0) + 1);
      err := public.yh_w_try(r.leader_id, k, jsonb_build_object('run', rid));
      secs := secs + 4;
    elsif w ->> 'phase' = 'pick' then
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
        perform public.yh_w_tools(rid, m.owner_id, p_pol, fsecs);
      end loop;
      perform public.yh_w_untie(rid, p_pol);
      select well into w from public.world_bijang_runs where run_id = rid;
      if p_pol = 'none' or not public.yh_w_follow(p_pol) then
        select (g ->> 'i')::int, g ->> 'name' into cell, pend from jsonb_array_elements(w -> 'pick') g order by random() limit 1;
      else
        select (g ->> 'i')::int, g ->> 'name' into cell, pend from jsonb_array_elements(w -> 'pick') g
         order by coalesce((g ->> 'pre')::boolean, false), coalesce((mem ->> (g ->> 'name'))::numeric, (select avg(v::numeric) from jsonb_each_text(mem) z(kk, v)), 20) + random() * 12 limit 1;
      end if;
      select coalesce(sum(case when c.downed_at is null then c.health else 0 end), 0) into pend_hp from public.world_characters c join public.world_bijang_members b on b.owner_id = c.owner_id
        where b.run_id = rid and b.entered and b.well ->> 'out' is null;
      err := public.yh_w_try(u, 'guard', jsonb_build_object('run', rid, 'i', cell));
      if err is not null then res := coalesce(res, '{}') || jsonb_build_object('pick_err', err); pend := null; end if;
      cnt := cnt || jsonb_build_object('picks', coalesce((cnt ->> 'picks')::int, 0) + 1);
      secs := secs + 4;
    elsif w ->> 'phase' = 'chest' and jsonb_typeof(w -> 'chest') = 'object' and not coalesce((w -> 'chest' ->> 'open')::boolean, false) then
      if pend is not null then
        select coalesce(sum(case when c.downed_at is null then c.health else 0 end), 0) into hpnow from public.world_characters c join public.world_bijang_members b on b.owner_id = c.owner_id
          where b.run_id = rid and b.entered and b.well ->> 'out' is null;
        mem := mem || jsonb_build_object(pend, greatest(0, pend_hp - hpnow)); pend := null;
      end if;
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
        perform public.yh_w_tools(rid, m.owner_id, p_pol, fsecs);
      end loop;
      select c.owner_id, c.health into opener, ohp from public.world_characters c join public.world_bijang_members b on b.owner_id = c.owner_id
        where b.run_id = rid and b.entered and b.well ->> 'out' is null and c.downed_at is null order by c.health desc limit 1;
      k := w -> 'chest' ->> 'tier';
      if p_pol = 'none' then k := 'chest_open';
      elsif not public.yh_w_follow(p_pol) then k := case when random() < 0.5 then 'chest_open' else 'chest_skip' end;
      elsif k = 'gold' and 'seal' = any(public.world_well_on(w)) and not exists (select 1 from public.world_bijang_members b, jsonb_array_elements_text(coalesce(b.well -> 'hand', '[]'::jsonb)) h
          where b.run_id = rid and b.entered and b.well ->> 'out' is null and h = 'clearw' and not coalesce(b.well -> 'used', '[]'::jsonb) ? 'clearw') then k := 'chest_skip';
      elsif k = 'gold' then k := case when ohp >= 60 then 'chest_open' else 'chest_skip' end;
      elsif k = 'silver' and (select min(c.health) from public.world_characters c join public.world_bijang_members b on b.owner_id = c.owner_id
          where b.run_id = rid and b.entered and b.well ->> 'out' is null and c.downed_at is null) <= (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'boom_dmg')::int then k := 'chest_skip';
      else k := 'chest_open'; end if;
      err := public.yh_w_try(coalesce(opener, u), k, jsonb_build_object('run', rid));
      cnt := cnt || jsonb_build_object(k || '_' || (w -> 'chest' ->> 'tier'), coalesce((cnt ->> (k || '_' || (w -> 'chest' ->> 'tier')))::int, 0) + 1);
      if err is not null then res := coalesce(res, '{}') || jsonb_build_object('chest_err', err); end if;
      secs := secs + 4;
    elsif w ->> 'phase' in ('chest', 'rest') then
      if pend is not null then
        select coalesce(sum(case when c.downed_at is null then c.health else 0 end), 0) into hpnow from public.world_characters c join public.world_bijang_members b on b.owner_id = c.owner_id
          where b.run_id = rid and b.entered and b.well ->> 'out' is null;
        mem := mem || jsonb_build_object(pend, greatest(0, pend_hp - hpnow)); pend := null;
      end if;
      perform public.yh_w_untie(rid, p_pol);
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null order by b.joined_at loop
        for i in 1 .. 4 loop
          select well into mx from public.world_bijang_members where run_id = rid and owner_id = m.owner_id;
          exit when jsonb_typeof(mx -> 'offer') is distinct from 'array';
          offer := array(select jsonb_array_elements_text(mx -> 'offer'));
          hand := array(select jsonb_array_elements_text(coalesce(mx -> 'hand', '[]'::jsonb)));
          select x into best from unnest(offer) x where (select count(*) from unnest(hand) h where h = x) < (ru ->> 'stack')::int order by public.yh_w_toolrank(x), random() limit 1;
          select x into worst from unnest(hand) x order by public.yh_w_toolrank(x) desc limit 1;
          if p_pol = 'none' or best is null or not public.yh_w_follow(p_pol) then
            err := public.yh_w_try(m.owner_id, 'pass', jsonb_build_object('run', rid));
          elsif array_length(hand, 1) is null or array_length(hand, 1) < (ru ->> 'slots')::int then
            err := public.yh_w_try(m.owner_id, 'pick', jsonb_build_object('run', rid, 'tool', best));
          elsif public.yh_w_toolrank(best) < public.yh_w_toolrank(worst) then
            err := public.yh_w_try(m.owner_id, 'pick', jsonb_build_object('run', rid, 'tool', best, 'drop', worst));
          else
            err := public.yh_w_try(m.owner_id, 'pass', jsonb_build_object('run', rid));
          end if;
          if err is not null then err := public.yh_w_try(m.owner_id, 'pass', jsonb_build_object('run', rid)); end if;
        end loop;
        select * into ch from (select to_jsonb(c) from public.world_characters c where owner_id = m.owner_id) z;
        if (ch ->> 'health')::int < 75 then
          k := public.yh_w_heal_item(m.owner_id, false);
          if k is not null and public.yh_w_use(m.owner_id, k) is null then cnt := cnt || jsonb_build_object('heal_out', coalesce((cnt ->> 'heal_out')::int, 0) + 1); end if;
        end if;
        if (ch ->> 'spiritual_power')::int < 45 and coalesce((ch -> 'inventory' ->> 'heavenly_dew')::int, 0) > 0 then perform public.yh_w_use(m.owner_id, 'heavenly_dew'); end if;
      end loop;
      select * into r from public.world_bijang_runs where run_id = rid; w := r.well;
      if p_pol = 'best' and jsonb_typeof(w -> 'next' -> 'alt') = 'array' and (n > 1 or public.yh_bot_role((select job_key from public.world_characters where owner_id = p_ids[1])) = 'dps')
         and (select min(c.health) from public.world_characters c join public.world_bijang_members b on b.owner_id = c.owner_id and b.run_id = rid and b.entered and b.well ->> 'out' is null) >= 85 then
        err := public.yh_w_try(r.leader_id, 'descend', jsonb_build_object('run', rid, 'hard', true));
        cnt := cnt || jsonb_build_object('hard', coalesce((cnt ->> 'hard')::int, 0) + 1);
      else
        err := public.yh_w_try(r.leader_id, 'descend', jsonb_build_object('run', rid));
      end if;
      secs := secs + 10;
      if err is not null then res := coalesce(res, '{}') || jsonb_build_object('descend_err', err); end if;
    else
      err := public.yh_w_try(u, 'tick', jsonb_build_object('run', rid));
      perform public.yh_w_as(u); perform public.world_well_view(rid);
    end if;
    cnt := cnt || jsonb_build_object('grow_max', greatest(coalesce((cnt ->> 'grow_max')::int, 0), coalesce((w ->> 'grow')::int, 0)),
      'cursed_max', greatest(coalesce((cnt ->> 'cursed_max')::int, 0), (select count(*) from public.world_bijang_members b, jsonb_object_keys(coalesce(b.well -> 'cur', '{}'::jsonb)) z where b.run_id = rid and b.entered and b.well ->> 'out' is null)::int));
    for m in select b.owner_id, b.name, b.well from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is not null
       and not coalesce(cnt -> 'dl', '{}'::jsonb) ? b.owner_id::text loop
      cnt := cnt || jsonb_build_object('dl', coalesce(cnt -> 'dl', '{}'::jsonb) || jsonb_build_object(m.owner_id::text, jsonb_build_object('name', m.name, 'floor', (select r2.well ->> 'floor' from public.world_bijang_runs r2 where r2.run_id = rid),
        'why', m.well ->> 'out', 'fight', (select jsonb_agg(x) from (select x from public.world_pfights pf, jsonb_array_elements_text(pf.log) with ordinality z(x, o) where pf.fight_id = (select r2.fight_id from public.world_bijang_runs r2 where r2.run_id = rid) order by o desc limit 6) q),
        'room', (select jsonb_agg(x) from (select x from public.world_bijang_runs r2, jsonb_array_elements_text(r2.log) with ordinality z(x, o) where r2.run_id = rid order by o desc limit 6) q))));
    end loop;
    if sig = last then stall := stall + 1; else stall := 0; end if;
    last := sig;
    commit;
    if stall > 20 then ended := 'stuck'; res := coalesce(res, '{}') || jsonb_build_object('stuck', sig, 'err', err); exit; end if;
  end loop;
  select * into r from public.world_bijang_runs where run_id = rid;
  if r.status <> 'end' then
    for m in select b.owner_id from public.world_bijang_members b where b.run_id = rid and b.entered and b.well ->> 'out' is null loop
      perform public.world_well_floor(rid, 'out', jsonb_build_object('uid', m.owner_id, 'why', 'exit'));
    end loop;
    update public.world_bijang_runs set status = 'end', result = coalesce(ended, 'sim') where run_id = rid;
    if r.fight_id is not null then update public.world_pfights set status = 'fled' where fight_id = r.fight_id and status in ('gather', 'fight'); end if;
  end if;
  select * into r from public.world_bijang_runs where run_id = rid;
  for m in select b.owner_id, b.name, b.well, c.downed_at from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
     where b.run_id = rid and (b.well ->> 'down_floor' is not null or (c.downed_at is not null and b.entered)) loop
    fd := fmech -> coalesce(m.well ->> 'down_floor', r.well ->> 'floor');
    deaths := deaths || jsonb_build_array(jsonb_build_object('job', (select job_key from public.world_characters where owner_id = m.owner_id), 'floor', coalesce(m.well ->> 'down_floor', r.well ->> 'floor')::int,
      'mechs', fd -> 'm', 'off', fd -> 'off', 'boss', fd -> 'boss', 'how', case when m.well ->> 'down_floor' is null then 'downed_but_' || coalesce(m.well ->> 'out', '?') end));
  end loop;
  select coalesce(sum(tokens), 0) into tok1 from public.world_well_state where owner_id = any(p_ids);
  select coalesce(sum(coalesce((inventory ->> 'banyo_salve')::int, 0) + coalesce((inventory ->> 'grand_pill')::int, 0) + coalesce((inventory ->> 'rejuv_pill')::int, 0)), 0) into inv1 from public.world_characters where owner_id = any(p_ids);
  select (select coalesce(max((b.well ->> 'deep')::int), 0) from public.world_bijang_members b where b.run_id = rid) into tries;
  cnt := cnt || jsonb_build_object('curse_end', exists (select 1 from jsonb_array_elements_text(coalesce((select log from public.world_bijang_runs where run_id = rid), '[]'::jsonb)) xl where xl like '%이름이 흐려졌다%'),
    'wipe', (select count(*) from public.world_pfights pf0 join public.world_bijang_fights bf on bf.fight_id = pf0.fight_id, jsonb_array_elements_text(pf0.log) xl where bf.run_id = rid and xl like '물이 우물 목까지%'),
    'gm_miss', (select count(*) from public.world_pfights pf0 join public.world_bijang_fights bf on bf.fight_id = pf0.fight_id, jsonb_array_elements_text(pf0.log) xl,
      jsonb_each(public.world_well_rules() -> 'gm') gq where bf.run_id = rid and gq.value ? 'fail' and coalesce(gq.value ->> 'ok', '') <> gq.value ->> 'fail' and xl like '「' || (gq.value ->> 'name') || '」 · %' || (gq.value ->> 'fail') || '%'),
    'gm_ok', (select count(*) from public.world_pfights pf0 join public.world_bijang_fights bf on bf.fight_id = pf0.fight_id, jsonb_array_elements_text(pf0.log) xl where bf.run_id = rid and xl like '「%」 · %' and (xl like '%받아 냈%' or xl like '%되찾았%' or xl like '%깨졌다%' or xl like '%씻어 냈%')));
  lastlog := (select jsonb_agg(x) from (select x from jsonb_array_elements(coalesce((select log from public.world_bijang_runs where run_id = rid), '[]'::jsonb)) with ordinality t(x, o) order by o desc limit 8) z);
  res := coalesce(res, '{}') || jsonb_build_object('stance', (select x.well ->> 'stance' from public.world_bijang_runs x where x.run_id = rid), 'run', rid, 'start', start_floor, 'deep', tries, 'result', coalesce(r.result, ended), 'turns', turns, 'floors', floors, 'secs', secs,
    'tokens', tok1 - tok0, 'items', inv0 - inv1, 'deaths', deaths, 'cnt', cnt, 'lastlog', lastlog, 'stone', (select (lap ->> 'stone')::int from public.world_well_state where owner_id = p_ids[1]));
  insert into public.yh_w_runs(tag, jobs, policy, seed, start_floor, reached, result, turns, floors, secs, tokens, items_used, deaths, info)
  values (p_tag, array(select job_key from public.world_characters c join unnest(p_ids) with ordinality z(x, o) on c.owner_id = z.x order by z.o), p_pol, p_seed, start_floor, tries,
    coalesce(r.result, ended), turns, floors, secs, tok1 - tok0, inv0 - inv1, deaths, res - 'deaths');
  commit;
end $f$;

create or replace procedure public.yh_w_go(p_idx int[], p_pol text, p_seed float8, p_fresh boolean, p_tag text, p_cap int default 6000)
 language plpgsql as $f$
declare ids uuid[]; res jsonb;
begin
  ids := array(select c.owner_id from unnest(p_idx) with ordinality z(i, o) join public.yh_w_chars c on c.idx = z.i order by z.o);
  call public.yh_w_run(ids, p_pol, p_seed, p_fresh, p_tag, p_cap, res);
  raise notice '%', res;
end $f$;
