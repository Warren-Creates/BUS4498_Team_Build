-- A request the agent refuses (e.g. ranking employees) is saved as a case with status 'refused'.
alter table public.cb_cases drop constraint cb_cases_status_check;
alter table public.cb_cases add constraint cb_cases_status_check check (status = any (array['running','held','package_ready','delivered','recommendations_ready','completed','rejected','closed','refused','error']));
