package app

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/config"
)

func TestHealth(t *testing.T) {
	t.Setenv("APP_ENV", "development")
	gin.SetMode(gin.TestMode)
	rec := httptest.NewRecorder()
	NewRouter(config.Load(), nil).ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/health", nil))
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
	var resp struct {
		Message string            `json:"message"`
		Data    map[string]string `json:"data"`
		Status  int               `json:"status"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &resp); err != nil {
		t.Fatalf("invalid json: %v", err)
	}
	if resp.Status != 200 || resp.Data["status"] != "ok" {
		t.Fatalf("unexpected envelope: %+v", resp)
	}
}

func TestCORSPreflight(t *testing.T) {
	t.Setenv("APP_ENV", "development")
	gin.SetMode(gin.TestMode)
	cfg := config.Load()
	cfg.CORSAllowedOrigins = []string{"http://localhost:3000"}
	h := NewRouter(cfg, nil)

	preflight := func(origin string) *httptest.ResponseRecorder {
		req := httptest.NewRequest(http.MethodOptions, "/api/v1/auth/login", nil)
		req.Header.Set("Origin", origin)
		req.Header.Set("Access-Control-Request-Method", "POST")
		rec := httptest.NewRecorder()
		h.ServeHTTP(rec, req)
		return rec
	}

	rec := preflight("http://localhost:3000")
	if rec.Code != http.StatusNoContent {
		t.Fatalf("expected 204, got %d", rec.Code)
	}
	if got := rec.Header().Get("Access-Control-Allow-Origin"); got != "http://localhost:3000" {
		t.Fatalf("allow-origin = %q", got)
	}
	if got := preflight("http://evil.test").Header().Get("Access-Control-Allow-Origin"); got != "" {
		t.Fatalf("disallowed origin got allow-origin %q", got)
	}
}

func TestErrorEnvelopeFromRouter(t *testing.T) {
	t.Setenv("APP_ENV", "development")
	gin.SetMode(gin.TestMode)
	h := NewRouter(config.Load(), nil)

	for _, tc := range []struct {
		method, path string
		status       int
		code         string
	}{
		{http.MethodGet, "/api/v1/does-not-exist", 404, "ROUTE_NOT_FOUND"},
		{http.MethodDelete, "/health", 405, "METHOD_NOT_ALLOWED"},
		{http.MethodGet, "/api/v1/transactions/not-a-uuid", 404, "NOT_FOUND"},
		{http.MethodGet, "/api/v1/transactions", 401, "UNAUTHENTICATED"},
	} {
		rec := httptest.NewRecorder()
		h.ServeHTTP(rec, httptest.NewRequest(tc.method, tc.path, nil))
		var resp struct {
			Status int    `json:"status"`
			Code   string `json:"code"`
		}
		if err := json.Unmarshal(rec.Body.Bytes(), &resp); err != nil {
			t.Fatalf("%s %s: body is not an envelope: %q", tc.method, tc.path, rec.Body.String())
		}
		if rec.Code != tc.status || resp.Status != tc.status || resp.Code != tc.code {
			t.Fatalf("%s %s: got %d %+v, want %d %s", tc.method, tc.path, rec.Code, resp, tc.status, tc.code)
		}
	}
}

// A tablet device token is for POST /sync only; every other route treats it as unauthenticated.
func TestDeviceTokenRejectedOutsideSync(t *testing.T) {
	t.Setenv("APP_ENV", "development")
	gin.SetMode(gin.TestMode)
	cfg := config.Load()
	tok, err := authctx.GenerateToken(cfg.JWTSecret, authctx.Claims{
		Role: authctx.RoleDevice, UMKMID: "11111111-1111-1111-1111-111111111111",
		BranchID: "aaaaaaaa-0000-0000-0000-000000000001", LicenseID: "bbbbbbbb-0000-0000-0000-000000000001",
	}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	req := httptest.NewRequest(http.MethodGet, "/api/v1/reports/summary", nil)
	req.Header.Set("Authorization", "Bearer "+tok)
	rec := httptest.NewRecorder()
	NewRouter(cfg, nil).ServeHTTP(rec, req)
	if rec.Code != http.StatusUnauthorized || !strings.Contains(rec.Body.String(), `"code":"UNAUTHENTICATED"`) {
		t.Fatalf("expected 401 UNAUTHENTICATED, got %d: %s", rec.Code, rec.Body.String())
	}

	// And the sync route is mounted: no token gives 401, not 404.
	rec = httptest.NewRecorder()
	NewRouter(cfg, nil).ServeHTTP(rec, httptest.NewRequest(http.MethodPost, "/api/v1/sync", nil))
	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("POST /api/v1/sync without token: expected 401, got %d", rec.Code)
	}
}
