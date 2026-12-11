-- SLO ChangeBridge — piece 4: T5 delivery (simulated Slack) and the T6–T9 weekly feedback review.

-- Cases now have a kind: a training request (T1–T5) or a weekly feedback review (T6–T9).
alter table public.cb_cases add column kind text not null default 'training'
  check (kind in ('training', 'feedback_review'));
alter table public.cb_cases add column concerns jsonb;
alter table public.cb_cases drop constraint cb_cases_status_check;
alter table public.cb_cases add constraint cb_cases_status_check check (status in
  ('running','held','package_ready','delivered','recommendations_ready','completed','rejected','closed','error'));

-- Deliveries keep the exact message, and say whether it really went to Slack.
alter table public.cb_deliveries add column message text;
alter table public.cb_deliveries add column simulated boolean not null default true;

-- T9 recommendations. Never #4: a recommendation can never be marked as an action already taken.
create table public.cb_recommendations (
  id               uuid primary key default gen_random_uuid(),
  case_id          uuid not null references public.cb_cases(id) on delete restrict,
  role_id          text references public.cb_roles(id) on delete restrict,
  concern          text not null,
  action           text not null,
  evidence         text not null,
  expected_benefit text,
  owner            text not null check (owner in ('café manager', 'shift lead', 'owner')),
  urgency          text not null check (urgency in ('low', 'medium', 'high')),
  status           text not null default 'recommended'
                   check (status in ('recommended', 'accepted_by_manager', 'declined')),
  decided_by       uuid references auth.users(id),
  decided_at       timestamptz,
  created_at       timestamptz not null default now()
);

create or replace function public.cb_recommendations_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is not null and new.status is distinct from old.status then
    if old.status <> 'recommended' then
      raise exception 'This recommendation was already decided.';
    end if;
    new.decided_by := auth.uid();
    new.decided_at := now();
  end if;
  return new;
end;
$$;
create trigger cb_recommendations_guard before update on public.cb_recommendations
  for each row execute function public.cb_recommendations_guard();
revoke all on function public.cb_recommendations_guard() from public, anon, authenticated;

alter table public.cb_recommendations enable row level security;
revoke all on public.cb_recommendations from anon, authenticated;
grant all on public.cb_recommendations to service_role;
grant select on public.cb_recommendations to authenticated;
grant update (status) on public.cb_recommendations to authenticated;
create policy reviewers_read on public.cb_recommendations for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_decide on public.cb_recommendations for update to authenticated
  using (public.cb_is_reviewer()) with check (public.cb_is_reviewer() and status in ('accepted_by_manager', 'declined'));
