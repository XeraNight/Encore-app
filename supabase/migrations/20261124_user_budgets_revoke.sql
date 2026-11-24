-- The two trigger functions of the budgets are called by their triggers only, never over the API (the security advisor
-- flagged the SECURITY DEFINER one as executable by anon and authenticated). Triggers fire without an EXECUTE check.
revoke all on function public.enforce_storage_budget() from public, anon, authenticated;
revoke all on function public.refuse_oversized_row() from public, anon, authenticated;
