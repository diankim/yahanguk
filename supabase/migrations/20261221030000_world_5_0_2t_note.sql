update public.world_patch_notes set body = body || E'\n- [비무] 혈기사가 비무에서 지나치게 오래 버티던 것을 낮추고, 호위 무사와 혈기사의 버팀을 고르게 맞췄습니다.\n- [사업] 넘길 물품 고르기 창에서 높은 단계 물품의 등급이 「이름 미상」으로 뜨던 것을 고쳤습니다.'
 where note_id = '5.0.0' and position('호위 무사와 혈기사의 버팀' in body) = 0 and position('## 12월 21일 업데이트' in body) > 0;
