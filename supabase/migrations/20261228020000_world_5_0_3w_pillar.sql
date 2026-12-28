do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_furn_layout(jsonb,jsonb,text,text,integer,integer,text,integer,integer)'::regprocedure);
  a := E'    if ft is null then\n';
  b := E'    if ft is null or cardinality(ft) = 0 then\n';
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'pillar a'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_item_catalog set equipment_traits = jsonb_set(equipment_traits, '{foot}', '[]'::jsonb)
 where item_id in ('hf_y_wisteria', 'hf_y_wisteria_hq') and equipment_traits ? 'foot';
do $$ begin if (select equipment_traits -> 'foot' from public.world_item_catalog where item_id = 'hf_y_wisteria') <> '[]'::jsonb then raise exception 'pillar foot'; end if; end $$;
update public.world_patch_notes set body = body || $N$
- [별채] 마당 가구의 바닥 그림자·둑에 검은 테두리가 그려지던 것을 없앴습니다.
- [별채] 등나무 시렁의 기둥이 칸을 차지하지 않아, 시렁 아래 여섯 칸 모두에 가구를 놓을 수 있습니다.$N$
 where note_id = '5.0.0' and position('등나무 시렁의 기둥이 칸을 차지하지 않아' in body) = 0 and right(rtrim(body), 50) like '%바닥 가구를 고르거나 놓을 수 없던 것을 고쳤습니다.%';
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('등나무 시렁의 기둥이 칸을 차지하지 않아' in body) > 0) then raise exception 'note'; end if; end $$;
update public.world_app_meta set value = '20261228020000' where key = 'db_version';
