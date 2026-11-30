-- Remove everything created during pre-conference testing.
-- Run this in the Supabase SQL editor once testing is finished.
-- Order matters: children before parents.
delete from public.pitch_members;
delete from public.reactions;
delete from public.messages;
delete from public.pitches;
delete from public.profiles;

-- The anonymous accounts themselves (optional but tidy):
delete from auth.users where is_anonymous = true;

-- Make sure pitch submissions are closed again:
update public.app_config set value = 'false'::jsonb where key = 'pitch_submissions_open';

select 'cleaned' as status;
