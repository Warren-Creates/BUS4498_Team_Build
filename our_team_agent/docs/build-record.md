# SLO ChangeBridge — build record

Kept by the build-agent-from-specs skill so either teammate (or their AI assistant) can resume. No secret values ever go here.

## Baseline
- Repository: https://github.com/Warren-Creates/BUS4498_Team_Build, branch `main`, read at commit `267c6db`; build skill added in `a620401`.
- Plans read: `runtime/hosting-plan.md`, `memory-plan.md`, `permissions-plan.md` (+ the three rules files). `test-plan.md`: not written yet (written once the agent runs).
- Specifications: README, `agent/workflow-of-tasks.md`, task specs T1–T9.
- Confirmed by Warren Notrica on 2026-12-11: plans and specifications as written, with these decisions:
  1. All tables use a `cb_` prefix; the Event Radar tables and functions in the same Supabase project (`events`, `clubs`, `lessons`, `channel_cursor`, `submit-event`, `read-channel`) are left untouched.
  2. Memory plan row 3 ("every case and its status") is built as a *what happened* case log (`cb_cases`), with a separate lessons table (`cb_lessons`) for lessons learned from the manager's rejections.
  3. Build first on made-up (SYNTHETIC) café data; Google Sheets, Google Forms and Slack stay "not connected" until the team chooses to wire them up.
- Task-skill offer (Stage 1A): recommended T4; not created (deferred).

## Plans versus specifications (plans followed)
- T5 delivery: auto-post is on unless the manager switches it off; only staffing/policy/customer items wait for approval.
- T6/T7: themes reported only at ≥ 5 responses per role (a setting).
- T1/T6 connections: Google sign-in (OAuth) for Sheets/Forms, Slack API key in Supabase Secrets (specs said MCP).
- Open items noted: memory row 2 expiry "(not sure)"; hosting plan teammate line garbled; `permission-rules.md` last line mentions `submit-event` (template leftover).

## Delivery target
GitHub Pages (website) + Supabase project `umrjoowkgipcaxzmumub` (backend).

## Feature groups
| # | Group | Status |
|---|---|---|
| 1 | Foundation: tables, switches, synthetic data, fixed rules file | Built and verified 2026-12-11 |
| 2 | `agent` Edge Function: T1 → T2 → T3 hold / T4 package, test mode | Planned |
| 3 | Manager website: sign-in, held cases, decisions, switches, lessons, reports | Planned |
| 4 | T5–T9: delivery, feedback themes, concerns, recommendations | Planned |

## Group 1 evidence (2026-12-11)
Migrations applied: `cb_foundation`, `cb_synthetic_seed`, `cb_lock_trigger_functions` (same SQL in `supabase/migrations/`).
Checks run inside a rolled-back transaction, all passed:
1. Delivery of an unverified package refused.
2. Delivery of a package citing the unapproved draft step `CSH-06` refused (the "never twice" item in the memory plan).
3. A valid delivery accepted; a second delivery for the same role and cycle refused (unique rule).
4. Posting anywhere except `staff-training-channel` refused (Never #3).
5. A held case without a reason refused.
6. A visitor (no sign-in) cannot read cases.
Security advisor: new `cb_` objects clean after locking trigger functions; remaining warnings belong to pre-existing project objects.

## Setup the team still owes
- Anthropic API key in Supabase → Edge Functions → Secrets (needed for group 2).
- Café manager test account in Supabase Auth (needed for group 3).
- GitHub Pages turned on for `main` / root (needed for group 3).
