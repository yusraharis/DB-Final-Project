-- Enable trigram extension for partial text search
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Create GIN index using trigrams on driver_name
CREATE INDEX IF NOT EXISTS idx_drivers_name_trgm 
ON drivers USING gin(driver_name gin_trgm_ops);

-- Verify the index
SELECT indexname, indexdef 
FROM pg_indexes 
WHERE tablename = 'drivers';
