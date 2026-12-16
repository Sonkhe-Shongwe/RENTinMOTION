-- Catalogue IDs, model names and rates come from portfolio/vehicles.txt.
INSERT INTO vehicles (id, make, model, kind, daily_rate_cents, image_key) VALUES
    ('C002', 'Ford', 'Ranger', 'car', 70000, 'ford_ranger'),
    ('C004', 'Suzuki', 'Swift', 'car', 35000, 'suzuki_swift'),
    ('C005', 'Kia', 'Picanto', 'car', 31000, 'kia_picanto'),
    ('C008', 'Toyota', 'Corolla Cross', 'car', 65000, 'toyota_corolla_cross'),
    ('M001', 'Honda', 'CB500F', 'motorcycle', 28000, 'honda_cb500f'),
    ('M002', 'Yamaha', 'MT-07', 'motorcycle', 30000, 'yamaha_mt07');

-- Review accounts are disabled until provisioned with generated credentials.
INSERT INTO accounts (id, workspace, email, display_name, role) VALUES
    ('review-admin', 'review', 'admin@rentinmotion.invalid', 'Review administrator', 'administrator'),
    ('review-agent', 'review', 'agent@rentinmotion.invalid', 'Review rental agent', 'rental_agent'),
    ('review-ari', 'review', 'ari@rentinmotion.invalid', 'Ari', 'customer'),
    ('review-leo', 'review', 'leo@rentinmotion.invalid', 'Leo', 'customer'),
    ('demo-agent', 'demo', NULL, 'Demo rental agent', 'rental_agent'),
    ('demo-guest', 'demo', NULL, 'Demo customer', 'customer'),
    ('demo-other', 'demo', NULL, 'Sample customer', 'customer');

INSERT INTO bookings (id, workspace, owner_id, vehicle_id, pickup, return_due, status, daily_rate_cents) VALUES
    ('R-1001', 'review', 'review-ari', 'C002', '2027-01-10', '2027-01-14', 'reserved', 70000),
    ('R-1002', 'review', 'review-leo', 'C008', '2027-01-12', '2027-01-16', 'reserved', 65000),
    ('D-1001', 'demo', 'demo-guest', 'C002', '2027-01-10', '2027-01-14', 'reserved', 70000),
    ('D-1002', 'demo', 'demo-other', 'M002', '2027-01-12', '2027-01-16', 'reserved', 30000);
