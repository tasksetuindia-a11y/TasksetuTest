-- Migration: Add payment_history table for tracking license payments
-- Created: 2026-02-02

CREATE TABLE IF NOT EXISTS payment_history (
  id SERIAL PRIMARY KEY,
  organization_id INTEGER NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  subscription_id INTEGER REFERENCES license_subscriptions(id) ON DELETE SET NULL,
  amount DECIMAL(10, 2) NOT NULL,
  currency VARCHAR(10) DEFAULT 'USD',
  status VARCHAR(50) NOT NULL DEFAULT 'pending',
  payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  invoice_id VARCHAR(100),
  payment_method VARCHAR(50),
  description TEXT,
  transaction_id VARCHAR(255),
  metadata JSONB,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_payment_history_org_id ON payment_history(organization_id);
CREATE INDEX IF NOT EXISTS idx_payment_history_subscription_id ON payment_history(subscription_id);
CREATE INDEX IF NOT EXISTS idx_payment_history_status ON payment_history(status);
CREATE INDEX IF NOT EXISTS idx_payment_history_payment_date ON payment_history(payment_date DESC);

-- Create user_licenses table if it doesn't exist (for tracking individual user license assignments)
CREATE TABLE IF NOT EXISTS user_licenses (
  id SERIAL PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  organization_id INTEGER NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  license_type VARCHAR(100) DEFAULT 'standard',
  assigned_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  status VARCHAR(50) DEFAULT 'active',
  expires_at TIMESTAMP,
  assigned_by INTEGER REFERENCES users(id),
  metadata JSONB,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(user_id, organization_id)
);

-- Create indexes for user_licenses
CREATE INDEX IF NOT EXISTS idx_user_licenses_user_id ON user_licenses(user_id);
CREATE INDEX IF NOT EXISTS idx_user_licenses_org_id ON user_licenses(organization_id);
CREATE INDEX IF NOT EXISTS idx_user_licenses_status ON user_licenses(status);

-- Add trigger to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply triggers
DROP TRIGGER IF EXISTS update_payment_history_updated_at ON payment_history;
CREATE TRIGGER update_payment_history_updated_at
    BEFORE UPDATE ON payment_history
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_user_licenses_updated_at ON user_licenses;
CREATE TRIGGER update_user_licenses_updated_at
    BEFORE UPDATE ON user_licenses
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Insert sample payment history data for testing (optional)
-- This can be commented out in production
/*
INSERT INTO payment_history (organization_id, amount, currency, status, payment_date, invoice_id, payment_method, description)
SELECT 
    id,
    CASE 
        WHEN random() < 0.3 THEN 99.00
        WHEN random() < 0.6 THEN 199.00
        ELSE 499.00
    END,
    'USD',
    CASE 
        WHEN random() < 0.9 THEN 'paid'
        WHEN random() < 0.95 THEN 'pending'
        ELSE 'failed'
    END,
    CURRENT_TIMESTAMP - (random() * interval '90 days'),
    'INV-' || LPAD((random() * 100000)::int::text, 6, '0'),
    CASE 
        WHEN random() < 0.5 THEN 'credit_card'
        WHEN random() < 0.8 THEN 'bank_transfer'
        ELSE 'paypal'
    END,
    'Monthly subscription payment'
FROM organizations
LIMIT 50;
*/

COMMENT ON TABLE payment_history IS 'Stores payment transaction history for organization license subscriptions';
COMMENT ON TABLE user_licenses IS 'Tracks individual user license assignments within organizations';
