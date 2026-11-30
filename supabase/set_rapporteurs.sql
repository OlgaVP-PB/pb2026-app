-- ============================================================
-- PB 2026 - round table rapporteurs, from Anabella's table
-- discussions document (20 October 2026).
-- Run in the Supabase SQL editor. No deploy needed. Safe to re-run.
-- ============================================================

update public.round_tables set rapporteur = 'Guillermina Kubaczka' where id = 1;
update public.round_tables set rapporteur = 'Angela Fuentes Pardo'  where id = 2;
update public.round_tables set rapporteur = 'Lucile Soler'          where id = 3;
update public.round_tables set rapporteur = 'Maliheh Mehrshad'      where id = 4;
update public.round_tables set rapporteur = 'Anna Petri'            where id = 5;
update public.round_tables set rapporteur = 'Marco Grillo'          where id = 6;
update public.round_tables set rapporteur = 'Olga Vinnere Pettersson' where id = 7;

select id, title, room, seat_cap, moderator, rapporteur
  from public.round_tables order by id;
