package tabletsync

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"reflect"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
)

const (
	secret = "test-secret"
	m1     = "11111111-1111-1111-1111-111111111111"
	b1     = "aaaaaaaa-0000-0000-0000-000000000001"
	lic1   = "bbbbbbbb-0000-0000-0000-000000000001"
	id1    = "cccccccc-0000-0000-0000-000000000001"
	id2    = "cccccccc-0000-0000-0000-000000000002"
	id3    = "cccccccc-0000-0000-0000-000000000003"
)

var ts = time.Date(2026, 12, 11, 8, 0, 0, 0, time.UTC)

// memStore records the calls the handler makes.
type memStore struct {
	checkErr   error
	checkCalls int
	checkLic   string
	checkBr    string

	applyCalls   int
	applyScope   Scope
	applyBatch   Batch
	applyInvalid []Rejected
	applyErr     error
	result       Result

	logCalls  int
	logScope  Scope
	logDevice string
	logResult Result
	logErr    error
}

func (m *memStore) CheckDevice(_ context.Context, licenseID, branchID string) error {
	m.checkCalls++
	m.checkLic, m.checkBr = licenseID, branchID
	return m.checkErr
}

func (m *memStore) Apply(_ context.Context, s Scope, b Batch, invalid []Rejected) (Result, error) {
	m.applyCalls++
	m.applyScope, m.applyBatch, m.applyInvalid = s, b, invalid
	if m.applyErr != nil {
		return Result{}, m.applyErr
	}
	if m.result.Accepted != nil {
		return m.result, nil
	}
	return Result{
		Accepted: map[string]int{"categories": 0, "products": 0, "transactions": 0, "expenses": 0},
		Rejected: append([]Rejected{}, invalid...),
		SyncedAt: ts,
	}, nil
}

func (m *memStore) LogSync(_ context.Context, s Scope, deviceID string, r Result) error {
	m.logCalls++
	m.logScope, m.logDevice, m.logResult = s, deviceID, r
	return m.logErr
}

func newRouter(store Store) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, secret).RegisterRoutes(r.Group("/api/v1"))
	return r
}

func token(t *testing.T, c authctx.Claims) string {
	t.Helper()
	s, err := authctx.GenerateToken(secret, c, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	return s
}

func deviceToken(t *testing.T) string {
	return token(t, authctx.Claims{Role: authctx.RoleDevice, UMKMID: m1, BranchID: b1, LicenseID: lic1})
}

func post(r http.Handler, tok string, body []byte) *httptest.ResponseRecorder {
	req := httptest.NewRequest(http.MethodPost, "/api/v1/sync", bytes.NewReader(body))
	req.Header.Set("Content-Type", "application/json")
	if tok != "" {
		req.Header.Set("Authorization", "Bearer "+tok)
	}
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, req)
	return rec
}

type errBody struct {
	Status  int                 `json:"status"`
	Code    string              `json:"code"`
	Message string              `json:"message"`
	Errors  map[string][]string `json:"errors"`
}

func decodeErr(t *testing.T, rec *httptest.ResponseRecorder) errBody {
	t.Helper()
	var e errBody
	if err := json.Unmarshal(rec.Body.Bytes(), &e); err != nil {
		t.Fatalf("body is not an envelope: %q", rec.Body.String())
	}
	return e
}

func wantErr(t *testing.T, rec *httptest.ResponseRecorder, status int, code string) errBody {
	t.Helper()
	e := decodeErr(t, rec)
	if rec.Code != status || e.Code != code {
		t.Fatalf("want %d %s, got %d %s: %s", status, code, rec.Code, e.Code, rec.Body.String())
	}
	return e
}

func mustJSON(t *testing.T, v any) []byte {
	t.Helper()
	b, err := json.Marshal(v)
	if err != nil {
		t.Fatal(err)
	}
	return b
}

func validItem(id string, qty int64) Item {
	return Item{ID: id, ProductID: id2, ProductName: "Nasi Ayam", Price: 20000, Qty: qty, LineTotal: 20000 * qty, CreatedAt: ts, UpdatedAt: ts}
}

func validTx(id string, items ...Item) Transaction {
	return Transaction{
		ID: id, ReceiptNo: "INV-" + id[len(id)-1:], BusinessDate: "2026-12-11", OrderType: "Dine In", PaymentMethod: "cash",
		Subtotal: 20000, Total: 20000, Received: 20000, Status: "completed", CreatedAt: ts, UpdatedAt: ts, Items: items,
	}
}

func validProduct(id string) Product {
	return Product{ID: id, CategoryID: id1, Name: "Nasi Ayam", Price: 20000, Active: true, CreatedAt: ts, UpdatedAt: ts}
}

func TestSyncRequiresDeviceToken(t *testing.T) {
	st := &memStore{}
	r := newRouter(st)
	body := []byte(`{"device_id":"tab-1"}`)

	wantErr(t, post(r, "", body), 401, "UNAUTHENTICATED")
	owner := token(t, authctx.Claims{UserID: "o-1", Role: "owner"})
	wantErr(t, post(r, owner, body), 403, "FORBIDDEN")
	if st.checkCalls+st.applyCalls != 0 {
		t.Fatal("store must not be touched without a device token")
	}
}

func TestSyncScopeFromToken(t *testing.T) {
	st := &memStore{}
	r := newRouter(st)
	// The body names other tenants; they must have no effect.
	body := []byte(`{"device_id":"tab-1","umkm_id":"99999999-9999-9999-9999-999999999999","branch_id":"88888888-8888-8888-8888-888888888888"}`)

	rec := post(r, deviceToken(t), body)
	if rec.Code != 200 {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	if want := (Scope{UMKMID: m1, BranchID: b1}); st.applyScope != want || st.logScope != want {
		t.Fatalf("scope apply=%+v log=%+v, want %+v", st.applyScope, st.logScope, want)
	}
	if st.checkLic != lic1 || st.checkBr != b1 {
		t.Fatalf("CheckDevice(%q, %q), want (%q, %q)", st.checkLic, st.checkBr, lic1, b1)
	}
}

func TestSyncTokenWithoutTenantIsUnauthenticated(t *testing.T) {
	st := &memStore{}
	r := newRouter(st)
	for _, c := range []authctx.Claims{
		{Role: authctx.RoleDevice, UMKMID: m1, BranchID: b1},
		{Role: authctx.RoleDevice, UMKMID: m1, LicenseID: lic1},
		{Role: authctx.RoleDevice, BranchID: b1, LicenseID: lic1},
	} {
		wantErr(t, post(r, token(t, c), []byte(`{"device_id":"tab-1"}`)), 401, "UNAUTHENTICATED")
	}
	if st.checkCalls+st.applyCalls != 0 {
		t.Fatal("store must not be touched")
	}
}

func TestSyncEnvelopeValidation(t *testing.T) {
	tx := mustJSON(t, validTx(id1, validItem(id3, 1)))
	manyTx := "[" + strings.Repeat(string(tx)+",", 500) + string(tx) + "]" // 501
	okTx := "[" + strings.Repeat(string(tx)+",", 499) + string(tx) + "]"   // 500

	cases := []struct {
		name, body string
		status     int
		field      string
	}{
		{"no device_id", `{}`, 422, "device_id"},
		{"empty device_id", `{"device_id":""}`, 422, "device_id"},
		{"device_id 65 chars", `{"device_id":"` + strings.Repeat("a", 65) + `"}`, 422, "device_id"},
		{"501 transactions", `{"device_id":"tab-1","transactions":` + manyTx + `}`, 422, "transactions"},
		{"work days 4", `{"device_id":"tab-1","settings":{"work_days_per_week":4}}`, 422, "settings.work_days_per_week"},
		{"work days 8", `{"device_id":"tab-1","settings":{"work_days_per_week":8}}`, 422, "settings.work_days_per_week"},
		{"bad closed date", `{"device_id":"tab-1","settings":{"work_days_per_week":6,"closed_dates":["25-12-2026"]}}`, 422, "settings.closed_dates[0]"},
		{"device_id 64 chars", `{"device_id":"` + strings.Repeat("a", 64) + `"}`, 200, ""},
		{"500 transactions", `{"device_id":"tab-1","transactions":` + okTx + `}`, 200, ""},
		{"work days 5", `{"device_id":"tab-1","settings":{"work_days_per_week":5}}`, 200, ""},
		{"work days 7", `{"device_id":"tab-1","settings":{"work_days_per_week":7}}`, 200, ""},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			st := &memStore{}
			rec := post(newRouter(st), deviceToken(t), []byte(tc.body))
			if tc.status == 200 {
				if rec.Code != 200 || st.applyCalls != 1 {
					t.Fatalf("got %d (apply calls %d): %s", rec.Code, st.applyCalls, rec.Body.String())
				}
				return
			}
			e := wantErr(t, rec, 422, "VALIDATION_FAILED")
			if len(e.Errors[tc.field]) == 0 {
				t.Fatalf("missing errors.%s: %s", tc.field, rec.Body.String())
			}
			if st.checkCalls+st.applyCalls+st.logCalls != 0 {
				t.Fatal("store must not be touched when the envelope is invalid")
			}
		})
	}
}

func TestSyncEnvelopeReportsEveryProblem(t *testing.T) {
	rec := post(newRouter(&memStore{}), deviceToken(t), []byte(`{"settings":{"work_days_per_week":3}}`))
	e := wantErr(t, rec, 422, "VALIDATION_FAILED")
	if len(e.Errors["device_id"]) == 0 || len(e.Errors["settings.work_days_per_week"]) == 0 {
		t.Fatalf("want both device_id and settings errors: %s", rec.Body.String())
	}
}

func TestSyncMalformedJSON(t *testing.T) {
	st := &memStore{}
	r := newRouter(st)
	for _, body := range []string{`{bad`, ``, `[]`, `{"device_id":5}`} {
		wantErr(t, post(r, deviceToken(t), []byte(body)), 400, "BAD_REQUEST")
	}
	if st.checkCalls != 0 {
		t.Fatal("store must not be touched")
	}
}

func TestSyncPayloadTooLarge(t *testing.T) {
	st := &memStore{}
	body := []byte(`{"device_id":"` + strings.Repeat("a", 6<<20) + `"}`)

	e := wantErr(t, post(newRouter(st), deviceToken(t), body), 413, "PAYLOAD_TOO_LARGE")
	if e.Message != "Payload too large" {
		t.Fatalf("message %q", e.Message)
	}
	if st.checkCalls != 0 {
		t.Fatal("store must not be touched")
	}
}

func TestSyncRecordValidation(t *testing.T) {
	st := &memStore{}
	bad := validTx(id1, validItem(id3, 0))
	good := validTx(id2, validItem(id3, 1))
	body := mustJSON(t, Batch{DeviceID: "tab-1", Transactions: []Transaction{bad, good}})

	rec := post(newRouter(st), deviceToken(t), body)
	if rec.Code != 200 {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	var resp struct {
		Message string `json:"message"`
		Data    Result `json:"data"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &resp); err != nil {
		t.Fatal(err)
	}
	if resp.Message != "Sync processed" || len(resp.Data.Rejected) != 1 {
		t.Fatalf("unexpected response: %s", rec.Body.String())
	}
	rj := resp.Data.Rejected[0]
	if rj.Entity != "transactions" || rj.ID != id1 || rj.Code != "VALIDATION_FAILED" || len(rj.Errors["items[0].qty"]) == 0 {
		t.Fatalf("unexpected rejection: %+v", rj)
	}
	if !reflect.DeepEqual(st.applyInvalid, []Rejected{rj}) {
		t.Fatalf("Apply got invalid %+v, want %+v", st.applyInvalid, []Rejected{rj})
	}
	if len(st.applyBatch.Transactions) != 2 || st.applyBatch.Transactions[1].ID != id2 {
		t.Fatalf("Apply must receive the valid transaction, got %+v", st.applyBatch.Transactions)
	}
}

func TestSyncValidatesEveryEntity(t *testing.T) {
	st := &memStore{}
	expense := Expense{ID: id3, BusinessDate: "2026-12-11", Category: "Sewa", Amount: -1, PaymentSource: "cash", CostType: "fixed", CreatedAt: ts, UpdatedAt: ts}
	prods := []Product{validProduct(id1), {ID: "not-a-uuid", CategoryID: id1, Name: "x", CreatedAt: ts, UpdatedAt: ts}}
	cats := []Category{{ID: id2, Name: "", CreatedAt: ts, UpdatedAt: ts}}
	body := mustJSON(t, Batch{DeviceID: "tab-1", Categories: cats, Products: &prods, Expenses: []Expense{expense}})

	rec := post(newRouter(st), deviceToken(t), body)
	if rec.Code != 200 {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	got := map[string]Rejected{}
	for _, r := range st.applyInvalid {
		got[r.Entity] = r
	}
	if len(st.applyInvalid) != 3 ||
		len(got["categories"].Errors["name"]) == 0 || got["categories"].ID != id2 ||
		len(got["products"].Errors["id"]) == 0 || got["products"].ID != "not-a-uuid" ||
		len(got["expenses"].Errors["amount"]) == 0 || got["expenses"].ID != id3 {
		t.Fatalf("unexpected invalid list: %+v", st.applyInvalid)
	}
	// Apply gets the full product list: a rejected product must not look deleted.
	if st.applyBatch.Products == nil || len(*st.applyBatch.Products) != 2 {
		t.Fatalf("Apply must receive the complete product list, got %+v", st.applyBatch.Products)
	}
}

// Go ints are 64 bits but the columns are INT: an out-of-range value is a rejected record, not a 500.
func TestSyncOutOfRangeValueRejectedPerRecord(t *testing.T) {
	st := &memStore{}
	big := validProduct(id1)
	big.Price = 2147483648
	low := validProduct(id2)
	low.Stock = -2147483649
	prods := []Product{big, low, validProduct(id3)}
	hugeTx := validTx(id1, validItem(id3, 2147483648))
	body := mustJSON(t, Batch{DeviceID: "tab-1", Products: &prods, Transactions: []Transaction{hugeTx}})

	rec := post(newRouter(st), deviceToken(t), body)
	if rec.Code != 200 {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	got := map[string]Rejected{}
	for _, r := range st.applyInvalid {
		got[r.Entity+"/"+r.ID] = r
	}
	if len(st.applyInvalid) != 3 ||
		len(got["products/"+id1].Errors["price"]) == 0 ||
		len(got["products/"+id2].Errors["stock"]) == 0 ||
		len(got["transactions/"+id1].Errors["items[0].qty"]) == 0 {
		t.Fatalf("unexpected invalid list: %+v", st.applyInvalid)
	}
}

func TestSyncRevokedLicense(t *testing.T) {
	st := &memStore{checkErr: apperr.New(http.StatusForbidden, apperr.CodeLicenseRevoked, "License revoked")}

	wantErr(t, post(newRouter(st), deviceToken(t), []byte(`{"device_id":"tab-1"}`)), 403, "LICENSE_REVOKED")
	if st.applyCalls != 0 || st.logCalls != 0 {
		t.Fatalf("Apply/LogSync must not run, got %d/%d", st.applyCalls, st.logCalls)
	}
}

func TestSyncLogsEveryProcessedRequest(t *testing.T) {
	want := Result{
		Accepted: map[string]int{"categories": 1, "products": 2, "transactions": 3, "expenses": 4},
		Rejected: []Rejected{{Entity: "expenses", ID: id1, Code: "CONFLICT"}},
		SyncedAt: ts,
	}
	st := &memStore{result: want}

	rec := post(newRouter(st), deviceToken(t), []byte(`{"device_id":"tab-1"}`))
	if rec.Code != 200 {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	if st.logCalls != 1 || st.logDevice != "tab-1" || !reflect.DeepEqual(st.logResult, want) {
		t.Fatalf("LogSync calls=%d device=%q result=%+v", st.logCalls, st.logDevice, st.logResult)
	}
	var resp struct {
		Data Result `json:"data"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &resp); err != nil || !reflect.DeepEqual(resp.Data, want) {
		t.Fatalf("response data %+v (err %v), want %+v", resp.Data, err, want)
	}
}

func TestSyncStoreFailureAbortsRequest(t *testing.T) {
	st := &memStore{applyErr: errors.New("db down")}
	wantErr(t, post(newRouter(st), deviceToken(t), []byte(`{"device_id":"tab-1"}`)), 500, "INTERNAL_ERROR")
	if st.logCalls != 0 {
		t.Fatal("a failed batch must not be logged as processed")
	}

	st = &memStore{logErr: errors.New("db down")}
	wantErr(t, post(newRouter(st), deviceToken(t), []byte(`{"device_id":"tab-1"}`)), 500, "INTERNAL_ERROR")
}

func TestSyncHandler_ExpenseQtyValidation(t *testing.T) {
	st := &memStore{result: Result{Accepted: map[string]int{"categories": 0, "products": 0, "transactions": 0, "expenses": 1}}}
	r := newRouter(st)

	// qty: 0 should be rejected in applyInvalid
	bad := []byte(`{"device_id":"tab-1","expenses":[{"id":"` + id1 + `","business_date":"2026-12-11","category":"Bahan","amount":10000,"payment_source":"cash","cost_type":"variable","qty":0,"created_at":"2026-12-11T00:00:00Z","updated_at":"2026-12-11T00:00:00Z"}]}`)
	rec := post(r, deviceToken(t), bad)
	if rec.Code != 200 {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	if len(st.applyInvalid) != 1 || len(st.applyInvalid[0].Errors["qty"]) == 0 {
		t.Fatalf("expected qty validation error, got %+v", st.applyInvalid)
	}

	// omitted qty and qty: 3 should both be accepted
	st.applyInvalid = nil
	good := []byte(`{"device_id":"tab-1","expenses":[{"id":"` + id1 + `","business_date":"2026-12-11","category":"Bahan","amount":10000,"payment_source":"cash","cost_type":"variable","qty":3,"created_at":"2026-12-11T00:00:00Z","updated_at":"2026-12-11T00:00:00Z"},{"id":"` + id2 + `","business_date":"2026-12-11","category":"Sewa","amount":50000,"payment_source":"cash","cost_type":"fixed","created_at":"2026-12-11T00:00:00Z","updated_at":"2026-12-11T00:00:00Z"}]}`)
	rec = post(r, deviceToken(t), good)
	if rec.Code != 200 {
		t.Fatalf("got %d: %s", rec.Code, rec.Body.String())
	}
	if len(st.applyInvalid) != 0 {
		t.Fatalf("unexpected invalid: %+v", st.applyInvalid)
	}
}
