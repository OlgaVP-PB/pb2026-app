-- ============================================================
-- PB 2026 conference app - database schema
-- Run this in the Supabase SQL editor (Database > SQL Editor > New query).
-- Safe to re-run: everything is guarded.
--
-- Prerequisite: Authentication > Sign In / Providers > Anonymous sign-ins = ON
-- Note: this project was created with "automatically expose new tables" OFF,
-- so every table needs an explicit GRANT. They are all at the bottom.
-- ============================================================

-- ------------------------------------------------------------
-- 1. app_config - organiser switches, changeable without a redeploy
-- ------------------------------------------------------------
create table if not exists public.app_config (
  key        text primary key,
  value      jsonb       not null,
  updated_at timestamptz not null default now()
);

insert into public.app_config (key, value) values
  ('pitch_submissions_open', 'false'::jsonb),
  ('chat_open',              'true'::jsonb)
on conflict (key) do nothing;

-- ------------------------------------------------------------
-- 2. profiles - one per device/person, created on first use
-- ------------------------------------------------------------
create table if not exists public.profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 60),
  affiliation  text check (char_length(affiliation) <= 120),
  intro        text check (char_length(intro) <= 500),
  tags         text[] not null default '{}',
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 3. pitches
-- ------------------------------------------------------------
create table if not exists public.pitches (
  id                 uuid primary key default gen_random_uuid(),
  owner              uuid not null references auth.users(id) on delete cascade,
  author_name        text not null check (char_length(author_name) between 1 and 80),
  author_affiliation text check (char_length(author_affiliation) <= 120),
  title              text not null check (char_length(title) between 3 and 140),
  problem            text not null check (char_length(problem) between 10 and 2000),
  approach           text check (char_length(approach) <= 2000),
  looking_for        text[] not null default '{}',
  created_at         timestamptz not null default now()
);
create index if not exists pitches_created_idx on public.pitches (created_at desc);

-- ------------------------------------------------------------
-- 4. pitch_members - who joined which team
-- ------------------------------------------------------------
create table if not exists public.pitch_members (
  pitch_id  uuid not null references public.pitches(id) on delete cascade,
  user_id   uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (pitch_id, user_id)
);

-- ------------------------------------------------------------
-- 5. messages - room is 'general' or 'pitch:<uuid>'
-- ------------------------------------------------------------
create table if not exists public.messages (
  id         bigint generated always as identity primary key,
  room       text not null check (char_length(room) <= 60),
  user_id    uuid not null references auth.users(id) on delete cascade,
  body       text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists messages_room_idx on public.messages (room, created_at desc);

-- ------------------------------------------------------------
-- 6. reactions - one row per person per session per emoji
-- ------------------------------------------------------------
create table if not exists public.reactions (
  session_key text not null check (char_length(session_key) <= 40),
  user_id     uuid not null references auth.users(id) on delete cascade,
  emoji       text not null check (char_length(emoji) <= 8),
  created_at  timestamptz not null default now(),
  primary key (session_key, user_id, emoji)
);

-- ============================================================
-- Row Level Security
-- Everything is readable by anyone signed in to the app.
-- Nobody can write in someone else's name, or edit what isn't theirs.
-- ============================================================
alter table public.app_config    enable row level security;
alter table public.profiles      enable row level security;
alter table public.pitches       enable row level security;
alter table public.pitch_members enable row level security;
alter table public.messages      enable row level security;
alter table public.reactions     enable row level security;

drop policy if exists cfg_read on public.app_config;
create policy cfg_read on public.app_config
  for select to authenticated using (true);
-- app_config is deliberately read-only here; organisers change it in the dashboard.

drop policy if exists prof_read      on public.profiles;
drop policy if exists prof_write_own on public.profiles;
drop policy if exists prof_edit_own  on public.profiles;
create policy prof_read on public.profiles
  for select to authenticated using (true);
create policy prof_write_own on public.profiles
  for insert to authenticated with check (id = auth.uid());
create policy prof_edit_own on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists pitch_read       on public.pitches;
drop policy if exists pitch_create_own on public.pitches;
drop policy if exists pitch_edit_own   on public.pitches;
drop policy if exists pitch_del_own    on public.pitches;
create policy pitch_read on public.pitches
  for select to authenticated using (true);
create policy pitch_create_own on public.pitches
  for insert to authenticated
  with check (
    owner = auth.uid()
    and coalesce((select value::text::boolean from public.app_config
                  where key = 'pitch_submissions_open'), false)
  );
create policy pitch_edit_own on public.pitches
  for update to authenticated using (owner = auth.uid()) with check (owner = auth.uid());
create policy pitch_del_own on public.pitches
  for delete to authenticated using (owner = auth.uid());

drop policy if exists mem_read     on public.pitch_members;
drop policy if exists mem_join_own on public.pitch_members;
drop policy if exists mem_left_own on public.pitch_members;
create policy mem_read on public.pitch_members
  for select to authenticated using (true);
create policy mem_join_own on public.pitch_members
  for insert to authenticated with check (user_id = auth.uid());
create policy mem_left_own on public.pitch_members
  for delete to authenticated using (user_id = auth.uid());

drop policy if exists msg_read     on public.messages;
drop policy if exists msg_send_own on public.messages;
drop policy if exists msg_del_own  on public.messages;
create policy msg_read on public.messages
  for select to authenticated using (true);
create policy msg_send_own on public.messages
  for insert to authenticated
  with check (
    user_id = auth.uid()
    and coalesce((select value::text::boolean from public.app_config
                  where key = 'chat_open'), true)
  );
create policy msg_del_own on public.messages
  for delete to authenticated using (user_id = auth.uid());

drop policy if exists react_read on public.reactions;
drop policy if exists react_own  on public.reactions;
drop policy if exists react_undo  on public.reactions;
create policy react_read on public.reactions
  for select to authenticated using (true);
create policy react_own on public.reactions
  for insert to authenticated with check (user_id = auth.uid());
create policy react_undo on public.reactions
  for delete to authenticated using (user_id = auth.uid());

-- ============================================================
-- Grants - required because new tables are not auto-exposed
-- ============================================================
grant usage on schema public to authenticated;
grant select                         on public.app_config    to authenticated;
grant select, insert, update         on public.profiles      to authenticated;
grant select, insert, update, delete on public.pitches       to authenticated;
grant select, insert, delete         on public.pitch_members to authenticated;
grant select, insert, delete         on public.messages      to authenticated;
grant select, insert, delete         on public.reactions     to authenticated;

-- ============================================================
-- Realtime - live chat, and pitches/teams appearing as they happen
-- ============================================================
do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
end $$;

alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.pitches;
alter publication supabase_realtime add table public.pitch_members;
alter publication supabase_realtime add table public.reactions;
