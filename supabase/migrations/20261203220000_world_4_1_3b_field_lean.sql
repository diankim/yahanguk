do $$ begin
  if md5(pg_get_functiondef('public.world_field_snapshot()'::regprocedure)) <> '221f02303244ec5e11a9c2f16cd31f0f' then raise exception 'world_field_snapshot 모양이 예상과 다릅니다'; end if;
end $$;

CREATE OR REPLACE FUNCTION public.world_field_snapshot()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; r public.world_map_regions%rowtype;
  n public.world_exploration_nodes%rowtype; st int; mx int; theme text; weapon jsonb; chap text; svj jsonb; svp int; v_lean boolean := current_setting('yh.field_lean', true) = '1'; o jsonb;
BEGIN
  IF uid IS NULL THEN RAISE EXCEPTION '로그인이 필요합니다.'; END IF;
  PERFORM public.world_death_sweep();
  SELECT * INTO c FROM public.world_characters WHERE owner_id = uid;
  IF NOT FOUND THEN RAISE EXCEPTION '캐릭터를 먼저 만드세요.'; END IF;
  r := public.world_field_region(c.location);
  svj := CASE WHEN v_lean THEN NULL ELSE public.world_field_survey(uid, r.region_id) END; svp := coalesce((svj ->> 'pct')::int, 0);
  SELECT * INTO n FROM public.world_exploration_nodes WHERE node_id = c.current_exploration_node_id AND region_id = r.region_id;
  IF n.node_id IS NULL THEN
    SELECT * INTO n FROM public.world_exploration_nodes WHERE region_id = r.region_id AND hierarchy_level = 1 LIMIT 1;
  END IF;
  st := public.world_stamina_now(c.stamina, c.stamina_at, c.level); mx := public.world_stamina_max(c.level);
  SELECT t.theme INTO theme FROM public.world_region_theme t WHERE t.region_id = r.region_id;
  SELECT jsonb_build_object('item_id', i.item_id, 'name', i.item_name, 'type', coalesce(i.equipment_traits ->> 'weapon_type', 'melee'),
      'power', round(coalesce((i.equipment_traits ->> 'power')::numeric, 0), 1))
    INTO weapon FROM public.world_character_equipment e JOIN public.world_item_catalog i ON i.item_id = e.item_id
    WHERE e.owner_id = uid AND e.slot = 'weapon';
  chap := CASE WHEN v_lean THEN NULL ELSE public.world_story_current(uid) END;
  o := jsonb_build_object(
    'region', CASE WHEN v_lean THEN NULL ELSE jsonb_build_object('region_id', r.region_id, 'region_name', r.region_name, 'territory_name', r.territory_name,
      'faction_id', r.control_faction_id, 'faction_name', r.faction_control, 'danger', r.danger_level, 'min_level', r.min_level,
      'safe', r.is_safe_zone, 'shop_name', r.shop_name, 'has_stable', r.has_stable OR public.world_weak_lift(uid, r.region_id, 'stable'), 'weak', public.world_weak_view(uid, r.region_id), 'project', public.world_project_brief(uid), 'regular', public.world_regular_brief(uid), 'theme', theme, 'description', r.description,
      'rest_spot_name', r.rest_spot_name, 'rest_spot_type', r.rest_spot_type, 'rest_fee', r.rest_fee, 'rest_quality', coalesce(r.rest_quality, 1)) END,
    'stamina', jsonb_build_object('now', st, 'max', mx, 'per_seconds', 900,
      'next_at', CASE WHEN st >= mx THEN NULL ELSE c.stamina_at + make_interval(secs => (floor(greatest(0, extract(epoch FROM now() - c.stamina_at)) / 900)::int + 1) * 900) END),
    'gear_warn', (SELECT coalesce(jsonb_agg(jsonb_build_object('slot', ge.slot, 'name', gi.item_name, 'dur', gd.durability, 'max', public.world_item_max_durability(ge.item_id))), '[]'::jsonb)
      FROM public.world_character_equipment ge JOIN public.world_item_catalog gi ON gi.item_id = ge.item_id
      JOIN public.world_item_durability gd ON gd.owner_id = ge.owner_id AND gd.item_id = ge.item_id
      WHERE ge.owner_id = uid AND gd.durability * 4 < public.world_item_max_durability(ge.item_id)),
    'weapon', coalesce(weapon, jsonb_build_object('item_id', NULL, 'name', '맨손', 'type', 'melee', 'power', 2)),
    'node', jsonb_build_object('node_id', n.node_id, 'name', n.node_name, 'level', n.hierarchy_level, 'depth', n.hierarchy_level - 1,
      'description', n.description, 'min_level', n.min_level, 'parent_id', n.parent_node_id),
    'path', CASE WHEN v_lean THEN NULL ELSE (WITH RECURSIVE up AS (SELECT x.node_id, x.node_name, x.parent_node_id, x.hierarchy_level FROM public.world_exploration_nodes x WHERE x.node_id = n.node_id
               UNION ALL SELECT y.node_id, y.node_name, y.parent_node_id, y.hierarchy_level FROM public.world_exploration_nodes y JOIN up ON y.node_id = up.parent_node_id)
             SELECT coalesce(jsonb_agg(jsonb_build_object('node_id', node_id, 'name', node_name, 'level', hierarchy_level) ORDER BY hierarchy_level), '[]'::jsonb) FROM up) END,
    'nodes', CASE WHEN v_lean THEN NULL ELSE (SELECT coalesce(jsonb_agg(jsonb_build_object('node_id', x.node_id, 'name', x.node_name, 'level', x.hierarchy_level,
        'parent_id', x.parent_node_id, 'min_level', x.min_level, 'here', x.node_id = n.node_id,
        'paths_total', (SELECT count(*) FROM public.world_exploration_nodes z WHERE z.parent_node_id = x.node_id),
        'paths_found', (SELECT count(*) FROM public.world_exploration_nodes z JOIN public.world_exploration_discoveries d ON d.node_id = z.node_id AND d.owner_id = uid WHERE z.parent_node_id = x.node_id),
        'spots_total', (SELECT count(*) FROM public.world_gathering_spots s WHERE s.node_id = x.node_id AND s.active),
        'spots_found', (SELECT count(*) FROM public.world_gathering_spots s JOIN public.world_gathering_discoveries d ON d.spot_id = s.spot_id AND d.owner_id = uid WHERE s.node_id = x.node_id))
        ORDER BY x.hierarchy_level, x.sort_order, x.node_name), '[]'::jsonb)
      FROM public.world_exploration_nodes x
      WHERE x.region_id = r.region_id AND (x.hierarchy_level = 1 OR EXISTS (SELECT 1 FROM public.world_exploration_discoveries d WHERE d.owner_id = uid AND d.node_id = x.node_id))) END,
    'spots', (SELECT coalesce(jsonb_agg(jsonb_build_object('spot_id', s.spot_id, 'name', s.spot_name, 'category', s.category, 'min_level', s.min_level,
        'items', (SELECT jsonb_agg(DISTINCT x) FROM unnest(s.loot_items) x), 'gather_count', d.gather_count,
        'ready_at', CASE WHEN d.last_gathered_at IS NOT NULL AND d.last_gathered_at > now() - interval '5 minutes' THEN d.last_gathered_at + interval '5 minutes' END)
        ORDER BY s.spot_name), '[]'::jsonb)
      FROM public.world_gathering_spots s JOIN public.world_gathering_discoveries d ON d.spot_id = s.spot_id AND d.owner_id = uid
      WHERE s.node_id = n.node_id AND s.active),
    'meisho', CASE WHEN v_lean THEN NULL ELSE public.world_meisho_field(uid, r.region_id, n.node_id) END,
    'hidden_spots', CASE WHEN v_lean THEN NULL ELSE (SELECT count(*) FROM public.world_gathering_spots s WHERE s.node_id = n.node_id AND s.active
      AND NOT EXISTS (SELECT 1 FROM public.world_gathering_discoveries d WHERE d.owner_id = uid AND d.spot_id = s.spot_id)) END,
    'hidden_paths', CASE WHEN v_lean THEN NULL ELSE (SELECT count(*) FROM public.world_exploration_nodes z WHERE z.parent_node_id = n.node_id
      AND NOT EXISTS (SELECT 1 FROM public.world_exploration_discoveries d WHERE d.owner_id = uid AND d.node_id = z.node_id)) END,
    'overflow', (SELECT coalesce(sum(o.qty), 0) FROM public.world_overflow_items o WHERE o.owner_id = uid),
    'trail', (SELECT jsonb_build_object('expires_at', max(t.expires_at)) FROM public.world_hidden_trails t
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       WHERE t.region_id = r.region_id AND t.expires_at > now() AND (t.owner_id = uid OR t.owner_id IN (SELECT pm.owner_id FROM public.world_party_members pm
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               JOIN public.world_party_members me ON me.party_id = pm.party_id WHERE me.owner_id = uid)) HAVING max(t.expires_at) IS NOT NULL),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   'survey', svj,
    'battle', public.world_field_battle_view(uid),
    'story_here', CASE WHEN v_lean THEN NULL ELSE (SELECT coalesce(jsonb_agg(jsonb_build_object('clue_id', k.clue_id, 'chapter', ch.title)), '[]'::jsonb)
      FROM public.world_story_clues k JOIN public.world_story_chapters ch ON ch.chapter_id = k.chapter_id
      WHERE k.chapter_id = chap AND k.region_id = r.region_id AND c.level >= ch.min_level
        AND NOT EXISTS (SELECT 1 FROM public.world_case_progress p WHERE p.owner_id = uid AND p.case_id = k.chapter_id
                        AND p.clues @> jsonb_build_array(jsonb_build_object('id', k.clue_id)))) END,
    'corpses', CASE WHEN v_lean THEN NULL ELSE (SELECT coalesce(jsonb_agg(jsonb_build_object('corpse_id', k.corpse_id, 'character_name', k.character_name, 'died_at', k.died_at,
        'death_reason', k.death_reason, 'items_left', (SELECT coalesce(sum(v::text::int), 0) FROM jsonb_each(k.items) e(kk, v)) + CASE WHEN k.gil > 0 THEN 1 ELSE 0 END,
        'can_respect', k.owner_id <> uid AND NOT (uid = ANY (k.respects))) ORDER BY k.died_at DESC), '[]'::jsonb)
      FROM public.world_corpses k WHERE k.location = c.location AND k.died_at > now() - interval '7 days') END,
    'monsters', CASE WHEN v_lean THEN NULL ELSE (SELECT coalesce(jsonb_agg(CASE WHEN x.owner_id IS NOT NULL OR sv.p >= (CASE WHEN m.role = 'guardian' THEN 70 ELSE 30 END)
        THEN jsonb_build_object('name', m.monster_name, 'type', m.monster_type, 'mechanic', m.mechanic_key, 'kind', m.kind, 'kind_name', k.kind_name, 'role', m.role,
          'min_level', m.min_level, 'max_level', m.max_level, 'revealed', true)
        ELSE jsonb_build_object('name', '???', 'kind_name', k.kind_name, 'role', m.role, 'revealed', false, 'need', CASE WHEN m.role = 'guardian' THEN 70 ELSE 30 END) END
        ORDER BY m.role DESC, m.min_level), '[]'::jsonb)
      FROM public.world_region_monsters m LEFT JOIN public.world_monster_kinds k ON k.kind_key = m.kind
      LEFT JOIN public.world_monster_codex x ON x.owner_id = uid AND x.monster_id = m.monster_id
      CROSS JOIN (SELECT svp AS p) sv
      WHERE m.region_id = r.region_id AND m.role <> 'raider') END,
    'lore', CASE WHEN v_lean THEN NULL ELSE (SELECT jsonb_build_object('pct', sv.p,
        'gather', CASE WHEN sv.p >= 30 THEN (SELECT coalesce(jsonb_agg(DISTINCT li), '[]'::jsonb) FROM public.world_gathering_spots gs JOIN public.world_exploration_nodes gn ON gn.node_id = gs.node_id, unnest(gs.loot_items) li WHERE gn.region_id = r.region_id AND gs.active) END,
        'drops', CASE WHEN sv.p >= 70 THEN (SELECT coalesce(jsonb_agg(DISTINCT dd.key), '[]'::jsonb) FROM public.world_region_monsters dm, jsonb_each(coalesce(dm.drops, '{}'::jsonb)) dd WHERE dm.region_id = r.region_id AND dm.role <> 'raider') END,
        'rare', CASE WHEN sv.p >= 100 THEN (SELECT coalesce(jsonb_agg(si), '[]'::jsonb) FROM public.world_region_profiles rp, unnest(rp.signature_items) si WHERE rp.region_id = r.region_id AND si NOT IN ('courier_token', 'spirit_compass')) END)
      FROM (SELECT svp AS p) sv) END,
    'infl', CASE WHEN v_lean THEN NULL ELSE public.world_influence_mine(uid, r.region_id, c.major_faction_id) END,
    'recent', (SELECT coalesce(jsonb_agg(jsonb_build_object('content', e.content, 'kind', coalesce(e.payload ->> 'outcome', e.event_type), 'at', e.created_at) ORDER BY e.created_at DESC), '[]'::jsonb)
      FROM (SELECT * FROM public.world_events e WHERE e.actor_id = uid AND e.event_type IN ('explore', 'gather', 'combat', 'battle_lost', 'battle_fled')
              AND e.created_at > now() - interval '1 day' ORDER BY e.created_at DESC LIMIT 12) e)
  );
  IF v_lean THEN
    RETURN o - array['region','path','nodes','meisho','hidden_spots','hidden_paths','story_here','corpses','monsters','lore','infl','survey'] || jsonb_build_object('lean', true, 'place', r.region_id || ':' || coalesce(n.node_id::text, ''));
  END IF;
  RETURN o;
END $function$;

drop function if exists public.world_me(boolean, boolean, boolean);
create or replace function public.world_me(p_hud boolean default true, p_field boolean default false, p_inv boolean default false, p_lean boolean default false)
 returns jsonb language plpgsql set search_path to ''
as $function$
declare c jsonb; h jsonb; f jsonb; i jsonb;
begin
  select to_jsonb(x) into c from public.world_characters x where x.owner_id = auth.uid();
  if c is null then return jsonb_build_object('character', null); end if;
  if p_hud then begin h := public.world_hud_snapshot(); exception when others then h := null; end; end if;
  if p_field then
    perform set_config('yh.field_lean', case when p_lean then '1' else '' end, true);
    begin f := public.world_field_snapshot(); exception when others then f := null; end;
    perform set_config('yh.field_lean', '', true);
  end if;
  if p_inv then begin i := public.world_inventory_state(); exception when others then i := null; end; end if;
  return jsonb_build_object('character', c, 'hud', h, 'field', f, 'inv', i);
end $function$;
revoke all on function public.world_me(boolean, boolean, boolean, boolean) from public, anon;
grant execute on function public.world_me(boolean, boolean, boolean, boolean) to authenticated, service_role;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203220000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
