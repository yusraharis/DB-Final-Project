-- Add new JSONB column
ALTER TABLE finance_invoices 
ADD COLUMN IF NOT EXISTS invoice_data JSONB;

-- Convert existing TEXT to JSONB
UPDATE finance_invoices 
SET invoice_data = raw_invoice_data::jsonb
WHERE invoice_data IS NULL;

-- Create GIN index for JSONB queries
CREATE INDEX IF NOT EXISTS idx_finance_invoice_data_gin 
ON finance_invoices USING gin(invoice_data);

-- Create specific index for amount_cents filtering
CREATE INDEX IF NOT EXISTS idx_finance_amount 
ON finance_invoices((invoice_data->>'amount_cents'));
