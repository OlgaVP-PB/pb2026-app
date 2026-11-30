-- ============================================================
-- PB 2026 - round table moderators, from Anabella's table
-- (app questions doc, 16 October 2026).
-- Run in the Supabase SQL editor. No deploy needed - the names
-- appear in everyone's app within seconds. Safe to re-run.
-- ============================================================

update public.round_tables set moderator = 'Alexandra Worden'   where id = 1;
update public.round_tables set moderator = 'Ulf Landegren'      where id = 2;
update public.round_tables set moderator = 'Christopher Wheat'  where id = 3;
update public.round_tables set moderator = 'Courtney Stairs'    where id = 4;
update public.round_tables set moderator = 'Staffan Svärd'      where id = 5;
update public.round_tables set moderator = 'Liselotte Jauffred' where id = 6;
update public.round_tables set moderator = 'Gautam Dey'         where id = 7;

-- Rapporteurs are still blank except table 1 (Guillermina Kubaczka).
-- Add them the same way when Anabella has the names:
--   update public.round_tables set rapporteur = 'Name' where id = N;

select id, title, room, seat_cap, moderator, rapporteur
  from public.round_tables order by id;
