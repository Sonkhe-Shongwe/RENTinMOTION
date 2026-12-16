-- Previous scrypt credentials are incompatible with generated access keys.
-- Preserve account IDs, roles and bookings while requiring fresh sign-in.
ALTER TABLE accounts RENAME COLUMN password_hash TO access_key_hash;
UPDATE accounts SET access_key_hash = NULL WHERE access_key_hash IS NOT NULL;
DELETE FROM sessions WHERE workspace = 'review';
