ALTER TABLE ld_accounts
  ADD COLUMN IF NOT EXISTS nickname text
    CHECK (char_length(nickname) BETWEEN 1 AND 12 AND btrim(nickname) <> ''),
  ADD COLUMN IF NOT EXISTS energy smallint NOT NULL DEFAULT 10
    CHECK (energy BETWEEN 0 AND 10),
  ADD COLUMN IF NOT EXISTS energy_updated_at timestamptz;

CREATE TABLE IF NOT EXISTS ld_game_records (
  account_id bigint PRIMARY KEY REFERENCES ld_accounts(id) ON DELETE CASCADE,
  best_wave integer NOT NULL CHECK (best_wave BETWEEN 1 AND 50),
  best_seconds integer NOT NULL CHECK (best_seconds BETWEEN 0 AND 86400)
);

CREATE INDEX IF NOT EXISTS ld_game_records_rank_idx
  ON ld_game_records (best_wave DESC, best_seconds DESC, account_id);
