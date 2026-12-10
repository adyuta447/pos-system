package attendance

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
	got ListFilter
}

func (m *memStore) ListAttendances(_ context.Context, f ListFilter) ([]Attendance, error) {
	m.got = f
	return []Attendance{}, nil
}

func TestListAttendances(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := &memStore{}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	owner, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-1", Role: "owner"}, time.Hour)
	branchAdmin, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "ba-1", UMKMID: m1, BranchID: "b-1", Role: "branch_admin"}, time.Hour)

	for _, tc := range []struct {
		token, query string
		want         int
	}{
		{owner, "from=2026-11-01&to=2026-11-30&staff_id=s-1", http.StatusOK},
		{owner, "from=2026-11-01&to=2026-11-30&umkm_id=" + m3, http.StatusNotFound},
		{owner, "from=2026-11-01", http.StatusUnprocessableEntity},
		{owner, "from=2026-11-30&to=2026-11-01", http.StatusUnprocessableEntity},
		{branchAdmin, "from=2026-11-01&to=2026-11-30", http.StatusForbidden},
	} {
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, "/api/v1/attendances?"+tc.query, nil)
		req.Header.Set("Authorization", "Bearer "+tc.token)
		r.ServeHTTP(rec, req)
		if rec.Code != tc.want {
			t.Fatalf("%s: expected %d, got %d", tc.query, tc.want, rec.Code)
		}
		fields, code := fieldsAndCode(rec)
		if rec.Code == http.StatusUnprocessableEntity && (code != "VALIDATION_FAILED" || len(fields["to"]) == 0) {
			t.Fatalf("%s: want errors.to, got %s", tc.query, rec.Body.String())
		}
	}
	if len(store.got.UMKMIDs) != 2 || store.got.UMKMIDs[0] != m1 || store.got.UMKMIDs[1] != m2 || store.got.StaffID != "s-1" {
		t.Fatalf("unexpected filter %+v", store.got)
	}
}

func TestListAttendancesOwnerWithoutUMKM(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := &memStore{}
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	tok, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "o-3", Role: "owner"}, time.Hour)
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/api/v1/attendances?from=2026-11-01&to=2026-11-30", nil)
	req.Header.Set("Authorization", "Bearer "+tok)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusOK || !strings.Contains(rec.Body.String(), `"data":[]`) || store.got.From != "" {
		t.Fatalf("expected 200 with [] and no store call, got %d: %s, %+v", rec.Code, rec.Body.String(), store.got)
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
