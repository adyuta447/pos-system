package apperr_test

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgconn"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
)

func run(t *testing.T, h gin.HandlerFunc) *httptest.ResponseRecorder {
	t.Helper()
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(apperr.Recovery(), apperr.Middleware())
	r.GET("/x", h)
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/x", nil))
	return rec
}

func body(t *testing.T, rec *httptest.ResponseRecorder) map[string]any {
	t.Helper()
	var m map[string]any
	if err := json.Unmarshal(rec.Body.Bytes(), &m); err != nil {
		t.Fatalf("body is not JSON: %q", rec.Body.String())
	}
	return m
}

func TestMiddlewareEnvelope(t *testing.T) {
	rec := run(t, func(c *gin.Context) { _ = c.Error(apperr.Conflict("Resource already exists")) })
	m := body(t, rec)
	if rec.Code != 409 || m["status"] != float64(409) || m["code"] != "CONFLICT" || m["data"] != nil {
		t.Fatalf("unexpected %d %v", rec.Code, m)
	}
	if _, ok := m["errors"]; ok {
		t.Fatal("non-validation error must not carry an errors key")
	}
}

func TestMiddlewareValidationFields(t *testing.T) {
	rec := run(t, func(c *gin.Context) {
		_ = c.Error(apperr.Validation(map[string][]string{"from": {"Must be a YYYY-MM-DD date"}}))
	})
	m := body(t, rec)
	errs, _ := m["errors"].(map[string]any)
	from, _ := errs["from"].([]any)
	if rec.Code != 422 || m["code"] != "VALIDATION_FAILED" || len(from) != 1 || from[0] != "Must be a YYYY-MM-DD date" {
		t.Fatalf("unexpected %d %v", rec.Code, m)
	}
}

func TestMiddlewareHidesDatabaseInternals(t *testing.T) {
	rec := run(t, func(c *gin.Context) {
		_ = c.Error(&pgconn.PgError{Code: "23514", ConstraintName: "chk_secret", Message: "violates check chk_secret"})
	})
	if rec.Code != 422 || strings.Contains(rec.Body.String(), "chk_secret") {
		t.Fatalf("leaked or wrong status: %d %s", rec.Code, rec.Body.String())
	}
}

func TestMiddlewareKeepsWrittenResponse(t *testing.T) {
	rec := run(t, func(c *gin.Context) {
		c.JSON(200, gin.H{"ok": true})
		_ = c.Error(errors.New("late"))
	})
	if rec.Code != 200 || strings.TrimSpace(rec.Body.String()) != `{"ok":true}` {
		t.Fatalf("response overwritten: %d %s", rec.Code, rec.Body.String())
	}
}

func TestMiddlewarePanicBecomesEnvelope(t *testing.T) {
	rec := run(t, func(c *gin.Context) { panic("boom") })
	m := body(t, rec)
	if rec.Code != 500 || m["code"] != "INTERNAL_ERROR" || strings.Contains(rec.Body.String(), "boom") {
		t.Fatalf("unexpected %d %s", rec.Code, rec.Body.String())
	}
}

func TestMiddlewareCanceledWritesNothing(t *testing.T) {
	rec := run(t, func(c *gin.Context) { _ = c.Error(context.Canceled) })
	if rec.Body.Len() != 0 {
		t.Fatalf("expected empty body, got %q", rec.Body.String())
	}
}

func TestMiddlewareNoErrorUntouched(t *testing.T) {
	rec := run(t, func(c *gin.Context) { c.JSON(200, gin.H{"hi": 1}) })
	if rec.Code != 200 || strings.TrimSpace(rec.Body.String()) != `{"hi":1}` {
		t.Fatalf("unexpected %d %s", rec.Code, rec.Body.String())
	}
}

func TestMiddlewareBadRequestBody(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(apperr.Middleware())
	r.POST("/x", func(c *gin.Context) {
		var req struct{ A int }
		if apiresp.BindJSON(c, &req) {
			c.Status(200)
		}
	})
	for _, in := range []string{`{bad`, `{"A":"x"}`, ``, `{"A":`} {
		rec := httptest.NewRecorder()
		r.ServeHTTP(rec, httptest.NewRequest(http.MethodPost, "/x", strings.NewReader(in)))
		if m := body(t, rec); rec.Code != 400 || m["code"] != "BAD_REQUEST" {
			t.Fatalf("body %q: unexpected %d %v", in, rec.Code, m)
		}
	}
}
