-- Migration 01: Fixed & Optimized Indexes
-- Target: Ensure indexes are used for all major queries

-- STEP 0: Convert created_at from text to timestamp (safe migration)
ALTER TABLE shipments
ALTER COLUMN created_at TYPE timestamp
USING created_at::timestamp;

-- STEP 1: Drop & recreate index on created_at to match new type
DROP INDEX IF EXISTS idx_shipments_created_at;

CREATE INDEX idx_shipments_created_at 
ON shipments(created_at);

-- Composite index for filtering by date + status
CREATE INDEX IF NOT EXISTS idx_shipments_created_at_status
ON shipments(created_at, status);

-- Index for status filtering
CREATE INDEX IF NOT EXISTS idx_shipments_status 
ON shipments(status);

-- Index for UUID lookups (foreign key references)
CREATE INDEX IF NOT EXISTS idx_shipments_tracking_uuid 
ON shipments(tracking_uuid);

-- Index for driver_id joins
CREATE INDEX IF NOT EXISTS idx_shipments_driver_id
ON shipments(driver_id);

-- STEP 2: Optimize drivers table for name search
-- Enable pg_trgm extension for fast ILIKE searches
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- GIN index on driver_name for fast pattern matching
CREATE INDEX IF NOT EXISTS idx_drivers_name
ON drivers USING gin (driver_name gin_trgm_ops);

-- STEP 3: Optimize finance_invoices table
-- Convert invoice_data to JSONB if not already
ALTER TABLE finance_invoices
ALTER COLUMN invoice_data TYPE jsonb
USING invoice_data::jsonb;

-- GIN index for fast filtering on amount_cents
CREATE INDEX IF NOT EXISTS idx_finance_amount
ON finance_invoices
USING gin ((invoice_data->>'amount_cents'));

-- STEP 4: Optimize truck_telemetry table
CREATE INDEX IF NOT EXISTS idx_telemetry_plate_timestamp
ON truck_telemetry(truck_license_plate, timestamp DESC);

-- STEP 5: Refresh statistics
ANALYZE shipments;
ANALYZE drivers;
ANALYZE finance_invoices;
ANALYZE truck_telemetry;

-- STEP 6: Verify indexes were created
SELECT tablename, indexname 
FROM pg_indexes 
WHERE tablename IN ('shipments','drivers','finance_invoices','truck_telemetry')
ORDER BY tablename, indexname;

-- STEP 7: Disable sequential scan temporarily for testing
SET enable_seqscan = OFF;

-- STEP 8: Test query on shipments to ensure index is used
EXPLAIN ANALYZE
SELECT id, tracking_uuid, created_at
FROM shipments
WHERE created_at >= '2026-01-01 00:00:00'
  AND created_at < '2026-01-10 00:00:00';

-- STEP 9: Materialized view for analytics dashboard
CREATE MATERIALIZED VIEW IF NOT EXISTS daily_analytics AS
SELECT
    COUNT(*) FILTER (WHERE s.status='delivered') AS delivered,
    COUNT(*) FILTER (WHERE s.status='in_transit') AS in_transit,
    COUNT(*) FILTER (WHERE s.status='new') AS new,
    COUNT(*) AS total_shipments,
    AVG(t.speed) AS avg_speed,
    MAX(t.speed) AS max_speed,
    AVG(t.fuel_level) AS avg_fuel_level,
    SUM((f.invoice_data->>'amount_cents')::int) AS revenue,
    COUNT(*) FILTER ((f.invoice_data->>'amount_cents')::int > 50000) AS high_value_invoices,
    NOW() AS last_updated
FROM shipments s
LEFT JOIN truck_telemetry t ON s.truck_id = t.truck_id
LEFT JOIN finance_invoices f ON s.tracking_uuid = f.shipment_uuid;
