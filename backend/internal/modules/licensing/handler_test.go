package licensing

import (
	"bytes"
	"context"
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"mime/multipart"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"

	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/licensekey"
	"pos-system/backend/internal/platform/tenancy"
)

const (
	m1 = "11111111-1111-1111-1111-111111111111"
	m2 = "22222222-2222-2222-2222-222222222222"
	m3 = "33333333-3333-3333-3333-333333333333"
	b1 = "aaaaaaaa-0000-0000-0000-000000000001"
	b2 = "aaaaaaaa-0000-0000-0000-000000000002"
	b3 = "aaaaaaaa-0000-0000-0000-000000000003"
)

// lookup: owner o-1 owns m1 (branch b1) and m2 (branch b2); o-2 owns m3 (branch b3); o-3 owns nothing.
var lookup = tenancy.FakeLookup{
	Owned:    map[string][]string{"o-1": {m1, m2}, "o-2": {m3}},
	Branches: map[string][2]string{b1: {m1, "o-1"}, b2: {m2, "o-1"}, b3: {m3, "o-2"}},
}

type memStore struct {
	branchUMKM    map[string]string // branch_id -> umkm_id
	subs          map[string]Subscription
	licenses      map[string]License
	notifications map[string]Notification
	notifUMKM     map[string]string
	lastFilter    Filter          // last filter passed to ListLicenses
	notifCalls    int             // number of ListNotifications calls
	lastNotifIDs  []string        // umkmIDs passed to the last ListNotifications call
	inactive      map[string]bool // branch_id or umkm_id -> is_active = false
}

func newMemStore() *memStore {
	return &memStore{
		branchUMKM:    map[string]string{b1: m1, b2: m2, b3: m3},
		subs:          map[string]Subscription{},
		licenses:      map[string]License{},
		notifications: map[string]Notification{},
		notifUMKM:     map[string]string{},
		inactive:      map[string]bool{},
	}
}

func (m *memStore) FindLicenseForVerify(_ context.Context, key string) (VerifyRecord, error) {
	for _, l := range m.licenses {
		if l.LicenseKey == key {
			return VerifyRecord{License: l, BranchName: "Cabang " + l.BranchID[len(l.BranchID)-1:], UMKMName: "UMKM " + l.UMKMID[:1],
				BranchActive: !m.inactive[l.BranchID], UMKMActive: !m.inactive[l.UMKMID]}, nil
		}
	}
	return VerifyRecord{}, ErrNotFound
}

func (m *memStore) MarkLicenseActivated(_ context.Context, licenseID string) error {
	l, ok := m.licenses[licenseID]
	if !ok {
		return ErrNotFound
	}
	if l.ActivatedAt == nil {
		t := now()
		l.ActivatedAt = &t
		m.licenses[licenseID] = l
	}
	return nil
}

func (m *memStore) CreateSubscription(_ context.Context, in CreateSubscriptionInput) (Subscription, error) {
	if m.branchUMKM[in.BranchID] != in.UMKMID {
		return Subscription{}, ErrNotFound
	}
	sub := Subscription{ID: in.ID, UMKMID: in.UMKMID, BranchID: in.BranchID, Amount: 30000, PaymentMethod: in.PaymentMethod,
		PaymentProofURL: in.PaymentProofURL, HasProof: in.PaymentProofURL != "", Status: "pending"}
	m.subs[sub.ID] = sub
	return sub, nil
}

func (m *memStore) HasPendingSubscription(_ context.Context, branchID string) (bool, error) {
	for _, s := range m.subs {
		if s.BranchID == branchID && s.Status == "pending" {
			return true, nil
		}
	}
	return false, nil
}

func (m *memStore) GetSubscription(_ context.Context, id string) (Subscription, error) {
	s, ok := m.subs[id]
	if !ok {
		return Subscription{}, ErrNotFound
	}
	return s, nil
}

func (m *memStore) ListSubscriptions(_ context.Context, f Filter) ([]Subscription, error) {
	out := []Subscription{}
	for _, s := range m.subs {
		if (f.UMKMID == "" || s.UMKMID == f.UMKMID) && (f.BranchID == "" || s.BranchID == f.BranchID) && (f.Status == "" || s.Status == f.Status) {
			for _, l := range m.licenses { // mirrors the LEFT JOIN on branch_licenses
				if l.SubscriptionID == s.ID {
					s.LicenseKey, s.ExpiresAt, s.LicenseStatus = l.LicenseKey, l.ExpiresAt, l.Status
				}
			}
			out = append(out, s)
		}
	}
	return out, nil
}

func (m *memStore) ConfirmSubscription(_ context.Context, in ConfirmInput) (License, error) {
	id := in.SubscriptionID
	s, ok := m.subs[id]
	if !ok {
		return License{}, ErrNotFound
	}
	if s.Status != "pending" {
		return License{}, ErrInvalidState
	}
	s.Status = "confirmed"
	m.subs[id] = s
	exp := in.ExpiresAt
	l := License{ID: in.LicenseID, UMKMID: s.UMKMID, BranchID: s.BranchID, SubscriptionID: id, LicenseKey: in.LicenseKey,
		Status: "active", DurationDays: in.DurationDays, ExpiresAt: &exp}
	m.licenses[l.ID] = l
	return l, nil
}

func (m *memStore) LatestExpiry(_ context.Context, branchID string) (*time.Time, error) {
	var latest *time.Time
	for _, l := range m.licenses {
		if l.BranchID == branchID && l.Status != "revoked" && l.ExpiresAt != nil && (latest == nil || l.ExpiresAt.After(*latest)) {
			latest = l.ExpiresAt
		}
	}
	return latest, nil
}

func (m *memStore) RejectSubscription(_ context.Context, id, _, notes string) error {
	s, ok := m.subs[id]
	if !ok {
		return ErrNotFound
	}
	if s.Status != "pending" {
		return ErrInvalidState
	}
	s.Status, s.Notes = "rejected", notes
	m.subs[id] = s
	return nil
}

func (m *memStore) ListLicenses(_ context.Context, f Filter) ([]License, error) {
	m.lastFilter = f
	out := []License{}
	for _, l := range m.licenses {
		if (f.UMKMID == "" || l.UMKMID == f.UMKMID) && (f.BranchID == "" || l.BranchID == f.BranchID) {
			out = append(out, l)
		}
	}
	return out, nil
}

func (m *memStore) RevokeLicense(_ context.Context, id string) error {
	l, ok := m.licenses[id]
	if !ok {
		return ErrNotFound
	}
	if l.Status != "unused" && l.Status != "active" {
		return ErrInvalidState
	}
	l.Status = "revoked"
	m.licenses[id] = l
	return nil
}

func (m *memStore) ListNotifications(_ context.Context, umkmIDs []string) ([]Notification, error) {
	m.notifCalls++
	m.lastNotifIDs = umkmIDs
	out := []Notification{}
	for id, n := range m.notifications {
		if slices.Contains(umkmIDs, m.notifUMKM[id]) {
			out = append(out, n)
		}
	}
	return out, nil
}

func (m *memStore) MarkNotificationRead(_ context.Context, umkmIDs []string, id string) error {
	n, ok := m.notifications[id]
	if !ok || !slices.Contains(umkmIDs, m.notifUMKM[id]) {
		return ErrNotFound
	}
	now := time.Now()
	n.ReadAt = &now
	m.notifications[id] = n
	return nil
}

func setup(t *testing.T) (*gin.Engine, *memStore, string) {
	t.Helper()
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	store := newMemStore()
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(store, lookup, secret, ModuleConfig{UploadDir: t.TempDir(), SigningKey: testKey(t)}).RegisterRoutes(r.Group("/api/v1"))
	pinToday(t)
	return r, store, secret
}

func testKey(t *testing.T) ed25519.PrivateKey {
	t.Helper()
	k, err := licensekey.PrivateKeyFromSeed(licensekey.DevSeed)
	if err != nil {
		t.Fatal(err)
	}
	return k
}

// pinToday fixes the clock at 2026-11-30 20:00 UTC, which is already 2026-12-01 in WIB.
func pinToday(t *testing.T) {
	t.Helper()
	orig := now
	now = func() time.Time { return time.Date(2026, 11, 30, 20, 0, 0, 0, time.UTC) }
	t.Cleanup(func() { now = orig })
}

var pngProof = []byte("\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR")

// upload posts a multipart payment form; an empty method or nil file omits that part.
func upload(t *testing.T, r *gin.Engine, token, branchID, method string, file []byte) *httptest.ResponseRecorder {
	t.Helper()
	var body bytes.Buffer
	w := multipart.NewWriter(&body)
	if method != "" {
		_ = w.WriteField("payment_method", method)
	}
	if file != nil {
		fw, err := w.CreateFormFile("proof", "bukti.png")
		if err != nil {
			t.Fatal(err)
		}
		_, _ = fw.Write(file)
	}
	_ = w.Close()
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodPost, "/api/v1/branches/"+branchID+"/subscriptions", &body)
	req.Header.Set("Content-Type", w.FormDataContentType())
	req.Header.Set("Authorization", "Bearer "+token)
	r.ServeHTTP(rec, req)
	return rec
}

func TestUploadAndDownloadProof(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	dir := t.TempDir()
	r := gin.New()
	r.Use(apperr.Middleware())
	NewModule(newMemStore(), lookup, secret, ModuleConfig{UploadDir: dir}).RegisterRoutes(r.Group("/api/v1"))
	owner := tok(t, secret, authctx.Claims{UserID: "o-1", Role: "owner"})
	other := tok(t, secret, authctx.Claims{UserID: "o-2", Role: "owner"})
	admin := tok(t, secret, authctx.Claims{UserID: "sa-1", Role: "superadmin"})

	// Validation and scope fail before anything is stored.
	if rec := upload(t, r, owner, b1, "transfer", []byte("<html><body>x</body></html>")); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("HTML named .png: expected 422, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := upload(t, r, owner, b1, "transfer", nil); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("no file: expected 422, got %d", rec.Code)
	}
	if rec := upload(t, r, owner, b1, "cash", pngProof); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("payment_method=cash: expected 422, got %d", rec.Code)
	} else if code, fields := envelope(t, rec); code != "VALIDATION_FAILED" || len(fields["payment_method"]) == 0 {
		t.Fatalf("payment_method=cash: expected errors.payment_method, got %s %v", code, fields)
	}
	if rec := upload(t, r, owner, b1, "transfer", nil); true {
		if _, fields := envelope(t, rec); len(fields["proof"]) == 0 {
			t.Fatalf("missing proof: expected errors.proof, got %s", rec.Body.String())
		}
	}
	if rec := upload(t, r, owner, b3, "transfer", pngProof); rec.Code != http.StatusNotFound {
		t.Fatalf("foreign branch: expected 404, got %d", rec.Code)
	}

	rec := upload(t, r, owner, b1, "transfer", pngProof)
	if rec.Code != http.StatusCreated {
		t.Fatalf("expected 201, got %d: %s", rec.Code, rec.Body.String())
	}
	if strings.Contains(rec.Body.String(), "payment_proof_url") {
		t.Fatalf("payment_proof_url must not be exposed: %s", rec.Body.String())
	}
	var created struct {
		Data struct {
			ID       string `json:"id"`
			HasProof bool   `json:"has_proof"`
		} `json:"data"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &created)
	if !created.Data.HasProof {
		t.Fatalf("expected has_proof true: %s", rec.Body.String())
	}
	if got, err := os.ReadFile(filepath.Join(dir, "subscriptions", created.Data.ID+".png")); err != nil || !bytes.Equal(got, pngProof) {
		t.Fatalf("stored proof missing or wrong: %v", err)
	}

	rec = upload(t, r, owner, b1, "qris", pngProof)
	if rec.Code != http.StatusConflict || !strings.Contains(rec.Body.String(), `"Payment already pending"`) {
		t.Fatalf("second pending: expected 409 Payment already pending, got %d: %s", rec.Code, rec.Body.String())
	}

	proofPath := "/api/v1/subscriptions/" + created.Data.ID + "/proof"
	for _, who := range []string{owner, admin} {
		rec := do(t, r, who, http.MethodGet, proofPath, "")
		if rec.Code != http.StatusOK || !bytes.Equal(rec.Body.Bytes(), pngProof) {
			t.Fatalf("download: expected 200 with proof, got %d: %s", rec.Code, rec.Body.String())
		}
		h := rec.Header()
		if h.Get("Content-Type") != "image/png" || h.Get("Content-Disposition") != "inline" || h.Get("X-Content-Type-Options") != "nosniff" {
			t.Fatalf("unexpected headers: %v", h)
		}
	}
	if rec := do(t, r, other, http.MethodGet, proofPath, ""); rec.Code != http.StatusNotFound {
		t.Fatalf("other owner download: expected 404, got %d", rec.Code)
	}
	if rec := do(t, r, admin, http.MethodGet, "/api/v1/subscriptions/"+b2+"/proof", ""); rec.Code != http.StatusNotFound {
		t.Fatalf("unknown subscription: expected 404, got %d", rec.Code)
	}
}

func TestUploadRejectsOversizedBody(t *testing.T) {
	r, store, secret := setup(t)
	owner := tok(t, secret, authctx.Claims{UserID: "o-1", Role: "owner"})
	big := append(append([]byte{}, pngProof...), make([]byte, 7<<20)...)
	if rec := upload(t, r, owner, b1, "transfer", big); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422 for oversized body, got %d: %s", rec.Code, rec.Body.String())
	}
	if len(store.subs) != 0 {
		t.Fatalf("no subscription expected, got %d", len(store.subs))
	}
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

func TestSubscriptionConfirmFlow(t *testing.T) {
	r, store, secret := setup(t)
	owner := tok(t, secret, authctx.Claims{UserID: "o-1", Role: "owner"})
	admin := tok(t, secret, authctx.Claims{UserID: "sa-1", Role: "superadmin"})

	// Owner reports payment for own branch -> 201; missing method -> 422
	if rec := upload(t, r, owner, b1, "", pngProof); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422 without payment_method, got %d", rec.Code)
	}
	rec := upload(t, r, owner, b1, "transfer", pngProof)
	if rec.Code != http.StatusCreated {
		t.Fatalf("expected 201, got %d: %s", rec.Code, rec.Body.String())
	}
	var sub struct {
		Data Subscription `json:"data"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &sub)
	confirmPath := "/api/v1/admin/subscriptions/" + sub.Data.ID + "/confirm"

	// Today in WIB is 2026-12-01 (see pinToday): valid range is 2026-12-02 .. 2027-12-02.
	if rec := do(t, r, owner, http.MethodPatch, confirmPath, `{"expires_at":"2026-12-31"}`); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403, got %d", rec.Code)
	}
	for _, body := range []string{``, `{}`, `{"expires_at":"2026-12-01"}`, `{"expires_at":"2027-12-03"}`, `{"expires_at":"30-11-2026"}`} {
		rec := do(t, r, admin, http.MethodPatch, confirmPath, body)
		if _, fields := envelope(t, rec); rec.Code != http.StatusUnprocessableEntity || len(fields["expires_at"]) == 0 {
			t.Fatalf("body %q: expected 422 with errors.expires_at, got %d: %s", body, rec.Code, rec.Body.String())
		}
	}
	if rec := do(t, r, admin, http.MethodPatch, "/api/v1/admin/subscriptions/"+b2+"/confirm", `{"expires_at":"2026-12-31"}`); rec.Code != http.StatusNotFound {
		t.Fatalf("unknown subscription: expected 404, got %d", rec.Code)
	}

	rec = do(t, r, admin, http.MethodPatch, confirmPath, `{"expires_at":"2026-12-31","notes":"ok"}`)
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	var confirmed struct {
		Data License `json:"data"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &confirmed)
	l := confirmed.Data
	if !strings.HasPrefix(l.LicenseKey, "POS1.") || l.Status != "active" || l.DurationDays != 30 || l.ActivatedAt != nil {
		t.Fatalf("unexpected license: %+v", l)
	}
	wantExp := time.Date(2026, 12, 31, 0, 0, 0, 0, wib)
	if l.ExpiresAt == nil || !l.ExpiresAt.Equal(wantExp) {
		t.Fatalf("expires_at: want %v, got %v", wantExp, l.ExpiresAt)
	}
	p, err := licensekey.Verify(testKey(t).Public().(ed25519.PublicKey), l.LicenseKey)
	if err != nil || p.BranchID != b1 || p.Expires != "2026-12-31" || p.LicenseID != l.ID {
		t.Fatalf("key payload %+v (err %v), license id %s", p, err, l.ID)
	}
	if store.licenses[l.ID].LicenseKey != l.LicenseKey {
		t.Fatalf("license not stored under its id %q", l.ID)
	}

	if rec := do(t, r, admin, http.MethodPatch, confirmPath, `{"expires_at":"2026-12-31"}`); rec.Code != http.StatusConflict || envCode(t, rec) != "INVALID_STATE" {
		t.Fatalf("expected 409 INVALID_STATE on double confirm, got %d %s", rec.Code, envCode(t, rec))
	}
	if rec := do(t, r, admin, http.MethodPatch, "/api/v1/admin/subscriptions/"+sub.Data.ID+"/reject", `{"notes":"late"}`); rec.Code != http.StatusConflict {
		t.Fatalf("expected 409 rejecting a confirmed payment, got %d", rec.Code)
	}

	// Owner sees the key and expiry in the payment history.
	rec = do(t, r, owner, http.MethodGet, "/api/v1/branches/"+b1+"/subscriptions", "")
	var hist struct {
		Data []Subscription `json:"data"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &hist)
	if rec.Code != http.StatusOK || len(hist.Data) != 1 || hist.Data[0].LicenseKey != l.LicenseKey ||
		hist.Data[0].ExpiresAt == nil || !hist.Data[0].ExpiresAt.Equal(wantExp) {
		t.Fatalf("history missing key/expiry: %d %s", rec.Code, rec.Body.String())
	}
	if hist.Data[0].LicenseStatus != "active" {
		t.Fatalf("license_status: want active, got %q", hist.Data[0].LicenseStatus)
	}

	// Branch licenses report the active period
	rec = do(t, r, owner, http.MethodGet, "/api/v1/branches/"+b1+"/licenses", "")
	var listed struct {
		Data struct {
			ActiveUntil *time.Time `json:"active_until"`
		} `json:"data"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &listed)
	if rec.Code != http.StatusOK || listed.Data.ActiveUntil == nil {
		t.Fatalf("expected active_until after confirmation, got %d: %s", rec.Code, rec.Body.String())
	}

	// The owner activation route is gone.
	if rec := do(t, r, owner, http.MethodPost, "/api/v1/branches/"+b1+"/licenses/activate", `{"license_key":"x"}`); rec.Code != http.StatusNotFound {
		t.Fatalf("activate route: expected 404, got %d", rec.Code)
	}

	// After revocation the owner's history shows the key as revoked.
	if rec := do(t, r, admin, http.MethodPatch, "/api/v1/admin/licenses/"+l.ID+"/revoke", ""); rec.Code != http.StatusOK {
		t.Fatalf("revoke: expected 200, got %d", rec.Code)
	}
	rec = do(t, r, owner, http.MethodGet, "/api/v1/branches/"+b1+"/subscriptions", "")
	_ = json.Unmarshal(rec.Body.Bytes(), &hist)
	if len(hist.Data) != 1 || hist.Data[0].LicenseStatus != "revoked" {
		t.Fatalf("history after revoke: %s", rec.Body.String())
	}
}

func TestDefaultExpiry(t *testing.T) {
	r, store, secret := setup(t)
	admin := tok(t, secret, authctx.Claims{UserID: "sa-1", Role: "superadmin"})
	owner := tok(t, secret, authctx.Claims{UserID: "o-1", Role: "owner"})
	const subID = "bbbbbbbb-0000-0000-0000-000000000001"
	store.subs[subID] = Subscription{ID: subID, UMKMID: m1, BranchID: b1, Status: "pending"}
	path := "/api/v1/admin/subscriptions/" + subID + "/default-expiry"

	get := func() string {
		t.Helper()
		rec := do(t, r, admin, http.MethodGet, path, "")
		var out struct {
			Data struct {
				ExpiresAt string `json:"expires_at"`
			} `json:"data"`
		}
		_ = json.Unmarshal(rec.Body.Bytes(), &out)
		if rec.Code != http.StatusOK {
			t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
		}
		return out.Data.ExpiresAt
	}

	// Today in WIB is 2026-12-01.
	if got := get(); got != "2026-12-31" {
		t.Fatalf("no license: want 2026-12-31, got %q", got)
	}
	exp := time.Date(2026, 12, 11, 0, 0, 0, 0, wib)
	revokedExp := time.Date(2027, 6, 1, 0, 0, 0, 0, wib)
	store.licenses["cccccccc-0000-0000-0000-000000000001"] = License{BranchID: b1, Status: "active", ExpiresAt: &exp}
	store.licenses["cccccccc-0000-0000-0000-000000000002"] = License{BranchID: b1, Status: "revoked", ExpiresAt: &revokedExp}
	if got := get(); got != "2027-01-10" {
		t.Fatalf("license until 2026-12-11: want 2027-01-10, got %q", got)
	}
	if rec := do(t, r, admin, http.MethodGet, "/api/v1/admin/subscriptions/"+b2+"/default-expiry", ""); rec.Code != http.StatusNotFound {
		t.Fatalf("unknown subscription: expected 404, got %d", rec.Code)
	}
	if rec := do(t, r, owner, http.MethodGet, path, ""); rec.Code != http.StatusForbidden {
		t.Fatalf("owner: expected 403, got %d", rec.Code)
	}
}

func TestRejectAndRevoke(t *testing.T) {
	r, store, secret := setup(t)
	admin := tok(t, secret, authctx.Claims{UserID: "sa-1", Role: "superadmin"})
	store.subs["sub-9"] = Subscription{ID: "sub-9", UMKMID: m1, BranchID: b1, Status: "pending"}
	store.licenses["lic-9"] = License{ID: "lic-9", UMKMID: m1, BranchID: b1, Status: "unused"}

	if rec := do(t, r, admin, http.MethodPatch, "/api/v1/admin/subscriptions/sub-9/reject", `{}`); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422 without reason, got %d", rec.Code)
	}
	if rec := do(t, r, admin, http.MethodPatch, "/api/v1/admin/subscriptions/sub-9/reject", `{"notes":"bukti tidak valid"}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
	if rec := do(t, r, admin, http.MethodGet, "/api/v1/admin/subscriptions?status=paid", ""); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422 for unknown status, got %d", rec.Code)
	} else if _, fields := envelope(t, rec); len(fields["status"]) == 0 {
		t.Fatalf("expected errors.status, got %s", rec.Body.String())
	}
	if rec := do(t, r, admin, http.MethodPatch, "/api/v1/admin/licenses/lic-9/revoke", ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
	if rec := do(t, r, admin, http.MethodPatch, "/api/v1/admin/licenses/lic-9/revoke", ""); rec.Code != http.StatusConflict {
		t.Fatalf("expected 409 revoking twice, got %d", rec.Code)
	}
}

func TestBranchLicensesScopedByOwnership(t *testing.T) {
	r, store, secret := setup(t)
	owner := tok(t, secret, authctx.Claims{UserID: "o-1", Role: "owner"})

	if rec := do(t, r, owner, http.MethodGet, "/api/v1/branches/"+b1+"/licenses", ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	if store.lastFilter.UMKMID != m1 || store.lastFilter.BranchID != b1 {
		t.Fatalf("expected filter {%s %s}, got %+v", m1, b1, store.lastFilter)
	}
	for _, path := range []string{"/subscriptions", "/licenses"} {
		if rec := do(t, r, owner, http.MethodGet, "/api/v1/branches/"+b3+path, ""); rec.Code != http.StatusNotFound {
			t.Fatalf("GET %s on foreign branch: expected 404, got %d", path, rec.Code)
		}
	}
}

func TestNotificationsAreTenantScoped(t *testing.T) {
	r, store, secret := setup(t)
	store.notifications["n-1"] = Notification{ID: "n-1", Title: "Langganan segera berakhir"}
	store.notifUMKM["n-1"] = m1
	store.notifications["n-3"] = Notification{ID: "n-3", Title: "Langganan segera berakhir"}
	store.notifUMKM["n-3"] = m3
	owner := tok(t, secret, authctx.Claims{UserID: "o-1", Role: "owner"})

	if rec := do(t, r, owner, http.MethodGet, "/api/v1/notifications", ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
	if !slices.Equal(store.lastNotifIDs, []string{m1, m2}) {
		t.Fatalf("expected store to receive [m1 m2], got %v", store.lastNotifIDs)
	}
	if rec := do(t, r, owner, http.MethodGet, "/api/v1/notifications?umkm_id="+m2, ""); rec.Code != http.StatusOK || !slices.Equal(store.lastNotifIDs, []string{m2}) {
		t.Fatalf("expected 200 narrowed to [m2], got %d %v", rec.Code, store.lastNotifIDs)
	}
	if rec := do(t, r, owner, http.MethodGet, "/api/v1/notifications?umkm_id="+m3, ""); rec.Code != http.StatusNotFound {
		t.Fatalf("expected 404 for unowned umkm_id, got %d", rec.Code)
	}
	if rec := do(t, r, owner, http.MethodPatch, "/api/v1/notifications/n-3/read", ""); rec.Code != http.StatusNotFound {
		t.Fatalf("expected 404 for another owner's notification, got %d", rec.Code)
	}
	if rec := do(t, r, owner, http.MethodPatch, "/api/v1/notifications/n-1/read", ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 for own notification, got %d", rec.Code)
	}

	// Owner with no UMKMs gets an empty list without touching the store.
	calls := store.notifCalls
	rec := do(t, r, tok(t, secret, authctx.Claims{UserID: "o-3", Role: "owner"}), http.MethodGet, "/api/v1/notifications", "")
	if rec.Code != http.StatusOK || !strings.Contains(rec.Body.String(), `"data":[]`) || store.notifCalls != calls {
		t.Fatalf("expected 200 data:[] without store call, got %d %s (calls %d->%d)", rec.Code, rec.Body.String(), calls, store.notifCalls)
	}
}

func TestActiveUntilIgnoresExpiredAndRevoked(t *testing.T) {
	now := time.Now()
	past, soon, later := now.Add(-time.Hour), now.Add(24*time.Hour), now.Add(48*time.Hour)
	got := activeUntil([]License{
		{Status: "active", ExpiresAt: &soon},
		{Status: "revoked", ExpiresAt: &later},
		{Status: "active", ExpiresAt: &past},
	}, now)
	if got == nil || !got.Equal(soon) {
		t.Fatalf("expected %v, got %v", soon, got)
	}
}

const lic1 = "cccccccc-0000-0000-0000-000000000001"

// issue signs a key for branch b1 expiring on exp and stores it as an active license.
func issue(t *testing.T, store *memStore, id, exp string) string {
	t.Helper()
	key, err := licensekey.Sign(testKey(t), licensekey.Payload{LicenseID: id, BranchID: b1, Expires: exp})
	if err != nil {
		t.Fatal(err)
	}
	store.licenses[id] = License{ID: id, UMKMID: m1, BranchID: b1, LicenseKey: key, Status: "active"}
	return key
}

// envelope decodes the error envelope of rec.
func envelope(t *testing.T, rec *httptest.ResponseRecorder) (code string, fields map[string][]string) {
	t.Helper()
	var e struct {
		Code   string              `json:"code"`
		Errors map[string][]string `json:"errors"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &e); err != nil {
		t.Fatalf("bad JSON %q: %v", rec.Body.String(), err)
	}
	return e.Code, e.Errors
}

func envCode(t *testing.T, rec *httptest.ResponseRecorder) string {
	t.Helper()
	code, _ := envelope(t, rec)
	return code
}

func verify(t *testing.T, r *gin.Engine, key string) (int, map[string]any) {
	t.Helper()
	body, _ := json.Marshal(map[string]string{"license_key": key})
	rec := do(t, r, "", http.MethodPost, "/api/v1/licenses/verify", string(body))
	var env map[string]any
	if err := json.Unmarshal(rec.Body.Bytes(), &env); err != nil {
		t.Fatalf("bad JSON %q: %v", rec.Body.String(), err)
	}
	return rec.Code, env
}

func TestVerifyLicense(t *testing.T) {
	r, store, secret := setup(t) // today is 2026-12-01 WIB
	key := issue(t, store, lic1, "2026-12-31")

	code, env := verify(t, r, key)
	if code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %v", code, env)
	}
	data := env["data"].(map[string]any)
	if data["branch_id"] != b1 || data["expires_at"] != "2026-12-31" || data["branch_name"] == "" || data["umkm_name"] == "" {
		t.Fatalf("unexpected data: %v", data)
	}
	if store.licenses[lic1].ActivatedAt == nil {
		t.Fatal("activated_at not set")
	}
	syncToken, _ := data["sync_token"].(string)
	dc, err := authctx.ParseToken(secret, syncToken)
	if err != nil {
		t.Fatalf("sync_token does not parse: %v (%q)", err, syncToken)
	}
	if dc.Role != "device" || dc.BranchID != b1 || dc.UMKMID != m1 || dc.LicenseID != lic1 {
		t.Fatalf("unexpected sync_token claims: %+v", dc)
	}

	// DeviceTokenTTL rule: the token lives until license expires_at (2026-12-31 00:00 WIB) + 90 days, counted from the
	// handler clock. GenerateToken stamps iat/exp with the real clock, so exp-iat is the TTL and mockNow+TTL is the
	// expiry in the pinned timeline. Parsing with the pinned clock also proves the token is valid at that time.
	var tc authctx.Claims
	if _, err := jwt.ParseWithClaims(syncToken, &tc, func(*jwt.Token) (any, error) { return []byte(secret), nil },
		jwt.WithTimeFunc(now), jwt.WithExpirationRequired()); err != nil {
		t.Fatalf("sync_token does not validate at the pinned clock: %v", err)
	}
	wantExp := time.Date(2026, 12, 31, 0, 0, 0, 0, wib).AddDate(0, 0, 90)
	gotExp := now().Add(tc.ExpiresAt.Sub(tc.IssuedAt.Time))
	if !gotExp.Equal(wantExp) {
		t.Fatalf("sync_token expiry = %v, want license expires_at + 90 days = %v", gotExp, wantExp)
	}

	// Payload from another signed key with this key's signature: tampered.
	other, _ := licensekey.Sign(testKey(t), licensekey.Payload{LicenseID: lic1, BranchID: b1, Expires: "2027-12-31"})
	ka, ko := strings.Split(key, "."), strings.Split(other, ".")
	tampered := ka[0] + "." + ko[1] + "." + ka[2]

	unknown, _ := licensekey.Sign(testKey(t), licensekey.Payload{LicenseID: "cccccccc-0000-0000-0000-000000000009", BranchID: b1, Expires: "2026-12-31"})

	for name, k := range map[string]string{"tampered": tampered, "unknown": unknown, "empty": "", "garbage": "POS1.x.y"} {
		code, env := verify(t, r, k)
		if code != http.StatusUnprocessableEntity || env["message"] != "Invalid license key" || env["code"] != "LICENSE_INVALID" {
			t.Errorf("%s: expected 422 Invalid license key, got %d %v", name, code, env["message"])
		}
	}
}

func TestVerifyLicenseRejections(t *testing.T) {
	cases := []struct {
		name, exp, want, wantCode string
		prep                     func(*memStore)
	}{
		{"revoked", "2026-12-31", "License revoked", "LICENSE_REVOKED", func(s *memStore) { l := s.licenses[lic1]; l.Status = "revoked"; s.licenses[lic1] = l }},
		{"expires today", "2026-12-01", "License expired", "LICENSE_EXPIRED", func(*memStore) {}},
		{"expired", "2026-11-15", "License expired", "LICENSE_EXPIRED", func(*memStore) {}},
		{"branch inactive", "2026-12-31", "Branch inactive", "BRANCH_INACTIVE", func(s *memStore) { s.inactive[b1] = true }},
		{"umkm inactive", "2026-12-31", "Branch inactive", "BRANCH_INACTIVE", func(s *memStore) { s.inactive[m1] = true }},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			r, store, _ := setup(t)
			key := issue(t, store, lic1, tc.exp)
			tc.prep(store)
			code, env := verify(t, r, key)
			if code != http.StatusForbidden || env["message"] != tc.want || env["code"] != tc.wantCode {
				t.Fatalf("expected 403 %q %s, got %d %v %v", tc.want, tc.wantCode, code, env["message"], env["code"])
			}
			if store.licenses[lic1].ActivatedAt != nil {
				t.Fatal("rejected key must not be activated")
			}
		})
	}
}

func TestVerifyRejectsBranchMismatch(t *testing.T) {
	r, store, _ := setup(t)
	key := issue(t, store, lic1, "2026-12-31")
	l := store.licenses[lic1]
	l.BranchID = b2
	store.licenses[lic1] = l
	if code, env := verify(t, r, key); code != http.StatusUnprocessableEntity || env["message"] != "Invalid license key" || env["code"] != "LICENSE_INVALID" {
		t.Fatalf("expected 422, got %d %v", code, env["message"])
	}
}

func TestPublicKey(t *testing.T) {
	r, _, _ := setup(t)
	rec := do(t, r, "", http.MethodGet, "/api/v1/licenses/public-key", "")
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body)
	}
	var env struct {
		Data struct {
			Algorithm string `json:"algorithm"`
			PublicKey string `json:"public_key"`
		} `json:"data"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &env); err != nil {
		t.Fatal(err)
	}
	pub, err := base64.StdEncoding.DecodeString(env.Data.PublicKey)
	if err != nil || len(pub) != ed25519.PublicKeySize || env.Data.Algorithm != "ed25519" {
		t.Fatalf("bad public key response: %+v (%v)", env.Data, err)
	}
	if !bytes.Equal(pub, testKey(t).Public().(ed25519.PublicKey)) {
		t.Fatal("public key does not match the signing key")
	}
}
