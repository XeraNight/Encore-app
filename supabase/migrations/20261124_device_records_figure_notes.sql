-- Záloha formátovaných poznámok figúr (hlasovky vo figúrach na novom iPhone): nový druh záznamu v zálohe denníka.
alter table public.device_records drop constraint device_records_kind_check;
alter table public.device_records add constraint device_records_kind_check
  check (kind in ('training_log', 'planned_session', 'planned_competition',
                  'training_cadence', 'lesson_priority', 'instant_note', 'figure_notes'));
