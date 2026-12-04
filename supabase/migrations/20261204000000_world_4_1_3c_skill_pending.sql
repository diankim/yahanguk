CREATE OR REPLACE FUNCTION public.world_skill_pending()
 RETURNS integer
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); sp jsonb; pk jsonb;
begin
  if uid is null then return 0; end if;
  select skill_progress into sp from public.world_characters where owner_id = uid;
  select picks into pk from public.world_skill_picks where owner_id = uid;
  sp := coalesce(sp, '{}'::jsonb); pk := coalesce(pk, '{}'::jsonb);
  return (select count(*) from (select distinct s.category, s.unlock_rank from public.world_skill_catalog s
     where s.slot = 'a' and s.category <> 'combo'
       and (not s.category = any (public.world_combat_lines()) or s.category = public.world_job_line((select x.job_key from public.world_characters x where x.owner_id = uid)))
       and coalesce((sp -> s.category ->> 'rank')::int, 1) >= s.unlock_rank
       and coalesce(pk ->> (s.category || ':' || s.unlock_rank), '') = '') z)::int;
end $function$;
