-- BirdsRecord cloud backup schema (one-way snapshot; phone stays source of truth).
-- Run once in Supabase Dashboard -> SQL Editor. Safe to re-run (IF NOT EXISTS / OR REPLACE).
-- Design: docs/cloud_backup_design.md
--
-- Rules mirrored from the app:
--  * Local integer ids are kept as local_id; (user_id, local_id) is the key, so
--    father_id / mother_id / male_id ... keep pointing at the same local ids.
--  * No CHECK / FOREIGN KEY constraints on purpose: a restore must never fail
--    because of a value the phone already accepted (same rule as the local DB).
--  * Dates stay ISO text (yyyy-MM-dd) exactly like SQLite, so nothing is lost.

-- ------------------------------------------------------------------ tables

create table if not exists public.species (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  local_id integer not null,
  name text not null,
  incubation_days integer not null default 18,
  primary key (user_id, local_id)
);

create table if not exists public.mutations (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  local_id integer not null,
  species_id integer not null,
  name text not null,
  primary key (user_id, local_id)
);

create table if not exists public.birds (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  local_id integer not null,
  ring_no text not null,
  ring_year integer,
  species_id integer,
  mutation_id integer,
  gender text not null default 'unknown',
  hatch_date text,
  father_id integer,
  mother_id integer,
  father_ring_no text,
  mother_ring_no text,
  cage text,
  status text not null default 'active',
  photo_file text,            -- file NAME only; object path is {user_id}/{photo_file}
  notes text,
  created_at text not null,
  updated_at text not null,
  primary key (user_id, local_id)
);

create table if not exists public.pairs (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  local_id integer not null,
  male_id integer,
  female_id integer,
  cage text,
  start_date text,
  end_date text,
  status text not null default 'active',
  notes text,
  primary key (user_id, local_id)
);

create table if not exists public.clutches (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  local_id integer not null,
  pair_id integer not null,
  start_date text,
  notes text,
  primary key (user_id, local_id)
);

create table if not exists public.eggs (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  local_id integer not null,
  clutch_id integer not null,
  lay_date text not null,
  status text not null default 'laid',
  hatch_date text,
  chick_bird_id integer,
  primary key (user_id, local_id)
);

-- One row per successful backup: lets the app show "last backup" and refuse
-- a backup made by a newer app schema than it understands.
create table if not exists public.backup_runs (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  app text,
  schema_version integer not null,
  counts jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists backup_runs_user_time on public.backup_runs (user_id, created_at desc);

-- ------------------------------------------------- Row Level Security (RLS)
-- Every table: a signed-in user can only see and change their own rows.
-- (select auth.uid()) is evaluated once per query, which is faster than auth.uid().

do $$
declare t text;
begin
  foreach t in array array['species','mutations','birds','pairs','clutches','eggs','backup_runs']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "own rows" on public.%I', t);
    execute format(
      'create policy "own rows" on public.%I for all to authenticated '
      'using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
    -- Anonymous / signed-out clients get nothing.
    execute format('revoke all on public.%I from anon', t);
  end loop;
end $$;

-- ----------------------------------------------------------- table privileges
-- RLS only FILTERS rows; the role still needs base privileges. Newer Supabase
-- projects do not grant them automatically, so grant them explicitly. anon gets none.

grant usage on schema public to authenticated;
grant select, insert, update, delete on
  public.species, public.mutations, public.birds, public.pairs,
  public.clutches, public.eggs, public.backup_runs
  to authenticated;
grant usage, select on sequence public.backup_runs_id_seq to authenticated;

-- ------------------------------------------------- atomic "replace my backup"
-- The app sends the same JSON it already writes for file backups:
--   { "schema": 4, "app": "birdsrecord_backup", "tables": { "species": [...], ... } }
-- Everything happens in ONE transaction: if any row fails, the old cloud
-- backup is untouched. security invoker => RLS still applies inside.

create or replace function public.replace_user_backup(payload jsonb)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  tb jsonb := coalesce(payload -> 'tables', '{}'::jsonb);
begin
  if uid is null then
    raise exception 'not authenticated';
  end if;
  if (payload ->> 'schema') is null then
    raise exception 'missing schema version';
  end if;

  delete from public.eggs      where user_id = uid;
  delete from public.clutches  where user_id = uid;
  delete from public.pairs     where user_id = uid;
  delete from public.birds     where user_id = uid;
  delete from public.mutations where user_id = uid;
  delete from public.species   where user_id = uid;

  insert into public.species (user_id, local_id, name, incubation_days)
  select uid, x.id, x.name, coalesce(x.incubation_days, 18)
  from jsonb_to_recordset(coalesce(tb -> 'species', '[]')) as x(id int, name text, incubation_days int);

  insert into public.mutations (user_id, local_id, species_id, name)
  select uid, x.id, x.species_id, x.name
  from jsonb_to_recordset(coalesce(tb -> 'mutations', '[]')) as x(id int, species_id int, name text);

  insert into public.birds (user_id, local_id, ring_no, ring_year, species_id, mutation_id, gender,
    hatch_date, father_id, mother_id, father_ring_no, mother_ring_no, cage, status, photo_file,
    notes, created_at, updated_at)
  select uid, x.id, x.ring_no, x.ring_year, x.species_id, x.mutation_id, coalesce(x.gender, 'unknown'),
    x.hatch_date, x.father_id, x.mother_id, x.father_ring_no, x.mother_ring_no, x.cage,
    coalesce(x.status, 'active'), x.photo_file, x.notes, x.created_at, x.updated_at
  from jsonb_to_recordset(coalesce(tb -> 'birds', '[]')) as x(
    id int, ring_no text, ring_year int, species_id int, mutation_id int, gender text,
    hatch_date text, father_id int, mother_id int, father_ring_no text, mother_ring_no text,
    cage text, status text, photo_file text, notes text, created_at text, updated_at text);

  insert into public.pairs (user_id, local_id, male_id, female_id, cage, start_date, end_date, status, notes)
  select uid, x.id, x.male_id, x.female_id, x.cage, x.start_date, x.end_date,
    coalesce(x.status, 'active'), x.notes
  from jsonb_to_recordset(coalesce(tb -> 'pairs', '[]')) as x(
    id int, male_id int, female_id int, cage text, start_date text, end_date text, status text, notes text);

  insert into public.clutches (user_id, local_id, pair_id, start_date, notes)
  select uid, x.id, x.pair_id, x.start_date, x.notes
  from jsonb_to_recordset(coalesce(tb -> 'clutches', '[]')) as x(
    id int, pair_id int, start_date text, notes text);

  insert into public.eggs (user_id, local_id, clutch_id, lay_date, status, hatch_date, chick_bird_id)
  select uid, x.id, x.clutch_id, x.lay_date, coalesce(x.status, 'laid'), x.hatch_date, x.chick_bird_id
  from jsonb_to_recordset(coalesce(tb -> 'eggs', '[]')) as x(
    id int, clutch_id int, lay_date text, status text, hatch_date text, chick_bird_id int);

  insert into public.backup_runs (user_id, app, schema_version, counts)
  values (
    uid,
    payload ->> 'app',
    (payload ->> 'schema')::int,
    jsonb_build_object(
      'species',   jsonb_array_length(coalesce(tb -> 'species', '[]')),
      'mutations', jsonb_array_length(coalesce(tb -> 'mutations', '[]')),
      'birds',     jsonb_array_length(coalesce(tb -> 'birds', '[]')),
      'pairs',     jsonb_array_length(coalesce(tb -> 'pairs', '[]')),
      'clutches',  jsonb_array_length(coalesce(tb -> 'clutches', '[]')),
      'eggs',      jsonb_array_length(coalesce(tb -> 'eggs', '[]'))
    )
  );
end;
$$;

revoke all on function public.replace_user_backup(jsonb) from public, anon;
grant execute on function public.replace_user_backup(jsonb) to authenticated;

-- ------------------------------------------------------------- photo bucket
-- Private bucket. Object path = {user_id}/{photo_file}; the first folder must
-- be the caller's own user id. 5 MB cap and image types only.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('bird-photos', 'bird-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = false, file_size_limit = 5242880,
      allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "photos: own folder select" on storage.objects;
drop policy if exists "photos: own folder insert" on storage.objects;
drop policy if exists "photos: own folder update" on storage.objects;
drop policy if exists "photos: own folder delete" on storage.objects;

create policy "photos: own folder select" on storage.objects for select to authenticated
  using (bucket_id = 'bird-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "photos: own folder insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'bird-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "photos: own folder update" on storage.objects for update to authenticated
  using (bucket_id = 'bird-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "photos: own folder delete" on storage.objects for delete to authenticated
  using (bucket_id = 'bird-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
