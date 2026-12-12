//go:build integration

package catalog

import (
	"context"
	"database/sql"
	"net/http"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"pos-system/backend/internal/modules/tabletsync"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
	"pos-system/backend/internal/platform/testdb"
)

var ts = time.Date(2026, 12, 11, 3, 0, 0, 0, time.UTC)

func setup(t *testing.T) (Store, *sql.DB, testdb.Fixture) {
	t.Helper()
	db := testdb.Open(t)
	return NewPGStore(db), db, testdb.Seed(t, db)
}

func newID() string { return uuid.NewString() }

func prod(categoryID, name string, sku *string, stock, minStock int64) tabletsync.Product {
	return tabletsync.Product{ID: newID(), CategoryID: categoryID, Name: name, SKU: sku, Price: 15000, Stock: stock,
		MinStock: minStock, Active: true, CreatedAt: ts, UpdatedAt: ts}
}

// syncProducts stores a category and the products for one branch through the real sync path.
func syncProducts(t *testing.T, db *sql.DB, f testdb.Fixture, branchID string, products ...tabletsync.Product) string {
	t.Helper()
	cat := newID()
	for i := range products {
		products[i].CategoryID = cat
	}
	_, err := tabletsync.NewPGStore(db).Apply(context.Background(),
		tabletsync.Scope{UMKMID: f.UMKMID, BranchID: branchID},
		tabletsync.Batch{
			DeviceID:   "d",
			Categories: []tabletsync.Category{{ID: cat, Name: "Minuman", Active: true, CreatedAt: ts, UpdatedAt: ts}},
			Products:   &products,
		}, nil)
	if err != nil {
		t.Fatalf("sync: %v", err)
	}
	return cat
}

func list(t *testing.T, s Store, f ListFilter) ([]Stock, int) {
	t.Helper()
	if f.Limit == 0 {
		f.Limit = 50
	}
	items, total, err := s.ListStocks(context.Background(), f)
	if err != nil {
		t.Fatalf("ListStocks: %v", err)
	}
	return items, total
}

func TestListStocksLowFlagAndSoftDelete(t *testing.T) {
	s, db, f := setup(t)
	sku := "KP-1"
	low := prod("", "Kopi", &sku, 3, 5)
	ok := prod("", "Teh", nil, 10, 5)
	gone := prod("", "Susu", nil, 1, 5)
	syncProducts(t, db, f, f.BranchA, low, ok, gone)
	// A second sync without "Susu" soft-deletes it.
	remaining := []tabletsync.Product{low, ok}
	if _, err := tabletsync.NewPGStore(db).Apply(context.Background(),
		tabletsync.Scope{UMKMID: f.UMKMID, BranchID: f.BranchA},
		tabletsync.Batch{DeviceID: "d", Products: &remaining}, nil); err != nil {
		t.Fatal(err)
	}

	items, total := list(t, s, ListFilter{UMKMIDs: []string{f.UMKMID}})
	if total != 2 || len(items) != 2 {
		t.Fatalf("want 2 items (deleted one excluded), got total=%d items=%+v", total, items)
	}
	first, second := items[0], items[1]
	if first.Name != "Kopi" || !first.IsLow || first.Stock != 3 || first.MinStock != 5 {
		t.Fatalf("first item should be low Kopi: %+v", first)
	}
	if second.Name != "Teh" || second.IsLow {
		t.Fatalf("second item should be Teh, not low: %+v", second)
	}
	if first.SKU == nil || *first.SKU != "KP-1" || second.SKU != nil {
		t.Fatalf("sku should be value or nil: %+v %+v", first.SKU, second.SKU)
	}
	if first.BranchID != f.BranchA || first.BranchName != "Cabang A" || first.CategoryName != "Minuman" || first.Price != 15000 || !first.Active {
		t.Fatalf("unexpected fields: %+v", first)
	}
	if !first.UpdatedAt.Equal(ts) {
		t.Fatalf("updated_at = %v", first.UpdatedAt)
	}

	lowOnly, lowTotal := list(t, s, ListFilter{UMKMIDs: []string{f.UMKMID}, LowStock: true})
	if lowTotal != 1 || len(lowOnly) != 1 || lowOnly[0].Name != "Kopi" {
		t.Fatalf("low_stock filter: total=%d items=%+v", lowTotal, lowOnly)
	}
}

func TestListStocksEmptySKUIsNull(t *testing.T) {
	s, db, f := setup(t)
	empty := ""
	syncProducts(t, db, f, f.BranchA, prod("", "Kopi", &empty, 1, 1))
	items, _ := list(t, s, ListFilter{UMKMIDs: []string{f.UMKMID}})
	if len(items) != 1 || items[0].SKU != nil {
		t.Fatalf("empty sku must be null: %+v", items)
	}
	if !items[0].IsLow {
		t.Fatal("stock == min_stock is low")
	}
}

func TestListStocksOrderByBranchThenName(t *testing.T) {
	s, db, f := setup(t)
	syncProducts(t, db, f, f.BranchB, prod("", "Aqua", nil, 9, 1))
	syncProducts(t, db, f, f.BranchA, prod("", "Teh", nil, 9, 1), prod("", "Kopi", nil, 9, 1))

	items, _ := list(t, s, ListFilter{UMKMIDs: []string{f.UMKMID}})
	got := []string{}
	for _, it := range items {
		got = append(got, it.BranchName+"/"+it.Name)
	}
	want := []string{"Cabang A/Kopi", "Cabang A/Teh", "Cabang B/Aqua"}
	if len(got) != 3 || got[0] != want[0] || got[1] != want[1] || got[2] != want[2] {
		t.Fatalf("order = %v, want %v", got, want)
	}

	onlyB, total := list(t, s, ListFilter{UMKMIDs: []string{f.UMKMID}, BranchID: f.BranchB})
	if total != 1 || onlyB[0].Name != "Aqua" {
		t.Fatalf("branch filter: %+v", onlyB)
	}
}

func TestListStocksExcludesSoftDeletedBranch(t *testing.T) {
	s, db, f := setup(t)
	syncProducts(t, db, f, f.BranchA, prod("", "Kopi", nil, 9, 1))
	syncProducts(t, db, f, f.BranchB, prod("", "Aqua", nil, 9, 1))
	if _, err := db.Exec(`UPDATE branches SET deleted_at = now() WHERE id = $1`, f.BranchB); err != nil {
		t.Fatal(err)
	}

	items, total := list(t, s, ListFilter{UMKMIDs: []string{f.UMKMID}})
	if total != 1 || len(items) != 1 || items[0].Name != "Kopi" {
		t.Fatalf("soft-deleted branch must be hidden from list and count: total=%d items=%+v", total, items)
	}
}

func TestListStocksSearch(t *testing.T) {
	s, db, f := setup(t)
	syncProducts(t, db, f, f.BranchA,
		prod("", "Kopi Susu", nil, 9, 1), prod("", "Teh Manis", nil, 9, 1), prod("", "Diskon 50% Promo", nil, 9, 1), prod("", "Es_Batu", nil, 9, 1))
	ids := []string{f.UMKMID}

	items, total := list(t, s, ListFilter{UMKMIDs: ids, Search: "kOpI"})
	if total != 1 || items[0].Name != "Kopi Susu" {
		t.Fatalf("case-insensitive search: %+v", items)
	}
	items, total = list(t, s, ListFilter{UMKMIDs: ids, Search: "su"})
	if total != 1 || items[0].Name != "Kopi Susu" {
		t.Fatalf("contains search: %+v", items)
	}
	if _, total = list(t, s, ListFilter{UMKMIDs: ids, Search: "%"}); total != 1 {
		t.Fatalf("a %% in the search must match literally, total=%d", total)
	}
	if _, total = list(t, s, ListFilter{UMKMIDs: ids, Search: "_"}); total != 1 {
		t.Fatalf("a _ in the search must match literally, total=%d", total)
	}
	if _, total = list(t, s, ListFilter{UMKMIDs: ids, Search: `\`}); total != 0 {
		t.Fatalf("a backslash must match literally, total=%d", total)
	}
	if _, total = list(t, s, ListFilter{UMKMIDs: ids, Search: "zzz"}); total != 0 {
		t.Fatalf("no match, total=%d", total)
	}
}

func TestListStocksPaginationAndTenancy(t *testing.T) {
	s, db, f := setup(t)
	other := testdb.Seed(t, db)
	syncProducts(t, db, f, f.BranchA, prod("", "A1", nil, 9, 1), prod("", "A2", nil, 9, 1), prod("", "A3", nil, 9, 1))
	syncProducts(t, db, other, other.BranchA, prod("", "Foreign", nil, 9, 1))
	ids := []string{f.UMKMID}

	page1, total := list(t, s, ListFilter{UMKMIDs: ids, Limit: 2, Offset: 0})
	if total != 3 || len(page1) != 2 || page1[0].Name != "A1" || page1[1].Name != "A2" {
		t.Fatalf("page 1: total=%d %+v", total, page1)
	}
	page2, total := list(t, s, ListFilter{UMKMIDs: ids, Limit: 2, Offset: 2})
	if total != 3 || len(page2) != 1 || page2[0].Name != "A3" {
		t.Fatalf("page 2: total=%d %+v", total, page2)
	}
	if _, total = list(t, s, ListFilter{UMKMIDs: []string{f.UMKMID, other.UMKMID}}); total != 4 {
		t.Fatalf("both umkms: total=%d", total)
	}
	if _, total = list(t, s, ListFilter{UMKMIDs: ids, BranchID: other.BranchA}); total != 0 {
		t.Fatalf("a foreign branch must not leak through the umkm scope: total=%d", total)
	}
}

// Postgres rejects NUL in text parameters; the handler must stop it before it reaches the store.
func TestListStocksNULSearchIsRejectedByPostgres(t *testing.T) {
	s, _, f := setup(t)
	if _, _, err := s.ListStocks(context.Background(), ListFilter{UMKMIDs: []string{f.UMKMID}, Search: "a\x00b", Limit: 10}); err == nil {
		t.Fatal("expected Postgres to reject a NUL byte")
	}
}

func TestStocksEndpointNULSearchIs422NotServerError(t *testing.T) {
	gin.SetMode(gin.TestMode)
	db := testdb.Open(t)
	f := testdb.Seed(t, db)
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(NewPGStore(db), tenancy.NewPGLookup(db), secret).RegisterRoutes(r.Group("/api/v1"))
	tok, err := authctx.GenerateToken(secret, authctx.Claims{UserID: f.OwnerID, Role: "owner"}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}

	rec := get(r, tok, "/api/v1/stocks?search=%00")
	if rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := get(r, tok, "/api/v1/stocks?search=kopi"); rec.Code != http.StatusOK {
		t.Fatalf("a normal search must still work, got %d: %s", rec.Code, rec.Body.String())
	}
}
