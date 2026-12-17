update public.world_patch_notes set body = body || E'- [화면] 휴대폰에서 두 번 빠르게 눌러도 화면이 확대되지 않게 했습니다. 두 손가락으로 벌려 확대하기는 그대로 됩니다.\n' where note_id = '4.0.0';
insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261216020000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
