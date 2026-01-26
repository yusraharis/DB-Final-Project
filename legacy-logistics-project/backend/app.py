# backend/app.py - FULLY OPTIMIZED VERSION
from fastapi import FastAPI, Request
import time
import psycopg2
import os
import json
from seed import seed_everything

app = FastAPI()

DB_URL = os.getenv("DATABASE_URL")

# --- STARTUP SEEDING ---
@app.on_event("startup")
def startup_event():
    if os.environ.get("RUN_MAIN") == "true":
        seed_everything()

# --- PERFORMANCE LOGGER MIDDLEWARE ---
@app.middleware("http")
async def add_process_time_header(request: Request, call_next):
    start_time = time.time()
    response = await call_next(request)
    response.headers["X-Process-Time"] = str(time.time() - start_time)
    return response

# --- DB CONNECTION UTILITY ---
def get_db_connection():
    return psycopg2.connect(DB_URL)

# --- ROOT ---
@app.get("/")
def read_root():
    return {"message": "System Online. Performance: OPTIMIZED ✓"}

# --- ENDPOINT 1: Shipments by Date ---
@app.get("/shipments/by-date")
def get_by_date(date: str):
    """
    Fetch shipments within a month using timestamp range.
    Leverages B-Tree index on created_at.
    """
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT *
                FROM shipments
                WHERE created_at >= %s::timestamp
                  AND created_at < (%s::timestamp + INTERVAL '1 month')
            """, (date + '-01', date + '-01'))
            rows = cur.fetchall()
    return {"count": len(rows), "data": rows}

# --- ENDPOINT 2: Driver Search ---
@app.get("/shipments/driver/{name}")
def get_by_driver(name: str):
    """
    Optimized search using normalized drivers table and pg_trgm index.
    """
    pattern = f"%{name}%"
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT 
                    s.id,
                    s.tracking_uuid,
                    s.origin_country,
                    s.destination_country,
                    d.driver_name,
                    d.driver_phone,
                    d.driver_license,
                    s.truck_details,
                    s.status,
                    s.created_at
                FROM shipments s
                JOIN drivers d ON s.driver_id = d.driver_id
                WHERE d.driver_name ILIKE %s
            """, (pattern,))
            rows = cur.fetchall()
    return {"count": len(rows), "data": rows}

# --- ENDPOINT 3: High-Value Invoices ---
@app.get("/finance/high-value-invoices")
def get_high_value():
    """
    Fetch high-value invoices using JSONB + expression index.
    Limit to 100 results.
    """
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT 
                    id,
                    shipment_uuid,
                    invoice_data,
                    issued_date
                FROM finance_invoices
                WHERE (invoice_data->>'amount_cents')::INTEGER > 50000
                ORDER BY (invoice_data->>'amount_cents')::INTEGER DESC
                LIMIT 100
            """)
            rows = cur.fetchall()
    return {"count": len(rows), "data": rows}

# --- ENDPOINT 4: Truck Telemetry ---
@app.get("/telemetry/truck/{plate}")
def get_truck_history(plate: str, limit: int = 100):
    """
    Fetch truck telemetry history using partition pruning and composite index.
    """
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT
                    id,
                    truck_license_plate,
                    latitude,
                    longitude,
                    elevation,
                    speed,
                    engine_temp,
                    fuel_level,
                    timestamp
                FROM truck_telemetry
                WHERE truck_license_plate = %s
                ORDER BY timestamp DESC
                LIMIT %s
            """, (plate, limit))
            rows = cur.fetchall()
    return {"count": len(rows), "data": rows}

# --- ENDPOINT 5: Analytics Dashboard (Materialized View) ---
@app.get("/analytics/daily-stats")
def get_stats():
    """
    Fetch pre-computed stats from materialized view daily_analytics.
    """
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT * FROM daily_analytics")
            row = cur.fetchone()
    if row:
        return {
            "delivered": row[0],
            "in_transit": row[1],
            "new": row[2],
            "total_shipments": row[3],
            "avg_speed": float(row[4]) if row[4] else 0,
            "max_speed": row[5],
            "avg_fuel_level": float(row[6]) if row[6] else 0,
            "revenue": row[7],
            "high_value_invoices": row[8],
            "last_updated": str(row[9])
        }
    return {"error": "No data available"}

# --- UTILITY ENDPOINT: Refresh Materialized View ---
@app.post("/analytics/refresh")
def refresh_analytics():
    """
    Manually refresh materialized view.
    """
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("REFRESH MATERIALIZED VIEW CONCURRENTLY daily_analytics")
            conn.commit()
    return {"message": "Analytics refreshed successfully"}
