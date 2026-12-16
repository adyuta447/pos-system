package main

import (
	"reflect"
	"testing"
	"time"

	"github.com/gin-gonic/gin/binding"
	"github.com/google/uuid"

	"pos-system/backend/internal/modules/tabletsync"
	"pos-system/backend/internal/platform/config"
)

var testWIB = time.FixedZone("WIB", 7*60*60)

// A Friday, so the event-price rule applies on the last day of the window.
var testToday = time.Date(2026, 12, 11, 15, 30, 0, 0, testWIB)

func testBranches(t *testing.T) map[string]tabletsync.Batch {
	t.Helper()
	got := dummyBatches(testToday)
	if len(got) != 2 {
		t.Fatalf("want 2 branches, got %d", len(got))
	}
	for _, id := range []string{seedBranchID, seedKemangBranchID} {
		if _, ok := got[id]; !ok {
			t.Fatalf("branch %s missing", id)
		}
	}
	return got
}

func TestDummyBatchesDeterministic(t *testing.T) {
	a, b := dummyBatches(testToday), dummyBatches(testToday)
	if !reflect.DeepEqual(a, b) {
		t.Fatal("two calls with the same today differ")
	}
	// Another time of day on the same date must give the same data, or a rerun would add rows.
	c := dummyBatches(time.Date(2026, 12, 11, 2, 5, 0, 0, testWIB))
	if !reflect.DeepEqual(a, c) {
		t.Fatal("the time of day changes the data")
	}
}

func TestDummyBatchesShape(t *testing.T) {
	first := testToday.AddDate(0, 0, -29).Format("2006-01-02")
	last := testToday.Format("2006-01-02")
	for branch, b := range testBranches(t) {
		if b.Products == nil {
			t.Fatalf("%s: no products", branch)
		}
		products := *b.Products
		if len(products) < 8 || len(products) > 10 {
			t.Errorf("%s: want 8 to 10 products, got %d", branch, len(products))
		}
		if len(b.Categories) != 3 {
			t.Errorf("%s: want 3 categories, got %d", branch, len(b.Categories))
		}
		nilHPP, low := 0, 0
		for _, p := range products {
			if p.HPP == nil {
				nilHPP++
			}
			if p.Stock <= p.MinStock {
				low++
			}
		}
		if nilHPP != 1 {
			t.Errorf("%s: want exactly one product without hpp, got %d", branch, nilHPP)
		}
		if low < 2 {
			t.Errorf("%s: want at least 2 low-stock products, got %d", branch, low)
		}
		if b.Settings == nil || b.Settings.WorkDaysPerWeek != 6 {
			t.Errorf("%s: want settings with 6 work days", branch)
		}

		dates := map[string]bool{}
		for _, tx := range b.Transactions {
			d, err := time.ParseInLocation("2006-01-02", tx.BusinessDate, testWIB)
			if err != nil {
				t.Fatalf("%s: business_date %q: %v", branch, tx.BusinessDate, err)
			}
			if d.Weekday() == time.Sunday {
				t.Errorf("%s: transaction on Sunday %s", branch, tx.BusinessDate)
			}
			if tx.BusinessDate < first || tx.BusinessDate > last {
				t.Errorf("%s: %s outside the 30 days ending today", branch, tx.BusinessDate)
			}
			dates[tx.BusinessDate] = true
		}
		if len(dates) < 20 {
			t.Errorf("%s: want sales on at least 20 days, got %d", branch, len(dates))
		}
	}
	kemang := testBranches(t)[seedKemangBranchID]
	if len(kemang.Settings.ClosedDates) != 1 {
		t.Errorf("kemang: want one closed date, got %v", kemang.Settings.ClosedDates)
	}
	for _, tx := range kemang.Transactions {
		if tx.BusinessDate == kemang.Settings.ClosedDates[0] {
			t.Errorf("kemang: transaction on closed date %s", tx.BusinessDate)
		}
	}
}

func TestDummyBatchesValid(t *testing.T) {
	validID := func(id string) bool {
		u, err := uuid.Parse(id)
		return err == nil && u.String() == id
	}
	for branch, b := range testBranches(t) {
		if b.DeviceID == "" {
			t.Errorf("%s: no device id", branch)
		}
		if err := binding.Validator.ValidateStruct(b.Settings); err != nil {
			t.Errorf("%s: settings: %v", branch, err)
		}
		seen := map[string]bool{}
		unique := func(id string) {
			if !validID(id) {
				t.Errorf("%s: %q is not a canonical uuid", branch, id)
			}
			if seen[id] {
				t.Errorf("%s: duplicate id %s", branch, id)
			}
			seen[id] = true
		}
		categories := map[string]bool{}
		for i := range b.Categories {
			unique(b.Categories[i].ID)
			categories[b.Categories[i].ID] = true
			if err := binding.Validator.ValidateStruct(&b.Categories[i]); err != nil {
				t.Errorf("%s: category %s: %v", branch, b.Categories[i].Name, err)
			}
		}
		products := map[string]tabletsync.Product{}
		for i := range *b.Products {
			p := (*b.Products)[i]
			unique(p.ID)
			products[p.ID] = p
			if !categories[p.CategoryID] {
				t.Errorf("%s: product %s has unknown category", branch, p.Name)
			}
			if err := binding.Validator.ValidateStruct(&p); err != nil {
				t.Errorf("%s: product %s: %v", branch, p.Name, err)
			}
		}
		receipts := map[string]bool{}
		for i := range b.Transactions {
			tx := b.Transactions[i]
			unique(tx.ID)
			if receipts[tx.ReceiptNo] {
				t.Errorf("%s: duplicate receipt %s", branch, tx.ReceiptNo)
			}
			receipts[tx.ReceiptNo] = true
			if err := binding.Validator.ValidateStruct(&b.Transactions[i]); err != nil {
				t.Errorf("%s: transaction %s: %v", branch, tx.ReceiptNo, err)
			}
			if len(tx.Items) == 0 {
				t.Errorf("%s: transaction %s has no items", branch, tx.ReceiptNo)
			}
			var subtotal int64
			for _, it := range tx.Items {
				unique(it.ID)
				subtotal += it.LineTotal
				if it.LineTotal != it.Price*it.Qty {
					t.Errorf("%s: %s item %s: line_total %d != %d*%d", branch, tx.ReceiptNo, it.ProductName, it.LineTotal, it.Price, it.Qty)
				}
				p, ok := products[it.ProductID]
				if !ok {
					t.Errorf("%s: %s item %s: product not in the batch", branch, tx.ReceiptNo, it.ProductName)
					continue
				}
				if (p.HPP == nil) != (it.HPP == nil) || (p.HPP != nil && *p.HPP != *it.HPP) {
					t.Errorf("%s: %s item %s: hpp snapshot differs from the product", branch, tx.ReceiptNo, it.ProductName)
				}
			}
			if tx.Subtotal != subtotal {
				t.Errorf("%s: %s: subtotal %d != sum of lines %d", branch, tx.ReceiptNo, tx.Subtotal, subtotal)
			}
			if tx.Total < tx.Subtotal {
				t.Errorf("%s: %s: total %d < subtotal %d", branch, tx.ReceiptNo, tx.Total, tx.Subtotal)
			}
			want := tx.Subtotal + tx.TaxAmount
			if tx.DeliveryFeeCharged && tx.DeliveryFee != nil {
				want += *tx.DeliveryFee
			}
			if tx.Total != want {
				t.Errorf("%s: %s: total %d, want %d", branch, tx.ReceiptNo, tx.Total, want)
			}
			if tx.Received-tx.ChangeAmount != tx.Total {
				t.Errorf("%s: %s: received %d - change %d != total %d", branch, tx.ReceiptNo, tx.Received, tx.ChangeAmount, tx.Total)
			}
			if (tx.Status == "void") != (tx.VoidedAt != nil && tx.VoidReason != nil) {
				t.Errorf("%s: %s: void fields do not match status %s", branch, tx.ReceiptNo, tx.Status)
			}
			if tx.CreatedAt.In(testWIB).Format("2006-01-02") != tx.BusinessDate {
				t.Errorf("%s: %s: created_at %v is not on %s", branch, tx.ReceiptNo, tx.CreatedAt, tx.BusinessDate)
			}
			if tx.UpdatedAt.Before(tx.CreatedAt) {
				t.Errorf("%s: %s: updated_at before created_at", branch, tx.ReceiptNo)
			}
		}
		for i := range b.Expenses {
			unique(b.Expenses[i].ID)
			if err := binding.Validator.ValidateStruct(&b.Expenses[i]); err != nil {
				t.Errorf("%s: expense %s: %v", branch, b.Expenses[i].Category, err)
			}
		}
	}
}

// TestDummyBatchesCoverage checks the cases the dummy data exists to show.
func TestDummyBatchesCoverage(t *testing.T) {
	for branch, b := range testBranches(t) {
		products := map[string]tabletsync.Product{}
		for _, p := range *b.Products {
			products[p.ID] = p
		}
		var void, delivery, charged, uncharged, event, taxed, untaxed, cash, qris int
		for _, tx := range b.Transactions {
			switch tx.Status {
			case "void":
				void++
			}
			if tx.OrderType == "Delivery" {
				delivery++
				if tx.DeliveryFee == nil || tx.DeliveryCourier == nil {
					t.Errorf("%s: delivery %s lacks fee or courier", branch, tx.ReceiptNo)
				} else if tx.DeliveryFeeCharged {
					charged++
				} else {
					uncharged++
				}
			}
			if tx.TaxRateBP == 1100 && !tx.TaxInclusive && tx.TaxName == "PPN" {
				taxed++
			}
			if tx.TaxRateBP == 0 && tx.TaxName == "PPN" && tx.TaxAmount == 0 {
				untaxed++
			}
			if tx.PaymentMethod == "cash" {
				cash++
			} else {
				qris++
			}
			for _, it := range tx.Items {
				if it.Price < products[it.ProductID].Price {
					event++
				}
			}
		}
		if void < 4 {
			t.Errorf("%s: want a void per week (4+), got %d", branch, void)
		}
		for name, n := range map[string]int{"delivery": delivery, "charged": charged, "uncharged": uncharged, "event": event,
			"taxed": taxed, "untaxed": untaxed, "cash": cash, "qris": qris} {
			if n == 0 {
				t.Errorf("%s: no %s transactions", branch, name)
			}
		}
		var rent, salary, pln, raw, cashOut, nonCash int
		for _, e := range b.Expenses {
			switch {
			case e.IsPLNBill:
				pln++
			case e.CostType == "fixed" && e.Category == "Sewa":
				rent++
			case e.CostType == "fixed" && e.Category == "Gaji":
				salary++
			case e.CostType == "variable" && e.Category == "Bahan Baku":
				raw++
			}
			if e.PaymentSource == "cash" {
				cashOut++
			} else {
				nonCash++
			}
		}
		for name, n := range map[string]int{"rent": rent, "salary": salary, "pln": pln, "raw": raw, "cash": cashOut, "non_cash": nonCash} {
			if n == 0 {
				t.Errorf("%s: no %s expenses", branch, name)
			}
		}
	}
}

func completedSales(b tabletsync.Batch) (sales int64, count int) {
	for _, tx := range b.Transactions {
		if tx.Status != "completed" {
			continue
		}
		count++
		for _, it := range tx.Items {
			sales += it.LineTotal
		}
	}
	return sales, count
}

func TestDummyBranchesDiffer(t *testing.T) {
	got := testBranches(t)
	sud, _ := completedSales(got[seedBranchID])
	kem, _ := completedSales(got[seedKemangBranchID])
	if sud == 0 || kem == 0 {
		t.Fatalf("sales must be non-zero: sudirman %d, kemang %d", sud, kem)
	}
	if kem*100 > sud*80 {
		t.Errorf("kemang sales %d must be at least 20%% below sudirman %d", kem, sud)
	}
}

func TestDummyIDsStable(t *testing.T) {
	// A different day must keep the ids of the days both windows share, so a rerun updates rows in place.
	a := testBranches(t)[seedBranchID]
	b := dummyBatches(testToday.AddDate(0, 0, 1))[seedBranchID]
	ids := map[string]string{}
	for _, tx := range a.Transactions {
		ids[tx.BusinessDate+"/"+tx.ReceiptNo] = tx.ID
	}
	shared := 0
	for _, tx := range b.Transactions {
		if id, ok := ids[tx.BusinessDate+"/"+tx.ReceiptNo]; ok {
			shared++
			if id != tx.ID {
				t.Fatalf("receipt %s changed id", tx.ReceiptNo)
			}
		}
	}
	if shared == 0 {
		t.Fatal("no shared transactions between consecutive days")
	}
}

func TestRequireDevelopment(t *testing.T) {
	if err := requireDevelopment(config.Config{AppEnv: "development"}); err != nil {
		t.Fatalf("development must be allowed: %v", err)
	}
	for _, env := range []string{"", "production", "staging", "Development", "test"} {
		if err := requireDevelopment(config.Config{AppEnv: env}); err == nil {
			t.Errorf("APP_ENV=%q must be refused", env)
		}
	}
}
