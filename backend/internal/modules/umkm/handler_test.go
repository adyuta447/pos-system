package umkm

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"slices"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

type memStore struct {
	umkms    map[string]UMKM
	emails   map[string]bool
	branches map[string]Branch
	settings map[string]BranchSettings
	staff    map[string]Staff
	pins     map[string]bool
	webUsers []BranchWebUser
	seq      int
}

func newMemStore() *memStore {
	return &memStore{
		umkms:    map[string]UMKM{},
		emails:   map[string]bool{},
		branches: map[string]Branch{},
		settings: map[string]BranchSettings{},
		staff:    map[string]Staff{},
		pins:     map[string]bool{},
	}
}

func (m *memStore) nextID(prefix string) string {
	m.seq++
	return fmt.Sprintf("%s-%d", prefix, m.seq)
}

func (m *memStore) CreateOwner(_ context.Context, name, email, _ string) (Owner, error) {
	if m.emails[email] {
		return Owner{}, ErrConflict
	}
	m.emails[email] = true
	return Owner{ID: m.nextID("user"), Name: name, Email: email, IsActive: true}, nil
}

func (m *memStore) ListOwners(_ context.Context) ([]Owner, error) {
	return []Owner{}, nil
}

func (m *memStore) CreateUMKM(_ context.Context, ownerID, name, phone, address string) (UMKM, error) {
	id := m.nextID("umkm")
	u := UMKM{ID: id, OwnerID: ownerID, Name: name, Phone: phone, Address: address, IsActive: true}
	m.umkms[id] = u
	return u, nil
}

func (m *memStore) ListOwnerUMKMs(_ context.Context, umkmIDs []string) ([]UMKM, error) {
	out := []UMKM{}
	for _, id := range umkmIDs {
		if u, ok := m.umkms[id]; ok {
			out = append(out, u)
		}
	}
	return out, nil
}

func (m *memStore) UpdateUMKM(_ context.Context, umkmID string, name, phone, address *string) (UMKM, error) {
	u, ok := m.umkms[umkmID]
	if !ok {
		return UMKM{}, ErrNotFound
	}
	if name != nil {
		u.Name = *name
	}
	if phone != nil {
		u.Phone = *phone
	}
	if address != nil {
		u.Address = *address
	}
	m.umkms[umkmID] = u
	return u, nil
}

func (m *memStore) ListUMKMs(_ context.Context) ([]UMKM, error) {
	out := make([]UMKM, 0, len(m.umkms))
	for _, u := range m.umkms {
		out = append(out, u)
	}
	return out, nil
}

func (m *memStore) GetUMKM(_ context.Context, id string) (UMKM, error) {
	u, ok := m.umkms[id]
	if !ok {
		return UMKM{}, ErrNotFound
	}
	return u, nil
}

func (m *memStore) SetUMKMStatus(_ context.Context, id string, active bool) error {
	u, ok := m.umkms[id]
	if !ok {
		return ErrNotFound
	}
	u.IsActive = active
	m.umkms[id] = u
	return nil
}

func (m *memStore) CreateBranch(_ context.Context, umkmID, name, address, phone string) (Branch, error) {
	id := m.nextID("branch")
	b := Branch{ID: id, UMKMID: umkmID, Name: name, Address: address, Phone: phone, IsActive: true}
	m.branches[id] = b
	m.settings[id] = BranchSettings{BranchID: id, StoreName: name, ReceiptPrefix: "INV", DailyReset: true, TaxName: "PPN", TaxRateBP: 1100}
	return b, nil
}

func (m *memStore) ListBranches(_ context.Context, umkmIDs []string) ([]Branch, error) {
	out := []Branch{}
	for _, b := range m.branches {
		if slices.Contains(umkmIDs, b.UMKMID) {
			out = append(out, b)
		}
	}
	return out, nil
}

func (m *memStore) GetBranch(_ context.Context, umkmID, branchID string) (Branch, error) {
	b, ok := m.branches[branchID]
	if !ok || b.UMKMID != umkmID {
		return Branch{}, ErrNotFound
	}
	return b, nil
}

func (m *memStore) UpdateBranch(ctx context.Context, umkmID, branchID, name, address, phone string, isActive *bool) (Branch, error) {
	b, err := m.GetBranch(ctx, umkmID, branchID)
	if err != nil {
		return Branch{}, err
	}
	if name != "" {
		b.Name = name
	}
	if isActive != nil {
		b.IsActive = *isActive
	}
	m.branches[branchID] = b
	return b, nil
}

func (m *memStore) GetBranchSettings(ctx context.Context, umkmID, branchID string) (BranchSettings, error) {
	if _, err := m.GetBranch(ctx, umkmID, branchID); err != nil {
		return BranchSettings{}, err
	}
	return m.settings[branchID], nil
}

func (m *memStore) UpsertBranchSettings(ctx context.Context, umkmID string, s BranchSettings) (BranchSettings, error) {
	if _, err := m.GetBranch(ctx, umkmID, s.BranchID); err != nil {
		return BranchSettings{}, err
	}
	m.settings[s.BranchID] = s
	return s, nil
}

func (m *memStore) CreateBranchWebUser(ctx context.Context, in CreateBranchWebUserInput) (string, error) {
	if _, err := m.GetBranch(ctx, in.UMKMID, in.BranchID); err != nil {
		return "", err
	}
	if m.emails[in.Email] {
		return "", ErrConflict
	}
	m.emails[in.Email] = true
	id := m.nextID("web")
	b := m.branches[in.BranchID]
	m.webUsers = append(m.webUsers, BranchWebUser{ID: id, BranchID: b.ID, BranchName: b.Name, UMKMID: b.UMKMID, Name: in.Name, Email: in.Email, IsActive: true})
	return id, nil
}

func (m *memStore) ListBranchWebUsers(_ context.Context, umkmIDs []string) ([]BranchWebUser, error) {
	out := []BranchWebUser{}
	for _, w := range m.webUsers {
		if slices.Contains(umkmIDs, w.UMKMID) {
			out = append(out, w)
		}
	}
	return out, nil
}

func (m *memStore) CreateStaff(ctx context.Context, in CreateStaffInput) (Staff, error) {
	if _, err := m.GetBranch(ctx, in.UMKMID, in.BranchID); err != nil {
		return Staff{}, err
	}
	key := in.BranchID + ":" + in.PINHash
	if m.pins[key] {
		return Staff{}, ErrConflict
	}
	m.pins[key] = true
	id := m.nextID("staff")
	st := Staff{ID: id, BranchID: in.BranchID, Name: in.Name, Role: in.Role, IsActive: true}
	m.staff[id] = st
	return st, nil
}

func (m *memStore) ListStaff(ctx context.Context, umkmID, branchID string) ([]Staff, error) {
	if _, err := m.GetBranch(ctx, umkmID, branchID); err != nil {
		return nil, err
	}
	var out []Staff
	for _, st := range m.staff {
		if st.BranchID == branchID {
			out = append(out, st)
		}
	}
	return out, nil
}

func (m *memStore) UpdateStaff(_ context.Context, umkmID, branchID, staffID, name, role string, isActive *bool) (Staff, error) {
	b, ok := m.branches[branchID]
	st, found := m.staff[staffID]
	if !ok || b.UMKMID != umkmID || !found || st.BranchID != branchID {
		return Staff{}, ErrNotFound
	}
	if name != "" {
		st.Name = name
	}
	if role != "" {
		st.Role = role
	}
	if isActive != nil {
		st.IsActive = *isActive
	}
	m.staff[staffID] = st
	return st, nil
}

func (m *memStore) UpdateStaffPIN(_ context.Context, umkmID, branchID, staffID, pinHash string) error {
	b, ok := m.branches[branchID]
	if !ok || b.UMKMID != umkmID {
		return ErrNotFound
	}
	if _, ok := m.staff[staffID]; !ok {
		return ErrNotFound
	}
	key := branchID + ":" + pinHash
	if m.pins[key] {
		return ErrConflict
	}
	m.pins[key] = true
	return nil
}

// UMKM IDs are UUIDs because POST /branches validates umkm_id as one.
const (
	m1 = "00000000-0000-0000-0000-000000000001"
	m2 = "00000000-0000-0000-0000-000000000002"
	m3 = "00000000-0000-0000-0000-000000000003"
)

func testLookup() tenancy.FakeLookup {
	return tenancy.FakeLookup{
		Owned: map[string][]string{"o-A": {m1, m2}, "o-B": {m3}, "o-1": {"umkm-1"}, "o-2": {"umkm-2"}},
		Branches: map[string][2]string{
			"b-3":      {m3, "o-B"},
			"branch-1": {"umkm-1", "o-1"},
			"branch-2": {"umkm-2", "o-2"},
		},
	}
}

func setupUMKMTest(t *testing.T) (*gin.Engine, *memStore, string) {
	t.Helper()
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := newMemStore()
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, testLookup(), secret).RegisterRoutes(r.Group("/api/v1"))
	return r, store, secret
}

func tok(t *testing.T, secret string, c authctx.Claims) string {
	t.Helper()
	s, err := authctx.GenerateToken(secret, c, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	return s
}

func do(t *testing.T, r *gin.Engine, token, method, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(method, path, bytes.NewBufferString(body))
	req.Header.Set("Authorization", "Bearer "+token)
	r.ServeHTTP(rec, req)
	return rec
}

func codeOf(rec *httptest.ResponseRecorder) string {
	var e struct {
		Code string `json:"code"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &e)
	return e.Code
}

func decodeData(t *testing.T, rec *httptest.ResponseRecorder, dst any) {
	t.Helper()
	var env struct {
		Data json.RawMessage `json:"data"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &env); err != nil {
		t.Fatal(err)
	}
	if err := json.Unmarshal(env.Data, dst); err != nil {
		t.Fatal(err)
	}
}

func TestAdminCreatesOwner(t *testing.T) {
	r, _, secret := setupUMKMTest(t)
	adminTok := tok(t, secret, authctx.Claims{UserID: "sa-1", Role: "superadmin"})
	ownerTok := tok(t, secret, authctx.Claims{UserID: "o-A", Role: "owner"})
	body := `{"name":"Budi","email":"budi@maju.id","password":"secret123"}`

	rec := do(t, r, adminTok, http.MethodPost, "/api/v1/admin/owners", body)
	if rec.Code != http.StatusCreated {
		t.Fatalf("expected 201, got %d: %s", rec.Code, rec.Body.String())
	}
	var got struct{ Role string }
	decodeData(t, rec, &got)
	if got.Role != "owner" {
		t.Fatalf("expected role owner, got %q", got.Role)
	}
	if rec := do(t, r, adminTok, http.MethodPost, "/api/v1/admin/owners", body); rec.Code != http.StatusConflict || codeOf(rec) != "CONFLICT" {
		t.Fatalf("duplicate email: expected 409 CONFLICT, got %d %s", rec.Code, codeOf(rec))
	}
	short := `{"name":"Ani","email":"ani@maju.id","password":"123"}`
	if rec := do(t, r, adminTok, http.MethodPost, "/api/v1/admin/owners", short); rec.Code != http.StatusUnprocessableEntity || codeOf(rec) != "VALIDATION_FAILED" {
		t.Fatalf("short password: expected 422 VALIDATION_FAILED, got %d %s", rec.Code, codeOf(rec))
	}
	if rec := do(t, r, ownerTok, http.MethodPost, "/api/v1/admin/owners", body); rec.Code != http.StatusForbidden {
		t.Fatalf("owner caller: expected 403, got %d", rec.Code)
	}
	if rec := do(t, r, adminTok, http.MethodGet, "/api/v1/admin/owners", ""); rec.Code != http.StatusOK {
		t.Fatalf("list owners: expected 200, got %d", rec.Code)
	}
}

func TestOwnerUMKMs(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	for _, id := range []string{m1, m2} {
		store.umkms[id] = UMKM{ID: id, OwnerID: "o-A", Name: "A", IsActive: true}
	}
	store.umkms[m3] = UMKM{ID: m3, OwnerID: "o-B", Name: "B", IsActive: true}
	ownerA := tok(t, secret, authctx.Claims{UserID: "o-A", Role: "owner"})

	rec := do(t, r, ownerA, http.MethodPost, "/api/v1/umkms", `{"name":"Kopi"}`)
	if rec.Code != http.StatusCreated {
		t.Fatalf("expected 201, got %d: %s", rec.Code, rec.Body.String())
	}
	var created UMKM
	decodeData(t, rec, &created)
	if created.OwnerID != "o-A" {
		t.Fatalf("expected owner_id o-A, got %q", created.OwnerID)
	}

	rec = do(t, r, ownerA, http.MethodGet, "/api/v1/umkms", "")
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
	var list []UMKM
	decodeData(t, rec, &list)
	if len(list) != 2 {
		t.Fatalf("expected the 2 UMKMs the lookup grants o-A, got %d", len(list))
	}
	for _, u := range list {
		if u.OwnerID != "o-A" {
			t.Fatalf("listed foreign UMKM %s", u.ID)
		}
	}

	if rec := do(t, r, ownerA, http.MethodPatch, "/api/v1/umkms/"+m3, `{"name":"X"}`); rec.Code != http.StatusNotFound {
		t.Fatalf("foreign PATCH: expected 404, got %d", rec.Code)
	}
	if rec := do(t, r, ownerA, http.MethodPatch, "/api/v1/umkms/"+m1, `{"name":"Baru"}`); rec.Code != http.StatusOK {
		t.Fatalf("own PATCH: expected 200, got %d", rec.Code)
	}
	if store.umkms[m1].Name != "Baru" {
		t.Fatalf("expected name updated, got %q", store.umkms[m1].Name)
	}
}

func TestOwnerBranchesScoped(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	ctx := context.Background()
	_, _ = store.CreateBranch(ctx, m1, "Cabang 1", "", "")
	_, _ = store.CreateBranch(ctx, m2, "Cabang 2", "", "")
	_, _ = store.CreateBranch(ctx, m3, "Cabang 3", "", "")
	ownerA := tok(t, secret, authctx.Claims{UserID: "o-A", Role: "owner"})

	rec := do(t, r, ownerA, http.MethodGet, "/api/v1/branches", "")
	var list []Branch
	decodeData(t, rec, &list)
	if rec.Code != http.StatusOK || len(list) != 2 {
		t.Fatalf("expected 200 with 2 branches, got %d with %d", rec.Code, len(list))
	}
	for _, b := range list {
		if b.UMKMID == m3 {
			t.Fatal("listed branch of foreign UMKM")
		}
	}

	for _, tc := range []struct {
		method, path, body string
		want               int
	}{
		{http.MethodGet, "/api/v1/branches?umkm_id=" + m3, "", http.StatusNotFound},
		{http.MethodGet, "/api/v1/branches?umkm_id=" + m1, "", http.StatusOK},
		{http.MethodPost, "/api/v1/branches", `{"umkm_id":"` + m3 + `","name":"X"}`, http.StatusNotFound},
		{http.MethodPost, "/api/v1/branches", `{"umkm_id":"bukan-uuid","name":"X"}`, http.StatusUnprocessableEntity},
		{http.MethodPost, "/api/v1/branches", `{"umkm_id":"` + m1 + `","name":"X"}`, http.StatusCreated},
		{http.MethodGet, "/api/v1/branches/b-3/settings", "", http.StatusNotFound},
	} {
		if rec := do(t, r, ownerA, tc.method, tc.path, tc.body); rec.Code != tc.want {
			t.Fatalf("%s %s: expected %d, got %d: %s", tc.method, tc.path, tc.want, rec.Code, rec.Body.String())
		}
	}

	noUMKM := tok(t, secret, authctx.Claims{UserID: "o-C", Role: "owner"})
	rec = do(t, r, noUMKM, http.MethodGet, "/api/v1/branches", "")
	if rec.Code != http.StatusOK {
		t.Fatalf("owner without UMKM: expected 200, got %d", rec.Code)
	}
	list = nil
	decodeData(t, rec, &list)
	if list == nil || len(list) != 0 {
		t.Fatalf("expected empty array, got %s", rec.Body.String())
	}
}

func TestOwnerGetsUMKMHint(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	store.umkms["umkm-1"] = UMKM{ID: "umkm-1", Name: "Warung", IsActive: true}
	owner := tok(t, secret, authctx.Claims{UserID: "o-1", Role: "owner"})
	admin := tok(t, secret, authctx.Claims{UserID: "ba-1", UMKMID: "umkm-1", BranchID: "branch-1", Role: "branch_admin"})
	if rec := do(t, r, owner, http.MethodGet, "/api/v1/umkm", ""); rec.Code != http.StatusBadRequest {
		t.Fatalf("owner: expected 400, got %d", rec.Code)
	}
	if rec := do(t, r, admin, http.MethodGet, "/api/v1/umkm", ""); rec.Code != http.StatusOK {
		t.Fatalf("branch_admin: expected 200, got %d", rec.Code)
	}
}

func TestOwnerBranchSettingsAndStaff(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	_, _ = store.CreateBranch(context.Background(), "umkm-1", "Cabang 1", "Jl. Merdeka", "0812")
	_, _ = store.CreateBranch(context.Background(), "umkm-2", "Cabang Lain", "Jl. Lain", "0813")

	owner1 := tok(t, secret, authctx.Claims{UserID: "o-1", UMKMID: "umkm-1", Role: "owner"})
	branchAdmin1 := tok(t, secret, authctx.Claims{UserID: "ba-1", UMKMID: "umkm-1", BranchID: "branch-1", Role: "branch_admin"})

	// Owner 1 cannot access umkm-2's branch -> 404
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/api/v1/branches/branch-2/settings", nil)
	req.Header.Set("Authorization", "Bearer "+owner1)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusNotFound || codeOf(rec) != "NOT_FOUND" {
		t.Fatalf("expected 404 NOT_FOUND for cross-tenant branch, got %d %s", rec.Code, codeOf(rec))
	}

	// Branch admin can read own branch settings -> 200
	rec = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/api/v1/branches/branch-1/settings", nil)
	req.Header.Set("Authorization", "Bearer "+branchAdmin1)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}

	// Owner creates staff with PIN -> 201, duplicate PIN -> 409
	staffBody := `{"name":"Andi","role":"cashier","pin":"1234"}`
	rec = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/api/v1/branches/branch-1/staff", bytes.NewBufferString(staffBody))
	req.Header.Set("Authorization", "Bearer "+owner1)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusCreated {
		t.Fatalf("expected 201, got %d: %s", rec.Code, rec.Body.String())
	}

	rec = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/api/v1/branches/branch-1/staff", bytes.NewBufferString(staffBody))
	req.Header.Set("Authorization", "Bearer "+owner1)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusConflict {
		t.Fatalf("expected 409 on duplicate PIN, got %d", rec.Code)
	}

	// Owner deactivates staff -> 200, invalid role -> 400, foreign branch -> 404
	for _, tc := range []struct {
		path, body string
		want       int
	}{
		{"/api/v1/branches/branch-1/staff/staff-3", `{"is_active":false}`, http.StatusOK},
		{"/api/v1/branches/branch-1/staff/staff-3", `{"role":"owner"}`, http.StatusUnprocessableEntity},
		{"/api/v1/branches/branch-2/staff/staff-3", `{"is_active":false}`, http.StatusNotFound},
	} {
		rec = httptest.NewRecorder()
		req = httptest.NewRequest(http.MethodPatch, tc.path, bytes.NewBufferString(tc.body))
		req.Header.Set("Authorization", "Bearer "+owner1)
		r.ServeHTTP(rec, req)
		if rec.Code != tc.want {
			t.Fatalf("PATCH %s %s: expected %d, got %d", tc.path, tc.body, tc.want, rec.Code)
		}
	}
	if store.staff["staff-3"].IsActive {
		t.Fatal("expected staff-3 to be deactivated")
	}
}

func TestSuperadminListUMKMBranches(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	store.umkms["umkm-1"] = UMKM{ID: "umkm-1", Name: "Warung", IsActive: true}
	_, _ = store.CreateBranch(context.Background(), "umkm-1", "Cabang 1", "", "")
	adminTok := tok(t, secret, authctx.Claims{UserID: "sa-1", Role: "superadmin"})

	for path, want := range map[string]int{
		"/api/v1/admin/umkms/umkm-1/branches":  http.StatusOK,
		"/api/v1/admin/umkms/missing/branches": http.StatusNotFound,
	} {
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, path, nil)
		req.Header.Set("Authorization", "Bearer "+adminTok)
		r.ServeHTTP(rec, req)
		if rec.Code != want {
			t.Fatalf("GET %s: expected %d, got %d", path, want, rec.Code)
		}
	}
}

func TestOwnerUMKMListIncludesBranches(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	store.umkms[m1] = UMKM{ID: m1, OwnerID: "o-A", Name: "A", IsActive: true}
	store.umkms[m2] = UMKM{ID: m2, OwnerID: "o-A", Name: "B", IsActive: true}
	store.branches["b-1"] = Branch{ID: "b-1", UMKMID: m1, Name: "Sudirman"}
	store.branches["b-3"] = Branch{ID: "b-3", UMKMID: m3, Name: "Other owner"}

	rec := do(t, r, tok(t, secret, authctx.Claims{UserID: "o-A", Role: "owner"}), http.MethodGet, "/api/v1/umkms", "")
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	var list []struct {
		ID       string    `json:"id"`
		Branches *[]Branch `json:"branches"`
	}
	decodeData(t, rec, &list)
	got := map[string][]string{}
	for _, u := range list {
		if u.Branches == nil {
			t.Fatalf("%s: branches must be an array, got null or missing", u.ID)
		}
		got[u.ID] = []string{}
		for _, b := range *u.Branches {
			got[u.ID] = append(got[u.ID], b.ID)
		}
	}
	if len(got) != 2 || !slices.Equal(got[m1], []string{"b-1"}) || len(got[m2]) != 0 {
		t.Fatalf("unexpected branches per UMKM: %v", got)
	}
}

func TestOwnerUMKMBlankName(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	store.umkms[m1] = UMKM{ID: m1, OwnerID: "o-A", Name: "A", IsActive: true}
	ownerA := tok(t, secret, authctx.Claims{UserID: "o-A", Role: "owner"})

	for _, tc := range []struct{ method, path string }{
		{http.MethodPost, "/api/v1/umkms"},
		{http.MethodPatch, "/api/v1/umkms/" + m1},
	} {
		rec := do(t, r, ownerA, tc.method, tc.path, `{"name":"   "}`)
		if rec.Code != http.StatusUnprocessableEntity {
			t.Fatalf("%s blank name: expected 422, got %d: %s", tc.method, rec.Code, rec.Body.String())
		}
		var got struct {
			Code   string              `json:"code"`
			Errors map[string][]string `json:"errors"`
		}
		if err := json.Unmarshal(rec.Body.Bytes(), &got); err != nil {
			t.Fatal(err)
		}
		if got.Code != "VALIDATION_FAILED" || len(got.Errors["name"]) == 0 {
			t.Fatalf("%s blank name: expected errors.name, got %s", tc.method, rec.Body.String())
		}
	}
	if store.umkms[m1].Name != "A" {
		t.Fatalf("blank PATCH changed name to %q", store.umkms[m1].Name)
	}
	if rec := do(t, r, ownerA, http.MethodPatch, "/api/v1/umkms/"+m1, `{"phone":"0812"}`); rec.Code != http.StatusOK {
		t.Fatalf("PATCH without name: expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
}

func TestOwnerUMKMListSendsZeroBranchCount(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	store.umkms[m1] = UMKM{ID: m1, OwnerID: "o-A", Name: "A", IsActive: true}
	ownerA := tok(t, secret, authctx.Claims{UserID: "o-A", Role: "owner"})

	rec := do(t, r, ownerA, http.MethodGet, "/api/v1/umkms", "")
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
	if !strings.Contains(rec.Body.String(), `"branch_count":0`) {
		t.Fatalf(`expected "branch_count":0 in %s`, rec.Body.String())
	}
}

func TestOwnerListsOwnBranchAdmins(t *testing.T) {
	r, store, secret := setupUMKMTest(t)
	ctx := context.Background()
	b1, _ := store.CreateBranch(ctx, m1, "Cabang 1", "", "")
	b3, _ := store.CreateBranch(ctx, m3, "Cabang 3", "", "")
	_, _ = store.CreateBranchWebUser(ctx, CreateBranchWebUserInput{UMKMID: m1, BranchID: b1.ID, Name: "Siti", Email: "siti@a.id"})
	_, _ = store.CreateBranchWebUser(ctx, CreateBranchWebUserInput{UMKMID: m3, BranchID: b3.ID, Name: "Rina", Email: "rina@b.id"})
	ownerA := tok(t, secret, authctx.Claims{UserID: "o-A", Role: "owner"})

	rec := do(t, r, ownerA, http.MethodGet, "/api/v1/web-users", "")
	var list []BranchWebUser
	decodeData(t, rec, &list)
	if rec.Code != http.StatusOK || len(list) != 1 || list[0].Email != "siti@a.id" || list[0].BranchName != "Cabang 1" {
		t.Fatalf("expected only own branch admin, got %d %+v", rec.Code, list)
	}
	if rec := do(t, r, ownerA, http.MethodGet, "/api/v1/web-users?umkm_id="+m3, ""); rec.Code != http.StatusNotFound {
		t.Fatalf("foreign umkm_id: expected 404, got %d", rec.Code)
	}
	noUMKM := tok(t, secret, authctx.Claims{UserID: "o-C", Role: "owner"})
	rec = do(t, r, noUMKM, http.MethodGet, "/api/v1/web-users", "")
	var raw json.RawMessage
	decodeData(t, rec, &raw)
	if rec.Code != http.StatusOK || string(raw) != "[]" {
		t.Fatalf("owner without UMKM: expected 200 [], got %d %s", rec.Code, rec.Body.String())
	}
	admin := tok(t, secret, authctx.Claims{UserID: "a-1", Role: "branch_admin", UMKMID: m1, BranchID: b1.ID})
	if rec := do(t, r, admin, http.MethodGet, "/api/v1/web-users", ""); rec.Code != http.StatusForbidden {
		t.Fatalf("branch_admin: expected 403, got %d", rec.Code)
	}
}
