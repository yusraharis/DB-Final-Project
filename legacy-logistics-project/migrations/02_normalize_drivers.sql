-- Create drivers table
CREATE TABLE IF NOT EXISTS drivers (
    driver_id SERIAL PRIMARY KEY,
    driver_name VARCHAR(255) NOT NULL,
    driver_phone VARCHAR(50),
    UNIQUE(driver_name, driver_phone)
);

-- Create indexes BEFORE bulk operations for better performance
CREATE INDEX IF NOT EXISTS idx_drivers_name ON drivers(driver_name);

-- Extract unique drivers using a CTE to avoid repeated SPLIT_PART calls
WITH parsed_drivers AS (
    SELECT DISTINCT 
        SPLIT_PART(driver_details, ',', 1) as driver_name,
        SPLIT_PART(driver_details, ',', 2) as driver_phone
    FROM shipments
    WHERE driver_details IS NOT NULL 
      AND driver_details != ''
)
INSERT INTO drivers (driver_name, driver_phone)
SELECT driver_name, driver_phone 
FROM parsed_drivers
WHERE driver_name IS NOT NULL AND driver_name != ''
ON CONFLICT (driver_name, driver_phone) DO NOTHING;

-- Add driver_id column
ALTER TABLE shipments ADD COLUMN IF NOT EXISTS driver_id INTEGER;

-- Create temporary table to avoid repeated SPLIT_PART in UPDATE
CREATE TEMP TABLE temp_driver_mapping AS
SELECT 
    s.shipment_id,  -- Assuming you have a PK column
    d.driver_id
FROM shipments s
INNER JOIN drivers d ON 
    SPLIT_PART(s.driver_details, ',', 1) = d.driver_name
    AND SPLIT_PART(s.driver_details, ',', 2) = d.driver_phone
WHERE s.driver_id IS NULL;

-- Create index on temp table for faster UPDATE
CREATE INDEX idx_temp_mapping ON temp_driver_mapping(shipment_id);

-- Update in smaller batches to reduce memory pressure
UPDATE shipments s
SET driver_id = t.driver_id
FROM temp_driver_mapping t
WHERE s.shipment_id = t.shipment_id;

-- Clean up
DROP TABLE temp_driver_mapping;

-- Add foreign key constraint
ALTER TABLE shipments 
ADD CONSTRAINT fk_shipments_driver 
FOREIGN KEY (driver_id) REFERENCES drivers(driver_id);

-- Create index on driver_id
CREATE INDEX IF NOT EXISTS idx_shipments_driver_id ON shipments(driver_id);