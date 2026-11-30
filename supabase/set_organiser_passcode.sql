-- Set (or change) the organiser export passcode.
-- Replace the text between the quotes with a long phrase, then Run.
delete from public.organiser_secret;
insert into public.organiser_secret (code) values ('replace this with your passcode');
select 'passcode set' as status;
