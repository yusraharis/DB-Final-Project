-- Enable trigram extension
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Drop redundant indexes to free memory
DROP INDEX IF EXISTS idx_drivers_name_phone_trgm;
DROP INDEX IF EXISTS idx_drivers_name;
DROP INDEX IF EXISTS idx_drivers_id;
DROP INDEX IF EXISTS idx_shipments_driver_date;
DROP INDEX IF EXISTS idx_shipments_created_at;
DROP INDEX IF EXISTS idx_shipments_status;

-- Keep only essential trigram index
CREATE INDEX IF NOT EXISTS idx_drivers_name_trgm 
ON drivers USING gin(driver_name gin_trgm_ops);

-- Keep essential FK index
CREATE INDEX IF NOT EXISTS idx_shipments_driver_id 
ON shipments(driver_id);

-- Light cleanup (no ANALYZE to avoid memory spike)
VACUUM drivers;
VACUUM shipments;

-- Show remaining indexes
SELECT 
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as index_size
FROM pg_indexes 
WHERE tablename IN ('drivers', 'shipments')
ORDER BY tablename, indexname;