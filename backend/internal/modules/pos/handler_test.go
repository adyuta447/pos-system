package pos

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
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
)

// lookup: owner o-1 owns m1,m2; o-2 owns m3; o-3 owns nothing.
var lookup = tenancy.FakeLookup{Owned: map[string][]string{"o-1": {m1, m2}, "o-2": {m3}}}

func contains(ids []string, id string) bool {
	for _, v := range ids {
		if v == id {
			return true
		}
	}
	return false
}

type memStore struct {
	txs map[string]Transaction // id -> transaction
	own map[string]string      // id -> umkm_id
	got ListFilter
}

func (m *memStore) ListTransactions(_ context.Context, f ListFilter) ([]Transaction, int, error) {
	m.got = f
	out := []Transaction{}
	for id, t := range m.txs {
		if contains(f.UMKMIDs, m.own[id]) {
			out = append(out, t)
		}
	}
	return out, len(out), nil
}

func (m *memStore) GetTransaction(_ context.Context, umkmIDs []string, id string) (Transaction, error) {
	t, ok := m.txs[id]
	if !ok || !contains(umkmIDs, m.own[id]) {
		return Transaction{}, ErrNotFound
	}
	return t, nil
}

func TestTransactionHistory(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := &memStore{
		txs: map[string]Transaction{"tx-1": {ID: "tx-1", ReceiptNo: "INV-001", Items: []Item{{ProductName: "Kopi", Qty: 2}}}},
		own: map[string]string{"tx-1": m1},
	}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	owner1, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-1", Role: "owner"}, time.Hour)
	owner2, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-2", Role: "owner"}, time.Hour)

	for _, tc := range []struct {
		token, path string
		want        int
	}{
		{owner1, "/api/v1/transactions?page=2&limit=10", http.StatusOK},
		{owner1, "/api/v1/transactions?limit=500", http.StatusUnprocessableEntity},
		{owner1, "/api/v1/transactions?page=0", http.StatusUnprocessableEntity},
		{owner1, "/api/v1/transactions?page=1000001", http.StatusUnprocessableEntity},
		{owner1, "/api/v1/transactions?page=9223372036854775807", http.StatusUnprocessableEntity},
		{owner1, "/api/v1/transactions?from=2026/11/01", http.StatusUnprocessableEntity},
		{owner1, "/api/v1/transactions/tx-1", http.StatusOK},
		{owner2, "/api/v1/transactions/tx-1", http.StatusNotFound},
	} {
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, tc.path, nil)
		req.Header.Set("Authorization", "Bearer "+tc.token)
		r.ServeHTTP(rec, req)
		if rec.Code != tc.want {
			t.Fatalf("GET %s: expected %d, got %d: %s", tc.path, tc.want, rec.Code, rec.Body.String())
		}
	}
	if store.got.Offset != 10 || store.got.Limit != 10 {
		t.Fatalf("page=2&limit=10 should map to offset 10, got %+v", store.got)
	}

	// The highest allowed page still gives a plain offset: 999999 * 200 fits an int comfortably.
	req := httptest.NewRequest(http.MethodGet, "/api/v1/transactions?page=1000000&limit=200", nil)
	req.Header.Set("Authorization", "Bearer "+owner1)
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusOK || store.got.Offset != 999999*200 {
		t.Fatalf("page=1000000&limit=200: got %d, offset %d", rec.Code, store.got.Offset)
	}
}

func TestBranchAdminScopedToOwnBranch(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := &memStore{
		txs: map[string]Transaction{
			"tx-own":   {ID: "tx-own", BranchID: "br-1"},
			"tx-other": {ID: "tx-other", BranchID: "br-2"},
		},
		own: map[string]string{"tx-own": m1, "tx-other": m1},
	}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	tok, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "a-1", UMKMID: m1, BranchID: "br-1", Role: "branch_admin"}, time.Hour)

	get := func(path string) int {
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, path, nil)
		req.Header.Set("Authorization", "Bearer "+tok)
		r.ServeHTTP(rec, req)
		return rec.Code
	}
	if code := get("/api/v1/transactions?branch_id=br-2"); code != http.StatusOK {
		t.Fatalf("list: expected 200, got %d", code)
	}
	if store.got.BranchID != "br-1" {
		t.Fatalf("branch_admin list must be forced to own branch, got %q", store.got.BranchID)
	}
	if code := get("/api/v1/transactions/tx-own"); code != http.StatusOK {
		t.Fatalf("own tx: expected 200, got %d", code)
	}
	if code := get("/api/v1/transactions/tx-other"); code != http.StatusNotFound {
		t.Fatalf("other branch tx: expected 404, got %d", code)
	}
}

func TestBranchAdminWithoutBranchForbidden(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(&memStore{}, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	tok, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "a-1", UMKMID: m1, Role: "branch_admin"}, time.Hour)
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/api/v1/transactions", nil)
	req.Header.Set("Authorization", "Bearer "+tok)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403, got %d", rec.Code)
	}
}

func TestOwnerTransactionsSpanOwnedUMKMs(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := &memStore{
		txs: map[string]Transaction{"tx-3": {ID: "tx-3"}},
		own: map[string]string{"tx-3": m3},
	}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	ownerA, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-1", Role: "owner"}, time.Hour)
	ownerNone, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-3", Role: "owner"}, time.Hour)

	get := func(tok, path string) *httptest.ResponseRecorder {
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, path, nil)
		req.Header.Set("Authorization", "Bearer "+tok)
		r.ServeHTTP(rec, req)
		return rec
	}

	if rec := get(ownerA, "/api/v1/transactions"); rec.Code != http.StatusOK {
		t.Fatalf("list: expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	if len(store.got.UMKMIDs) != 2 || store.got.UMKMIDs[0] != m1 || store.got.UMKMIDs[1] != m2 {
		t.Fatalf("owner list must span owned UMKMs, got %v", store.got.UMKMIDs)
	}
	if rec := get(ownerA, "/api/v1/transactions?umkm_id="+m2); rec.Code != http.StatusOK || len(store.got.UMKMIDs) != 1 || store.got.UMKMIDs[0] != m2 {
		t.Fatalf("umkm_id filter: got %d, %v", rec.Code, store.got.UMKMIDs)
	}
	if rec := get(ownerA, "/api/v1/transactions?umkm_id="+m3); rec.Code != http.StatusNotFound {
		t.Fatalf("foreign umkm_id: expected 404, got %d", rec.Code)
	}
	if rec := get(ownerA, "/api/v1/transactions/tx-3"); rec.Code != http.StatusNotFound {
		t.Fatalf("foreign tx: expected 404, got %d", rec.Code)
	}

	store.got = ListFilter{}
	rec := get(ownerNone, "/api/v1/transactions")
	if rec.Code != http.StatusOK || !strings.Contains(rec.Body.String(), `"total":0`) {
		t.Fatalf("owner without UMKM: expected 200 with total 0, got %d: %s", rec.Code, rec.Body.String())
	}
	if store.got.Limit != 0 {
		t.Fatalf("store must not be called for an owner without UMKMs, got %+v", store.got)
	}
}

// fieldsAndCode decodes the error envelope of rec.
func fieldsAndCode(rec *httptest.ResponseRecorder) (map[string][]string, string) {
	var e struct {
		Code   string              `json:"code"`
		Errors map[string][]string `json:"errors"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &e)
	return e.Errors, e.Code
}

func TestValidationAndNotFoundCodes(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(&memStore{}, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	tok, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-1", Role: "owner"}, time.Hour)
	get := func(path string) *httptest.ResponseRecorder {
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, path, nil)
		req.Header.Set("Authorization", "Bearer "+tok)
		r.ServeHTTP(rec, req)
		return rec
	}
	for path, field := range map[string]string{
		"/api/v1/transactions?page=0":          "page",
		"/api/v1/transactions?limit=500":       "limit",
		"/api/v1/transactions?from=2026/11/01": "from",
		"/api/v1/transactions?to=nope":         "to",
	} {
		rec := get(path)
		fields, code := fieldsAndCode(rec)
		if rec.Code != http.StatusUnprocessableEntity || code != "VALIDATION_FAILED" || len(fields[field]) == 0 {
			t.Fatalf("%s: want 422 errors.%s, got %d %s", path, field, rec.Code, rec.Body.String())
		}
	}
	if rec := get("/api/v1/transactions/missing"); rec.Code != http.StatusNotFound {
		t.Fatalf("missing tx: want 404, got %d", rec.Code)
	} else if _, code := fieldsAndCode(rec); code != "NOT_FOUND" {
		t.Fatalf("missing tx: want NOT_FOUND, got %s", rec.Body.String())
	}
}

func TestTransactionDeliveryAndHPPFields(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	fee, hpp, courier := int64(8000), int64(11000), "GoSend"
	store := &memStore{
		txs: map[string]Transaction{"tx-1": {
			ID: "tx-1", DeliveryFee: &fee, DeliveryFeeCharged: true, DeliveryCourier: &courier,
			Items: []Item{{ProductName: "Kopi", Qty: 2, HPP: &hpp}, {ProductName: "Teh", Qty: 1}},
		}, "tx-2": {ID: "tx-2"}},
		own: map[string]string{"tx-1": m1, "tx-2": m1},
	}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	tok, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-1", Role: "owner"}, time.Hour)

	get := func(path string) map[string]any {
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, path, nil)
		req.Header.Set("Authorization", "Bearer "+tok)
		r.ServeHTTP(rec, req)
		if rec.Code != http.StatusOK {
			t.Fatalf("GET %s: %d %s", path, rec.Code, rec.Body.String())
		}
		var body map[string]any
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatal(err)
		}
		return body
	}

	tx := get("/api/v1/transactions/tx-1")["data"].(map[string]any)
	if tx["delivery_fee"] != float64(8000) || tx["delivery_fee_charged"] != true || tx["delivery_courier"] != "GoSend" {
		t.Fatalf("delivery fields missing: %v", tx)
	}
	items := tx["items"].([]any)
	if items[0].(map[string]any)["hpp"] != float64(11000) {
		t.Fatalf("item hpp missing: %v", items[0])
	}
	if v, ok := items[1].(map[string]any)["hpp"]; !ok || v != nil {
		t.Fatalf("item without hpp must serialize null: %v", items[1])
	}

	for _, d := range get("/api/v1/transactions")["data"].([]any) {
		m := d.(map[string]any)
		for _, k := range []string{"delivery_fee", "delivery_fee_charged", "delivery_courier"} {
			if _, ok := m[k]; !ok {
				t.Fatalf("list item %v missing %q", m["id"], k)
			}
		}
	}
}
