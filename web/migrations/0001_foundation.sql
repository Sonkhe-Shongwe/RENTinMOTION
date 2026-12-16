CREATE TABLE vehicles (
    id TEXT PRIMARY KEY,
    make TEXT NOT NULL,
    model TEXT NOT NULL,
    kind TEXT NOT NULL CHECK (kind IN ('car', 'motorcycle')),
    daily_rate_cents INTEGER NOT NULL CHECK (daily_rate_cents > 0),
    image_key TEXT NOT NULL
) STRICT;

CREATE TABLE accounts (
    id TEXT PRIMARY KEY,
    workspace TEXT NOT NULL CHECK (workspace IN ('review', 'demo')),
    email TEXT UNIQUE,
    display_name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('administrator', 'rental_agent', 'customer')),
    password_hash TEXT,
    UNIQUE (id, workspace),
    CHECK (workspace = 'review' AND email IS NOT NULL
        OR workspace = 'demo' AND email IS NULL AND password_hash IS NULL)
) STRICT;

CREATE TABLE bookings (
    id TEXT PRIMARY KEY,
    workspace TEXT NOT NULL,
    owner_id TEXT NOT NULL,
    vehicle_id TEXT NOT NULL REFERENCES vehicles (id),
    pickup TEXT NOT NULL CHECK (date(pickup) IS pickup),
    return_due TEXT NOT NULL CHECK (date(return_due) IS return_due AND return_due > pickup),
    status TEXT NOT NULL CHECK (status IN ('reserved', 'active', 'returned', 'cancelled')),
    daily_rate_cents INTEGER NOT NULL CHECK (daily_rate_cents > 0),
    FOREIGN KEY (owner_id, workspace) REFERENCES accounts (id, workspace)
) STRICT;

CREATE INDEX bookings_owner ON bookings (workspace, owner_id, pickup);
CREATE INDEX bookings_schedule ON bookings (workspace, vehicle_id, pickup, return_due)
    WHERE status IN ('reserved', 'active');

-- SQLite serializes writers. Guard intervals at the point of mutation, including
-- changes to dates, fleet allocation, state, and reactivation of a booking.
CREATE TRIGGER bookings_no_overlap_insert
BEFORE INSERT ON bookings
WHEN NEW.status IN ('reserved', 'active') AND EXISTS (
    SELECT 1 FROM bookings
    WHERE workspace = NEW.workspace AND vehicle_id = NEW.vehicle_id
      AND status IN ('reserved', 'active')
      AND pickup < NEW.return_due AND return_due > NEW.pickup
)
BEGIN
    SELECT RAISE(ABORT, 'booking_overlap');
END;

CREATE TRIGGER bookings_no_overlap_update
BEFORE UPDATE OF workspace, vehicle_id, pickup, return_due, status ON bookings
WHEN NEW.status IN ('reserved', 'active') AND EXISTS (
    SELECT 1 FROM bookings
    WHERE workspace = NEW.workspace AND vehicle_id = NEW.vehicle_id AND id <> OLD.id
      AND status IN ('reserved', 'active')
      AND pickup < NEW.return_due AND return_due > NEW.pickup
)
BEGIN
    SELECT RAISE(ABORT, 'booking_overlap');
END;

CREATE TABLE sessions (
    token_hash TEXT PRIMARY KEY,
    account_id TEXT NOT NULL,
    workspace TEXT NOT NULL,
    channel TEXT NOT NULL CHECK (channel IN ('browser', 'desktop')),
    expires_at INTEGER NOT NULL,
    FOREIGN KEY (account_id, workspace) REFERENCES accounts (id, workspace)
) STRICT;

CREATE INDEX sessions_expiry ON sessions (expires_at);
CREATE INDEX sessions_account_expiry ON sessions (account_id, expires_at);
