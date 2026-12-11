-- SYNTHETIC data fix: the cashier role had 7 feedback responses but only 5 staff.
update public.cb_training_status
   set staff_count = 9, trained_count = 4, confident_pct = 40
 where role_id = 'cashier' and cycle = '2026-W50' and synthetic;
