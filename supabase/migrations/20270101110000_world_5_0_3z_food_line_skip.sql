lock table public.world_status_catalog, public.world_item_catalog, public.world_character_statuses in share row exclusive mode;
do $$
declare d text; o text; n text;
  pairs text[] := array[
$a$    SELECT x.status_key INTO v_xk FROM public.world_character_statuses x
     WHERE x.owner_id = uid AND x.expires_at > now() AND x.status_key <> buff
       AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_bl ->> 0$a$,
$b$    SELECT x.status_key INTO v_xk FROM public.world_character_statuses x
     WHERE x.owner_id = uid AND x.expires_at > now() AND x.status_key <> buff AND x.source_activity = 'meal'
       AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_bl ->> 0$b$,
$a$    IF v_xk IS NOT NULL THEN
      RAISE EXCEPTION '%', format('%s 갈래의 더 센 기운 「%s」이(가) 걸려 있어 「%s」은(는) 받을 수 없습니다. 그 기운이 끝난 뒤에 드세요.',
        v_fr -> 'lines' ->> (v_bl ->> 0), (SELECT status_name FROM public.world_status_catalog WHERE status_key = v_xk),
        (SELECT status_name FROM public.world_status_catalog WHERE status_key = buff)) USING HINT = 'buff_weaker';
    END IF;
  END LOOP;$a$,
$b$    IF v_xk IS NOT NULL THEN
      v_weak := v_weak || buff;
      v_wmsg := format('%s 갈래의 더 센 기운 「%s」이(가) 걸려 있어 「%s」은(는) 받지 않았습니다',
        v_fr -> 'lines' ->> (v_bl ->> 0), (SELECT status_name FROM public.world_status_catalog WHERE status_key = v_xk),
        (SELECT status_name FROM public.world_status_catalog WHERE status_key = buff));
    END IF;
  END LOOP;
  IF cardinality(v_weak) > 0 THEN
    buffs := array(SELECT b FROM unnest(buffs) b WHERE b <> ALL (v_weak));
    IF cardinality(buffs) = 0 AND stam = 0 AND (SELECT count(*) FROM public.world_character_statuses WHERE owner_id = uid AND status_key = ANY (cures) AND expires_at > now()) = 0
       AND (hp = 0 OR c.health >= 100) AND (mn = 0 OR c.mental >= 100) AND (er = 0 OR c.erosion <= 0) AND (spg = 0 OR c.spiritual_power >= 100) THEN
      RAISE EXCEPTION '%', replace(v_wmsg, '받지 않았습니다', '받을 수 없고 채울 것도 없습니다') USING HINT = 'buff_weaker';
    END IF;
  END IF;$b$,
$a$                                 AND (x.status_key = b OR (v_fr -> 'buff_line' ? b AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_fr -> 'buff_line' -> b ->> 0)))) THEN$a$,
$b$                                 AND (x.status_key = b OR (v_fr -> 'buff_line' ? b AND x.source_activity = 'meal' AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_fr -> 'buff_line' -> b ->> 0)))) THEN$b$,
$a$        DELETE FROM public.world_character_statuses x WHERE x.owner_id = uid AND x.status_key <> buff
           AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_fr -> 'buff_line' -> buff ->> 0;$a$,
$b$        DELETE FROM public.world_character_statuses x WHERE x.owner_id = uid AND x.status_key <> buff AND x.source_activity = 'meal'
           AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_fr -> 'buff_line' -> buff ->> 0;$b$,
$a$  v_fr jsonb := public.world_food_rules(); v_bl jsonb; v_xk text; v_m int;$a$,
$b$  v_fr jsonb := public.world_food_rules(); v_bl jsonb; v_xk text; v_m int; v_weak text[] := '{}'; v_wmsg text;$b$,
$a$    || CASE WHEN cardinality(v_full) > 0 THEN ' · 상태 칸이 가득 차 ' || (SELECT string_agg(status_name, '·') FROM public.world_status_catalog WHERE status_key = ANY (v_full)) || '은(는) 받지 못했습니다' ELSE '' END;$a$,
$b$    || CASE WHEN cardinality(v_full) > 0 THEN ' · 상태 칸이 가득 차 ' || (SELECT string_agg(status_name, '·') FROM public.world_status_catalog WHERE status_key = ANY (v_full)) || '은(는) 받지 못했습니다' ELSE '' END
    || CASE WHEN v_wmsg IS NOT NULL THEN ' · ' || v_wmsg ELSE '' END;$b$];
  i int;
begin
  select prosrc into d from pg_proc where proname = 'world_use_item' and pronamespace = 'public'::regnamespace and pronargs = 1;
  for i in 1 .. array_length(pairs, 1) by 2 loop
    o := pairs[i]; n := pairs[i + 1];
    if (length(d) - length(replace(d, o, ''))) <> length(o) then raise exception 'anchor % not found once', (i + 1) / 2; end if;
    d := replace(d, o, n);
  end loop;
  execute format('create or replace function public.world_use_item(p_item_id text) returns jsonb language plpgsql security definer set search_path to pg_catalog, public as %L', d);
end $$;
update public.world_app_meta set value = '20270101110000' where key = 'db_version';
