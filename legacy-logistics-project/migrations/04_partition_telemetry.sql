-- Create new partitioned table
CREATE TABLE IF NOT EXISTS truck_telemetry_new (
    id SERIAL,
    truck_license_plate VARCHAR(50),
    latitude DECIMAL(10, 7),
    longitude DECIMAL(10, 7),
    elevation INTEGER,
    speed INTEGER,
    engine_temp DECIMAL(10, 2),
    fuel_level DECIMAL(10, 2),
    timestamp TIMESTAMP,
    PRIMARY KEY (id, timestamp)
) PARTITION BY RANGE (timestamp);

-- Create partitions for 2026 (adjust based on your data)
CREATE TABLE IF NOT EXISTS truck_telemetry_2026_01 
PARTITION OF truck_telemetry_new
FOR VALUES FROM ('2026-01-01') TO ('2026-01-05');

CREATE TABLE IF NOT EXISTS truck_telemetry_2026_02 
PARTITION OF truck_telemetry_new
FOR VALUES FROM ('2026-01-06') TO ('2026-01-10');

CREATE TABLE IF NOT EXISTS truck_telemetry_2026_03 
PARTITION OF truck_telemetry_new
FOR VALUES FROM ('2026-01-11') TO ('2026-01-15');

CREATE TABLE IF NOT EXISTS truck_telemetry_2026_04 
PARTITION OF truck_telemetry_new
FOR VALUES FROM ('2026-01-16') TO ('2026-01-20');

CREATE TABLE IF NOT EXISTS truck_telemetry_2026_05 
PARTITION OF truck_telemetry_new
FOR VALUES FROM ('2026-01-21') TO ('2026-01-25');

CREATE TABLE IF NOT EXISTS truck_telemetry_2026_06
PARTITION OF truck_telemetry_new
FOR VALUES FROM ('2026-01-26') TO ('2026-01-31');

-- Add more partitions as needed for your data range

-- Copy data from old table
INSERT INTO truck_telemetry_new 
SELECT * FROM truck_telemetry;

-- Drop old table and rename new one
DROP TABLE truck_telemetry;
ALTER TABLE truck_telemetry_new RENAME TO truck_telemetry;

-- Create index on truck_license_plate
CREATE INDEX IF NOT EXISTS idx_telemetry_truck_plate 
ON truck_telemetry(truck_license_plate, timestamp DESC);
