-- Use fictional names in the account views and public booking register.
-- Existing account IDs, roles, booking ownership and review credentials are retained.
UPDATE accounts SET display_name = 'Naledi Dlamini'
WHERE workspace = 'demo' AND id = 'demo-agent';

UPDATE accounts SET display_name = 'Ari Mokoena'
WHERE workspace = 'demo' AND id = 'demo-guest';

UPDATE accounts SET display_name = 'Leo Maseko'
WHERE workspace = 'demo' AND id = 'demo-other';

UPDATE accounts SET display_name = 'Nomsa Jacobs'
WHERE workspace = 'review' AND id = 'review-admin';

UPDATE accounts SET display_name = 'Sipho Naidoo'
WHERE workspace = 'review' AND id = 'review-agent';
