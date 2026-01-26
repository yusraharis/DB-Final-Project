-- Create drivers table
CREATE TABLE IF NOT EXISTS drivers (
    driver_id SERIAL PRIMARY KEY,
    driver_name VARCHAR(255) NOT NULL,
    driver_phone VARCHAR(50),
    UNIQUE(driver_name, driver_phone)
);

-- Extract unique drivers from shipments
INSERT INTO drivers (driver_name, driver_phone)
SELECT DISTINCT 
    SPLIT_PART(driver_details, ',', 1) as driver_name,
    SPLIT_PART(driver_details, ',', 2) as driver_phone
FROM shipments
ON CONFLICT (driver_name, driver_phone) DO NOTHING;

-- Add driver_id column to shipments
ALTER TABLE shipments ADD COLUMN IF NOT EXISTS driver_id INTEGER;

-- Link existing shipments to drivers
UPDATE shipments s
SET driver_id = d.driver_id
FROM drivers d
WHERE SPLIT_PART(s.driver_details, ',', 1) = d.driver_name
  AND SPLIT_PART(s.driver_details, ',', 2) = d.driver_phone;

-- Add foreign key constraint
ALTER TABLE shipments 
ADD CONSTRAINT fk_shipments_driver 
FOREIGN KEY (driver_id) REFERENCES drivers(driver_id);

-- Create index on driver_id for fast joins
CREATE INDEX IF NOT EXISTS idx_shipments_driver_id 
ON shipments(driver_id);

-- Create index on driver_name for searches
CREATE INDEX IF NOT EXISTS idx_drivers_name 
ON drivers(driver_name);
