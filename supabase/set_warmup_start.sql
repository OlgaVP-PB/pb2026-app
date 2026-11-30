-- Warm-up opens 30 September 2026 (per the Pitch Slam instructions).
update public.app_config
   set value = '"2026-09-30T00:00:00+02:00"'::jsonb
 where key = 'warmup_opens_at';

select key, value from public.app_config order by key;
