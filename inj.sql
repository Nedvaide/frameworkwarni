CREATE TABLE IF NOT EXISTS warni_injuries (
  identifier VARCHAR(64) PRIMARY KEY,
  injuries_json LONGTEXT NOT NULL,
  updated_at BIGINT NOT NULL
);
