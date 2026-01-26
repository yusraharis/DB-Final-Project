import time
import random
import json
import psycopg2
from faker import Faker
import os

DB_URL = os.getenv("DATABASE_URL")
fake = Faker()

NUM_SHIPMENTS = 500_000
NUM_TELEMETRY = 2_000_000
NUM_INVOICES = 200_000

def get_db():
    retries = 20
    while retries > 0:
        try:
            conn = psycopg2.connect(DB_URL)
            print("Successfully connected to the Database!")
            return conn
        except psycopg2.OperationalError:
            print(f"Database not ready yet. Retrying in 2 seconds... ({retries} left)")
            time.sleep(2)
            retries -= 1
    raise Exception("Could not connect to the Database.")

def check_if_seeded(conn):
    cur = conn.cursor()
    cur.execute("SELECT COUNT(*) FROM shipments")
    count = cur.fetchone()[0]
    cur.close()
    return count > 0

def seed_everything():
    conn = get_db()
    
    if check_if_seeded(conn):
        print("✓ Database already seeded. Skipping MEGA-SEED completely")
        conn.close()
        return

    print("--- STARTING MEGA-SEED ---")
    # Here goes your code to seed shipments, telemetry, invoices
    # ...
    print("--- SEEDING COMPLETE ---")
    conn.close()
