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
| 2 | `agent` Edge Function: T1 → T2 → T3 hold / T4 package, test mode | Built and verified 2026-12-11 (v4) |
| 3 | Manager website: sign-in, held cases, decisions, switches, lessons, reports | Built and verified 2026-12-11 |
| 4 | T5–T9: delivery, feedback themes, concerns, recommendations | Built and verified 2026-12-11 |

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

## Group 2 (2026-12-11)
- Model decision: Claude Sonnet 5.5 (`claude-sonnet-5-5`) runs the agent; test mode may also use `claude-haiku-5-5` and `claude-opus-5-5`.
- Function `agent` deployed with JWT verification off; source in `supabase/functions/agent/index.ts`.
- Reads: `role`, `request` (optional `trigger`, `cycle`). Test mode: `dry_run: true` (+ optional `model`). Real runs need a signed-in reviewer (`x-user-token` header).
- Statuses: `package_ready`, `held`, `refused`, `paused`. Answers include `reasons`, `ms`, `usage`, `looked_at`.
- Spending limits: 50 real runs per day; 120 test runs per hour per running copy.
- Fixes during verification: AI key replaced and account funded (Anthropic had rejected the old key, then reported no credit); synthetic cashier counts corrected (7 responses vs 5 staff → 9 staff, 4 trained); only gaps in what the request asks for can hold a case, other gaps become non-blocking notes; routine POS steps that serve a customer no longer count as "customer-facing statements".
- Verification (test mode, Sonnet 5.5, run by Warren from Terminal, 2026-12-11):
  - Normal — cashier online-order handoff → `package_ready`, cites CSH-04 and CSH-02 (all approved), 9.5 s, 4,700 in / 925 out tokens; misspelled-name feedback question shown as a non-blocking note.
  - Must-escalate — cashier split-bill training → `held` (T3): no approved material covers split payments; unapproved draft CSH-06 not used. 7.8 s, 2,667 in / 518 out tokens.

## Group 3 (2026-12-11)
- Website: `our_team_agent/index.html`, live at https://warren-creates.github.io/BUS4498_Team_Build/our_team_agent/ (GitHub Pages, main / root).
- Sign-in: Supabase Auth; reviewer account `manager.test@example.com` (test only) added to `cb_reviewers` as manager. Password is not recorded here.
- `agent` v5 adds `action: "decide"` (signed-in reviewer only): records decision, reason, who and when. Reject → one lesson in `cb_lessons` (unique per case + outcome). Approve → T4 re-drafted with the manager's note; the code still refuses any unapproved step.
- Switches, lessons on/off and Report a problem use the signed-in user's row-level security directly.
- Verified by Warren in the browser, 2026-12-11: real run (cashier split bill) → held; rejected with reason → case `rejected` with decided_by/decided_at/reason stored; lesson "When a cashier training request covers split-bill or split-card payments, … hold the case for the café manager …" saved and shown Active.

## Group 4 (2026-12-11)
- Migration `cb_piece4_delivery_review`: `cb_cases.kind` (training / feedback_review) and `concerns`; new statuses `delivered`, `recommendations_ready`; `cb_deliveries.message` + `simulated`; new `cb_recommendations` table whose status can only be `recommended`, `accepted_by_manager` or `declined` (Never #4 as a CHECK; verified in a rolled-back test that `done`/`completed` are refused).
- `agent` v6: T5 auto-post when the Auto-post switch is on (Slack not connected → simulated post, exact message recorded); `action: "deliver"` for manual posting; weekly feedback review (`task: "feedback_review"`) runs T6 (min responses from settings) → T7 concerns (AI) → T8 hold for thin/sensitive/staffing-or-policy concerns, or T9 recommendations (AI); approving a held review drafts recommendations within the manager's note. Lesson topics de-duplicated.
- Website: "What should the agent do?" selector; deliveries shown with the posted message; concerns and recommendations with Accept/Decline.
- Verified by Warren in the browser, 2026-12-11 (Sonnet 5.5):
  - A. Cashier online-order training → `delivered` (CSH-04, CSH-02; simulated post recorded once), 12.5 s.
  - B. Cashier weekly review (7 responses) → `held` (T8: one thin-evidence concern, one staffing concern) → approved with a scoped note → `recommendations_ready`, 3 recommendations (practice session; modifier practice round; keep misspelled-name item on hold for the vendor), none touching staffing.
  - C. Kitchen weekly review (3 responses) → `held` at T6 (below the 5-response limit), 2.5 s, no AI call.

## Setup the team still owes
- Anthropic API key in Supabase → Edge Functions → Secrets: shared with Event Radar; confirm it is present.
- Confirm "Allow new users to sign up" is off in Supabase Auth.
- Optional later: connect real Slack (training channel), Google Sheets and Google Forms; add a weekly schedule (Supabase Cron) for the review.
- Step 6: write the test plan in the Kit (8 cases, two models), download test-plan-and-handoff.zip.
