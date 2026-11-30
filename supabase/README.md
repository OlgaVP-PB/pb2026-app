# Database

These are the SQL files that built and ran the conference backend on Supabase
(Postgres, EU region), kept here as the record of how it worked.

**The Supabase project was deleted on 30 November 2026**, 30 days after the
conference, as the app's privacy notice promised participants. Nothing here
points at a live database any more.

Run order, as it happened:

| File | What it did |
|---|---|
| `schema.sql` | Tables, row-level security and grants: profiles, pitches, pitch_members, messages, reactions, app_config |
| `migration_pitch_slam.sql` | Reshaped pitches into warm-up ideas; added slam_entries, the organiser passcode table and the two export functions; put the open/close windows in app_config |
| `migration_tables_and_panel.sql` | Round tables and sign-ups with a database-enforced seat cap; panel questions and votes; two more exports |
| `migration_tables_rooms_and_seats.sql` | Rooms, final seat numbers, and the topic order Anabella settled on |
| `set_organiser_passcode.sql` | Template - the real passcode was typed into the SQL editor, never stored in a file |
| `set_table_moderators.sql`, `set_rapporteurs.sql` | Names for the seven round tables |
| `set_warmup_start.sql` | Opened the Pitch Slam warm-up |
| `DANGER_wipe_everything_do_not_run.sql` | Test-data cleanup from before launch. Kept for the record only |

Two things worth knowing if anyone builds the next one:

- Every rule that mattered - who may write, when a window is open, the 18-seat
  cap - is enforced in Postgres, not in the app. The publishable key ships in
  public JavaScript, so the database has to be the thing that says no.
- The open/close times live in `app_config` as timestamps, so the organisers
  could open and close features with one line of SQL and no deploy. That got
  used repeatedly, including mid-conference.
