//go:build integration

package reporting

import (
	"context"
	"database/sql"
	"errors"
	"reflect"
	"testing"
	"time"

	"github.com/google/uuid"

	"pos-system/backend/internal/modules/tabletsync"
	"pos-system/backend/internal/platform/testdb"
)

var (
	tabletTime = time.Date(2026, 11, 1, 3, 0, 0, 0, time.UTC)
	ctx        = context.Background()
)

func newID() string { return uuid.NewString() }

func ptr[T any](v T) *T { return &v }

func item(productID string, price, qty, lineTotal int64, hpp *int64) tabletsync.Item {
	return tabletsync.Item{ID: newID(), ProductID: productID, ProductName: "Produk", Price: price, Qty: qty,
		LineTotal: lineTotal, HPP: hpp, CreatedAt: tabletTime, UpdatedAt: tabletTime}
}

func tx(date, method, status string, total, tax int64, items ...tabletsync.Item) tabletsync.Transaction {
	return tabletsync.Transaction{
		ID: newID(), ReceiptNo: "INV-" + newID()[:8], BusinessDate: date, OrderType: "Dine in", PaymentMethod: method,
		Subtotal: total, TaxName: "PPN", TaxAmount: tax, Total: total, Received: total, Status: status,
		CreatedAt: tabletTime, UpdatedAt: tabletTime, Items: items,
	}
}

func expense(date, category, costType string, amount int64, pln bool) tabletsync.Expense {
	return tabletsync.Expense{ID: newID(), BusinessDate: date, Category: category, Amount: amount, PaymentSource: "cash",
		CostType: costType, IsPLNBill: pln, CreatedAt: tabletTime, UpdatedAt: tabletTime}
}

// seedBranchA writes a month of sales and expenses for branch A and returns the filter that covers them.
func seedBranchA(t *testing.T, db *sql.DB, f testdb.Fixture) SummaryFilter {
	t.Helper()
	cat, p1, p2, p3 := newID(), newID(), newID(), newID()
	hpp := ptr(int64(11056))
	products := []tabletsync.Product{
		{ID: p1, CategoryID: cat, Name: "Nasi Ayam", Price: 20000, Stock: 10, Active: true, HPP: hpp, ElectricityPerPortion: 26, CreatedAt: tabletTime, UpdatedAt: tabletTime},
		{ID: p2, CategoryID: cat, Name: "Es Teh", Price: 5000, Stock: 10, Active: true, CreatedAt: tabletTime, UpdatedAt: tabletTime},
		{ID: p3, CategoryID: cat, Name: "Kerupuk", Price: 1000, Stock: 10, Active: false, CreatedAt: tabletTime, UpdatedAt: tabletTime},
	}
	delivery := tx("2026-11-11", "qris_manual", "completed", 30000, 600, item(p1, 20000, 1, 20000, hpp))
	delivery.OrderType, delivery.DeliveryFee, delivery.DeliveryFeeCharged = "Delivery", ptr(int64(10000)), true
	free := tx("2026-11-12", "cash", "completed", 25000, 0, item(p1, 20000, 1, 20000, hpp))
	free.OrderType, free.DeliveryFee, free.DeliveryFeeCharged = "Delivery", ptr(int64(5000)), false
	deleted := expense("2026-11-08", "Lain", "fixed", 999, false)
	deleted.DeletedAt = ptr(tabletTime)

	batch := tabletsync.Batch{
		DeviceID:   "tablet-a",
		Settings:   &tabletsync.Settings{WorkDaysPerWeek: 5, ClosedDates: []string{"2026-11-12"}},
		Categories: []tabletsync.Category{{ID: cat, Name: "Makanan", Active: true, CreatedAt: tabletTime, UpdatedAt: tabletTime}},
		Products:   &products,
		Transactions: []tabletsync.Transaction{
			// Event price: the item sold at 17000, the product's own price is 20000. Items without HPP are sold too.
			tx("2026-11-10", "cash", "completed", 40000, 400,
				item(p1, 17000, 2, 34000, hpp), item(p2, 5000, 1, 5000, nil), item(p3, 1000, 1, 1000, nil)),
			tx("2026-11-10", "cash", "void", 20000, 777, item(p1, 20000, 1, 20000, hpp)),
			delivery,
			free,
			tx("2026-10-31", "cash", "completed", 20000, 0, item(p1, 20000, 1, 20000, hpp)),
		},
		Expenses: []tabletsync.Expense{
			expense("2026-11-05", "Sewa", "fixed", 1000000, false),
			expense("2026-11-06", "PLN", "fixed", 100000, true),
			expense("2026-11-07", "Bahan", "variable", 50000, false),
			expense("2026-10-30", "Sewa", "fixed", 700000, false),
			deleted,
		},
	}
	sync := tabletsync.NewPGStore(db)
	sc := tabletsync.Scope{UMKMID: f.UMKMID, BranchID: f.BranchA}
	res, err := sync.Apply(ctx, sc, batch, nil)
	if err != nil || len(res.Rejected) != 0 {
		t.Fatalf("apply batch: %v, rejected %+v", err, res.Rejected)
	}
	if err := sync.LogSync(ctx, sc, "tablet-a", res); err != nil {
		t.Fatalf("log sync: %v", err)
	}
	return SummaryFilter{UMKMIDs: []string{f.UMKMID}, From: "2026-11-01", To: "2026-11-30", Period: "daily"}
}

func TestBranchFigures(t *testing.T) {
	db := testdb.Open(t)
	f := testdb.Seed(t, db)
	filter := seedBranchA(t, db, f)
	store := NewPGStore(db)

	got, err := store.BranchFigures(ctx, filter)
	if err != nil {
		t.Fatalf("BranchFigures: %v", err)
	}
	if len(got) != 2 || got[0].BranchID != f.BranchA || got[1].BranchID != f.BranchB {
		t.Fatalf("want branches A then B, got %+v", got)
	}

	a := got[0]
	if a.BranchName != "Cabang A" || a.UMKMID != f.UMKMID || a.LastSyncedAt == nil {
		t.Fatalf("branch A info: %+v", a)
	}
	want := Figures{
		// 34000 event price (not 2 x 20000) + 5000 + 1000 + 20000 delivery + 20000 free delivery.
		Sales:        100000 - 20000,
		SalesWithHPP: 34000 + 20000 + 20000,
		VariableCost: 11056 * 4,
		// 26 per portion over the 4 portions that carry an HPP.
		VariableElectricity: 26 * 4,
		FixedExpenses:       1000000,
		PLNBill:             100000,
		CashOut:             1150000,
		TaxAmount:           400 + 600,
		// P2 is active without HPP and P3 was sold without an item HPP; P3 is inactive so only the sale counts.
		MissingHPPProducts: 2,
		WorkDaysPerWeek:    5,
		ClosedDates:        []time.Time{time.Date(2026, 11, 12, 0, 0, 0, 0, time.UTC)},
		ExpensesByCategory: map[string]int64{"Sewa": 1000000, "PLN": 100000, "Bahan": 50000},
		ExpensesByCostType: map[string]int64{"fixed": 1100000, "variable": 50000},
	}
	if !reflect.DeepEqual(a.Figures, want) {
		t.Fatalf("branch A figures:\n got %+v\nwant %+v", a.Figures, want)
	}

	b := got[1]
	if b.BranchName != "Cabang B" || b.LastSyncedAt != nil {
		t.Fatalf("branch B info: %+v", b)
	}
	if b.Sales != 0 || b.CashOut != 0 || b.MissingHPPProducts != 0 || b.WorkDaysPerWeek != 6 || len(b.ClosedDates) != 0 ||
		len(b.ExpensesByCategory) != 0 || len(b.ExpensesByCostType) != 0 {
		t.Fatalf("branch B must appear with zeros and default settings: %+v", b)
	}
	if b.ExpensesByCategory == nil || b.ExpensesByCostType == nil {
		t.Fatal("expense breakdowns must be empty maps, not nil")
	}
}

func TestBranchFiguresOneBranchAndForeign(t *testing.T) {
	db := testdb.Open(t)
	f := testdb.Seed(t, db)
	filter := seedBranchA(t, db, f)
	store := NewPGStore(db)

	filter.BranchID = f.BranchB
	got, err := store.BranchFigures(ctx, filter)
	if err != nil || len(got) != 1 || got[0].BranchID != f.BranchB {
		t.Fatalf("branch B only: %v %+v", err, got)
	}
	filter.BranchID = newID()
	if _, err := store.BranchFigures(ctx, filter); !errors.Is(err, ErrNotFound) {
		t.Fatalf("unknown branch: want ErrNotFound, got %v", err)
	}
	other := SummaryFilter{UMKMIDs: []string{newID()}, From: "2026-11-01", To: "2026-11-30"}
	if got, err := store.BranchFigures(ctx, other); err != nil || len(got) != 0 {
		t.Fatalf("foreign umkm: want no branches, got %v %+v", err, got)
	}
}

func TestFinanceSeries(t *testing.T) {
	db := testdb.Open(t)
	f := testdb.Seed(t, db)
	filter := seedBranchA(t, db, f)
	store := NewPGStore(db)

	daily, err := store.FinanceSeries(ctx, filter)
	if err != nil {
		t.Fatalf("FinanceSeries daily: %v", err)
	}
	wantDaily := []FinancePoint{
		{Date: "2026-11-05", CashOut: 1000000, CashFlow: -1000000},
		{Date: "2026-11-06", CashOut: 100000, CashFlow: -100000},
		{Date: "2026-11-07", CashOut: 50000, CashFlow: -50000},
		{Date: "2026-11-10", Sales: 40000, HPP: 22112, CashFlow: 40000},
		{Date: "2026-11-11", Sales: 20000, HPP: 11056, CashFlow: 20000},
		{Date: "2026-11-12", Sales: 20000, HPP: 11056, CashFlow: 20000},
	}
	if !reflect.DeepEqual(daily, wantDaily) {
		t.Fatalf("daily series:\n got %+v\nwant %+v", daily, wantDaily)
	}

	filter.Period = "monthly"
	monthly, err := store.FinanceSeries(ctx, filter)
	if err != nil {
		t.Fatalf("FinanceSeries monthly: %v", err)
	}
	wantMonthly := []FinancePoint{{Date: "2026-11-01", Sales: 80000, HPP: 44224, CashOut: 1150000, CashFlow: 80000 - 1150000}}
	if !reflect.DeepEqual(monthly, wantMonthly) {
		t.Fatalf("monthly series:\n got %+v\nwant %+v", monthly, wantMonthly)
	}

	filter.From, filter.To = "2027-01-01", "2027-01-31"
	empty, err := store.FinanceSeries(ctx, filter)
	if err != nil || empty == nil || len(empty) != 0 {
		t.Fatalf("empty period: want empty non-nil slice, got %v %v", empty, err)
	}
}

func TestSummaryRevenueExcludesChargedDeliveryFee(t *testing.T) {
	db := testdb.Open(t)
	f := testdb.Seed(t, db)
	filter := seedBranchA(t, db, f)

	sum, err := NewPGStore(db).Summary(ctx, filter)
	if err != nil {
		t.Fatalf("Summary: %v", err)
	}
	// 40000 + (30000 - 10000 charged fee) + 25000 (fee not charged, kept whole); the void and the October sale are out.
	if sum.Totals.Revenue != 85000 || sum.Totals.Transactions != 3 {
		t.Fatalf("totals: %+v", sum.Totals)
	}
	if len(sum.Branches) != 2 || sum.Branches[0].Revenue != 85000 || sum.Branches[1].Revenue != 0 {
		t.Fatalf("branches: %+v", sum.Branches)
	}
	wantMethods := []PaymentMethodTotal{
		{PaymentMethod: "cash", Revenue: 65000, Transactions: 2},
		{PaymentMethod: "qris_manual", Revenue: 20000, Transactions: 1},
	}
	if !reflect.DeepEqual(sum.PaymentMethods, wantMethods) {
		t.Fatalf("payment methods: %+v", sum.PaymentMethods)
	}
	wantSeries := []SeriesPoint{
		{Date: "2026-11-10", Revenue: 40000, Transactions: 1},
		{Date: "2026-11-11", Revenue: 20000, Transactions: 1},
		{Date: "2026-11-12", Revenue: 25000, Transactions: 1},
	}
	if !reflect.DeepEqual(sum.Series, wantSeries) {
		t.Fatalf("series: %+v", sum.Series)
	}
}
