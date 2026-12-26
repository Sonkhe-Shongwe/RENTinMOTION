ALTER TABLE accounts ADD COLUMN enabled INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1));
ALTER TABLE sessions ADD COLUMN session_id TEXT;
UPDATE sessions SET session_id = lower(hex(randomblob(16)));
CREATE UNIQUE INDEX sessions_public_identifier ON sessions (session_id);

-- Preserve a recovery path even if two administrators edit at the same time.
CREATE TRIGGER accounts_keep_active_administrator
BEFORE UPDATE OF enabled, role, access_key_hash ON accounts
WHEN OLD.workspace = 'review' AND OLD.role = 'administrator'
  AND OLD.enabled = 1 AND OLD.access_key_hash IS NOT NULL
  AND (NEW.enabled = 0 OR NEW.role <> 'administrator' OR NEW.access_key_hash IS NULL)
  AND NOT EXISTS (
    SELECT 1 FROM accounts WHERE workspace = 'review' AND role = 'administrator'
      AND enabled = 1 AND access_key_hash IS NOT NULL AND id <> OLD.id
  )
BEGIN
  SELECT RAISE(ABORT, 'last_administrator');
END;

CREATE TRIGGER accounts_invalidate_sessions
AFTER UPDATE OF enabled, role, access_key_hash ON accounts
WHEN OLD.enabled IS NOT NEW.enabled OR OLD.role IS NOT NEW.role
  OR OLD.access_key_hash IS NOT NEW.access_key_hash
BEGIN
  DELETE FROM sessions WHERE account_id = OLD.id AND workspace = OLD.workspace;
END;
