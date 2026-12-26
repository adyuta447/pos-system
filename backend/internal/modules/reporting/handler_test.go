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
	got     SummaryFilter
	figures []BranchFigures
	series  []FinancePoint
}

func (m *memStore) BranchFigures(_ context.Context, f SummaryFilter) ([]BranchFigures, error) {
	m.got = f
	if f.BranchID == "foreign" {
		return nil, ErrNotFound
	}
	return m.figures, nil
}

func (m *memStore) FinanceSeries(_ context.Context, f SummaryFilter) ([]FinancePoint, error) {
	m.got = f
	return m.series, nil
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

func reportRouter(store Store) (*gin.Engine, string) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret).RegisterRoutes(r.Group("/api/v1"))
	return r, secret
}

func getReport(t *testing.T, r *gin.Engine, token, path string) *httptest.ResponseRecorder {
	t.Helper()
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/api/v1/reports/"+path, nil)
	req.Header.Set("Authorization", "Bearer "+token)
	r.ServeHTTP(rec, req)
	return rec
}

func ownerToken(t *testing.T, secret, userID string) string {
	t.Helper()
	tok, err := authctx.GenerateToken(secret, authctx.Claims{UserID: userID, Role: "owner"}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	return tok
}

// figuresFor is a branch with sales 1,000,000 (all with HPP), HPP 400,000 and fixed expenses fixed.
func figuresFor(id string, fixed int64) BranchFigures {
	return BranchFigures{
		BranchID: id, BranchName: "Cabang " + id, UMKMID: m1,
		Figures: Figures{
			Sales: 1000000, SalesWithHPP: 1000000, VariableCost: 400000, FixedExpenses: fixed,
			CashOut: fixed, TaxAmount: 110000, WorkDaysPerWeek: 6,
			ExpensesByCategory: map[string]int64{"Sewa": fixed}, ExpensesByCostType: map[string]int64{"fixed": fixed},
		},
	}
}

func decodeData(t *testing.T, rec *httptest.ResponseRecorder) map[string]any {
	t.Helper()
	var env struct {
		Data map[string]any `json:"data"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &env); err != nil {
		t.Fatalf("decode %s: %v", rec.Body.String(), err)
	}
	return env.Data
}

func TestBEPReport(t *testing.T) {
	pinNow(t, time.Date(2026, 12, 12, 3, 0, 0, 0, time.UTC)) // after the requested period
	store := &memStore{figures: []BranchFigures{figuresFor("b-1", 300000)}}
	r, secret := reportRouter(store)
	rec := getReport(t, r, ownerToken(t, secret, "o-1"), "bep?from=2026-11-01&to=2026-11-30")
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	data := decodeData(t, rec)
	if data["from"] != "2026-11-01" || data["to"] != "2026-11-30" {
		t.Fatalf("bad range: %v", data)
	}
	branches := data["branches"].([]any)
	if len(branches) != 1 {
		t.Fatalf("want 1 branch, got %v", branches)
	}
	b := branches[0].(map[string]any)
	// margin 600,000; BEP = 300,000 * 1,000,000 / 600,000 = 500,000.
	if b["bep_rupiah"] != float64(500000) || b["fixed_cost"] != float64(300000) || b["profit"] != float64(300000) {
		t.Fatalf("bad figures: %v", b)
	}
	if b["branch_id"] != "b-1" || b["branch_name"] != "Cabang b-1" || b["umkm_id"] != m1 {
		t.Fatalf("missing branch info: %v", b)
	}
	if v, ok := b["last_synced_at"]; !ok || v != nil {
		t.Fatalf("last_synced_at must be present and null, got %v (present=%v)", v, ok)
	}
	if v, ok := b["remaining_daily_target"]; !ok || v != nil {
		t.Fatalf("remaining_daily_target must be present and null outside the period, got %v (present=%v)", v, ok)
	}
	if store.got.From != "2026-11-01" || store.got.To != "2026-11-30" {
		t.Fatalf("bad filter: %+v", store.got)
	}
}

// pinNow fixes the handler clock for one test.
func pinNow(t *testing.T, at time.Time) {
	t.Helper()
	prev := now
	now = func() time.Time { return at }
	t.Cleanup(func() { now = prev })
}

// TestBEPReportRemainingDailyTargetUsesWIBToday pins the WIB calendar day: 16:59 UTC is still 20 Nov in WIB
// (23:59), 17:00 UTC is already 21 Nov (00:00). Dropping .In(wib) would make both runs read the UTC date.
//
// Fixture: sales 300,000 (all with HPP), HPP 120,000, fixed cost 300,000, 6 work days a week (Sunday off).
//
//	margin = 300,000 - 120,000 = 180,000
//	BEP    = 300,000 * 300,000 / 180,000 = 500,000
//	gap    = BEP - sales = 500,000 - 300,000 = 200,000 (sales are below BEP)
//
// Nov 2026 Sundays: 1, 8, 15, 22, 29.
//
//	today 20 Nov: open days 20..30 = 11 days - Sundays 22, 29 = 9; ceil(200,000 / 9) = ceil(22,222.2) = 22,223
//	today 21 Nov: open days 21..30 = 10 days - Sundays 22, 29 = 8; ceil(200,000 / 8) = 25,000
func TestBEPReportRemainingDailyTargetUsesWIBToday(t *testing.T) {
	below := BranchFigures{
		BranchID: "b-1", BranchName: "Cabang b-1", UMKMID: m1,
		Figures: Figures{
			Sales: 300000, SalesWithHPP: 300000, VariableCost: 120000, FixedExpenses: 300000,
			CashOut: 300000, WorkDaysPerWeek: 6,
		},
	}
	for _, tc := range []struct {
		name string
		at   time.Time
		want float64
	}{
		{"23:59 on 20 Nov in WIB", time.Date(2026, 11, 20, 16, 59, 0, 0, time.UTC), 22223},
		{"00:00 on 21 Nov in WIB", time.Date(2026, 11, 20, 17, 0, 0, 0, time.UTC), 25000},
	} {
		t.Run(tc.name, func(t *testing.T) {
			pinNow(t, tc.at)
			store := &memStore{figures: []BranchFigures{below}}
			r, secret := reportRouter(store)
			rec := getReport(t, r, ownerToken(t, secret, "o-1"), "bep?from=2026-11-01&to=2026-11-30")
			if rec.Code != http.StatusOK {
				t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
			}
			b := decodeData(t, rec)["branches"].([]any)[0].(map[string]any)
			if b["bep_rupiah"] != float64(500000) {
				t.Fatalf("want bep_rupiah 500000, got %v", b["bep_rupiah"])
			}
			if b["remaining_daily_target"] != tc.want {
				t.Fatalf("want remaining_daily_target %v, got %v", tc.want, b["remaining_daily_target"])
			}
		})
	}
}

func TestBEPReportScope(t *testing.T) {
	store := &memStore{figures: []BranchFigures{figuresFor("b-1", 1)}}
	r, secret := reportRouter(store)
	owner := ownerToken(t, secret, "o-1")

	for _, tc := range []struct {
		path string
		want int
	}{
		{"bep?from=2026-11-01&to=2026-11-30&umkm_id=" + m3, http.StatusNotFound},
		{"bep?from=2026-11-01&to=2026-11-30&branch_id=foreign", http.StatusNotFound},
		{"bep?from=2026-11-01", http.StatusUnprocessableEntity},
		{"bep?from=2026-11-30&to=2026-11-01", http.StatusUnprocessableEntity},
		{"bep?from=2026-11-01&to=2026-11-30&period=weekly", http.StatusOK},
		{"finance?from=2026-11-01&to=2026-11-30&period=weekly", http.StatusUnprocessableEntity},
		{"finance?from=2026-11-01&to=2026-11-30&umkm_id=" + m3, http.StatusNotFound},
		{"finance?from=2026-11-01&to=2026-11-30&branch_id=foreign", http.StatusNotFound},
	} {
		rec := getReport(t, r, owner, tc.path)
		if rec.Code != tc.want {
			t.Fatalf("%s: expected %d, got %d: %s", tc.path, tc.want, rec.Code, rec.Body.String())
		}
		if tc.want == http.StatusUnprocessableEntity {
			fields, _ := fieldsAndCode(rec)
			if strings.Contains(tc.path, "period=weekly") && len(fields["period"]) == 0 {
				t.Fatalf("%s: want errors.period, got %s", tc.path, rec.Body.String())
			}
		}
	}

	admin, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "a-1", UMKMID: m1, BranchID: "br-1", Role: "branch_admin"}, time.Hour)
	for _, path := range []string{"bep", "finance"} {
		store.got = SummaryFilter{}
		rec := getReport(t, r, admin, path+"?from=2026-11-01&to=2026-11-30&branch_id=br-2")
		if rec.Code != http.StatusOK || store.got.BranchID != "br-1" {
			t.Fatalf("%s: branch_admin must be forced to br-1, got %d %q", path, rec.Code, store.got.BranchID)
		}
	}

	superadmin, _ := authctx.GenerateToken(secret, authctx.Claims{UserID: "sa-1", Role: "superadmin"}, time.Hour)
	if rec := getReport(t, r, superadmin, "bep?from=2026-11-01&to=2026-11-30"); rec.Code != http.StatusForbidden {
		t.Fatalf("superadmin: expected 403, got %d", rec.Code)
	}
}

func TestReportsOwnerWithoutUMKMs(t *testing.T) {
	store := &memStore{figures: []BranchFigures{figuresFor("b-1", 1)}}
	r, secret := reportRouter(store)
	owner := ownerToken(t, secret, "o-3")

	rec := getReport(t, r, owner, "bep?from=2026-11-01&to=2026-11-30")
	if rec.Code != http.StatusOK || store.got.From != "" || !strings.Contains(rec.Body.String(), `"branches":[]`) {
		t.Fatalf("bep: expected empty 200 without store call, got %d %s", rec.Code, rec.Body.String())
	}
	rec = getReport(t, r, owner, "finance?from=2026-11-01&to=2026-11-30")
	if rec.Code != http.StatusOK || store.got.From != "" {
		t.Fatalf("finance: expected empty 200 without store call, got %d %s", rec.Code, rec.Body.String())
	}
	for _, want := range []string{`"branches":[]`, `"series":[]`, `"period":"daily"`, `"expenses_by_category":{}`, `"fixed_cost":0`} {
		if !strings.Contains(rec.Body.String(), want) {
			t.Fatalf("empty finance missing %s: %s", want, rec.Body.String())
		}
	}
}

func TestFinanceTotalsSumBranches(t *testing.T) {
	store := &memStore{
		figures: []BranchFigures{figuresFor("b-1", 100), figuresFor("b-2", 200)},
		series: []FinancePoint{
			{Date: "2026-11-01", Sales: 1000, HPP: 400, CashOut: 100, CashFlow: 900},
			{Date: "2026-11-02", Sales: 500, HPP: 200, CashOut: 0, CashFlow: 500},
		},
	}
	r, secret := reportRouter(store)
	rec := getReport(t, r, ownerToken(t, secret, "o-1"), "finance?from=2026-11-01&to=2026-11-30&period=monthly")
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	data := decodeData(t, rec)
	if data["period"] != "monthly" {
		t.Fatalf("period: %v", data["period"])
	}
	total := data["total"].(map[string]any)
	// per branch: fixed = FixedExpenses; profit = 1,000,000 - 400,000 - fixed.
	want := map[string]float64{
		"fixed_cost": 300, "profit": 1199700, "sales": 2000000, "hpp": 800000,
		"tax_amount": 220000, "cash_out": 300, "cash_flow": 1999700, "sales_without_hpp": 0,
	}
	for k, v := range want {
		if total[k] != v {
			t.Fatalf("total.%s = %v, want %v (%v)", k, total[k], v, total)
		}
	}
	if cat := total["expenses_by_category"].(map[string]any); cat["Sewa"] != float64(300) {
		t.Fatalf("total expenses_by_category: %v", cat)
	}
	if ct := total["expenses_by_cost_type"].(map[string]any); ct["fixed"] != float64(300) {
		t.Fatalf("total expenses_by_cost_type: %v", ct)
	}
	branches := data["branches"].([]any)
	if len(branches) != 2 {
		t.Fatalf("want 2 branches, got %d", len(branches))
	}
	if b := branches[1].(map[string]any); b["fixed_cost"] != float64(200) || b["profit"] != float64(599800) || b["branch_id"] != "b-2" {
		t.Fatalf("branch 2: %v", b)
	}
	series := data["series"].([]any)
	if len(series) != 2 {
		t.Fatalf("want 2 series points, got %d", len(series))
	}
	p := series[0].(map[string]any)
	if len(p) != 5 {
		t.Fatalf("series point must have exactly date, sales, hpp, cash_out, cash_flow: %v", p)
	}
	for _, k := range []string{"date", "sales", "hpp", "cash_out", "cash_flow"} {
		if _, ok := p[k]; !ok {
			t.Fatalf("series point missing %s: %v", k, p)
		}
	}
	for _, k := range []string{"fixed_cost", "profit"} {
		if _, ok := p[k]; ok {
			t.Fatalf("series point must not have %s: %v", k, p)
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
