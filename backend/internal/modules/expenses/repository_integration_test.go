package expenses

import (
	"context"
	"testing"

	"pos-system/backend/internal/platform/testdb"
)

func TestListExpenses_FiltersAndExcludesDeleted(t *testing.T) {
	db := testdb.Open(t)
	f := testdb.Seed(t, db)
	st := NewPGStore(db)
	ctx := context.Background()

	idActive := "e1111111-1111-1111-1111-111111111111"
	idDeleted := "e2222222-2222-2222-2222-222222222222"

	_, err := db.ExecContext(ctx, `
		INSERT INTO expenses (id, umkm_id, branch_id, business_date, category, item, note, qty, amount, payment_source, cost_type, is_pln_bill)
		VALUES
			($1, $3, $4, '2026-12-11', 'Bahan', 'Gas', '2 tabung', 2, 44000, 'cash', 'variable', false),
			($2, $3, $4, '2026-12-11', 'Sewa', 'Toko', NULL, 1, 1000000, 'non_cash', 'fixed', false)`,
		idActive, idDeleted, f.UMKMID, f.BranchA)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.ExecContext(ctx, `UPDATE expenses SET deleted_at = now() WHERE id = $1`, idDeleted); err != nil {
		t.Fatal(err)
	}

	got, total, err := st.ListExpenses(ctx, ListFilter{
		UMKMIDs:  []string{f.UMKMID},
		BranchID: f.BranchA,
		From:     "2026-12-01",
		To:       "2026-12-31",
		Limit:    50,
		Offset:   0,
	})
	if err != nil {
		t.Fatal(err)
	}
	if total != 1 || len(got) != 1 {
		t.Fatalf("got %d (total %d), want 1", len(got), total)
	}
	if got[0].ID != idActive || got[0].Qty != 2 || got[0].BranchName == "" {
		t.Fatalf("unexpected row: %+v", got[0])
	}
}
