// Package testdb opens the integration test database and seeds fixtures.
package testdb

import (
	"context"
	"database/sql"
	"os"
	"testing"
	"time"

	"github.com/google/uuid"

	"pos-system/backend/internal/platform/db"
)

// Fixture identifies the rows created by Seed.
type Fixture struct {
	OwnerID, UMKMID, BranchA, BranchB, LicenseA string
}

// Open connects to TEST_DATABASE_URL and skips the test when it is unset.
func Open(t *testing.T) *sql.DB {
	t.Helper()
	url := os.Getenv("TEST_DATABASE_URL")
	if url == "" {
		t.Skip("TEST_DATABASE_URL is not set")
	}
	conn, err := db.Connect(context.Background(), url)
	if err != nil {
		t.Fatalf("connect to test database: %v", err)
	}
	t.Cleanup(func() { _ = conn.Close() })
	return conn
}

// Seed inserts an owner, a UMKM with two branches (each with settings) and an active license for the first branch.
// Every call uses new UUIDs, so tests do not share rows.
func Seed(t *testing.T, conn *sql.DB) Fixture {
	t.Helper()
	f := Fixture{
		OwnerID:  newID(t),
		UMKMID:   newID(t),
		BranchA:  newID(t),
		BranchB:  newID(t),
		LicenseA: newID(t),
	}
	subscriptionID := newID(t)
	ctx := context.Background()
	steps := []struct {
		query string
		args  []any
	}{
		{`INSERT INTO web_users (id, name, email, password_hash, role) VALUES ($1, 'Owner Test', $2, 'x', 'owner')`,
			[]any{f.OwnerID, f.OwnerID + "@test.local"}},
		{`INSERT INTO umkms (id, name, owner_id) VALUES ($1, 'UMKM Test', $2)`, []any{f.UMKMID, f.OwnerID}},
		{`INSERT INTO branches (id, umkm_id, name) VALUES ($1, $2, 'Cabang A'), ($3, $2, 'Cabang B')`,
			[]any{f.BranchA, f.UMKMID, f.BranchB}},
		{`INSERT INTO branch_settings (id, umkm_id, branch_id, store_name) VALUES ($1, $2, $3, 'Cabang A'), ($4, $2, $5, 'Cabang B')`,
			[]any{newID(t), f.UMKMID, f.BranchA, newID(t), f.BranchB}},
		{`INSERT INTO subscription_transactions (id, umkm_id, branch_id, status, confirmed_at) VALUES ($1, $2, $3, 'confirmed', now())`,
			[]any{subscriptionID, f.UMKMID, f.BranchA}},
		{`INSERT INTO branch_licenses (id, umkm_id, branch_id, subscription_transaction_id, license_key, status, issued_by, activated_at, expires_at)
		  VALUES ($1, $2, $3, $4, $5, 'active', $6, now(), $7)`,
			[]any{f.LicenseA, f.UMKMID, f.BranchA, subscriptionID, "test-key-" + f.LicenseA, f.OwnerID, time.Now().AddDate(0, 0, 30)}},
	}
	for _, s := range steps {
		if _, err := conn.ExecContext(ctx, s.query, s.args...); err != nil {
			t.Fatalf("seed fixture: %v\n%s", err, s.query)
		}
	}
	return f
}

func newID(t *testing.T) string {
	t.Helper()
	id, err := uuid.NewV7()
	if err != nil {
		t.Fatalf("generate id: %v", err)
	}
	return id.String()
}
