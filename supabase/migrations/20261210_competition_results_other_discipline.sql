-- A competition that is neither ŠTT, LAT nor the ten-dance (a memorial of one dance, one that mixes both styles, a
-- class without a discipline) is saved as 'OTHER' under its own name. ksis-page used to drop such rows.
alter table public.competition_results
  drop constraint competition_results_discipline_check,
  add constraint competition_results_discipline_check check (discipline in ('STT', 'LAT', '10T', 'OTHER'));
