import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import data_land as L
import data_quests as Q
from land import RID, REF, errors

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
SQL = []
w = SQL.append

quests, steps = Q.build()
errors.extend('본편: ' + e for e in Q.errors)
items = set(REF['item_ids']) | {i[0] for i in L.ITEMS} | {f[0] for f in L.FISH_NEW} | {f'sp_{r}_{k}' for r in ('gureum', 'pulbaram', 'bamul', 'neoul') for k in (1, 2)}
regions = set(REF['region_ids']) | set(RID)
mons = set(REF['monster_ids']) | {m[0] for ms in L.MONSTERS.values() for m in ms}
fish = set(REF['fish_ids']) | {f[0] for f in L.FISH_NEW}
grounds = set(L.GROUNDS)
for s in steps:
    at = f"{s['quest']}:{s['step']}"
    for rg in s['need']['at']:
        if rg not in regions: errors.append(f'{at} 보고 지역 없음: {rg}')
    for t in s['need'].get('tasks', []):
        for rg in t.get('r', []):
            if rg not in regions: errors.append(f'{at} 할 일 지역 없음: {rg}')
            if t['t'] == 'expedition' and rg not in grounds: errors.append(f'{at} 원정지 없는 지역: {rg}')
        for k in t.get('items', []):
            if k not in items: errors.append(f'{at} 할 일 물품 없음: {k}')
        for m in t.get('m', []):
            if m not in mons: errors.append(f'{at} 요괴 없음: {m}')
        for f in t.get('f', []):
            if f not in fish: errors.append(f'{at} 어종 없음: {f}')
    for k in s['need'].get('give', {}):
        if k not in items: errors.append(f'{at} 넘길 물품 없음: {k}')
for q in quests:
    for k in q['items']:
        if k not in items: errors.append(f"{q['id']} 보상 물품 없음: {k}")

qrows, srows = [], []
for i, q in enumerate(quests):
    mine = [s for s in steps if s['quest'] == q['id']]
    qrows.append(dict(quest_id=q['id'], cat=q['cat'], title=q['title'], summary=q['summary'], region_id=q['region'], min_level=q['L'], after=q['after'], sort=Q.SORT + i))
    for s in mine:
        rw = {}
        if s['step'] == len(mine):
            rw = {'gil': Q.GIL(q['L']), 'items': q['items']}
        srows.append(dict(quest_id=s['quest'], step=s['step'], title=s['title'], goal=s['goal'], need=s['need'], lines=s['lines'], reward=rw))

w(f"""do $q$ begin
  if exists (select 1 from jsonb_to_recordset({J([dict(k=k, n=n) for k, (n, _) in Q.NPCS.items()])}) as x(k text, n text)
              where exists (select 1 from public.world_quest_npcs o where o.npc_name = x.n and o.npc_key <> x.k)
                 or exists (select 1 from public.world_faction_npcs o where o.npc_name = x.n and o.npc_key <> x.k)) then
    raise exception '본편 새 인물 이름이 이미 있는 인물과 겹침';
  end if;
end $q$;
insert into public.world_quest_npcs(npc_key, npc_name, bio)
select x.k, x.n, x.b from jsonb_to_recordset({J([dict(k=k, n=n, b=b) for k, (n, b) in Q.NPCS.items()])}) as x(k text, n text, b text)
on conflict (npc_key) do update set npc_name = excluded.npc_name, bio = excluded.bio;
insert into public.world_quests(quest_id, kind, cat, title, summary, region_id, min_level, after, sort, epilogue, active)
select x.quest_id, 'side', x.cat, x.title, x.summary, x.region_id, x.min_level, array(select jsonb_array_elements_text(x.after)), x.sort, '[]'::jsonb, true
  from jsonb_to_recordset({J(qrows)}) as x(quest_id text, cat text, title text, summary text, region_id text, min_level int, after jsonb, sort int)
on conflict (quest_id) do update set cat = excluded.cat, title = excluded.title, summary = excluded.summary, region_id = excluded.region_id, min_level = excluded.min_level,
  after = excluded.after, sort = excluded.sort, active = true;
insert into public.world_quest_steps(quest_id, step, title, goal, need, lines, reward)
select x.quest_id, x.step, x.title, x.goal, x.need, x.lines, x.reward
  from jsonb_to_recordset({J(srows)}) as x(quest_id text, step int, title text, goal text, need jsonb, lines jsonb, reward jsonb)
on conflict (quest_id, step) do update set title = excluded.title, goal = excluded.goal, need = excluded.need, lines = excluded.lines, reward = excluded.reward;
delete from public.world_quest_steps s where s.quest_id like '{Q.QID}%' and not exists (select 1 from jsonb_to_recordset({J([dict(q=r['quest_id'], s=r['step']) for r in srows])}) as x(q text, s int) where x.q = s.quest_id and x.s = s.step);""")

w(r"""do $q$
declare f text; src text; n int;
begin
  foreach f in array array['public.world_quest_is_side(text,text,text)', 'public.world_quest_board()'] loop
    src := pg_get_functiondef(f::regprocedure);
    continue when position('hwq|nrq)' in src) > 0;
    n := (length(src) - length(replace(src, '(gq|mkq|mdq|hwq)_', ''))) / length('(gq|mkq|mdq|hwq)_');
    if n = 0 then raise exception '본편 장 판정 자리를 못 찾음: %', f; end if;
    execute replace(src, '(gq|mkq|mdq|hwq)_', '(gq|mkq|mdq|hwq|nrq)_');
  end loop;
end $q$;""")

arcs = {f'{Q.QID}{c}': n for c, n in Q.STORAGE.items()}
w(f"""do $q$
declare r jsonb := public.world_storage_rules(); a jsonb := {J(arcs)}; add int;
begin
  select coalesce(sum(v::int), 0) into add from jsonb_each_text(a) e(k, v) where not (r -> 'arcs') ? e.k;
  r := jsonb_set(r, '{{arcs}}', (r -> 'arcs') || a);
  r := jsonb_set(r, '{{max}}', to_jsonb((r ->> 'max')::int + add));
  execute format('create or replace function public.world_storage_rules() returns jsonb language plpgsql immutable set search_path = '''' as $f$ begin return %L::jsonb; end $f$', r::text);
end $q$;""")
