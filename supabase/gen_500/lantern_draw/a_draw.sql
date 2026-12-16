alter table public.world_lanterns add column if not exists art jsonb;
alter table public.world_drawings drop constraint if exists world_drawings_size_check;
alter table public.world_drawings add constraint world_drawings_size_check check (size in ('S', 'L', 'N'));

create or replace function public.world_drawing_rules()
 returns jsonb language sql immutable set search_path to '' as $function$
  select jsonb_build_object('per_day', 5, 'keep', 40, 'give_day', 10, 'title_max', 12,
    'sizes', jsonb_build_object('S', jsonb_build_array(16, 16), 'L', jsonb_build_array(32, 24), 'N', jsonb_build_array(16, 21)),
    'lantern', jsonb_build_object('size', 'N', 'item', 'hair_pattern'))
$function$;

create or replace function pg_temp.yh_ld(p_fn regprocedure, p_pairs text[]) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_fn); i int;
begin
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    if (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]) <> 1 then
      raise exception 'yh_ld %: 조각 %이 한 번이 아님', p_fn, i; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_ld('public.world_drawing_save(bigint,text,text,text,text)'::regprocedure, array[
$a$    insert into public.world_drawings (owner_id, author_id, author_name, title, size, px, pal) values (uid, uid, nm, t, p_size, p_px, p_pal) returning id into nid;$a$,
$a$    if p_size = r -> 'lantern' ->> 'size' then
      if coalesce((select (c.inventory ->> (r -> 'lantern' ->> 'item'))::int from public.world_characters c where c.owner_id = uid for update), 0) < 1 then
        raise exception '등불 그림을 새로 담으려면 빈 도안 조각 한 장이 있어야 합니다.' using hint = 'pattern_few'; end if;
      update public.world_characters c set inventory = public.world_inv_add(c.inventory, r -> 'lantern' ->> 'item', -1), updated_at = now() where c.owner_id = uid;
    end if;
    insert into public.world_drawings (owner_id, author_id, author_name, title, size, px, pal) values (uid, uid, nm, t, p_size, p_px, p_pal) returning id into nid;$a$]);

select pg_temp.yh_ld('public.world_lantern_send(text,text,text)'::regprocedure, array[
$a$bk text[]; d jsonb; nid bigint;$a$, $a$bk text[]; d jsonb; nid bigint; art jsonb;$a$,
$a$  if not public.world_lantern_look_ok(p_shape, p_color) then raise exception '고를 수 없는 등 모양입니다.' using hint = 'look'; end if;
  bk := public.world_lantern_book_lock(uid);
  if not (p_shape || ':' || p_color) = any(bk) then$a$,
$a$  if p_shape ~ '^d:[0-9]+$' then
    select jsonb_build_object('pal', w.pal, 'px', w.px) into art from public.world_drawings w
     where w.id = substr(p_shape, 3)::bigint and w.owner_id = uid and w.size = public.world_drawing_rules() -> 'lantern' ->> 'size' and w.removed_at is null;
    if art is null then raise exception '그린 등불을 찾을 수 없습니다.' using hint = 'look'; end if;
    p_shape := 'round';
  end if;
  if not public.world_lantern_look_ok(p_shape, p_color) then raise exception '고를 수 없는 등 모양입니다.' using hint = 'look'; end if;
  bk := public.world_lantern_book_lock(uid);
  if art is null and not (p_shape || ':' || p_color) = any(bk) then$a$,
$a$insert into public.world_lanterns(author_id, port, shape, color, body) values (uid, p ->> 'r', p_shape, p_color, b)$a$,
$a$insert into public.world_lanterns(author_id, port, shape, color, body, art) values (uid, p ->> 'r', p_shape, p_color, b, art)$a$]);

select pg_temp.yh_ld('public.world_lantern_reply(bigint,text,text,text)'::regprocedure, array[
$a$  o public.world_lanterns%rowtype; nid bigint;$a$, $a$  o public.world_lanterns%rowtype; nid bigint; art jsonb;$a$,
$a$  if not public.world_lantern_look_ok(p_shape, p_color) then raise exception '고를 수 없는 등 모양입니다.' using hint = 'look'; end if;
  bk := public.world_lantern_book_lock(uid);
  if not (p_shape || ':' || p_color) = any(bk) then$a$,
$a$  if p_shape ~ '^d:[0-9]+$' then
    select jsonb_build_object('pal', w.pal, 'px', w.px) into art from public.world_drawings w
     where w.id = substr(p_shape, 3)::bigint and w.owner_id = uid and w.size = public.world_drawing_rules() -> 'lantern' ->> 'size' and w.removed_at is null;
    if art is null then raise exception '그린 등불을 찾을 수 없습니다.' using hint = 'look'; end if;
    p_shape := 'round';
  end if;
  if not public.world_lantern_look_ok(p_shape, p_color) then raise exception '고를 수 없는 등 모양입니다.' using hint = 'look'; end if;
  bk := public.world_lantern_book_lock(uid);
  if art is null and not (p_shape || ':' || p_color) = any(bk) then$a$,
$a$insert into public.world_lanterns(author_id, port, shape, color, body, reply_to, to_id) values (uid, p ->> 'r', p_shape, p_color, b, o.id, o.author_id)$a$,
$a$insert into public.world_lanterns(author_id, port, shape, color, body, reply_to, to_id, art) values (uid, p ->> 'r', p_shape, p_color, b, o.id, o.author_id, art)$a$]);

select pg_temp.yh_ld('public.world_lantern_card(bigint)'::regprocedure, array[
$a$'shape', l.shape, 'color', l.color, 'from'$a$, $a$'shape', l.shape, 'color', l.color, 'art', case when l.removed_at is null then l.art end, 'from'$a$]);

select pg_temp.yh_ld('public.world_lantern_brief(bigint)'::regprocedure, array[
$a$'shape', l.shape, 'color', l.color, 'port'$a$, $a$'shape', l.shape, 'color', l.color, 'art', l.art, 'port'$a$]);

select pg_temp.yh_ld('public.world_lantern_view()'::regprocedure, array[
$a$        'shape', l.shape, 'color', l.color, 'from', public.world_lantern_port_name(l.port), 'at', l.created_at,
        'status'$a$, $a$        'shape', l.shape, 'color', l.color, 'art', case when l.removed_at is null then l.art end, 'from', public.world_lantern_port_name(l.port), 'at', l.created_at,
        'status'$a$]);

select pg_temp.yh_ld('public.world_lantern_remove(bigint,text)'::regprocedure, array[
$a$update public.world_lanterns set removed_at = now(), removed_by = uid where id = p_id$a$,
$a$update public.world_lanterns set removed_at = now(), removed_by = uid, art = null where id = p_id$a$]);

update public.world_item_catalog set description = '비장고 깊은 곳에서 나온, 빈 머리 모양이 먹선으로만 그려진 도안. 가방에서 펼치면 머리 모양과 색을 마음대로 그려 도안첩에 담고, 내 모습에서 바로 쓸 수 있다. 등불 편지에서 등불을 직접 새로 그릴 때도 한 장을 쓴다. 다섯 장을 가구 그리기 도안 한 장으로 바꿀 수 있다. 쓰면 사라진다.'
 where item_id = 'hair_pattern';

update public.world_item_catalog set item_name = '빈 도안 조각' where item_id = 'hair_pattern';
do $rn$ declare r record; d text; begin
  for r in select p.oid from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosrc like '%머리 그리기 도안%' loop
    d := pg_get_functiondef(r.oid);
    execute replace(d, '머리 그리기 도안', '빈 도안 조각');
  end loop;
end $rn$;
