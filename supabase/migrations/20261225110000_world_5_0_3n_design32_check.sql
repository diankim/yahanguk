alter table public.world_outfit_designs drop constraint world_outfit_designs_pal_check, drop constraint world_outfit_designs_px_check;
alter table public.world_outfit_designs add constraint world_outfit_designs_pal_check check (pal ~ '^([0-9a-f]{6}){1,32}$'), add constraint world_outfit_designs_px_check check (px ~ '^[0-9a-v.]+$');
