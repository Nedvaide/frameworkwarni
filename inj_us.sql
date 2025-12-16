ALTER TABLE users
  ADD COLUMN injuries_json LONGTEXT NULL,
  ADD COLUMN injuries_last_update BIGINT DEFAULT 0;
