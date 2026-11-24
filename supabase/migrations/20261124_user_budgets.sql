-- Budgets: one signed-in user can no longer fill the Free database.
--
-- Until now a user could write rows of any size through the public API into canvas_nodes, figure_library_items,
-- routines, profiles and invite_tokens (text columns without a limit), and 5 000 new rows of 64 KB a day into
-- device_records. A script could fill the 500 MB of the Free plan in minutes, and the whole project would go
-- read-only for everybody. What the app writes is far below these numbers (the biggest row today is 700 bytes, a
-- dancer's whole diary backup is about 1 MB after years).
--
-- 1. no row is bigger than 64 KB, like device_records already;
-- 2. one user's rows of device_records, canvas_nodes (of their routines) and figure_library_items together stay under
--    10, 10 and 5 MB;
-- 3. the figures a user adds to the library are limited per day like the other writes.
-- A write over a limit is refused with the hint 'row_too_large' or 'storage_budget'. Deleting data frees the budget
-- again, nothing already stored is touched, and the app's data stays on the iPhone and is sent again.

-- Indexes: the budgets and the row-level security policies look rows up by owner, and these tables had no index for it.
create index if not exists routines_user_id_idx on public.routines (user_id);
create index if not exists canvas_nodes_routine_id_idx on public.canvas_nodes (routine_id);
create index if not exists figure_library_items_user_id_idx on public.figure_library_items (user_id);

-- 1. One row, at most 64 KB.
create or replace function public.refuse_oversized_row()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if pg_column_size(new) > 65536 then
    raise exception 'Row too large' using errcode = 'P0001', hint = 'row_too_large';
  end if;
  return new;
end;
$$;

create or replace trigger profiles_row_size before insert or update on public.profiles
  for each row execute function public.refuse_oversized_row();
create or replace trigger routines_row_size before insert or update on public.routines
  for each row execute function public.refuse_oversized_row();
create or replace trigger canvas_nodes_row_size before insert or update on public.canvas_nodes
  for each row execute function public.refuse_oversized_row();
create or replace trigger figure_library_items_row_size before insert or update on public.figure_library_items
  for each row execute function public.refuse_oversized_row();
create or replace trigger invite_tokens_row_size before insert or update on public.invite_tokens
  for each row execute function public.refuse_oversized_row();
create or replace trigger guest_coach_keys_row_size before insert or update on public.guest_coach_keys
  for each row execute function public.refuse_oversized_row();

-- 2. One user's rows together. Checked once at the end of a statement for the users it touched (a backup sends up to
--    a hundred rows in one), from what is really stored, so there is no counter that could drift.
create or replace function public.enforce_storage_budget()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cap bigint := tg_argv[0]::bigint;
  v_over boolean;
begin
  if tg_table_name = 'device_records' then
    select exists (
      select 1 from public.device_records d
      where d.user_id in (select user_id from changed)
      group by d.user_id
      having sum(pg_column_size(d.payload)) > v_cap
    ) into v_over;
  elsif tg_table_name = 'canvas_nodes' then
    select exists (
      select 1 from public.canvas_nodes n join public.routines r on r.id = n.routine_id
      where r.user_id in (select r2.user_id from changed c join public.routines r2 on r2.id = c.routine_id)
      group by r.user_id
      having sum(octet_length(n.figure_name) + octet_length(n.rhythm) + octet_length(n.notes)
                 + octet_length(n.transition_notes) + coalesce(octet_length(n.coach_notes), 0)) > v_cap
    ) into v_over;
  else
    select exists (
      select 1 from public.figure_library_items f
      where f.user_id in (select user_id from changed)
      group by f.user_id
      having sum(octet_length(f.name) + octet_length(f.dance_name) + octet_length(f.rhythm) + octet_length(f.technique_notes)
                 + coalesce(octet_length(f.image_path), 0) + coalesce(octet_length(f.video_path), 0)) > v_cap
    ) into v_over;
  end if;
  if v_over then
    raise exception 'Storage budget exceeded' using errcode = 'P0001', hint = 'storage_budget';
  end if;
  return null;
end;
$$;

create or replace trigger device_records_budget_insert after insert on public.device_records
  referencing new table as changed for each statement execute function public.enforce_storage_budget('10485760');
create or replace trigger device_records_budget_update after update on public.device_records
  referencing new table as changed for each statement execute function public.enforce_storage_budget('10485760');
create or replace trigger canvas_nodes_budget_insert after insert on public.canvas_nodes
  referencing new table as changed for each statement execute function public.enforce_storage_budget('10485760');
create or replace trigger canvas_nodes_budget_update after update on public.canvas_nodes
  referencing new table as changed for each statement execute function public.enforce_storage_budget('10485760');
create or replace trigger figure_library_items_budget_insert after insert on public.figure_library_items
  referencing new table as changed for each statement execute function public.enforce_storage_budget('5242880');
create or replace trigger figure_library_items_budget_update after update on public.figure_library_items
  referencing new table as changed for each statement execute function public.enforce_storage_budget('5242880');

-- 3. The other tables already limit new rows a day; the library had no limit.
create or replace trigger figure_library_items_rate_limit before insert on public.figure_library_items
  for each row execute function public.limit_writes('library_figure_write', '2000', '1 day');
