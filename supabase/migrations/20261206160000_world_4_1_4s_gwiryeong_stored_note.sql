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


create or replace function public.world_gwiryeong_place(p_uid uuid, p_inv jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $function$
declare inv jsonb := coalesce(p_inv, '{}'::jsonb);
begin
  if public.world_bag_room(inv, 'gwiryeong_cho', public.world_bag_limit(p_uid), p_uid) >= 1 then
    return jsonb_build_object('inv', public.world_inv_add(inv, 'gwiryeong_cho', 1), 'stored', false);
  end if;
  perform public.world_letter_spill(p_uid, '{"gwiryeong_cho":1}'::jsonb);
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (p_uid, 'guide', '귀령초를 창고에 넣었습니다',
    '가방이 가득 차 찾은 귀령초를 개인 창고에 넣었습니다. 귀령초는 찾은 때부터 72시간이 지나면 시듭니다. 요화에 걸린 이에게 쓰이도록 거래소에 올리거나 꺼내 두세요.',
    jsonb_build_object('tip', 'gwiryeong', 'stored', true, 'item_id', 'gwiryeong_cho'));
  return jsonb_build_object('inv', inv, 'stored', true);
end $function$;

select pg_temp.yh_sub('public.world_gwiryeong_give(uuid,numeric,text)', array[
  $a$ || case when stored then ' 가방이 가득 차 개인 창고에 넣었습니다.' else '' end,$a$, $a$,$a$
]);

update public.world_patch_notes set body = body || $pn$
- [귀령초] 가방이 가득 차 귀령초가 개인 창고로 들어가면 화면 위 알림으로 알려 줍니다(창고에 둔 채로도 72시간이 지나면 시듭니다).
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261206160000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
