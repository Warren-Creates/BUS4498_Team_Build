-- SLO ChangeBridge — piece 1: foundation
-- Every table is prefixed cb_ so the Event Radar tables in this project stay untouched.
-- Rules followed: hosting-rules.md 3, memory-rules.md 8 and 11, permission-rules.md 2-6.
-- There are deliberately NO tables for POS, employee, schedule or customer data:
-- the agent has nothing it could change there (permissions plan, Never #1).

-- ---------------------------------------------------------------
-- Who may sign off (the café manager and the owner)
-- ---------------------------------------------------------------
create table public.cb_reviewers (
  user_id      uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  role         text not null check (role in ('manager','owner')),
  created_at   timestamptz not null default now()
);

create or replace function public.cb_is_reviewer()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.cb_reviewers r where r.user_id = auth.uid());
$$;
revoke all on function public.cb_is_reviewer() from public, anon;
grant execute on function public.cb_is_reviewer() to authenticated, service_role;

-- ---------------------------------------------------------------
-- Switches and limits (permissions plan §2 and the off switch)
-- ---------------------------------------------------------------
create table public.cb_settings (
  key        text primary key,
  label      text not null,
  kind       text not null check (kind in ('switch','number','fixed')),
  value      jsonb not null,
  reason     text,
  changed_by uuid references auth.users(id),
  changed_at timestamptz not null default now(),
  constraint cb_settings_value_type check (
    (kind = 'switch' and jsonb_typeof(value) = 'boolean')
    or (kind in ('number','fixed') and jsonb_typeof(value) = 'number' and (value::text)::numeric >= 0)
  )
);

create or replace function public.cb_settings_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- A signed-in reviewer is changing it (the agent's secret key has no auth.uid()).
  if auth.uid() is not null then
    if old.kind = 'fixed' then
      raise exception 'This limit is fixed: only the builders change it, in code.';
    end if;
    if new.reason is null or length(trim(new.reason)) < 3 then
      raise exception 'A change needs a reason.';
    end if;
    new.changed_by := auth.uid();
  end if;
  if new.key <> old.key or new.kind <> old.kind then
    raise exception 'Only the value and reason of a setting can change.';
  end if;
  new.changed_at := now();
  return new;
end;
$$;
create trigger cb_settings_guard before update on public.cb_settings
  for each row execute function public.cb_settings_guard();

insert into public.cb_settings (key, label, kind, value, reason) values
  ('paused',                 'Pause agent',                                   'switch', 'false', 'Starting state'),
  ('auto_post_training',     'Auto-post approved training packages',          'switch', 'true',  'Permissions plan §2.1'),
  ('min_responses_per_role', 'Minimum feedback responses before reporting a role''s themes', 'number', '5', 'Permissions plan §2.2'),
  ('deliveries_per_package', 'Deliveries per role per review cycle',          'number', '1',     'Permissions plan §2.3'),
  ('tool_retries',           'Retries when a tool fails, then hand to manager','fixed', '1',     'Permissions plan §2.4');

-- ---------------------------------------------------------------
-- Knowledge a business person keeps current (memory plan row 2)
-- ---------------------------------------------------------------
create table public.cb_roles (
  id         text primary key,
  name       text not null,
  pos_tasks  text[] not null default '{}',
  active     boolean not null default true,
  synthetic  boolean not null default false,
  updated_at timestamptz not null default now()
);

create table public.cb_materials (
  id         text primary key,            -- e.g. 'BAR-02'; the agent cites these
  role_id    text not null references public.cb_roles(id) on delete restrict,
  title      text not null,
  procedure  text not null,
  source     text not null,               -- which approved document it came from
  approved   boolean not null default false,
  active     boolean not null default true,
  synthetic  boolean not null default false,
  updated_at timestamptz not null default now()
);

-- Training status per role and cycle. Counts only: no employee names (Never #2).
create table public.cb_training_status (
  role_id        text not null references public.cb_roles(id) on delete restrict,
  cycle          text not null,           -- e.g. '2026-W50'
  staff_count    int  not null check (staff_count >= 0),
  trained_count  int  not null check (trained_count >= 0),
  confident_pct  int  check (confident_pct between 0 and 100),
  notes          text,
  synthetic      boolean not null default false,
  primary key (role_id, cycle),
  constraint cb_training_counts check (trained_count <= staff_count)
);

-- ---------------------------------------------------------------
-- What happened: one row per workflow run (memory plan row 3)
-- ---------------------------------------------------------------
create table public.cb_cases (
  id               uuid primary key default gen_random_uuid(),
  created_at       timestamptz not null default now(),
  trigger          text not null check (trigger in ('manager_request','new_feedback','weekly_review')),
  cycle            text not null,
  role_id          text references public.cb_roles(id) on delete restrict,
  request          text,
  status           text not null check (status in
                     ('running','held','package_ready','delivered','completed','rejected','closed','error')),
  next_task        text check (next_task in ('T2','T3','T4','T5','T6','T7','T8','T9','manager','done')),
  reasons          text[] not null default '{}',
  looked_at        text[] not null default '{}',   -- knowledge, records, switches and lessons it checked
  inputs_used      jsonb,
  needs_assessment jsonb,
  package          jsonb,
  package_step_ids text[] not null default '{}',   -- material ids the package cites
  package_verified boolean not null default false, -- code checked every cited step is approved
  hold_reason      text,
  decision         text check (decision in ('approved','rejected','closed')),
  decision_reason  text,
  decided_by       uuid references auth.users(id),
  decided_at       timestamptz,
  model            text,
  ms               int,
  input_tokens     int,
  output_tokens    int,
  constraint cb_cases_hold_has_reason check (status <> 'held' or hold_reason is not null),
  constraint cb_cases_decision_recorded check (
    decision is null or (decided_by is not null and decided_at is not null
                         and decision_reason is not null and length(trim(decision_reason)) > 0))
);

-- A sign-off is a click by a signed-in reviewer, recorded with who and when.
create or replace function public.cb_cases_decision_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is not null then
    if new.decision is distinct from old.decision then
      if old.decision is not null then
        raise exception 'This case was already decided.';
      end if;
      if old.status <> 'held' then
        raise exception 'Only a held case can be decided.';
      end if;
      new.decided_by := auth.uid();
      new.decided_at := now();
      new.status := case new.decision when 'approved' then 'running'
                                      when 'rejected' then 'rejected'
                                      else 'closed' end;
    end if;
  end if;
  return new;
end;
$$;
create trigger cb_cases_decision_guard before update on public.cb_cases
  for each row execute function public.cb_cases_decision_guard();

-- ---------------------------------------------------------------
-- Feedback themes: aggregated only. No employee column exists (Never #2).
-- ---------------------------------------------------------------
create table public.cb_feedback_themes (
  id             uuid primary key default gen_random_uuid(),
  cycle          text not null,
  role_id        text not null references public.cb_roles(id) on delete restrict,
  response_count int  not null check (response_count >= 0),
  avg_confidence numeric check (avg_confidence between 1 and 5),
  themes         jsonb not null default '[]',
  questions      jsonb not null default '[]',
  synthetic      boolean not null default false,
  created_at     timestamptz not null default now(),
  unique (cycle, role_id)
);

-- ---------------------------------------------------------------
-- Deliveries: must never happen twice, and never with an unapproved step
-- ---------------------------------------------------------------
create table public.cb_deliveries (
  id           uuid primary key default gen_random_uuid(),
  case_id      uuid not null references public.cb_cases(id) on delete restrict,
  role_id      text not null references public.cb_roles(id) on delete restrict,
  cycle        text not null,
  destination  text not null check (destination = 'staff-training-channel'),  -- Never #3
  status       text not null check (status in ('posted','failed','uncertain')),
  delivered_at timestamptz not null default now(),
  unique (role_id, cycle)                                                       -- 1 per role per cycle
);

create or replace function public.cb_deliveries_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.cb_cases%rowtype;
  bad int;
begin
  select * into c from public.cb_cases where id = new.case_id;
  if not c.package_verified then
    raise exception 'Delivery refused: the package was not verified against approved materials.';
  end if;
  select count(*) into bad
    from unnest(c.package_step_ids) s(step_id)
    left join public.cb_materials m on m.id = s.step_id and m.approved and m.active
   where m.id is null;
  if bad > 0 or cardinality(c.package_step_ids) = 0 then
    raise exception 'Delivery refused: the package cites a POS step that is not in the approved materials.';
  end if;
  return new;
end;
$$;
create trigger cb_deliveries_guard before insert on public.cb_deliveries
  for each row execute function public.cb_deliveries_guard();

-- ---------------------------------------------------------------
-- Lessons it learns (from a manager's rejection with a reason)
-- ---------------------------------------------------------------
create table public.cb_lessons (
  id           uuid primary key default gen_random_uuid(),
  lesson       text not null,
  topic        text not null,
  learned_from uuid not null references public.cb_cases(id) on delete restrict,
  outcome      text not null check (outcome in ('rejected','corrected','check_failed')),
  created_at   timestamptz not null default now(),
  active       boolean not null default true,
  expires_at   timestamptz,
  unique (learned_from, outcome)
);

-- ---------------------------------------------------------------
-- Report a problem (blame-free)
-- ---------------------------------------------------------------
create table public.cb_reports (
  id          uuid primary key default gen_random_uuid(),
  target_type text not null check (target_type in ('case','package','concern','recommendation')),
  target_id   uuid,
  note        text not null check (length(trim(note)) > 0),
  reported_by uuid references auth.users(id),
  created_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------
-- Security: RLS on everything, nothing for visitors, explicit grants
-- ---------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['cb_reviewers','cb_settings','cb_roles','cb_materials','cb_training_status',
                           'cb_cases','cb_feedback_themes','cb_deliveries','cb_lessons','cb_reports']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
end $$;

-- Reviewers can read everything the agent did.
grant select on public.cb_reviewers, public.cb_settings, public.cb_roles, public.cb_materials,
                public.cb_training_status, public.cb_cases, public.cb_feedback_themes,
                public.cb_deliveries, public.cb_lessons, public.cb_reports to authenticated;

create policy reviewers_read on public.cb_reviewers       for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_settings        for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_roles           for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_materials       for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_training_status for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_cases           for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_feedback_themes for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_deliveries      for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_lessons         for select to authenticated using (public.cb_is_reviewer());
create policy reviewers_read on public.cb_reports         for select to authenticated using (public.cb_is_reviewer());

-- Switches and limits: reviewers change value + reason only.
grant update (value, reason) on public.cb_settings to authenticated;
create policy reviewers_change on public.cb_settings for update to authenticated
  using (public.cb_is_reviewer()) with check (public.cb_is_reviewer());

-- Knowledge the manager keeps current.
grant insert, update on public.cb_roles, public.cb_materials, public.cb_training_status to authenticated;
create policy reviewers_add    on public.cb_roles           for insert to authenticated with check (public.cb_is_reviewer());
create policy reviewers_change on public.cb_roles           for update to authenticated using (public.cb_is_reviewer()) with check (public.cb_is_reviewer());
create policy reviewers_add    on public.cb_materials       for insert to authenticated with check (public.cb_is_reviewer());
create policy reviewers_change on public.cb_materials       for update to authenticated using (public.cb_is_reviewer()) with check (public.cb_is_reviewer());
create policy reviewers_add    on public.cb_training_status for insert to authenticated with check (public.cb_is_reviewer());
create policy reviewers_change on public.cb_training_status for update to authenticated using (public.cb_is_reviewer()) with check (public.cb_is_reviewer());

-- Sign-off: reviewers set only the decision and its reason on a case.
grant update (decision, decision_reason) on public.cb_cases to authenticated;
create policy reviewers_decide on public.cb_cases for update to authenticated
  using (public.cb_is_reviewer()) with check (public.cb_is_reviewer());

-- Lessons: reviewers can switch one off (or back on), nothing else.
grant update (active) on public.cb_lessons to authenticated;
create policy reviewers_switch on public.cb_lessons for update to authenticated
  using (public.cb_is_reviewer()) with check (public.cb_is_reviewer());

-- Reports: any signed-in user may file one as themselves.
grant insert (target_type, target_id, note) on public.cb_reports to authenticated;
create policy signed_in_report on public.cb_reports for insert to authenticated
  with check (reported_by is null or reported_by = auth.uid());
alter table public.cb_reports alter column reported_by set default auth.uid();
