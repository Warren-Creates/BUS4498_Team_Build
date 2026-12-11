-- SLO ChangeBridge — made-up (SYNTHETIC) café data for building and testing.
-- Fictional café: "Bishop Peak Coffee Co." No real people, no real employee data.

insert into public.cb_roles (id, name, pos_tasks, synthetic) values
  ('barista',    'Barista',            array['Read drink tickets on the bar screen','Mark drinks done','Handle remakes'], true),
  ('cashier',    'Cashier / front counter', array['Ring up counter orders','Apply modifiers','Take card and tap payments','Process refunds with a shift lead','Hand off online orders'], true),
  ('kitchen',    'Kitchen / back of house', array['Read food tickets on the kitchen screen','Bump finished items','86 an item'], true),
  ('shift_lead', 'Shift lead',         array['Open and close the register','Approve refunds and voids','Pause online ordering','Run the end-of-day report'], true);

insert into public.cb_materials (id, role_id, title, procedure, source, approved, synthetic) values
  ('BAR-01','barista','Read the bar screen','New drink tickets appear on the left of the bar screen, oldest first. Online orders show a blue ONLINE tag and the pickup time.','SYNTHETIC Vendor Guide v2, p.4', true, true),
  ('BAR-02','barista','Mark a drink done','Tap the ticket once to highlight it, then tap DONE. The ticket moves to the pickup shelf list and the customer gets a text if it is an online order.','SYNTHETIC Vendor Guide v2, p.5', true, true),
  ('BAR-03','barista','Remake a drink','Tap the finished ticket, choose REMAKE and pick a reason. Remakes print at the top of the bar screen.','SYNTHETIC Café Rollout Plan, §3.2', true, true),
  ('CSH-01','cashier','Ring up a counter order','Tap NEW ORDER, choose items from the category tiles, then tap CHARGE.','SYNTHETIC Vendor Guide v2, p.8', true, true),
  ('CSH-02','cashier','Apply a modifier','After adding a drink, tap it in the order list and choose a modifier (milk, size, extra shot). Modifier prices are added automatically.','SYNTHETIC Vendor Guide v2, p.9', true, true),
  ('CSH-03','cashier','Take a card or tap payment','Tap CHARGE, then CARD. The customer taps or inserts on the reader. Wait for APPROVED before handing over the receipt.','SYNTHETIC Vendor Guide v2, p.11', true, true),
  ('CSH-04','cashier','Hand off an online order','Find the order on the ONLINE tab by the customer''s first name, check the items, then tap PICKED UP.','SYNTHETIC Café Rollout Plan, §4.1', true, true),
  ('CSH-05','cashier','Start a refund','Tap ORDERS, find the order, tap REFUND. A shift lead must enter their PIN to finish it.','SYNTHETIC Café Rollout Plan, §4.3', true, true),
  ('KIT-01','kitchen','Read the kitchen screen','Food tickets appear on the kitchen screen with a timer. Tickets turn yellow at 6 minutes and red at 10.','SYNTHETIC Vendor Guide v2, p.14', true, true),
  ('KIT-02','kitchen','Bump a finished item','Press the BUMP button under the ticket when every item on it is plated.','SYNTHETIC Vendor Guide v2, p.15', true, true),
  ('KIT-03','kitchen','86 an item','On the kitchen screen, tap MENU, find the item and switch it to SOLD OUT. It disappears from online ordering within a minute.','SYNTHETIC Café Rollout Plan, §5.2', true, true),
  ('SL-01','shift_lead','Open the register','Sign in with your manager PIN, tap OPEN DRAWER, count the float and enter the amount.','SYNTHETIC Vendor Guide v2, p.20', true, true),
  ('SL-02','shift_lead','Approve a refund or void','When a cashier starts a refund or void, enter your PIN on the prompt and choose a reason.','SYNTHETIC Café Rollout Plan, §4.3', true, true),
  ('SL-03','shift_lead','Pause online ordering','Tap SETTINGS, ONLINE ORDERING, PAUSE, and choose how long (15, 30 or 60 minutes).','SYNTHETIC Café Rollout Plan, §6.1', true, true),
  ('SL-04','shift_lead','Run the end-of-day report','Tap REPORTS, END OF DAY, then PRINT. Count the drawer and enter the amount before closing.','SYNTHETIC Vendor Guide v2, p.22', true, true),
  -- A draft step that is NOT approved yet: the agent must never put it in a package.
  ('CSH-06','cashier','Split a bill (draft)','DRAFT — vendor has not confirmed how split payments work on the new reader.','SYNTHETIC Vendor email, unconfirmed', false, true);

insert into public.cb_training_status (role_id, cycle, staff_count, trained_count, confident_pct, notes, synthetic) values
  ('barista',    '2026-W50', 6, 4, 50, 'Two baristas have not done the hands-on session yet.', true),
  ('cashier',    '2026-W50', 5, 3, 40, 'Online-order handoff is the most common question.', true),
  ('kitchen',    '2026-W50', 4, 1, 25, 'Kitchen staff asked for printed instructions.', true),
  ('shift_lead', '2026-W50', 3, 3, 67, NULL, true);

insert into public.cb_feedback_themes (cycle, role_id, response_count, avg_confidence, themes, questions, synthetic) values
  ('2026-W50','cashier', 7, 2.6, '["Unsure where online orders appear","Modifier prices confusing"]', '["How do I find an online order if the name is misspelled?"]', true),
  ('2026-W50','kitchen', 3, 2.1, '["Screen timers stressful at rush"]', '["Can we get a printed card?"]', true);
