-- ============================================================
-- PB 2026 - Warm-up + Pitch Slam (22 September 2026)
-- Run ONCE in the Supabase SQL editor. Safe to re-run.
--
-- What it does:
--   * Turns "pitches" into warm-up ideas (short title, idea, keywords, what you need).
--     Name, affiliation and field now come from the person's profile.
--   * Adds slam_entries: one final Pitch Slam text per team. Only the team can
--     see it (anonymous voting). It opens and closes by itself.
--   * Adds an organiser export, protected by a passcode you set with set_organiser_passcode.sql.
--   * The warm-up and the Pitch Slam now open and close on their own dates.
-- ============================================================

-- 1. Warm-up ideas: reshape the pitches table (it is empty) ----------------
alter table public.pitches drop column if exists author_name;
alter table public.pitches drop column if exists author_affiliation;

do $$ begin
  if exists (select 1 from information_schema.columns where table_schema='public' and table_name='pitches' and column_name='problem') then
    alter table public.pitches rename column problem to idea;
  end if;
  if exists (select 1 from information_schema.columns where table_schema='public' and table_name='pitches' and column_name='approach') then
    alter table public.pitches rename column approach to needs;
  end if;
  if exists (select 1 from information_schema.columns where table_schema='public' and table_name='pitches' and column_name='looking_for') then
    alter table public.pitches rename column looking_for to connect_keywords;
  end if;
end $$;

alter table public.pitches add column if not exists expertise_keywords text[] not null default '{}';
alter table public.pitches add column if not exists updated_at timestamptz not null default now();

alter table public.pitches drop constraint if exists pitches_title_check;
alter table public.pitches add constraint pitches_title_check check (char_length(title) between 3 and 80);
alter table public.pitches drop constraint if exists pitches_expertise_max3;
alter table public.pitches add constraint pitches_expertise_max3 check (cardinality(expertise_keywords) between 1 and 3);
alter table public.pitches drop constraint if exists pitches_connect_max3;
alter table public.pitches add constraint pitches_connect_max3 check (cardinality(connect_keywords) between 1 and 3);

-- 2. Dates - the warm-up and the Pitch Slam open and close by themselves.
--    To change a date later: Table Editor > app_config > edit the value.
delete from public.app_config where key in ('pitch_submissions_open', 'warmup_open');
insert into public.app_config (key, value) values
  ('warmup_opens_at',  '"2026-09-28T00:00:00+02:00"'::jsonb),
  ('warmup_closes_at', '"2026-10-28T23:00:00+01:00"'::jsonb),
  ('slam_opens_at',    '"2026-10-28T00:00:00+01:00"'::jsonb),
  ('slam_closes_at',   '"2026-10-29T23:00:00+01:00"'::jsonb)
on conflict (key) do nothing;

create or replace function public.window_is_open(p_from text, p_to text)
returns boolean language sql stable security definer set search_path = public as $$
  select now() >= coalesce((select (value #>> '{}')::timestamptz from public.app_config where key = p_from), 'infinity'::timestamptz)
     and now() <  coalesce((select (value #>> '{}')::timestamptz from public.app_config where key = p_to),   '-infinity'::timestamptz);
$$;
grant execute on function public.window_is_open(text, text) to authenticated;

drop policy if exists pitch_create_own on public.pitches;
create policy pitch_create_own on public.pitches
  for insert to authenticated
  with check (owner = auth.uid() and public.window_is_open('warmup_opens_at', 'warmup_closes_at'));

-- 3. Final Pitch Slam entries - one per team --------------------------------
create table if not exists public.slam_entries (
  pitch_id   uuid primary key references public.pitches(id) on delete cascade,
  team_name  text not null check (char_length(team_name) between 1 and 80),
  title      text not null check (char_length(title) between 3 and 140),
  idea       text not null check (char_length(idea) between 1 and 1200),
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_team_member(p uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.pitches where id = p and owner = auth.uid())
      or exists (select 1 from public.pitch_members where pitch_id = p and user_id = auth.uid());
$$;

create or replace function public.slam_is_open()
returns boolean language sql stable security definer set search_path = public as $$
  select public.window_is_open('slam_opens_at', 'slam_closes_at');
$$;

alter table public.slam_entries enable row level security;
drop policy if exists slam_read_team  on public.slam_entries;
drop policy if exists slam_write_team on public.slam_entries;
drop policy if exists slam_edit_team  on public.slam_entries;
-- Only the team sees its entry - keeps the vote anonymous.
create policy slam_read_team on public.slam_entries
  for select to authenticated using (public.is_team_member(pitch_id));
create policy slam_write_team on public.slam_entries
  for insert to authenticated
  with check (public.is_team_member(pitch_id) and public.slam_is_open() and updated_by = auth.uid());
create policy slam_edit_team on public.slam_entries
  for update to authenticated
  using (public.is_team_member(pitch_id))
  with check (public.is_team_member(pitch_id) and public.slam_is_open() and updated_by = auth.uid());

grant select, insert, update on public.slam_entries to authenticated;
grant execute on function public.is_team_member(uuid) to authenticated;
grant execute on function public.slam_is_open() to authenticated;

-- 4. Organiser passcode - nobody can read this table through the app ---------
create table if not exists public.organiser_secret (code text primary key);
alter table public.organiser_secret enable row level security;
revoke all on public.organiser_secret from authenticated, anon;

-- 5. Organiser exports ----------------------------------------------------------
create or replace function public.export_warmup(p_code text)
returns table (
  title text, name text, affiliation text, field text,
  expertise text, idea text, connect_around text, looking_for text,
  team_members text, posted_at timestamptz
)
language sql stable security definer set search_path = public as $$
  select p.title, pr.display_name, pr.affiliation, pr.intro,
         array_to_string(p.expertise_keywords, ', '), p.idea,
         array_to_string(p.connect_keywords, ', '), p.needs,
         (select string_agg(m.display_name, ', ' order by pm.joined_at)
            from public.pitch_members pm join public.profiles m on m.id = pm.user_id
           where pm.pitch_id = p.id),
         p.created_at
    from public.pitches p
    left join public.profiles pr on pr.id = p.owner
   where exists (select 1 from public.organiser_secret s where s.code = p_code and s.code <> 'replace this with your passcode' and char_length(s.code) >= 8)
   order by p.created_at;
$$;

create or replace function public.export_slam(p_code text)
returns table (
  team_name text, title text, idea text,
  warmup_title text, owner_name text, team_members text, last_saved timestamptz
)
language sql stable security definer set search_path = public as $$
  select e.team_name, e.title, e.idea,
         p.title, pr.display_name,
         (select string_agg(m.display_name, ', ' order by pm.joined_at)
            from public.pitch_members pm join public.profiles m on m.id = pm.user_id
           where pm.pitch_id = p.id),
         e.updated_at
    from public.slam_entries e
    join public.pitches p on p.id = e.pitch_id
    left join public.profiles pr on pr.id = p.owner
   where exists (select 1 from public.organiser_secret s where s.code = p_code and s.code <> 'replace this with your passcode' and char_length(s.code) >= 8)
   order by e.updated_at;
$$;

revoke all on function public.export_warmup(text) from public;
revoke all on function public.export_slam(text)   from public;
grant execute on function public.export_warmup(text) to authenticated;
grant execute on function public.export_slam(text)   to authenticated;

-- 6. The passcode itself is set separately (see set_organiser_passcode.sql),
--    so it never has to be typed into this file.

select 'migration done' as status;
