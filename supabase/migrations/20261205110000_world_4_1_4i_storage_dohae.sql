create or replace function public.world_storage_rules() returns jsonb
 language sql immutable as $f$
  select jsonb_build_object(
    'base', 90, 'step', 4,
    'prices', jsonb_build_array(1000, 2500, 5000, 10000, 20000, 35000, 50000, 80000),
    'story', 2,
    'arcs', jsonb_build_object('gq_1', 2, 'gq_2', 2, 'gq_3', 2, 'gq_4', 2, 'gq_5', 2, 'mkq_1', 2, 'mkq_2', 2, 'mkq_3', 2, 'mkq_4', 2, 'mkq_5', 2,
                               'mdq_3', 3, 'mdq_6', 3, 'mdq_9', 3, 'mdq_12', 3, 'mdq_15', 3,
                               'hwq_3', 3, 'hwq_6', 3, 'hwq_9', 3, 'hwq_12', 3, 'hwq_15', 3),
    'faction', jsonb_build_object('steps', jsonb_build_array(300, 600, 1000), 'cells', 2),
    'survey', jsonb_build_object('per', 10, 'cells', 2, 'max', 8),
    'jobs', jsonb_build_object('rank', 15, 'cells', 4, 'max', 5),
    'regular', jsonb_build_object('cells', 1))
$f$;

update public.world_patch_notes set body = body || $pn$
- [창고] 본편 「도해록」 3·6·9·12·15장을 마칠 때마다 창고가 3칸씩 넓어집니다. 이미 마친 장도 바로 셈합니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205110000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
