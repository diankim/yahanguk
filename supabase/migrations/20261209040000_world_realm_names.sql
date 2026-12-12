do $m$
declare r record; n int;
begin
  for r in select * from (values
    ('hwq_12', 2, 2, '한울땅에서 온 물품', '건넛누리에서 온 물품'),
    ('hwq_12', 3, 1, '한울땅에서 가져온 기록', '건넛누리에서 가져온 기록'),
    ('hwq_12', 3, 28, '한울땅에서 가져온 기록', '건넛누리에서 가져온 기록'),
    ('hwq_12', 4, 2, '한울땅의 날짜', '건넛누리의 날짜'),
    ('hwq_12', 4, 30, '한울땅의 지맥', '건넛누리의 지맥'),
    ('hwq_12', 5, 31, '한울땅으로 돌아갈', '건넛누리로 돌아갈'),
    ('hwq_12', 7, 13, '한울땅에 모자란', '건넛누리에 모자란'),
    ('hwq_14', 4, 24, '야행국이랑 한울땅', '야행국이랑 건넛누리'),
    ('hwq_14', 7, 8, '한울땅 쪽 엉긴', '건넛누리 쪽 엉긴'),
    ('hws_bs_mortar', 1, 3, '본토 손님', '바깥누리 손님'),
    ('hws_coast_sunmark', 3, 3, '본토 사람 표식', '바깥누리 사람 표식'),
    ('hws_ho_dawnlamp', 3, 2, '본토에도', '바깥누리에도'),
    ('hws_outer_lotussong', 2, 2, '본토 사람은', '바깥누리 사람은'),
    ('hws_pd_tidecard', 1, 3, '본토에서 왔다는', '바깥누리에서 왔다는'),
    ('hws_pd_tidecard', 2, 3, '본토 사람치고', '바깥누리 사람치고'),
    ('hws_rift_neol', 1, 5, '본토에서는', '바깥누리에서는'),
    ('hws_snow_lastrun', 1, 3, '본토 사람이로군', '바깥누리 사람이로군')) v(q, st, o, a, b) loop
    update public.world_quest_steps s set lines = jsonb_set(s.lines, array[(r.o - 1)::text, 't'], to_jsonb(replace(s.lines -> (r.o - 1) ->> 't', r.a, r.b)))
     where s.quest_id = r.q and s.step = r.st and position(r.a in s.lines -> (r.o - 1) ->> 't') > 0;
    get diagnostics n = row_count;
    if n <> 1 then raise exception 'line not found %:%:% (%)', r.q, r.st, r.o, r.a; end if;
  end loop;
  update public.world_quests set summary = replace(summary, '야행국과 한울땅 사이', '야행국과 건넛누리 사이') where quest_id = 'hwq_14' and position('야행국과 한울땅 사이' in summary) > 0;
  get diagnostics n = row_count; if n <> 1 then raise exception 'hwq_14 summary not found'; end if;
  update public.world_title_catalog set title_name = '건넛누리 한식구' where title_key = 'rb_all_kin' and title_name = '한울땅 한식구';
  get diagnostics n = row_count; if n <> 1 then raise exception 'rb_all_kin not found'; end if;
end $m$;

update public.world_patch_notes set body = body || $n$- [이야기] 도해록 일부 장면의 대사를 다듬었습니다.
$n$ where note_id = '4.0.0' and position('[이야기] 도해록 일부 장면의 대사를 다듬었습니다.' in body) = 0;
