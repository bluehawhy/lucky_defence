CREATE TABLE IF NOT EXISTS ld_accounts (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  email text UNIQUE NOT NULL,
  verified_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS ld_sessions (
  device_hash bytea PRIMARY KEY,
  email text NOT NULL,
  account_id bigint REFERENCES ld_accounts(id) ON DELETE CASCADE,
  link_hash bytea UNIQUE,
  code_hash bytea,
  attempts smallint NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT now() + interval '15 minutes',
  CHECK ((account_id IS NULL AND link_hash IS NOT NULL AND code_hash IS NOT NULL)
      OR (account_id IS NOT NULL AND link_hash IS NULL AND code_hash IS NULL))
);
CREATE INDEX IF NOT EXISTS ld_sessions_expiry ON ld_sessions(expires_at);

CREATE TABLE IF NOT EXISTS ld_mail_limits (
  bucket bytea PRIMARY KEY,
  started_at timestamptz NOT NULL DEFAULT now(),
  last_sent timestamptz NOT NULL DEFAULT now(),
  sent integer NOT NULL DEFAULT 1
);
