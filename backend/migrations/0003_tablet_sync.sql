-- Tablet sync (POST /api/v1/sync): expenses, HPP, delivery and work-day settings.
-- The postgres image runs this folder only when the data volume is first created.
-- An existing database needs this file applied by hand (see docs/db.md).

BEGIN;

CREATE TABLE expenses (
    id UUID PRIMARY KEY,
    umkm_id UUID NOT NULL REFERENCES umkms(id),
    branch_id UUID NOT NULL REFERENCES branches(id),
    business_date DATE NOT NULL,
    category TEXT NOT NULL,
    item TEXT,
    note TEXT,
    amount INT NOT NULL,
    payment_source TEXT NOT NULL CHECK (payment_source IN ('cash', 'non_cash')),
    cost_type TEXT NOT NULL CHECK (cost_type IN ('variable', 'fixed')),
    is_pln_bill BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_expenses_branch_date ON expenses(branch_id, business_date) WHERE deleted_at IS NULL;

ALTER TABLE products
    ADD COLUMN hpp INT,
    ADD COLUMN electricity_per_portion INT NOT NULL DEFAULT 0;

ALTER TABLE transactions
    ADD COLUMN delivery_fee INT,
    ADD COLUMN delivery_fee_charged BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN delivery_courier TEXT;

ALTER TABLE transaction_items
    ADD COLUMN hpp INT;

-- Receipt numbers are no longer unique on the server: a restored or replaced tablet may reuse them.
DROP INDEX uq_transactions_branch_receipt;
CREATE INDEX idx_transactions_branch_receipt ON transactions(branch_id, receipt_no) WHERE deleted_at IS NULL;

ALTER TABLE branch_settings
    ADD COLUMN work_days_per_week INT NOT NULL DEFAULT 6,
    ADD COLUMN closed_dates DATE[] NOT NULL DEFAULT '{}';

COMMIT;
