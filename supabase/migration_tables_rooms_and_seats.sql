-- ============================================================
-- PB 2026 - round tables: rooms, seat numbers, and Anabella's
-- new order (tables 2 and 3 swapped). 2 October 2026.
-- Run ONCE in the Supabase SQL editor. Safe to re-run.
-- ============================================================

-- 0. Safety check -----------------------------------------------------------
-- Swapping the topics of tables 2 and 3 would move anyone already signed up
-- to the wrong discussion. If there are sign-ups, this stops before changing
-- anything - tell Claude and we will do it the careful way instead.
do $$
declare n int;
begin
  select count(*) into n from public.table_signups;
  if n > 0 then
    raise exception 'STOP: % sign-up(s) already exist. Do not run this script - ask Claude.', n;
  end if;
end $$;

-- 1. Rooms ------------------------------------------------------------------
alter table public.round_tables add column if not exists room text;

-- 2. New order, rooms and seat numbers --------------------------------------
-- Table 2 is now "Tools & infrastructure", table 3 is "Data, models and AI".
update public.round_tables set
  title = 'Tools & infrastructure for integrating scales',
  blurb = 'What tools, technologies and shared infrastructures are needed to observe, measure and manipulate biological systems across scales?',
  questions = array[
    'Which technological gaps prevent us from connecting observations across biological scales?',
    'What experimental, imaging, computational or data infrastructures are missing or hard to access?',
    'How can research infrastructures better support work across disciplines and scales?',
    'What standards, shared resources or services could enable more effective integration?'
  ],
  moderator = 'Ulf Landegren',
  rapporteur = null
where id = 2;

update public.round_tables set
  title = 'Data, models and AI for multiscale Planetary Biology',
  blurb = 'How can data integration, computational modelling and AI help us connect information across biological scales and turn increasingly complex datasets into new understanding?',
  questions = array[
    'Where can AI and computational modelling genuinely help us connect scales or generate new hypotheses?',
    'What data are missing, incompatible or difficult to connect across scales?',
    'How do we address interpretability, reliability, reproducibility and bias?',
    'What expertise, standards and infrastructure are needed to integrate data and models effectively?',
    'AI is data-hungry and energy-intensive. In a field addressing climate change, how do we reckon with the carbon footprint of our own tools?'
  ],
  moderator = 'Chris Wheat',
  rapporteur = null
where id = 3;

update public.round_tables set room = 'I',    seat_cap = 14 where id = 1;
update public.round_tables set room = 'I',    seat_cap = 14 where id = 2;
update public.round_tables set room = 'VIII', seat_cap = 16 where id = 3;
update public.round_tables set room = 'VIII', seat_cap = 16 where id = 4;
update public.round_tables set room = 'XI',   seat_cap = 16 where id = 5;
update public.round_tables set room = 'XI',   seat_cap = 16 where id = 6;
update public.round_tables set room = 'III',  seat_cap = 14 where id = 7;

-- 3. The organiser download gains a Room column -----------------------------
drop function if exists public.export_tables(text);

create function public.export_tables(p_code text)
returns table (
  round smallint, table_no int, table_title text, room text,
  moderator text, rapporteur text,
  seats_taken bigint, seat_cap int, participant text, affiliation text, signed_up timestamptz
)
language sql stable security definer set search_path = public as $$
  select s.round, t.id, t.title, t.room, t.moderator, t.rapporteur,
         (select count(*) from public.table_signups x where x.table_id = t.id and x.round = s.round),
         t.seat_cap, p.display_name, p.affiliation, s.created_at
    from public.table_signups s
    join public.round_tables t on t.id = s.table_id
    left join public.profiles p on p.id = s.user_id
   where exists (select 1 from public.organiser_secret o
                  where o.code = p_code and o.code <> 'replace this with your passcode'
                    and char_length(o.code) >= 8)
   order by s.round, t.id, p.display_name;
$$;

revoke all on function public.export_tables(text) from public;
grant execute on function public.export_tables(text) to authenticated;

-- 4. What it looks like now -------------------------------------------------
select id, title, room, seat_cap, moderator from public.round_tables order by id;
select sum(seat_cap) as total_seats_per_round from public.round_tables;
