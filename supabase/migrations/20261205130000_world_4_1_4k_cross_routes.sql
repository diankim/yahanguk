do $$
declare
  r jsonb := public.world_trade_rules();
  nw jsonb := (select jsonb_agg(jsonb_build_array(a, b, m) order by o) from (values ('river_ferry','pd_city',120,1), ('river_ferry','jb_village',200,2), ('river_ferry','bs_town',120,3), ('river_ferry','ho_city',235,4), ('sleeping_port','pd_city',90,5), ('sleeping_port','jb_village',165,6), ('sleeping_port','bs_town',105,7), ('sleeping_port','ho_city',225,8), ('star_observatory','pd_city',105,9), ('star_observatory','jb_village',175,10), ('star_observatory','bs_town',125,11), ('star_observatory','ho_city',245,12), ('iron_monastery','pd_city',170,13), ('iron_monastery','jb_village',230,14), ('iron_monastery','bs_town',190,15), ('iron_monastery','ho_city',305,16), ('ember_village','pd_city',140,17), ('ember_village','jb_village',220,18), ('ember_village','bs_town',130,19), ('ember_village','ho_city',225,20), ('banyo_village','pd_city',165,21), ('banyo_village','jb_village',245,22), ('banyo_village','bs_town',150,23), ('banyo_village','ho_city',245,24), ('lamp_rest','pd_city',205,25), ('lamp_rest','jb_village',285,26), ('lamp_rest','bs_town',190,27), ('lamp_rest','ho_city',285,28), ('hidden_bazaar','pd_city',215,29), ('hidden_bazaar','jb_village',290,30), ('hidden_bazaar','bs_town',200,31), ('hidden_bazaar','ho_city',295,32), ('red_moon_fort','pd_city',270,33), ('red_moon_fort','jb_village',340,34), ('red_moon_fort','bs_town',255,35), ('red_moon_fort','ho_city',350,36)) v(a, b, m, o));
  rt jsonb;
begin
  if (select count(*) from jsonb_array_elements(r -> 'cross')) <> 1 then raise exception 'trade cross shape changed'; end if;
  rt := (select coalesce(jsonb_agg(x), '[]'::jsonb) from jsonb_array_elements(r -> 'routes') x
          where not exists (select 1 from jsonb_array_elements(r -> 'cross') c where c ->> 0 = x ->> 0 and c ->> 1 = x ->> 1)) || nw;
  r := jsonb_set(jsonb_set(r, '{routes}', rt), '{cross}', (select jsonb_agg(jsonb_build_array(e ->> 0, e ->> 1)) from jsonb_array_elements(nw) e));
  r := jsonb_set(r, '{titles}', (select jsonb_agg(case when x ->> 'key' = 'tr_cross' then jsonb_set(x, '{cond}', to_jsonb('배를 직접 타고 처음 바다를 건넌다(본토 ↔ 건넛누리)'::text)) else x end order by o)
                                  from jsonb_array_elements(r -> 'titles') with ordinality t(x, o)));
  execute format('create or replace function public.world_trade_rules() returns jsonb language plpgsql immutable set search_path to %L as $f$ begin return (%L)::jsonb; end $f$', 'pg_catalog, public', r::text);
end $$;

update public.world_title_catalog set condition_text = '배를 직접 타고 처음 바다를 건넌다(본토 ↔ 건넛누리)' where title_key = 'tr_cross';

update public.world_patch_notes set body = body || $pn$
- [교역선] 본토와 건넛누리 사이 뱃길이 구름나루 ↔ 파도너울성 하나뿐이던 것을, 본토 항구 아홉과 건넛누리 항구 넷이 모두 바로 오가게 늘렸습니다. 뱃길 시간은 두 땅 사이 바다를 돌아가는 거리로 매겼고(나룻배 1시간 30분~5시간 50분), 두 땅을 건너는 뱃길은 모두 먼 뱃길처럼 습격을 더 자주 받습니다.
- [동무] 동무 창의 도감을 한 줄에 셋씩 놓고, 이름·갈래·등급으로 찾는 칸과 「전체·가진 동무·아직 못 만남」을 더했습니다. 동무마다 단추를 「동행·별채·별명·모습·무늬」로 줄이고, 아직 못 만난 동무의 얻는 곳은 짧게 적었습니다.
- [검색] 가방·제작·칭호·도움말·일지·상점 등 찾기 칸이 글자를 칠 때마다 거르지 않고, 엔터나 「검색」 단추(휴대폰 키패드의 검색 키)를 누를 때 거릅니다. 칸을 비우면 바로 원래 목록으로 돌아옵니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205130000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
