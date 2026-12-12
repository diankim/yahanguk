grant select, update on public.world_storage to fn_owner_18883;

do $$ declare d text := pg_get_functiondef('public.world_gwiryeong_place(uuid, jsonb)'::regprocedure); a text; b text;
begin
  a := $a$    return jsonb_build_object('inv', public.world_inv_add(inv, 'gwiryeong_cho', 1), 'stored', false);$a$;
  b := $b$    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (p_uid, 'guide', '귀령초를 가방에 넣었습니다',
      '찾은 귀령초를 가방에 넣었습니다. 귀령초는 찾은 때부터 ' || coalesce(public.world_gwiryeong_rules() ->> 'wither_h', '72') || '시간이 지나면 시듭니다. 요화에 걸린 이에게 쓰이도록 쓰거나 넘겨 주세요.',
      jsonb_build_object('tip', 'gwiryeong', 'stored', false, 'item_id', 'gwiryeong_cho'));
    return jsonb_build_object('inv', public.world_inv_add(inv, 'gwiryeong_cho', 1), 'stored', false);$b$;
  if position('귀령초를 가방에 넣었습니다' in d) = 0 then
    if (length(d) - length(replace(d, a, ''))) / length(a) <> 1 then raise exception 'world_gwiryeong_place 모양이 예상과 다릅니다'; end if;
    execute replace(d, a, b);
  end if;
end $$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261208010000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
