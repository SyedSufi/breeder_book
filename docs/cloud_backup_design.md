# Cloud backup (Supabase) - design note

Status: **v1 implemented (database only, no photos) and tested on a Pixel 8a.** Manual backup, restore and the auto switch work.
SQL: [supabase/schema.sql](../supabase/schema.sql), already run on the project. If you ran an older copy, run [supabase/patch_grants.sql](../supabase/patch_grants.sql): new Supabase projects need explicit GRANTs for `authenticated`, RLS alone is not enough.
Code: `lib/core/services/cloud_backup_service.dart`, `cloud_backup_logic.dart`, `app_prefs.dart`, `lib/features/backup/presentation/cloud_backup_card.dart`, `auto_backup_host.dart`.

## Decisions (owner, 2026-12-11)

- **One-way cloud backup.** The phone's SQLite DB stays the single source of truth. The cloud holds the latest snapshot per user.
- No two-way sync, no multi-device merge, no conflict handling. "Back up now" replaces the cloud copy; "Restore" replaces the local data (same behaviour as the current file backup).
- **Trigger: manual AND automatic.** "Back up now" button plus an auto backup (see below).
- **Keep latest only.** No history; each backup replaces the previous cloud copy.
- **Photos later.** Version 1 backs up the database only. Photos stay on the phone (and in file/ZIP backups) until a later release; the bucket and policies in `schema.sql` are already prepared.
- App stays fully usable offline and without an account (hard rule 4). Cloud features only appear when signed in.

## Local -> Supabase mapping

Local integer ids are kept as `local_id`. Primary key is `(user_id, local_id)`, so every reference
(`father_id`, `mother_id`, `species_id`, `male_id`, `clutch_id`, `chick_bird_id` ...) still points at the same local id
inside one user's snapshot. No remapping on upload or restore.

| SQLite table | Supabase table | Key | Notes |
|---|---|---|---|
| `species` | `species` | `(user_id, local_id)` | `local_id` = SQLite `id` |
| `mutations` | `mutations` | same | `species_id` = local species id |
| `birds` | `birds` | same | `photo_file` is a file NAME; object path is `{user_id}/{photo_file}` |
| `pairs` | `pairs` | same | |
| `clutches` | `clutches` | same | |
| `eggs` | `eggs` | same | |
| (new) | `backup_runs` | `id` | one row per backup: `schema_version`, `counts`, `created_at` ("last backup", newer-schema guard) |
| photos | Storage bucket `bird-photos` (private) | `{user_id}/{file}` | 5 MB cap, jpeg/png/webp |

Deliberate choices:
- **Dates and timestamps stay ISO text**, exactly like SQLite, so nothing is lost or reformatted.
- **No CHECK or FOREIGN KEY constraints** in Supabase. Same rule as the local DB (integrity lives in `Repo`), and a restore must never fail on a value the phone already accepted.
- `user_id` defaults to `auth.uid()`, cascades on user deletion (account deletion = data deletion, needed for Play policy).

## Security

- **RLS on every table**, one policy `own rows`: `user_id = (select auth.uid())` for both read and write. `anon` has no grants.
- Storage policies allow access only to objects whose first folder equals the caller's user id.
- The app only ever holds the **publishable key** (`env.json`, gitignored). `service_role` is never used in the app.
- Backup upload goes through `replace_user_backup(payload jsonb)`: `security invoker` (RLS still applies), executable by `authenticated` only.

## Auto backup (proposal, no new dependency)

Runs **inside the app only** (no background service), so it needs no extra package and no extra permissions:
- Conditions: signed in, backup switch is ON (Settings, default OFF), at least 24 h since the last successful backup, and the data changed since then (compare `max(updated_at)` / row counts with the last upload, kept in the `backup_runs` counts).
- When: once after app start and again when the app returns to foreground. Silent; one small "Backed up" line in Settings, never a blocking dialog. Failures (offline, server error) are ignored and retried next time. They never block the UI (hard rule 4).
- A real background job (backup while the app is closed) needs `workmanager` and platform setup. Not planned for v1; ask the owner before adding that dependency (hard rule 5).
- Auto backup never runs a restore.

## Flows

**Back up now**
1. `Repo.dumpAll()` -> same JSON as file backups (`app`, `schema`, `tables`).
2. Call `rpc('replace_user_backup', {payload})`. One request, one transaction: on any error the old cloud backup is untouched.
3. (Later release) photos: upload the ones missing in the bucket (compare by file name; already resized to 1280px/q80, about 100-300 KB each) **before** the RPC so the DB never points at a missing object, then delete objects no longer referenced. **Not in v1.** Until then `birds.photo_file` is backed up as text only; the Settings screen must say "photos are not in cloud backup yet, use ZIP backup".
4. Show "Last backup: <time>" from `backup_runs`.

**Restore from cloud**
1. Read `backup_runs` latest row; refuse if `schema_version > AppDatabase.schemaVersion` (rule 3, same message as file restore).
2. (v1) Photos are not restored from the cloud; if the phone is new, birds show no photo until photos are added again or a ZIP backup is restored. Select the six tables (`id` = `local_id`, drop `user_id`) and page through them (PostgREST returns at most 1000 rows per request).
3. Build the `tables` map and call the existing `Repo.restoreAll` (already one transaction). Then download photos into `PhotoStore`. Confirm dialog first: "replaces all data on this phone".

**Schema upgrades:** when the local schema gains a column, add it to `schema.sql` (`alter table ... add column if not exists`) and to `replace_user_backup` in the same PR. Old app versions keep working because missing JSON keys become NULL or the column default.

## App-side work (when approved)

New code only, no change to existing SQL or schema:
- `lib/core/services/cloud_backup_service.dart` (Supabase calls; no SQL in screens, rule 2).
- Providers in `features/backup/presentation/` and two tiles on the Settings screen: "Back up to cloud" / "Restore from cloud" + last backup time. Hidden unless signed in.
- Invalidate birds/pairs/species/counts providers after restore (rule 9) via the existing `invalidateAfterRestore`.
- Tests: JSON payload builder and the newer-schema guard (pure Dart).

## Limits and risks

- Supabase free tier: 500 MB database, 1 GB storage, projects pause after about a week of inactivity. Fine for hundreds of breeders' text data; photos are the real cost (about 1000 photos is roughly 200 MB). Re-check pricing before launch.
- Backup is a **full replace**: two phones backing up to one account overwrite each other. Show "last backup from <time>" and confirm before restore. Real multi-device needs two-way sync later (`updated_at` + soft deletes), which is a bigger design.
- Email confirmation is currently off for testing. Turn it on with deep links before release, and set up custom SMTP (built-in mail is rate limited).
- Play Store: Data safety form must change from "on-device only" to "data collected: account email, bird records, photos", plus a privacy policy URL and an in-app/online account deletion path.
- No encryption beyond TLS and Supabase at-rest encryption. Say so in the privacy text; do not promise end-to-end encryption.

## Resolved questions (owner, 2026-12-11)

1. Trigger: manual + automatic (foreground auto, see above).
2. Snapshots: latest only.
3. Photos: after the database part ships.

## Still open

1. Auto backup: is "only while the app is open" enough, or do you want true background backup (adds `workmanager`)?
