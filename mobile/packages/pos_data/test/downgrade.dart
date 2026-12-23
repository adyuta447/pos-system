// Dipakai tes migrasi: kembalikan DB terbaru ke bentuk v14, sebelum diturunkan lebih jauh.

void dropToV14(dynamic raw) {
  raw.execute('DROP TABLE price_event_items');
  raw.execute('DROP TABLE price_events');
  raw.execute('ALTER TABLE transaction_items DROP COLUMN normal_price');
  raw.execute('ALTER TABLE store_settings DROP COLUMN show_savings');
  raw.execute('ALTER TABLE store_settings DROP COLUMN work_days_per_week');
  raw.execute('ALTER TABLE store_settings DROP COLUMN closed_dates');
  raw.execute('ALTER TABLE consumables DROP COLUMN included_in_rent');
  raw.execute('ALTER TABLE consumables DROP COLUMN monthly_quota');
  raw.execute('ALTER TABLE transactions DROP COLUMN discount');
  raw.execute('PRAGMA user_version = 14');
}
