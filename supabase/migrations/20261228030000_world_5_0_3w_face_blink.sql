do $f$
declare src text; a text; b text; fn regprocedure := (select p.oid::regprocedure from pg_proc p where p.proname = 'world_design_clean' and p.pronamespace = 'public'::regnamespace);
begin
  src := pg_get_functiondef(fn);
  a := $a$    if char_length(px) <> (m ->> 'n')::int or px !~ (case p_slot when 'face' then '^[0-7.]+$' else '^[0-9a-v.]+$' end) then raise exception '도안 칸이 올바르지 않습니다.'; end if;$a$;
  b := $b$    if not (char_length(px) = (m ->> 'n')::int or (p_slot = 'face' and char_length(px) = 2 * (m ->> 'n')::int)) or px !~ (case p_slot when 'face' then '^[0-7.]+$' else '^[0-9a-v.]+$' end) then raise exception '도안 칸이 올바르지 않습니다.'; end if;$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'face_blink a'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_patch_notes set body = body || $N$
- [내 모습] 직접 그린 눈·입 도안에 「감은 눈」을 따로 그려 두면 그 모습으로 눈을 깜빡입니다.$N$
 where note_id = '5.0.0' and position('「감은 눈」을 따로 그려 두면' in body) = 0 and right(rtrim(body), 50) like '%시렁 아래 여섯 칸 모두에 가구를 놓을 수 있습니다.%';
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('「감은 눈」을 따로 그려 두면' in body) > 0) then raise exception 'note'; end if; end $$;
update public.world_app_meta set value = '20261228030000' where key = 'db_version';
