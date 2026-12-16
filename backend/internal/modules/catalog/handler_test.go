package catalog

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

const (
	m1 = "11111111-1111-1111-1111-111111111111"
	m2 = "22222222-2222-2222-2222-222222222222"
	m3 = "33333333-3333-3333-3333-333333333333"

	secret = "test-secret"
)

// lookup: owner o-1 owns m1,m2 (branches br-1 in m1, br-2 in m2); o-2 owns m3 (br-3); o-3 owns nothing.
var lookup = tenancy.FakeLookup{
	Owned: map[string][]string{"o-1": {m1, m2}, "o-2": {m3}},
	Branches: map[string][2]string{
		"br-1": {m1, "o-1"},
		"br-2": {m2, "o-1"},
		"br-3": {m3, "o-2"},
	},
}

type memStore struct {
	got   ListFilter
	calls int
	items []Stock
}

func (m *memStore) ListStocks(_ context.Context, f ListFilter) ([]Stock, int, error) {
	m.got = f
	m.calls++
	return m.items, len(m.items), nil
}

func newRouter(store Store) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	return r
}

func token(t *testing.T, claims authctx.Claims) string {
	t.Helper()
	tok, err := authctx.GenerateToken(secret, claims, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	return tok
}

func get(r http.Handler, tok, path string) *httptest.ResponseRecorder {
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, path, nil)
	req.Header.Set("Authorization", "Bearer "+tok)
	r.ServeHTTP(rec, req)
	return rec
}

func TestStocksValidationAndStatus(t *testing.T) {
	store := &memStore{}
	r := newRouter(store)
	owner := token(t, authctx.Claims{UserID: "o-1", Role: "owner"})

	for _, tc := range []struct {
		path string
		want int
	}{
		{"/api/v1/stocks?page=2&limit=10", http.StatusOK},
		{"/api/v1/stocks?limit=500", http.StatusUnprocessableEntity},
		{"/api/v1/stocks?limit=0", http.StatusUnprocessableEntity},
		{"/api/v1/stocks?page=0", http.StatusUnprocessableEntity},
		{"/api/v1/stocks?page=1000000", http.StatusOK},
		{"/api/v1/stocks?page=1000001", http.StatusUnprocessableEntity},
		{"/api/v1/stocks?page=9223372036854775807", http.StatusUnprocessableEntity},
		{"/api/v1/stocks?low_stock=yes", http.StatusUnprocessableEntity},
		{"/api/v1/stocks?low_stock=true", http.StatusOK},
		{"/api/v1/stocks?low_stock=false", http.StatusOK},
		{"/api/v1/stocks?low_stock=", http.StatusOK},
	} {
		if rec := get(r, owner, tc.path); rec.Code != tc.want {
			t.Fatalf("GET %s: expected %d, got %d: %s", tc.path, tc.want, rec.Code, rec.Body.String())
		}
	}
}

func TestStocksValidationMessages(t *testing.T) {
	r := newRouter(&memStore{})
	owner := token(t, authctx.Claims{UserID: "o-1", Role: "owner"})
	rec := get(r, owner, "/api/v1/stocks?limit=500&page=0&low_stock=maybe")
	var body struct {
		Errors map[string][]string `json:"errors"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
		t.Fatal(err)
	}
	if body.Errors["limit"][0] != "Must be between 1 and 200" || body.Errors["page"][0] != "Must be between 1 and 1000000" || len(body.Errors["low_stock"]) != 1 {
		t.Fatalf("unexpected errors: %s", rec.Body.String())
	}
}

func TestStocksPaginationAndLowStockPassedToStore(t *testing.T) {
	store := &memStore{}
	r := newRouter(store)
	owner := token(t, authctx.Claims{UserID: "o-1", Role: "owner"})

	if rec := get(r, owner, "/api/v1/stocks?page=2&limit=10&search=kopi&low_stock=true&branch_id=br-1"); rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	f := store.got
	if f.Offset != 10 || f.Limit != 10 || f.Search != "kopi" || !f.LowStock || f.BranchID != "br-1" {
		t.Fatalf("unexpected filter %+v", f)
	}
	if len(f.UMKMIDs) != 2 || f.UMKMIDs[0] != m1 || f.UMKMIDs[1] != m2 {
		t.Fatalf("owner scope should be both UMKMs, got %v", f.UMKMIDs)
	}

	get(r, owner, "/api/v1/stocks?low_stock=false")
	if store.got.LowStock {
		t.Fatal("low_stock=false must not filter")
	}
	get(r, owner, "/api/v1/stocks")
	if store.got.LowStock || store.got.Limit != 50 || store.got.Offset != 0 {
		t.Fatalf("defaults wrong: %+v", store.got)
	}
}

func TestStocksUMKMScope(t *testing.T) {
	store := &memStore{}
	r := newRouter(store)
	owner := token(t, authctx.Claims{UserID: "o-1", Role: "owner"})

	if rec := get(r, owner, "/api/v1/stocks?umkm_id="+m2); rec.Code != http.StatusOK {
		t.Fatalf("own umkm: expected 200, got %d", rec.Code)
	}
	if len(store.got.UMKMIDs) != 1 || store.got.UMKMIDs[0] != m2 {
		t.Fatalf("umkm_id should narrow scope, got %v", store.got.UMKMIDs)
	}

	store.calls = 0
	if rec := get(r, owner, "/api/v1/stocks?umkm_id="+m3); rec.Code != http.StatusNotFound {
		t.Fatalf("foreign umkm_id: expected 404, got %d", rec.Code)
	}
	if store.calls != 0 {
		t.Fatal("store must not be called for a foreign umkm_id")
	}
}

func TestStocksBranchIDMustBeInScope(t *testing.T) {
	store := &memStore{}
	r := newRouter(store)
	owner := token(t, authctx.Claims{UserID: "o-1", Role: "owner"})

	for _, tc := range []struct {
		path string
		want int
	}{
		{"/api/v1/stocks?branch_id=br-2", http.StatusOK},
		{"/api/v1/stocks?branch_id=br-3", http.StatusNotFound},                    // other owner's branch
		{"/api/v1/stocks?branch_id=unknown", http.StatusNotFound},                 // no such branch
		{"/api/v1/stocks?umkm_id=" + m1 + "&branch_id=br-2", http.StatusNotFound}, // owned branch outside the umkm filter
		{"/api/v1/stocks?umkm_id=" + m1 + "&branch_id=br-1", http.StatusOK},
	} {
		store.calls = 0
		if rec := get(r, owner, tc.path); rec.Code != tc.want {
			t.Fatalf("GET %s: expected %d, got %d: %s", tc.path, tc.want, rec.Code, rec.Body.String())
		}
		if tc.want == http.StatusNotFound && store.calls != 0 {
			t.Fatalf("GET %s: store must not be called", tc.path)
		}
	}
}

func TestStocksBranchAdminForcedToOwnBranch(t *testing.T) {
	store := &memStore{}
	r := newRouter(store)
	tok := token(t, authctx.Claims{UserID: "a-1", UMKMID: m1, BranchID: "br-1", Role: "branch_admin"})

	if rec := get(r, tok, "/api/v1/stocks?branch_id=br-2&umkm_id="+m2); rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	if store.got.BranchID != "br-1" {
		t.Fatalf("branch_admin must be forced to own branch, got %q", store.got.BranchID)
	}
	if len(store.got.UMKMIDs) != 1 || store.got.UMKMIDs[0] != m1 {
		t.Fatalf("branch_admin must be forced to own umkm, got %v", store.got.UMKMIDs)
	}
}

func TestStocksBranchAdminWithoutBranchForbidden(t *testing.T) {
	r := newRouter(&memStore{})
	tok := token(t, authctx.Claims{UserID: "a-1", UMKMID: m1, Role: "branch_admin"})
	if rec := get(r, tok, "/api/v1/stocks"); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403, got %d", rec.Code)
	}
}

func TestStocksOtherRolesForbidden(t *testing.T) {
	r := newRouter(&memStore{})
	tok := token(t, authctx.Claims{UserID: "x-1", Role: "super_admin"})
	if rec := get(r, tok, "/api/v1/stocks"); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403, got %d", rec.Code)
	}
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/api/v1/stocks", nil))
	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("no token: expected 401, got %d", rec.Code)
	}
}

func TestStocksOwnerWithoutUMKMsGetsEmptyPage(t *testing.T) {
	store := &memStore{items: []Stock{{ID: "p-1"}}}
	r := newRouter(store)
	tok := token(t, authctx.Claims{UserID: "o-3", Role: "owner"})

	rec := get(r, tok, "/api/v1/stocks?page=1&limit=10")
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	if store.calls != 0 {
		t.Fatal("store must not be called for an owner without UMKMs")
	}
	var body struct {
		Data []Stock `json:"data"`
		Meta struct {
			Total int `json:"total"`
		} `json:"meta"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
		t.Fatal(err)
	}
	if body.Data == nil || len(body.Data) != 0 || body.Meta.Total != 0 {
		t.Fatalf("expected empty paginated response, got %s", rec.Body.String())
	}
}

func TestStockJSONKeys(t *testing.T) {
	sku := "KP-1"
	store := &memStore{items: []Stock{
		{ID: "p-1", BranchID: "br-1", BranchName: "Cabang A", CategoryName: "Minuman", Name: "Kopi", SKU: &sku,
			Price: 15000, Stock: 3, MinStock: 5, Active: true, IsLow: true, UpdatedAt: time.Date(2026, 12, 11, 3, 0, 0, 0, time.UTC)},
		{ID: "p-2", Name: "Teh"},
	}}
	r := newRouter(store)
	owner := token(t, authctx.Claims{UserID: "o-1", Role: "owner"})

	rec := get(r, owner, "/api/v1/stocks")
	var body struct {
		Data []map[string]any `json:"data"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
		t.Fatal(err)
	}
	want := []string{"id", "branch_id", "branch_name", "category_name", "name", "sku", "price", "stock", "min_stock", "active", "is_low", "updated_at"}
	for i, item := range body.Data {
		if len(item) != len(want) {
			t.Fatalf("item %d has %d keys, want %d: %v", i, len(item), len(want), item)
		}
		for _, k := range want {
			if _, ok := item[k]; !ok {
				t.Fatalf("item %d missing key %q", i, k)
			}
		}
	}
	if body.Data[0]["sku"] != "KP-1" || body.Data[1]["sku"] != nil {
		t.Fatalf("sku should be the value or null: %v", body.Data)
	}
}

func TestStocksSearchRejectsNUL(t *testing.T) {
	store := &memStore{}
	r := newRouter(store)
	owner := token(t, authctx.Claims{UserID: "o-1", Role: "owner"})

	rec := get(r, owner, "/api/v1/stocks?search=ko%00pi")
	if rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422, got %d: %s", rec.Code, rec.Body.String())
	}
	var body struct {
		Code   string              `json:"code"`
		Errors map[string][]string `json:"errors"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
		t.Fatal(err)
	}
	if body.Code != "VALIDATION_FAILED" || len(body.Errors["search"]) != 1 || body.Errors["search"][0] != "Must not contain NUL characters" {
		t.Fatalf("unexpected body: %s", rec.Body.String())
	}
	if store.calls != 0 {
		t.Fatal("store must not be called when search contains NUL")
	}
}
