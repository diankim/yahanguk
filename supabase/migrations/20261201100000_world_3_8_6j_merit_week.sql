do $m$
declare f regprocedure; src text; n int;
begin
  foreach f in array array['public.world_faction_vault_rare(text)'::regprocedure, 'public.world_merit_rare_now(uuid)'::regprocedure] loop
    src := pg_get_functiondef(f);
    n := (length(src) - length(replace(src, 'b.day = dy', ''))) / length('b.day = dy');
    if n <> 1 then raise exception '%: b.day = dy 가 % 번', f, n; end if;
    src := replace(src, 'b.day = dy', 'b.day >= wk');
    if f = 'public.world_faction_vault_rare(text)'::regprocedure then
      if position('오늘 이미 샀습니다. 세력을 옮겨도 하루에 하나입니다.' in src) = 0 then raise exception 'vault_rare 문구를 못 찾음'; end if;
      src := replace(src, '오늘 이미 샀습니다. 세력을 옮겨도 하루에 하나입니다.', '이번 주에 이미 샀습니다. 세력을 옮겨도 한 주에 하나입니다.');
    end if;
    execute src;
  end loop;
end $m$;

update public.world_patch_notes
   set body = replace(body, '한 사람이 품목마다 하루에 하나씩만 살 수 있고, 세력을 옮겨도 그날은 다시 살 수 없습니다.', '한 사람이 품목마다 한 주에 하나씩만 살 수 있고, 세력을 옮겨도 그 주에는 다시 살 수 없습니다.')
 where note_id = '3.8.0' and body like '%품목마다 하루에 하나씩만%';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261201100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
