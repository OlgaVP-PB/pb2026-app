-- ============================================================
-- PB 2026 - round tables and panel questions (1 October 2026)
-- Run ONCE in the Supabase SQL editor. Safe to re-run.
--
-- Adds:
--   * round_tables + table_signups: seven discussion tables, two rounds,
--     a seat cap enforced by the database (no overbooking, even if two
--     people tap at the same instant).
--   * panel_questions + panel_votes: questions for the Day 3 panel, with
--     one vote per person per question.
--   * Organiser exports for both, behind the same passcode.
-- ============================================================

-- 1. The seven tables ------------------------------------------------------
create table if not exists public.round_tables (
  id         int primary key,
  title      text not null,
  blurb      text not null,
  questions  text[] not null default '{}',
  moderator  text,
  rapporteur text,
  seat_cap   int not null default 18 check (seat_cap between 1 and 60)
);

insert into public.round_tables (id, title, blurb, questions, moderator, rapporteur) values
(1, 'Bridging biological scales: from molecules to ecosystems',
 'How can we connect biological processes across scales, from molecules and cells to organisms, populations and ecosystems, to generate new understanding and predictive power in Planetary Biology?',
 array[
   'What are the biggest conceptual or methodological gaps preventing us from connecting biological scales?',
   'Where have approaches successfully linked processes across scales, and what can we learn from them?',
   'Where do we need new theory, models, experiments or combinations of approaches?',
   'Which scales, organisms or processes are currently underrepresented?'
 ], null, 'Guillermina Kubaczka'),
(2, 'Data, models and AI for multiscale Planetary Biology',
 'How can data integration, computational modelling and AI help us connect information across biological scales and turn increasingly complex datasets into new understanding?',
 array[
   'Where can AI and computational modelling genuinely help us connect scales or generate new hypotheses?',
   'What data are missing, incompatible or difficult to connect across scales?',
   'How do we address interpretability, reliability, reproducibility and bias?',
   'What expertise, standards and infrastructure are needed to integrate data and models effectively?',
   'AI is data-hungry and energy-intensive. In a field addressing climate change, how do we reckon with the carbon footprint of our own tools?'
 ], 'Chris Wheat', null),
(3, 'Tools & infrastructure for integrating scales',
 'What tools, technologies and shared infrastructures are needed to observe, measure and manipulate biological systems across scales?',
 array[
   'Which technological gaps prevent us from connecting observations across biological scales?',
   'What experimental, imaging, computational or data infrastructures are missing or hard to access?',
   'How can research infrastructures better support work across disciplines and scales?',
   'What standards, shared resources or services could enable more effective integration?'
 ], 'Ulf Landegren', null),
(4, 'Building interdisciplinary collaborations',
 'Connecting scales requires connecting people, disciplines and ways of thinking. What makes these collaborations work, and how can we create the conditions for more of them?',
 array[
   'What makes a research question genuinely cross-scale and interdisciplinary?',
   'What barriers arise from differences in terminology, methods, data, research cultures or incentives?',
   'Which people, expertise and roles are needed to connect different disciplines?',
   'What structures (networks, seed funding, workshops, fellowships, shared projects) help collaborations emerge and persist?'
 ], null, null),
(5, 'Planetary Biology beyond borders: global & societal connections',
 'How can Planetary Biology connect knowledge, expertise and needs across geographic, institutional and societal boundaries?',
 array[
   'Which regions, ecosystems, organisms, communities or perspectives are currently missing?',
   'How can collaborations across different geographical and institutional contexts be made more equitable?',
   'How can PB connect researchers with policymakers, industry, NGOs, educators and other stakeholders?',
   'What knowledge or perspectives outside academia could change the questions we ask?'
 ], null, null),
(6, 'Funding & career structures for multiscale science',
 'Integrating scales often means crossing disciplinary and institutional boundaries. How can funding, evaluation and career structures better support the people doing this work?',
 array[
   'Why is genuinely multiscale or interdisciplinary research difficult to fund or evaluate?',
   'How could funding mechanisms better support high-risk, collaborative or long-term research?',
   'How should datasets, tools, infrastructure, networks and community-building be recognised?',
   'What training, career pathways and incentives would help researchers work across scales?'
 ], null, null),
(7, 'From integration to action: what should Planetary Biology build next?',
 'What can we collectively build, change or initiate to make integration across scales, disciplines and communities a reality?',
 array[
   'What are the next steps, and what specific actions should come out of this meeting?',
   'Which challenges require collective action rather than individual projects?',
   'What should the PB community build - datasets, networks, infrastructure, training, funding mechanisms?',
   'What could realistically be achieved in 6 months, 1 year, 3 years?',
   'Round 2: what are the most important opportunities or barriers identified at the other tables?'
 ], null, null)
on conflict (id) do nothing;

-- 2. Sign-ups: one table per person per round, and not the same table twice -
create table if not exists public.table_signups (
  user_id    uuid not null references auth.users(id) on delete cascade,
  round      smallint not null check (round in (1, 2)),
  table_id   int not null references public.round_tables(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, round)
);
create unique index if not exists table_signups_one_table_per_person
  on public.table_signups (user_id, table_id);
create index if not exists table_signups_table_idx on public.table_signups (table_id, round);

-- The seat cap, enforced where it cannot be raced: the table row is locked,
-- then the seats are counted. Two people tapping at the same moment queue up.
create or replace function public.check_table_seat_cap()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  cap   int;
  taken int;
begin
  select seat_cap into cap from public.round_tables where id = new.table_id for update;
  if cap is null then
    raise exception 'That table does not exist.';
  end if;
  select count(*) into taken from public.table_signups
   where table_id = new.table_id and round = new.round;
  if taken >= cap then
    raise exception 'TABLE_FULL';
  end if;
  return new;
end $$;

drop trigger if exists table_signups_cap on public.table_signups;
create trigger table_signups_cap before insert on public.table_signups
  for each row execute function public.check_table_seat_cap();

-- 3. Panel questions -------------------------------------------------------
create table if not exists public.panel_questions (
  id         uuid primary key default gen_random_uuid(),
  author     uuid not null references auth.users(id) on delete cascade,
  body       text not null check (char_length(body) between 5 and 500),
  anonymous  boolean not null default false,
  hidden     boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists panel_questions_created_idx on public.panel_questions (created_at desc);

create table if not exists public.panel_votes (
  question_id uuid not null references public.panel_questions(id) on delete cascade,
  user_id     uuid not null references auth.users(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (question_id, user_id)
);

-- 4. When they are open ----------------------------------------------------
insert into public.app_config (key, value) values
  ('tables_opens_at',  '"2026-10-01T00:00:00+02:00"'::jsonb),
  ('tables_closes_at', '"2026-10-29T14:00:00+01:00"'::jsonb),
  ('panel_opens_at',   '"2026-10-01T00:00:00+02:00"'::jsonb),
  ('panel_closes_at',  '"2026-10-30T12:15:00+01:00"'::jsonb)
on conflict (key) do nothing;

-- 5. Row Level Security ----------------------------------------------------
alter table public.round_tables   enable row level security;
alter table public.table_signups  enable row level security;
alter table public.panel_questions enable row level security;
alter table public.panel_votes    enable row level security;

drop policy if exists rt_read on public.round_tables;
create policy rt_read on public.round_tables for select to authenticated using (true);

drop policy if exists ts_read      on public.table_signups;
drop policy if exists ts_join_own  on public.table_signups;
drop policy if exists ts_leave_own on public.table_signups;
create policy ts_read on public.table_signups for select to authenticated using (true);
create policy ts_join_own on public.table_signups
  for insert to authenticated
  with check (user_id = auth.uid() and public.window_is_open('tables_opens_at', 'tables_closes_at'));
create policy ts_leave_own on public.table_signups
  for delete to authenticated
  using (user_id = auth.uid() and public.window_is_open('tables_opens_at', 'tables_closes_at'));

drop policy if exists pq_read     on public.panel_questions;
drop policy if exists pq_ask_own  on public.panel_questions;
drop policy if exists pq_del_own  on public.panel_questions;
create policy pq_read on public.panel_questions for select to authenticated using (not hidden);
create policy pq_ask_own on public.panel_questions
  for insert to authenticated
  with check (author = auth.uid() and public.window_is_open('panel_opens_at', 'panel_closes_at'));
create policy pq_del_own on public.panel_questions
  for delete to authenticated using (author = auth.uid());

drop policy if exists pv_read     on public.panel_votes;
drop policy if exists pv_vote_own on public.panel_votes;
drop policy if exists pv_undo_own on public.panel_votes;
create policy pv_read on public.panel_votes for select to authenticated using (true);
create policy pv_vote_own on public.panel_votes
  for insert to authenticated
  with check (user_id = auth.uid() and public.window_is_open('panel_opens_at', 'panel_closes_at'));
create policy pv_undo_own on public.panel_votes
  for delete to authenticated using (user_id = auth.uid());

grant select                 on public.round_tables    to authenticated;
grant select, insert, delete on public.table_signups   to authenticated;
grant select, insert, delete on public.panel_questions to authenticated;
grant select, insert, delete on public.panel_votes     to authenticated;

-- 6. Organiser exports (same passcode as the Pitch Slam export) ------------
create or replace function public.export_tables(p_code text)
returns table (
  round smallint, table_no int, table_title text, moderator text, rapporteur text,
  seats_taken bigint, seat_cap int, participant text, affiliation text, signed_up timestamptz
)
language sql stable security definer set search_path = public as $$
  select s.round, t.id, t.title, t.moderator, t.rapporteur,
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

create or replace function public.export_panel(p_code text)
returns table (question text, votes bigint, asked_by text, affiliation text, asked_at timestamptz)
language sql stable security definer set search_path = public as $$
  select q.body,
         (select count(*) from public.panel_votes v where v.question_id = q.id),
         case when q.anonymous then '(anonymous)' else coalesce(p.display_name, '(unknown)') end,
         case when q.anonymous then null else p.affiliation end,
         q.created_at
    from public.panel_questions q
    left join public.profiles p on p.id = q.author
   where not q.hidden
     and exists (select 1 from public.organiser_secret o
                  where o.code = p_code and o.code <> 'replace this with your passcode'
                    and char_length(o.code) >= 8)
   order by 2 desc, q.created_at;
$$;

revoke all on function public.export_tables(text) from public;
revoke all on function public.export_panel(text)  from public;
grant execute on function public.export_tables(text) to authenticated;
grant execute on function public.export_panel(text)  to authenticated;

-- 7. Realtime: seats and votes change under people's eyes -------------------
alter publication supabase_realtime add table public.table_signups;
alter publication supabase_realtime add table public.panel_questions;
alter publication supabase_realtime add table public.panel_votes;

select 'round tables and panel questions ready' as status;
