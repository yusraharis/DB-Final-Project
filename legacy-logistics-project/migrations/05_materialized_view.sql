-- Create materialized view for analytics
CREATE MATERIALIZED VIEW IF NOT EXISTS daily_analytics AS
SELECT 
    COUNT(*) FILTER (WHERE status='DELIVERED') as delivered_count,
    COUNT(*) as total_shipments,
    (SELECT AVG(speed) FROM truck_telemetry) as avg_speed,
    (SELECT SUM((invoice_data->>'amount_cents')::INTEGER) 
     FROM finance_invoices) as total_revenue_cents,
    NOW() as last_updated
FROM shipments;

-- Create index on materialized view
CREATE UNIQUE INDEX IF NOT EXISTS idx_daily_analytics_refresh 
ON daily_analytics(last_updated);

-- Initial refresh
REFRESH MATERIALIZED VIEW daily_analytics;
