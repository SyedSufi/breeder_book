-- Run this once if you already ran schema.sql before the grants were added.
grant usage on schema public to authenticated;
grant select, insert, update, delete on
  public.species, public.mutations, public.birds, public.pairs,
  public.clutches, public.eggs, public.backup_runs
  to authenticated;
grant usage, select on sequence public.backup_runs_id_seq to authenticated;
