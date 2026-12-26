ALTER TABLE accounts ADD COLUMN password_verifier TEXT;
ALTER TABLE accounts ADD COLUMN credential_version INTEGER NOT NULL DEFAULT 0;
ALTER TABLE accounts ADD COLUMN recovery_hash TEXT;
ALTER TABLE accounts ADD COLUMN recovery_expires INTEGER;
CREATE UNIQUE INDEX accounts_recovery_hash ON accounts (recovery_hash);

DROP TRIGGER accounts_keep_active_administrator;
CREATE TRIGGER accounts_keep_active_administrator
BEFORE UPDATE OF enabled, role, access_key_hash, password_verifier ON accounts
WHEN OLD.workspace = 'review' AND OLD.role = 'administrator' AND OLD.enabled = 1
  AND (OLD.access_key_hash IS NOT NULL OR OLD.password_verifier IS NOT NULL)
  AND (NEW.enabled = 0 OR NEW.role <> 'administrator'
    OR (NEW.access_key_hash IS NULL AND NEW.password_verifier IS NULL))
  AND NOT EXISTS (
    SELECT 1 FROM accounts WHERE workspace = 'review' AND role = 'administrator' AND enabled = 1
      AND (access_key_hash IS NOT NULL OR password_verifier IS NOT NULL) AND id <> OLD.id
  )
BEGIN
    SELECT RAISE(ABORT, 'last_administrator');
END;

CREATE TRIGGER accounts_invalidate_password_sessions
AFTER UPDATE OF credential_version ON accounts
WHEN OLD.credential_version IS NOT NEW.credential_version
BEGIN
    DELETE FROM sessions WHERE account_id = OLD.id AND workspace = OLD.workspace;
END;

CREATE TRIGGER accounts_invalidate_password_recovery
AFTER UPDATE OF role, enabled, access_key_hash ON accounts
WHEN OLD.role IS NOT NEW.role OR OLD.enabled IS NOT NEW.enabled OR OLD.access_key_hash IS NOT NEW.access_key_hash
BEGIN
    UPDATE accounts SET recovery_hash = NULL, recovery_expires = NULL
      WHERE id = NEW.id AND (recovery_hash IS NOT NULL OR recovery_expires IS NOT NULL);
END;
