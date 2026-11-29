update public.world_patch_notes set body = body || E'\n- [제작] 제작 화면 거르기의 「직업 장비」(옛 「무기 직업」)가 그 직업의 방어구도 함께 보여 줍니다.'
where note_id = '3.8.0' and position('[제작] 제작 화면 거르기의 「직업 장비」' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261129040000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
