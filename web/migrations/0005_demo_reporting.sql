-- Synthetic operations samples only. The existing demo guest and review workspace are unchanged.
WITH anchor(day) AS (SELECT date('now', '+2 hours')),
samples(id, vehicle_id, start_offset, end_offset, status) AS (
    VALUES ('D-A001', 'C002', -78, -74, 'returned'),
           ('D-A002', 'C008', -66, -61, 'returned'),
           ('D-A003', 'M001', -53, -51, 'returned'),
           ('D-A004', 'C005', -41, -38, 'returned'),
           ('D-A005', 'C008', -28, -23, 'returned'),
           ('D-A006', 'M002', -24, -21, 'returned'),
           ('D-A007', 'C002', -19, -16, 'returned'),
           ('D-A008', 'C005', -14, -10, 'returned'),
           ('D-A009', 'M001', -11, -9, 'returned'),
           ('D-A010', 'C008', -8, -5, 'returned'),
           ('D-A011', 'C004', -7, -2, 'active'),
           ('D-A012', 'M002', -6, -2, 'cancelled'),
           ('D-A013', 'C002', -4, -1, 'returned'),
           ('D-A014', 'M001', -2, 2, 'active'),
           ('D-A015', 'C005', 1, 4, 'reserved'),
           ('D-A016', 'C008', 3, 6, 'reserved'),
           ('D-A017', 'M002', -3, 1, 'reserved')
),
dated AS (
    SELECT samples.*, date(day, start_offset || ' days') AS pickup, date(day, end_offset || ' days') AS due
      FROM samples CROSS JOIN anchor
)
INSERT INTO bookings (id, workspace, owner_id, vehicle_id, pickup, return_due, status, daily_rate_cents, checked_out_at, returned_at)
SELECT dated.id, 'demo', 'demo-other', dated.vehicle_id, pickup, due, status, vehicles.daily_rate_cents,
       CASE WHEN status IN ('active', 'returned') THEN pickup || 'T08:00:00Z' END,
       CASE WHEN status = 'returned' THEN due || 'T08:00:00Z' END
  FROM dated JOIN vehicles ON vehicles.id = dated.vehicle_id
 WHERE NOT EXISTS (
    SELECT 1 FROM bookings existing WHERE existing.workspace = 'demo' AND existing.vehicle_id = dated.vehicle_id
      AND existing.status IN ('reserved', 'active') AND dated.status IN ('reserved', 'active')
      AND existing.pickup < due AND existing.return_due > dated.pickup
 );
