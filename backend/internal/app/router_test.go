package app

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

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
