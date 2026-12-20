select pg_temp.yh_fix_all('public.world_hw_task_count(uuid,jsonb,timestamptz)'::regprocedure, $o$  return 0;$o$, $n$  if tt = 'beast' then
    if p_task ->> 'k' = 'ride' then
      return (select count(*)::int from public.world_beast_rides x where x.owner_id = p_uid and x.day >= (p_since at time zone 'Asia/Seoul')::date);
    elsif p_task ->> 'k' = 'kinder' then
      return (select count(*)::int from public.world_beast_kinder x where x.owner_id = p_uid and x.at >= p_since);
    end if;
    return (select count(*)::int from public.world_beast_feeds x where x.owner_id = p_uid and x.day >= (p_since at time zone 'Asia/Seoul')::date);
  end if;
  if tt = 'masil' then
    return (select count(*)::int from public.world_pet_visits x where x.owner_id = p_uid and x.at >= p_since);
  end if;
  if tt = 'well' then
    return (select count(*)::int from public.world_bijang_members m join public.world_bijang_runs r on r.run_id = m.run_id
             where m.owner_id = p_uid and r.kind = 'well' and m.joined_at >= p_since);
  end if;
  if tt = 'village' then
    return (select count(*)::int from public.world_village_contrib x where x.owner_id = p_uid and x.updated_at >= p_since);
  end if;
  return 0;$n$, 1);

select pg_temp.yh_fix_all('public.world_faction_task_count(uuid,jsonb,timestamptz)'::regprocedure,
  $o$in ('hfeast', 'tradesale', 'lantern')$o$, $n$in ('hfeast', 'tradesale', 'lantern', 'beast', 'masil', 'well', 'village')$n$, 1);

select pg_temp.yh_fix_all('public.world_faction_task_label(jsonb)'::regprocedure,
  $o$when 'lantern' then '등불 편지 띄우기'$o$, $n$when 'lantern' then '등불 편지 띄우기'
         when 'beast' then case p_task ->> 'k' when 'ride' then '큰 짐승 타고 가기' when 'kinder' then '큰 짐승 동무 유치원에 동무 맡기기' else '큰 짐승에게 먹이 주기' end
         when 'masil' then '동무 마실 보내기'
         when 'well' then '깊은 우물에 들어가기'
         when 'village' then '마을 일 돕기(지금 짓는 주민 집에 보태기)'$n$, 1);

select pg_temp.yh_fix_all('public.world_task_row(uuid,jsonb,timestamptz,text,boolean)'::regprocedure,
  $o$when p_task ->> 't' = 'hfeast' then '그릇' else '' end);$o$,
  $n$when p_task ->> 't' = 'hfeast' then '그릇' when p_task ->> 't' in ('beast', 'masil', 'well', 'village') then '회' else '' end);$n$, 1);
