do $$
declare
  p oid := 'public.world_boss_rules()'::regprocedure;
  j jsonb := public.world_boss_rules();
  src text; def text;
begin
  j := jsonb_set(j, '{gwiheo,story_gate}', '"gq_5:2"');
  j := jsonb_set(j, '{mukjeok,story_gate}', '"mkq_5:1"');
  j := jsonb_set(j, '{gapgwi,story_gate}', '"mdq_8:3"');
  j := jsonb_set(j, '{baekya,story_gate}', '"mdq_16:5"');
  j := jsonb_set(j, '{dohaesu,story_gate}', '"hwq_5:4"');
  j := jsonb_set(j, '{ttangul,story_gate}', '"hwq_13:6"');
  select prosrc into src from pg_proc where oid = p;
  def := replace(pg_get_functiondef(p), src, ' begin return (' || quote_literal(j::text) || '::jsonb); end ');
  execute def;
  if public.world_boss_rules() -> 'dohaesu' ->> 'story_gate' is distinct from 'hwq_5:4' then raise exception 'boss rules not updated'; end if;
end $$;

do $$
declare
  p oid := 'public.world_gw_ready_check(uuid,text,text)'::regprocedure;
  def text := pg_get_functiondef(p);
  old text := 'if p_mode = ''story'' then return; end if;';
  new text := 'if p_mode = ''story'' then
      if br ? ''story_gate'' and not public.world_quest_gate_reached(p_uid, br ->> ''story_gate'') then
        raise exception ''%'', (select ''「'' || q.title || ''」에서 '' || (br ->> ''name'') || ''와(과) 맞설 장면에 닿아야 '' || coalesce(br -> ''modes'' ->> ''story'', ''이야기판'') || ''이(가) 열립니다.''
          from public.world_quests q where q.quest_id = split_part(br ->> ''story_gate'', '':'', 1)); end if;
      return; end if;';
begin
  if (length(def) - length(replace(def, old, ''))) / length(old) <> 2 then raise exception 'ready_check shape changed'; end if;
  execute replace(def, old, new);
end $$;

update public.world_patch_notes set body = body || $pn$
- [우두머리] 귀허의 주인·먹그림자·값귀·백야·도해수·땅울이의 이야기판은 본편에서 그 우두머리와 맞서는 장면에 닿아야 열립니다(그 전에 깨면 퀘스트로 셈하지 않아 헛걸음이 되던 것). 이미 그 장을 마쳤으면 지금처럼 늘 열려 있습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
