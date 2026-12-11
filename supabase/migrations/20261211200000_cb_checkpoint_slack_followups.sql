-- Piece 5: human checkpoint before any post, real Slack delivery, follow-ups on a case (memory within a session).

-- Follow-ups asked on the same case, oldest first: [{at, text}]. The agent re-reads them with the case.
alter table public.cb_cases add column followups jsonb not null default '[]';

-- Who approved the post, and whether the café manager edited the message before it went out.
alter table public.cb_deliveries add column approved_by uuid references auth.users(id);
alter table public.cb_deliveries add column edited boolean not null default false;

-- Checkpoint: nothing reaches staff until the café manager approves it (the switch stays available).
update public.cb_settings
   set value = 'false', reason = 'Every post waits for the café manager to approve, edit or reject it (human checkpoint before anything reaches staff).'
 where key = 'auto_post_training';
