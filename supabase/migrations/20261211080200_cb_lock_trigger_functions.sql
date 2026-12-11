-- Trigger functions run automatically; nobody needs to call them directly through the API.
revoke all on function public.cb_settings_guard()       from public, anon, authenticated;
revoke all on function public.cb_cases_decision_guard() from public, anon, authenticated;
revoke all on function public.cb_deliveries_guard()     from public, anon, authenticated;
