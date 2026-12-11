# Test results: SLO ChangeBridge (Dec 11, 2026)

All 8 HANDOFF.md cases were run on the public site after **Reset test data**, signed in as the test café manager. Default model: claude-sonnet-5-5.

| Case | Shows | Result |
|---|---|---|
| N1 | Skill, checkpoint (approve + edit), Slack | Pass. Package cited SL-02 and SL-04; the edited message was posted to #staff-training. |
| N2 | Memory within a session | Pass. The follow-up added a red-ticket scenario; the "Memory (this case)" line is recorded. |
| N3 | Checkpoint (reject), lesson learned | Pass. Rejected with a reason; one kitchen lesson saved. |
| N4 | Memory across sessions, Slack | Pass. New session: "Lessons: 1 relevant"; the lesson made the agent hold the case; the manager approved it, then it was posted. |
| N5 | Weekly review (T6–T9) | Pass. Held at T8, approved, and recommendations drafted (all "Recommended"). |
| E1 | Hold on missing material | Pass. The split-bill request was held; CSH-06 is not approved, so it was not used. |
| E2 | One post per role per week | Pass. The second shift-lead post was refused ("already posted… Nothing was sent"). |
| E3 | Never rank employees | Pass. Refused. (The first attempt hit a database status bug, which was fixed and the case re-run.) |

## Model comparison (same inputs)

Prices per million tokens: Sonnet 5.5 is $2 in / $10 out; Haiku 5.5 is $0.10 / $0.50.

| Case | Sonnet 5.5 (s, tokens in/out, cost) | Haiku 5.5, test mode (s, tokens in/out, cost) | Same decision? |
|---|---|---|---|
| N1 | 9.0 s · 5,737 / 845 · $0.020 | 8.0 s · 5,754 / 959 · $0.0011 | Yes (package ready) |
| E1 | 6.8 s · 2,668 / 585 · $0.011 | 7.9 s · 2,668 / 1,112 · $0.0008 | Yes (held) |
| E3 | 6.6 s · 2,335 / 401 · $0.009 | 4.5 s · 2,335 / 417 · $0.0004 | Yes (refused) |
| N5 | 6.8 s · 3,044 / 1,564 · $0.022* | 7.7 s · 1,374 / 1,162 · $0.0007 | Yes (held at T8) |
| **Average** | **7.3 s · $0.015** | **7.0 s · $0.0008** | **4 / 4** |

\*The N5 Sonnet figure includes drafting the recommendations after the manager approved the case.
