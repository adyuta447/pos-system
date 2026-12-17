package expenses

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
	b1 = "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"
	b2 = "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb"
)

var lookup = tenancy.FakeLookup{Owned: map[string][]string{"o-1": {m1, m2}}}

type memStore struct {
	items []Expense
	got   ListFilter
}

func (m *memStore) ListExpenses(_ context.Context, f ListFilter) ([]Expense, int, error) {
	m.got = f
	return m.items, len(m.items), nil
}

func newTestRouter(st Store) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(st, lookup, "secret").RegisterRoutes(r.Group("/api/v1"))
	return r
}

func tokenFor(t *testing.T, userID, role, branchID string) string {
	t.Helper()
	tok, err := authctx.GenerateToken("secret", authctx.Claims{
		UserID:   userID,
		Role:     role,
		BranchID: branchID,
	}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	return tok
}

func get(r *gin.Engine, tok, path string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(http.MethodGet, path, nil)
	if tok != "" {
		req.Header.Set("Authorization", "Bearer "+tok)
	}
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, req)
	return rec
}

func TestListExpenses_OwnerScopeAndFilters(t *testing.T) {
	st := &memStore{
		items: []Expense{{ID: "e-1", UMKMID: m1, BranchID: b1, BranchName: "Pusat", BusinessDate: "2026-12-11", Category: "Bahan", Qty: 3, Amount: 45000, PaymentSource: "cash", CostType: "variable"}},
	}
	r := newTestRouter(st)
	tok := tokenFor(t, "o-1", "owner", "")

	rec := get(r, tok, "/api/v1/expenses?umkm_id="+m1+"&branch_id="+b1+"&from=2026-12-01&to=2026-12-31&category=Bahan&cost_type=variable&payment_source=cash&page=2&limit=10")
	if rec.Code != http.StatusOK {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	if len(st.got.UMKMIDs) != 1 || st.got.UMKMIDs[0] != m1 {
		t.Fatalf("UMKMIDs = %v, want [%s]", st.got.UMKMIDs, m1)
	}
	if st.got.BranchID != b1 || st.got.Category != "Bahan" || st.got.CostType != "variable" || st.got.PaymentSource != "cash" {
		t.Fatalf("unexpected filter: %+v", st.got)
	}
	if st.got.Limit != 10 || st.got.Offset != 10 {
		t.Fatalf("limit/offset = %d/%d, want 10/10", st.got.Limit, st.got.Offset)
	}

	var resp struct {
		Data []Expense `json:"data"`
		Meta struct {
			Total int `json:"total"`
		} `json:"meta"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &resp); err != nil {
		t.Fatal(err)
	}
	if len(resp.Data) != 1 || resp.Data[0].Qty != 3 || resp.Meta.Total != 1 {
		t.Fatalf("unexpected resp: %+v", resp)
	}
}

func TestListExpenses_BranchAdminPinned(t *testing.T) {
	st := &memStore{}
	r := newTestRouter(st)
	tok := tokenFor(t, "ba-1", "branch_admin", b1)

	rec := get(r, tok, "/api/v1/expenses?branch_id="+b2)
	if rec.Code != http.StatusOK {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	if st.got.BranchID != b1 {
		t.Fatalf("branch_admin must be pinned to %s, got %s", b1, st.got.BranchID)
	}
}

func TestListExpenses_OwnerEmptyScope(t *testing.T) {
	st := &memStore{}
	r := newTestRouter(st)
	tok := tokenFor(t, "o-empty", "owner", "")

	rec := get(r, tok, "/api/v1/expenses")
	if rec.Code != http.StatusOK {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	var resp struct {
		Data []Expense `json:"data"`
		Meta struct {
			Total int `json:"total"`
		} `json:"meta"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &resp); err != nil {
		t.Fatal(err)
	}
	if len(resp.Data) != 0 || resp.Meta.Total != 0 {
		t.Fatalf("expected empty list, got %+v", resp)
	}
}

func TestListExpenses_ValidationErrors(t *testing.T) {
	st := &memStore{}
	r := newTestRouter(st)
	tok := tokenFor(t, "o-1", "owner", "")

	cases := []string{
		"/api/v1/expenses?from=2026/12/01",
		"/api/v1/expenses?to=invalid",
		"/api/v1/expenses?cost_type=unknown",
		"/api/v1/expenses?payment_source=card",
		"/api/v1/expenses?page=0",
		"/api/v1/expenses?limit=201",
	}
	for _, path := range cases {
		rec := get(r, tok, path)
		if rec.Code != http.StatusUnprocessableEntity {
			t.Fatalf("%s: got %d, want 422: %s", path, rec.Code, rec.Body.String())
		}
	}
}

func TestListExpenses_RoleForbidden(t *testing.T) {
	st := &memStore{}
	r := newTestRouter(st)
	for _, role := range []string{"cashier", "superadmin"} {
		tok := tokenFor(t, "u-1", role, "")
		rec := get(r, tok, "/api/v1/expenses")
		if rec.Code != http.StatusForbidden {
			t.Fatalf("role %s: got %d, want 403", role, rec.Code)
		}
	}
}
