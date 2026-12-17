//go:build integration

package tabletsync

import (
	"context"
	"database/sql"
	"errors"
	"reflect"
	"testing"
	"time"

	"github.com/google/uuid"

	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/testdb"
)

var (
	t1 = time.Date(2026, 12, 11, 3, 0, 0, 0, time.UTC)
	t2 = t1.Add(time.Hour)
	t3 = t2.Add(time.Hour)
)

func setup(t *testing.T) (Store, *sql.DB, testdb.Fixture) {
	t.Helper()
	db := testdb.Open(t)
	return NewPGStore(db), db, testdb.Seed(t, db)
}

func scope(f testdb.Fixture, branchID string) Scope {
	return Scope{UMKMID: f.UMKMID, BranchID: branchID}
}

func newID() string { return uuid.NewString() }

func category(id string) Category {
	return Category{ID: id, Name: "Makanan", Active: true, CreatedAt: t1, UpdatedAt: t1}
}

func product(id, categoryID string) Product {
	hpp := int64(11000)
	return Product{ID: id, CategoryID: categoryID, Name: "Nasi Ayam", Price: 20000, Stock: 12, MinStock: 5,
		Active: true, HPP: &hpp, ElectricityPerPortion: 26, CreatedAt: t1, UpdatedAt: t1}
}

func transaction(id, receipt, productID string, updated time.Time) Transaction {
	return Transaction{
		ID: id, ReceiptNo: receipt, BusinessDate: "2026-12-11", OrderType: "Dine in", PaymentMethod: "cash",
		Subtotal: 40000, TaxName: "PPN", TaxRateBP: 1100, TaxAmount: 4400, Total: 44400, Received: 50000,
		ChangeAmount: 5600, Status: "completed", CreatedAt: t1, UpdatedAt: updated,
		Items: []Item{
			{ID: newID(), ProductID: productID, ProductName: "Nasi Ayam", Price: 20000, Qty: 1, LineTotal: 20000, CreatedAt: t1, UpdatedAt: t1},
			{ID: newID(), ProductID: productID, ProductName: "Nasi Ayam", Price: 20000, Qty: 1, LineTotal: 20000, CreatedAt: t1, UpdatedAt: t1},
		},
	}
}

func expense(id string, updated time.Time) Expense {
	return Expense{ID: id, BusinessDate: "2026-12-11", Category: "Sewa", Amount: 2500000, PaymentSource: "cash",
		CostType: "fixed", CreatedAt: t1, UpdatedAt: updated}
}

func count(t *testing.T, db *sql.DB, query string, args ...any) int {
	t.Helper()
	var n int
	if err := db.QueryRow(query, args...).Scan(&n); err != nil {
		t.Fatalf("count %q: %v", query, err)
	}
	return n
}

func apply(t *testing.T, s Store, sc Scope, b Batch) Result {
	t.Helper()
	r, err := s.Apply(context.Background(), sc, b, nil)
	if err != nil {
		t.Fatalf("Apply: %v", err)
	}
	return r
}

func accepted(c, p, tx, e int) map[string]int {
	return map[string]int{"categories": c, "products": p, "transactions": tx, "expenses": e}
}

// seedCatalog stores one category and product for the branch and returns the product id.
func seedCatalog(t *testing.T, s Store, sc Scope) string {
	t.Helper()
	cat, prod := newID(), newID()
	products := []Product{product(prod, cat)}
	apply(t, s, sc, Batch{DeviceID: "d", Categories: []Category{category(cat)}, Products: &products})
	return prod
}

func TestApplyIsIdempotent(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	cat, prod := newID(), newID()
	products := []Product{product(prod, cat)}
	b := Batch{
		DeviceID:     "d",
		Categories:   []Category{category(cat)},
		Products:     &products,
		Transactions: []Transaction{transaction(newID(), "INV-001", prod, t1)},
		Expenses:     []Expense{expense(newID(), t1)},
	}
	for i := 0; i < 2; i++ {
		r := apply(t, s, sc, b)
		if !reflect.DeepEqual(r.Accepted, accepted(1, 1, 1, 1)) || len(r.Rejected) != 0 {
			t.Fatalf("call %d: accepted=%v rejected=%v", i, r.Accepted, r.Rejected)
		}
	}
	if n := count(t, db, `SELECT count(*) FROM transactions WHERE branch_id = $1`, f.BranchA); n != 1 {
		t.Fatalf("transactions = %d", n)
	}
	if n := count(t, db, `SELECT count(*) FROM transaction_items WHERE branch_id = $1`, f.BranchA); n != 2 {
		t.Fatalf("items = %d", n)
	}
	if n := count(t, db, `SELECT count(*) FROM expenses WHERE branch_id = $1`, f.BranchA); n != 1 {
		t.Fatalf("expenses = %d", n)
	}
}

func TestApplyKeepsTabletTimestamps(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	tx := transaction(newID(), "INV-001", prod, t2)
	apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{tx}})
	var created, updated time.Time
	if err := db.QueryRow(`SELECT created_at, updated_at FROM transactions WHERE id = $1`, tx.ID).Scan(&created, &updated); err != nil {
		t.Fatal(err)
	}
	if !created.Equal(t1) || !updated.Equal(t2) {
		t.Fatalf("created=%v updated=%v", created, updated)
	}
}

func TestApplyOlderUpdateIgnored(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	tx := transaction(newID(), "INV-001", prod, t2)
	apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{tx}})

	older := tx
	older.UpdatedAt = t1
	older.Status = "void"
	r := apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{older}})
	if r.Accepted["transactions"] != 1 || len(r.Rejected) != 0 {
		t.Fatalf("accepted=%v rejected=%v", r.Accepted, r.Rejected)
	}
	var status string
	if err := db.QueryRow(`SELECT status FROM transactions WHERE id = $1`, tx.ID).Scan(&status); err != nil {
		t.Fatal(err)
	}
	if status != "completed" {
		t.Fatalf("status = %q", status)
	}
}

func TestApplyNewerUpdateWins(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	tx := transaction(newID(), "INV-001", prod, t1)
	apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{tx}})

	voided := tx
	voided.UpdatedAt = t2
	voided.Status = "void"
	reason := "salah input"
	voided.VoidReason = &reason
	voided.VoidedAt = &t2
	apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{voided}})
	var status, got string
	if err := db.QueryRow(`SELECT status, void_reason FROM transactions WHERE id = $1`, tx.ID).Scan(&status, &got); err != nil {
		t.Fatal(err)
	}
	if status != "void" || got != reason {
		t.Fatalf("status=%q reason=%q", status, got)
	}
}

func TestApplyItemHppUpdatedWithoutTransactionChange(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	tx := transaction(newID(), "INV-001", prod, t1)
	apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{tx}})

	hpp := int64(11056)
	resent := tx
	resent.Items = []Item{tx.Items[0], tx.Items[1]}
	resent.Items[0].HPP = &hpp
	resent.Items[0].UpdatedAt = t2
	apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{resent}})

	var got sql.NullInt64
	if err := db.QueryRow(`SELECT hpp FROM transaction_items WHERE id = $1`, tx.Items[0].ID).Scan(&got); err != nil {
		t.Fatal(err)
	}
	if !got.Valid || got.Int64 != 11056 {
		t.Fatalf("hpp = %v", got)
	}
	if err := db.QueryRow(`SELECT hpp FROM transaction_items WHERE id = $1`, tx.Items[1].ID).Scan(&got); err != nil {
		t.Fatal(err)
	}
	if got.Valid {
		t.Fatalf("untouched item hpp = %v", got)
	}
}

func TestApplyOtherBranchIDRejected(t *testing.T) {
	s, db, f := setup(t)
	scA, scB := scope(f, f.BranchA), scope(f, f.BranchB)
	prod := seedCatalog(t, s, scA)
	tx := transaction(newID(), "INV-001", prod, t1)
	b := Batch{DeviceID: "d", Transactions: []Transaction{tx}}
	apply(t, s, scA, b)

	changed := tx
	changed.Status = "void"
	changed.UpdatedAt = t3
	r := apply(t, s, scB, Batch{DeviceID: "d", Transactions: []Transaction{changed}})
	if len(r.Rejected) != 1 || r.Rejected[0].Code != "CONFLICT" || r.Rejected[0].Entity != "transactions" || r.Rejected[0].ID != tx.ID {
		t.Fatalf("rejected = %+v", r.Rejected)
	}
	if r.Accepted["transactions"] != 0 {
		t.Fatalf("accepted = %v", r.Accepted)
	}
	var status, branch string
	if err := db.QueryRow(`SELECT status, branch_id FROM transactions WHERE id = $1`, tx.ID).Scan(&status, &branch); err != nil {
		t.Fatal(err)
	}
	if status != "completed" || branch != f.BranchA {
		t.Fatalf("row changed: status=%q branch=%q", status, branch)
	}
}

func TestApplyOtherBranchCategoryAndProductRejected(t *testing.T) {
	s, db, f := setup(t)
	scA, scB := scope(f, f.BranchA), scope(f, f.BranchB)
	cat, prod := newID(), newID()
	products := []Product{product(prod, cat)}
	b := Batch{DeviceID: "d", Categories: []Category{category(cat)}, Products: &products}
	apply(t, s, scA, b)
	r := apply(t, s, scB, b)
	if len(r.Rejected) != 2 || r.Rejected[0].Code != "CONFLICT" || r.Rejected[1].Code != "CONFLICT" {
		t.Fatalf("rejected = %+v", r.Rejected)
	}
	if n := count(t, db, `SELECT count(*) FROM categories WHERE id = $1 AND branch_id = $2`, cat, f.BranchB); n != 0 {
		t.Fatalf("category stored for the other branch: %d", n)
	}
	if n := count(t, db, `SELECT count(*) FROM products WHERE id = $1 AND branch_id = $2`, prod, f.BranchB); n != 0 {
		t.Fatalf("product stored for the other branch: %d", n)
	}
	if n := count(t, db, `SELECT count(*) FROM categories WHERE id = $1 AND branch_id = $2`, cat, f.BranchA); n != 1 {
		t.Fatalf("branch A category changed: %d", n)
	}
}

func TestApplyCrossBranchReferenceRejected(t *testing.T) {
	s, db, f := setup(t)
	scA, scB := scope(f, f.BranchA), scope(f, f.BranchB)
	prodA := seedCatalog(t, s, scA)
	catA := newID()
	apply(t, s, scA, Batch{DeviceID: "d", Categories: []Category{category(catA)}})

	productInB := []Product{product(newID(), catA)}
	txInB := transaction(newID(), "INV-001", prodA, t1)
	r := apply(t, s, scB, Batch{DeviceID: "d", Products: &productInB, Transactions: []Transaction{txInB}})
	if len(r.Rejected) != 2 {
		t.Fatalf("rejected = %+v", r.Rejected)
	}
	for _, rej := range r.Rejected {
		if rej.Code != "REFERENCE_CONFLICT" {
			t.Fatalf("rejected = %+v", r.Rejected)
		}
	}
	if n := count(t, db, `SELECT count(*) FROM products WHERE id = $1`, productInB[0].ID); n != 0 {
		t.Fatalf("product with a foreign category was stored: %d", n)
	}
	if n := count(t, db, `SELECT count(*) FROM transactions WHERE id = $1`, txInB.ID); n != 0 {
		t.Fatalf("transaction with a foreign product was stored: %d", n)
	}
	if n := count(t, db, `SELECT count(*) FROM transaction_items WHERE transaction_id = $1`, txInB.ID); n != 0 {
		t.Fatalf("items of the rejected transaction were stored: %d", n)
	}
}

// An item id belongs to the transaction it was first stored on; resending it under another transaction is a CONFLICT.
func TestApplyItemMovedToOtherTransactionRejected(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	tx1 := transaction(newID(), "INV-001", prod, t1)
	apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{tx1}})

	moved := tx1.Items[0]
	moved.UpdatedAt = t3
	tx2 := transaction(newID(), "INV-002", prod, t2)
	tx2.Items = []Item{moved}
	r := apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{tx2}})
	if len(r.Rejected) != 1 || r.Rejected[0].Code != "CONFLICT" || r.Rejected[0].Entity != "transactions" || r.Rejected[0].ID != tx2.ID {
		t.Fatalf("rejected = %+v", r.Rejected)
	}
	if n := count(t, db, `SELECT count(*) FROM transaction_items WHERE id = $1 AND transaction_id = $2`, moved.ID, tx1.ID); n != 1 {
		t.Fatalf("item left its transaction: %d", n)
	}
	if n := count(t, db, `SELECT count(*) FROM transactions WHERE id = $1`, tx2.ID); n != 0 {
		t.Fatalf("rejected transaction was stored: %d", n)
	}

	// The same item resent under its own transaction, but older than the stored row, is skipped without a conflict.
	older := tx1
	older.Items = []Item{tx1.Items[0]}
	older.Items[0].UpdatedAt = t1.Add(-time.Hour)
	older.Items[0].Qty = 9
	if r := apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{older}}); len(r.Rejected) != 0 {
		t.Fatalf("an older resend must not conflict: %+v", r.Rejected)
	}
}

func TestApplyBadRecordIsolated(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	first := transaction(newID(), "INV-001", prod, t1)
	bad := transaction(newID(), "INV-002", prod, t1)
	bad.Items[1].ProductID = newID()
	last := transaction(newID(), "INV-003", prod, t1)

	r := apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{first, bad, last}})
	if len(r.Rejected) != 1 || r.Rejected[0].Code != "REFERENCE_CONFLICT" || r.Rejected[0].ID != bad.ID {
		t.Fatalf("rejected = %+v", r.Rejected)
	}
	if r.Accepted["transactions"] != 2 {
		t.Fatalf("accepted = %v", r.Accepted)
	}
	if n := count(t, db, `SELECT count(*) FROM transactions WHERE branch_id = $1`, f.BranchA); n != 2 {
		t.Fatalf("transactions = %d", n)
	}
	if n := count(t, db, `SELECT count(*) FROM transactions WHERE id = $1`, bad.ID); n != 0 {
		t.Fatal("bad transaction was stored")
	}
	if n := count(t, db, `SELECT count(*) FROM transaction_items WHERE branch_id = $1`, f.BranchA); n != 4 {
		t.Fatalf("items = %d", n)
	}
}

func TestApplyDatabaseErrorIsolated(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	bad := expense(newID(), t1)
	bad.PaymentSource = "bitcoin" // passes the Go types, fails the CHECK constraint
	good := expense(newID(), t1)

	r := apply(t, s, sc, Batch{DeviceID: "d", Expenses: []Expense{bad, good}, Transactions: []Transaction{transaction(newID(), "INV-001", prod, t1)}})
	if len(r.Rejected) != 1 || r.Rejected[0].Code != "CONSTRAINT_VIOLATION" || r.Rejected[0].Entity != "expenses" || r.Rejected[0].ID != bad.ID {
		t.Fatalf("rejected = %+v", r.Rejected)
	}
	if r.Accepted["expenses"] != 1 || r.Accepted["transactions"] != 1 {
		t.Fatalf("accepted = %v", r.Accepted)
	}
	if n := count(t, db, `SELECT count(*) FROM expenses WHERE branch_id = $1`, f.BranchA); n != 1 {
		t.Fatalf("expenses = %d", n)
	}
}

func TestApplyInvalidRecordsSkipped(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	skipped := transaction(newID(), "INV-001", prod, t1)
	kept := transaction(newID(), "INV-002", prod, t1)
	invalid := []Rejected{{Entity: "transactions", ID: skipped.ID, Code: "VALIDATION_FAILED", Errors: map[string][]string{"items[0].qty": {"Must be at least 1"}}}}

	r, err := s.Apply(context.Background(), sc, Batch{DeviceID: "d", Transactions: []Transaction{skipped, kept}}, invalid)
	if err != nil {
		t.Fatal(err)
	}
	if len(r.Rejected) != 1 || !reflect.DeepEqual(r.Rejected[0], invalid[0]) {
		t.Fatalf("rejected = %+v", r.Rejected)
	}
	if r.Accepted["transactions"] != 1 {
		t.Fatalf("accepted = %v", r.Accepted)
	}
	if n := count(t, db, `SELECT count(*) FROM transactions WHERE id = $1`, skipped.ID); n != 0 {
		t.Fatal("invalid transaction was stored")
	}
}

func TestApplyDuplicateReceiptAccepted(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	prod := seedCatalog(t, s, sc)
	r := apply(t, s, sc, Batch{DeviceID: "d", Transactions: []Transaction{
		transaction(newID(), "INV-001", prod, t1),
		transaction(newID(), "INV-001", prod, t1),
	}})
	if r.Accepted["transactions"] != 2 || len(r.Rejected) != 0 {
		t.Fatalf("accepted=%v rejected=%v", r.Accepted, r.Rejected)
	}
	if n := count(t, db, `SELECT count(*) FROM transactions WHERE branch_id = $1 AND receipt_no = 'INV-001'`, f.BranchA); n != 2 {
		t.Fatalf("transactions = %d", n)
	}
}

func TestApplyExpenseOlderUpdateIgnored(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	e := expense(newID(), t2)
	apply(t, s, sc, Batch{DeviceID: "d", Expenses: []Expense{e}})

	older := e
	older.UpdatedAt = t1
	older.Amount = 1
	r := apply(t, s, sc, Batch{DeviceID: "d", Expenses: []Expense{older}})
	if r.Accepted["expenses"] != 1 {
		t.Fatalf("accepted = %v", r.Accepted)
	}
	var amount int64
	if err := db.QueryRow(`SELECT amount FROM expenses WHERE id = $1`, e.ID).Scan(&amount); err != nil {
		t.Fatal(err)
	}
	if amount != 2500000 {
		t.Fatalf("amount = %d", amount)
	}

	newer := e
	newer.UpdatedAt = t3
	newer.Amount = 3000000
	deleted := t3
	newer.DeletedAt = &deleted
	apply(t, s, sc, Batch{DeviceID: "d", Expenses: []Expense{newer}})
	var gone bool
	if err := db.QueryRow(`SELECT amount = 3000000 AND deleted_at IS NOT NULL FROM expenses WHERE id = $1`, e.ID).Scan(&gone); err != nil || !gone {
		t.Fatalf("newer expense not applied: %v %v", gone, err)
	}
}

func TestExpenseQty_DefaultAndUpdate(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	e := expense(newID(), t1)
	e.Qty = nil
	apply(t, s, sc, Batch{DeviceID: "d", Expenses: []Expense{e}})

	var qty int64
	if err := db.QueryRow(`SELECT qty FROM expenses WHERE id = $1`, e.ID).Scan(&qty); err != nil {
		t.Fatal(err)
	}
	if qty != 1 {
		t.Fatalf("default qty = %d, want 1", qty)
	}

	q := int64(4)
	e.Qty = &q
	e.UpdatedAt = t2
	apply(t, s, sc, Batch{DeviceID: "d", Expenses: []Expense{e}})
	if err := db.QueryRow(`SELECT qty FROM expenses WHERE id = $1`, e.ID).Scan(&qty); err != nil {
		t.Fatal(err)
	}
	if qty != 4 {
		t.Fatalf("updated qty = %d, want 4", qty)
	}
}

func TestApplyProductsFullList(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	cat, p1, p2 := newID(), newID(), newID()
	other := seedCatalog(t, s, scope(f, f.BranchB))
	both := []Product{product(p1, cat), product(p2, cat)}
	apply(t, s, sc, Batch{DeviceID: "d", Categories: []Category{category(cat)}, Products: &both})

	deleted := func(id string) bool {
		var d bool
		if err := db.QueryRow(`SELECT deleted_at IS NOT NULL FROM products WHERE id = $1`, id).Scan(&d); err != nil {
			t.Fatal(err)
		}
		return d
	}
	if deleted(p1) || deleted(p2) {
		t.Fatal("products deleted after first sync")
	}

	only := []Product{product(p1, cat)}
	apply(t, s, sc, Batch{DeviceID: "d", Products: &only})
	if deleted(p1) || !deleted(p2) {
		t.Fatalf("after [P1]: p1 deleted=%v p2 deleted=%v", deleted(p1), deleted(p2))
	}

	apply(t, s, sc, Batch{DeviceID: "d"})
	if deleted(p1) {
		t.Fatal("batch without products must not delete")
	}

	empty := []Product{}
	apply(t, s, sc, Batch{DeviceID: "d", Products: &empty})
	if !deleted(p1) {
		t.Fatal("empty product list must delete all branch products")
	}
	if deleted(other) {
		t.Fatal("other branch product was deleted")
	}
}

func TestApplySettings(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	apply(t, s, sc, Batch{DeviceID: "d", Settings: &Settings{WorkDaysPerWeek: 5, ClosedDates: []string{"2026-12-25"}}})
	var days int
	var dates string
	if err := db.QueryRow(`SELECT work_days_per_week, array_to_string(closed_dates, ',') FROM branch_settings WHERE branch_id = $1`, f.BranchA).Scan(&days, &dates); err != nil {
		t.Fatal(err)
	}
	if days != 5 || dates != "2026-12-25" {
		t.Fatalf("days=%d dates=%q", days, dates)
	}
	var otherDays int
	if err := db.QueryRow(`SELECT work_days_per_week FROM branch_settings WHERE branch_id = $1`, f.BranchB).Scan(&otherDays); err != nil {
		t.Fatal(err)
	}
	if otherDays != 6 {
		t.Fatalf("other branch days = %d", otherDays)
	}
}

func TestCheckDevice(t *testing.T) {
	s, db, f := setup(t)
	ctx := context.Background()
	if err := s.CheckDevice(ctx, f.LicenseA, f.BranchA); err != nil {
		t.Fatalf("active license: %v", err)
	}
	if err := s.CheckDevice(ctx, newID(), f.BranchA); !isStatus(err, 401, apperr.CodeUnauthenticated) {
		t.Fatalf("unknown license: %v", err)
	}
	if err := s.CheckDevice(ctx, f.LicenseA, f.BranchB); !isStatus(err, 401, apperr.CodeUnauthenticated) {
		t.Fatalf("license of another branch: %v", err)
	}

	if _, err := db.Exec(`UPDATE branches SET is_active = FALSE WHERE id = $1`, f.BranchA); err != nil {
		t.Fatal(err)
	}
	if err := s.CheckDevice(ctx, f.LicenseA, f.BranchA); err != nil {
		t.Fatalf("inactive branch: %v", err)
	}
	if _, err := db.Exec(`UPDATE branch_licenses SET status = 'expired', expires_at = now() - interval '5 days' WHERE id = $1`, f.LicenseA); err != nil {
		t.Fatal(err)
	}
	if err := s.CheckDevice(ctx, f.LicenseA, f.BranchA); err != nil {
		t.Fatalf("expired license: %v", err)
	}

	if _, err := db.Exec(`UPDATE branch_licenses SET status = 'revoked' WHERE id = $1`, f.LicenseA); err != nil {
		t.Fatal(err)
	}
	if err := s.CheckDevice(ctx, f.LicenseA, f.BranchA); !isStatus(err, 403, apperr.CodeLicenseRevoked) {
		t.Fatalf("revoked: %v", err)
	}

	if _, err := db.Exec(`UPDATE branch_licenses SET status = 'active' WHERE id = $1`, f.LicenseA); err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(`UPDATE branches SET deleted_at = now() WHERE id = $1`, f.BranchA); err != nil {
		t.Fatal(err)
	}
	if err := s.CheckDevice(ctx, f.LicenseA, f.BranchA); !isStatus(err, 401, apperr.CodeUnauthenticated) {
		t.Fatalf("deleted branch: %v", err)
	}
	if _, err := db.Exec(`UPDATE branches SET deleted_at = NULL WHERE id = $1`, f.BranchA); err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(`UPDATE umkms SET deleted_at = now() WHERE id = $1`, f.UMKMID); err != nil {
		t.Fatal(err)
	}
	if err := s.CheckDevice(ctx, f.LicenseA, f.BranchA); !isStatus(err, 401, apperr.CodeUnauthenticated) {
		t.Fatalf("deleted umkm: %v", err)
	}
}

func isStatus(err error, status int, code string) bool {
	var ae *apperr.Error
	return errors.As(err, &ae) && ae.Status == status && ae.Code == code
}

func TestLogSync(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	ctx := context.Background()
	res := Result{
		Accepted: accepted(1, 2, 3, 4),
		Rejected: []Rejected{{Entity: "transactions", ID: newID(), Code: "CONFLICT"}},
		SyncedAt: t3,
	}
	if err := s.LogSync(ctx, sc, "tablet-1", res); err != nil {
		t.Fatal(err)
	}
	var direction, status, msg, device string
	var records int
	var syncedAt time.Time
	err := db.QueryRow(`SELECT direction, status, error_message, records_count, device_id, synced_at FROM sync_logs WHERE branch_id = $1`, f.BranchA).
		Scan(&direction, &status, &msg, &records, &device, &syncedAt)
	if err != nil {
		t.Fatal(err)
	}
	if direction != "push" || status != "failed" || msg != "1 record(s) rejected" || records != 10 || device != "tablet-1" || !syncedAt.Equal(t3) {
		t.Fatalf("row = %q %q %q %d %q %v", direction, status, msg, records, device, syncedAt)
	}

	ok := Result{Accepted: accepted(0, 0, 1, 0), Rejected: []Rejected{}, SyncedAt: t3}
	if err := s.LogSync(ctx, sc, "tablet-1", ok); err != nil {
		t.Fatal(err)
	}
	var nullMsg bool
	if err := db.QueryRow(`SELECT error_message IS NULL FROM sync_logs WHERE branch_id = $1 AND status = 'success'`, f.BranchA).Scan(&nullMsg); err != nil || !nullMsg {
		t.Fatalf("success row error_message not null: %v %v", nullMsg, err)
	}
}

func TestApplyInvalidProductIDDoesNotAbortBatch(t *testing.T) {
	s, db, f := setup(t)
	sc := scope(f, f.BranchA)
	cat, p1, p2 := newID(), newID(), newID()
	both := []Product{product(p1, cat), product(p2, cat)}
	apply(t, s, sc, Batch{DeviceID: "d", Categories: []Category{category(cat)}, Products: &both})

	// The bad ids are not UUIDs; p2 is valid but rejected by the caller, so it must stay.
	bad, empty := product("not-a-uuid", cat), product("", cat)
	list := []Product{bad, empty, product(p1, cat), product(p2, cat)}
	invalid := []Rejected{
		{Entity: "products", ID: bad.ID, Code: "VALIDATION_FAILED"},
		{Entity: "products", ID: empty.ID, Code: "VALIDATION_FAILED"},
		{Entity: "products", ID: p2, Code: "VALIDATION_FAILED"},
	}
	r, err := s.Apply(context.Background(), sc, Batch{DeviceID: "d", Products: &list}, invalid)
	if err != nil {
		t.Fatalf("Apply: %v", err)
	}
	if len(r.Rejected) != 3 || r.Accepted["products"] != 1 {
		t.Fatalf("accepted=%v rejected=%+v", r.Accepted, r.Rejected)
	}
	if n := count(t, db, `SELECT count(*) FROM products WHERE branch_id = $1 AND deleted_at IS NULL`, f.BranchA); n != 2 {
		t.Fatalf("live products = %d, want 2", n)
	}
}
