CREATE TABLE IF NOT EXISTS ld_player_profiles (
  account_id bigint PRIMARY KEY REFERENCES ld_accounts(id) ON DELETE CASCADE,
  nickname text CHECK (char_length(nickname) BETWEEN 1 AND 12 AND btrim(nickname) <> ''),
  best_wave integer NOT NULL DEFAULT 0 CHECK (best_wave BETWEEN 0 AND 50),
  best_seconds integer NOT NULL DEFAULT 0 CHECK (best_seconds BETWEEN 0 AND 86400),
  CHECK (best_wave > 0 OR best_seconds = 0)
);

CREATE INDEX IF NOT EXISTS ld_player_profiles_rank_idx
  ON ld_player_profiles (best_wave DESC, best_seconds DESC, account_id)
  WHERE best_wave > 0;
