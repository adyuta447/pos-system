package licensing

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"mime/multipart"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/authctx"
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
	seq           int
	lastFilter    Filter   // last filter passed to ListLicenses
	notifCalls    int      // number of ListNotifications calls
	lastNotifIDs  []string // umkmIDs passed to the last ListNotifications call
}

func newMemStore() *memStore {
	return &memStore{
		branchUMKM:    map[string]string{b1: m1, b2: m2, b3: m3},
		subs:          map[string]Subscription{},
		licenses:      map[string]License{},
		notifications: map[string]Notification{},
		notifUMKM:     map[string]string{},
	}
}

func (m *memStore) nextID(prefix string) string {
	m.seq++
	return fmt.Sprintf("%s-%d", prefix, m.seq)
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
			out = append(out, s)
		}
	}
	return out, nil
}

func (m *memStore) ConfirmSubscription(_ context.Context, id, _, _, licenseKey string, durationDays int) (License, error) {
	s, ok := m.subs[id]
	if !ok {
		return License{}, ErrNotFound
	}
	if s.Status != "pending" {
		return License{}, ErrInvalidState
	}
	s.Status = "confirmed"
	m.subs[id] = s
	l := License{ID: m.nextID("lic"), UMKMID: s.UMKMID, BranchID: s.BranchID, SubscriptionID: id, LicenseKey: licenseKey, Status: "unused", DurationDays: durationDays}
	m.licenses[l.ID] = l
	return l, nil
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

func (m *memStore) ActivateLicense(_ context.Context, umkmID, branchID, key string) (License, error) {
	if m.branchUMKM[branchID] != umkmID {
		return License{}, ErrNotFound
	}
	for id, l := range m.licenses {
		if l.LicenseKey != key || l.BranchID != branchID {
			continue
		}
		if l.Status != "unused" {
			return License{}, ErrInvalidState
		}
		now := time.Now()
		exp := now.AddDate(0, 0, l.DurationDays)
		l.Status, l.ActivatedAt, l.ExpiresAt = "active", &now, &exp
		m.licenses[id] = l
		return l, nil
	}
	return License{}, ErrNotFound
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
	NewModule(store, lookup, secret, ModuleConfig{UploadDir: t.TempDir()}).RegisterRoutes(r.Group("/api/v1"))
	return r, store, secret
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

func TestSubscriptionToActivationFlow(t *testing.T) {
	r, _, secret := setup(t)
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

	// Owner cannot confirm -> 403; superadmin confirms with empty body -> 200 + key; confirm again -> 409
	if rec := do(t, r, owner, http.MethodPatch, confirmPath, ""); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403, got %d", rec.Code)
	}
	rec = do(t, r, admin, http.MethodPatch, confirmPath, "")
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", rec.Code, rec.Body.String())
	}
	var confirmed struct {
		Data License `json:"data"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &confirmed)
	if confirmed.Data.DurationDays != defaultDurationDays || confirmed.Data.Status != "unused" {
		t.Fatalf("unexpected license: %+v", confirmed.Data)
	}
	if rec := do(t, r, admin, http.MethodPatch, confirmPath, ""); rec.Code != http.StatusConflict {
		t.Fatalf("expected 409 on double confirm, got %d", rec.Code)
	}
	if rec := do(t, r, admin, http.MethodPatch, "/api/v1/admin/subscriptions/"+sub.Data.ID+"/reject", `{"notes":"late"}`); rec.Code != http.StatusConflict {
		t.Fatalf("expected 409 rejecting a confirmed payment, got %d", rec.Code)
	}

	// Owner activates: wrong key -> 404; lowercase key accepted -> 200; reuse -> 409
	if rec := do(t, r, owner, http.MethodPost, "/api/v1/branches/"+b1+"/licenses/activate", `{"license_key":"AAAA-BBBB-CCCC-DDDD"}`); rec.Code != http.StatusNotFound {
		t.Fatalf("expected 404 for unknown key, got %d", rec.Code)
	}
	body := fmt.Sprintf(`{"license_key":" %s "}`, bytes.ToLower([]byte(confirmed.Data.LicenseKey)))
	if rec := do(t, r, owner, http.MethodPost, "/api/v1/branches/"+b1+"/licenses/activate", body); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 on activation, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := do(t, r, owner, http.MethodPost, "/api/v1/branches/"+b1+"/licenses/activate", body); rec.Code != http.StatusConflict {
		t.Fatalf("expected 409 on reused key, got %d", rec.Code)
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
		t.Fatalf("expected active_until after activation, got %d: %s", rec.Code, rec.Body.String())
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
	if rec := do(t, r, admin, http.MethodGet, "/api/v1/admin/subscriptions?status=paid", ""); rec.Code != http.StatusBadRequest {
		t.Fatalf("expected 400 for unknown status, got %d", rec.Code)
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
	if rec := do(t, r, owner, http.MethodPost, "/api/v1/branches/"+b3+"/licenses/activate", `{"license_key":"AAAA-BBBB-CCCC-DDDD"}`); rec.Code != http.StatusNotFound {
		t.Fatalf("activate on foreign branch: expected 404, got %d", rec.Code)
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

func TestGenerateLicenseKeyFormat(t *testing.T) {
	re := regexp.MustCompile(`^[A-Z2-7]{4}-[A-Z2-7]{4}-[A-Z2-7]{4}-[A-Z2-7]{4}$`)
	seen := map[string]bool{}
	for range 100 {
		k, err := generateLicenseKey()
		if err != nil || !re.MatchString(k) || seen[k] {
			t.Fatalf("bad or duplicate key %q (err %v)", k, err)
		}
		seen[k] = true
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
