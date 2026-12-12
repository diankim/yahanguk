update public.world_patch_notes set body = replace(body, '막아 준 피해는 기여도 「버팀」에서 2.5배로 셉니다.', '막아 준 피해는 기여도 「버팀」에서 셉니다.') where note_id = '3.0.0';
update public.world_patch_notes set body = replace(replace(body,
  '- [기여도] 조련사의 기여도 직업 보정을 0.76에서 0.95로 올렸습니다.', '- [기여도] 조련사의 기여도 직업 보정을 올렸습니다.'),
  '- [비무] 관통 찌르기·파갑참은 비무에서 상대 방어를 무시하지 않고, 대신 피해가 ×2.0입니다(퇴마관 몰아치기와 같은 세기).', '- [비무] 관통 찌르기·파갑참은 비무에서 상대 방어를 무시하지 않고, 대신 피해를 더 줍니다.') where note_id = '4.0.0';
