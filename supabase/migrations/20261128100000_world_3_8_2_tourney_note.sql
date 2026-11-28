update public.world_patch_notes set body = body || E'\n- [비무] 비무회 장면에서 쓰러지는 모습과 이긴 쪽 축하(꽃종이)가 같은 순간에 나옵니다.\n- [비무] 비무회를 관전하는 동안 대기실에서 1회전으로, 한 회전에서 다음 회전으로 새로고침 없이 넘어갑니다.'
where note_id = '3.8.0' and position('## 3.8.2' in body) > 0 and position('[비무] 비무회 장면에서 쓰러지는' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261128100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
