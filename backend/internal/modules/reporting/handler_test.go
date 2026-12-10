package reporting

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

// lookup: owner o-1 owns m1,m2; o-2 owns m3.
var lookup = tenancy.FakeLookup{Owned: map[string][]string{"o-1": {m1, m2}, "o-2": {m3}}}

type memStore struct {
	got SummaryFilter
}

func (m *memStore) Summary(_ context.Context, f SummaryFilter) (Summary, error) {
	m.got = f
	if f.BranchID == "foreign" {
		return Summary{}, ErrNotFound
	}
	return Summary{From: f.From, To: f.To, Period: f.Period}, nil
}

func TestSummaryValidationAndScope(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := &memStore{}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))

	owner, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-1", Role: "owner"}, time.Hour)
	admin, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "sa-1", Role: "superadmin"}, time.Hour)

	for _, tc := range []struct {
		token, query string
		want         int
	}{
		{owner, "from=2026-11-01&to=2026-11-30", http.StatusOK},
		{owner, "from=2026-11-01&to=2026-11-30&period=monthly&branch_id=b-1", http.StatusOK},
		{owner, "to=2026-11-30", http.StatusUnprocessableEntity},
		{owner, "from=01-11-2026&to=2026-11-30", http.StatusUnprocessableEntity},
		{owner, "from=2026-11-30&to=2026-11-01", http.StatusUnprocessableEntity},
		{owner, "from=2026-11-01&to=2026-11-30&period=weekly", http.StatusUnprocessableEntity},
		{owner, "from=2026-11-01&to=2026-11-30&branch_id=foreign", http.StatusNotFound},
		{owner, "from=2026-11-01&to=2026-11-30&umkm_id=" + m3, http.StatusNotFound},
		{owner, "from=2026-11-01&to=2026-11-30&umkm_id=" + m2, http.StatusOK},
		{admin, "from=2026-11-01&to=2026-11-30", http.StatusForbidden},
	} {
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, "/api/v1/reports/summary?"+tc.query, nil)
		req.Header.Set("Authorization", "Bearer "+tc.token)
		r.ServeHTTP(rec, req)
		if rec.Code != tc.want {
			t.Fatalf("%s: expected %d, got %d: %s", tc.query, tc.want, rec.Code, rec.Body.String())
		}
		fields, code := fieldsAndCode(rec)
		if rec.Code == http.StatusUnprocessableEntity && (code != "VALIDATION_FAILED" || len(fields) == 0) {
			t.Fatalf("%s: want field errors, got %s", tc.query, rec.Body.String())
		}
		if strings.Contains(tc.query, "period=weekly") && len(fields["period"]) == 0 {
			t.Fatalf("want errors.period, got %s", rec.Body.String())
		}
		if strings.HasPrefix(tc.query, "from=2026-11-30&to=2026-11-01") && len(fields["to"]) == 0 {
			t.Fatalf("want errors.to, got %s", rec.Body.String())
		}
	}
	if len(store.got.UMKMIDs) != 1 || store.got.UMKMIDs[0] != m2 {
		t.Fatalf("summary must be narrowed to umkm_id, got %v", store.got.UMKMIDs)
	}
}

func TestSummaryBranchAdminForcedToOwnBranch(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := &memStore{}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	tok, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "a-1", UMKMID: m1, BranchID: "br-1", Role: "branch_admin"}, time.Hour)

	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/api/v1/reports/summary?from=2026-11-01&to=2026-11-30&branch_id=br-2", nil)
	req.Header.Set("Authorization", "Bearer "+tok)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	if store.got.BranchID != "br-1" {
		t.Fatalf("branch_admin summary must be forced to own branch, got %q", store.got.BranchID)
	}
}

func TestSummaryBranchAdminWithoutBranchForbidden(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(&memStore{}, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	tok, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "a-1", UMKMID: m1, Role: "branch_admin"}, time.Hour)
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/api/v1/reports/summary?from=2026-11-01&to=2026-11-30", nil)
	req.Header.Set("Authorization", "Bearer "+tok)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403, got %d", rec.Code)
	}
}

func TestSummaryOwnerSpansOwnedUMKMs(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := &memStore{}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	get := func(userID string) *httptest.ResponseRecorder {
		tok, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: userID, Role: "owner"}, time.Hour)
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, "/api/v1/reports/summary?from=2026-11-01&to=2026-11-30", nil)
		req.Header.Set("Authorization", "Bearer "+tok)
		r.ServeHTTP(rec, req)
		return rec
	}

	if rec := get("o-1"); rec.Code != http.StatusOK || len(store.got.UMKMIDs) != 2 || store.got.UMKMIDs[0] != m1 || store.got.UMKMIDs[1] != m2 {
		t.Fatalf("owner summary must span owned UMKMs: %d %v", rec.Code, store.got.UMKMIDs)
	}

	store.got = SummaryFilter{}
	rec := get("o-3")
	if rec.Code != http.StatusOK || store.got.From != "" {
		t.Fatalf("owner without UMKM: expected 200 without store call, got %d, %+v", rec.Code, store.got)
	}
	for _, want := range []string{`"revenue":0`, `"payment_methods":[]`, `"branches":[]`, `"series":[]`} {
		if !strings.Contains(rec.Body.String(), want) {
			t.Fatalf("empty summary missing %s: %s", want, rec.Body.String())
		}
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
