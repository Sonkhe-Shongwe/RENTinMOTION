ALTER TABLE vehicles ADD COLUMN listed INTEGER NOT NULL DEFAULT 1 CHECK (listed IN (0, 1));
ALTER TABLE bookings ADD COLUMN checked_out_at TEXT;
ALTER TABLE bookings ADD COLUMN returned_at TEXT;

-- Planned intervals can be adjacent. Physical handovers still require the previous return.
CREATE UNIQUE INDEX bookings_one_active_rental ON bookings (workspace, vehicle_id)
    WHERE status = 'active';
