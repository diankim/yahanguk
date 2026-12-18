create or replace function pg_temp.yh_line(q text, st int, o text, n text) returns void language plpgsql as $$
declare t text;
begin
  select lines::text into t from public.world_quest_steps where quest_id = q and step = st;
  if (length(t) - length(replace(t, o, ''))) / length(o) <> 1 then raise exception 'line anchor %:% %', q, st, o; end if;
  update public.world_quest_steps set lines = replace(t, o, n)::jsonb where quest_id = q and step = st;
end $$;

select pg_temp.yh_line('ep_x_hongmae', 1, '그 양반이 늘 시키던 국을 두 그릇만 끓여 줄래요?', '그 양반이 늘 시키던 상을 한 번만 차려 줄래요?');
select pg_temp.yh_line('ep_x_hongmae', 1, '먹물 묻은 손가락이 「이름 새김 탕」 줄에서 멈췄다.', '먹물 묻은 손가락이 차림표의 세 줄을 차례로 짚었다.');
select pg_temp.yh_line('ep_x_hongmae', 1, '이거요. 그 양반은 늘 이것만 먹었어요. 국 위에 파를 이름 모양으로 얹어 주는 탕이라, 누이가 좋아한다고요.', '붕어 갈대죽, 꿩 만둣국, 고구마 맛탕이요. 죽은 그 양반이 여기서 먹고, 만둣국은 누이 몫으로 싸 갔어요. 맛탕은 둘이 나눠 먹는다고 늘 한 접시 더 시켰고요.');
select pg_temp.yh_line('ep_x_hongmae', 2, '이름 새김 탕 두 그릇을 평상에 내려놓자 김이 모락모락 피어올랐다. 홍매댁이 한 그릇을 맡긴 잔 옆에 놓고, 잔에는 데운 술을 따랐다.', '붕어 갈대죽과 꿩 만둣국, 고구마 맛탕을 평상에 내려놓자 김이 모락모락 피어올랐다. 홍매댁이 죽 한 그릇을 맡긴 잔 옆에 놓고, 잔에는 데운 술을 따랐다.');
select pg_temp.yh_line('ep_x_hongmae', 2, '대신 평상에 걸터앉아 탕 그릇을 내려다보았다. 파를 얹은 모양이 이름 글자를 닮아 있었다.', '대신 평상에 걸터앉아 만둣국 그릇을 내려다보았다. 반달처럼 접힌 만두 귀퉁이마다 손톱자국이 나 있었다.');
select pg_temp.yh_line('ep_x_hongmae', 2, '이 잔이랑 국, 사당에 있는', '이 잔이랑 음식, 사당에 있는');
select pg_temp.yh_line('ep_x_hongmae', 2, '홍매댁이 잔과 탕 그릇을 보자기에', '홍매댁이 잔과 그릇들을 보자기에');
select pg_temp.yh_line('ep_x_hongmae', 3, '홍매댁이 탕 그릇을 위패 앞에 놓았다.', '홍매댁이 죽 그릇을 위패 앞에 놓았다.');
select pg_temp.yh_line('ep_x_hongmae', 3, '홍매댁은 두 번째 그릇을 「서하」 위패 앞에 놓았다.', '홍매댁은 만둣국 그릇과 맛탕 접시를 「서하」 위패 앞에 놓았다.');
select pg_temp.yh_line('ep_x_hongmae', 3, '탕 그릇 둘은 위패 앞에 그대로 두었다.', '죽 그릇과 만둣국 그릇, 맛탕 접시는 위패 앞에 그대로 두었다.');

update public.world_quest_steps
   set need = jsonb_build_object('at', jsonb_build_array('mukchang_ferry'),
     'give', jsonb_build_object('crucian_reed_porridge', 2, 'dish_pheasant_dumpling', 2, 'dish_sweet_candy', 3),
     'tasks', jsonb_build_array(jsonb_build_object('n', 2, 't', 'craft', 'items', jsonb_build_array('crucian_reed_porridge')),
                                jsonb_build_object('n', 2, 't', 'craft', 'items', jsonb_build_array('dish_pheasant_dumpling')),
                                jsonb_build_object('n', 3, 't', 'craft', 'items', jsonb_build_array('dish_sweet_candy'))))
 where quest_id = 'ep_x_hongmae' and step = 2 and need -> 'give' ? 'name_carving_soup';

select public.world_quest_label_refresh();

update public.world_app_meta set value = '20261219150000' where key = 'db_version';
