package apiresp_test

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
)

func TestBindJSON(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(apperr.Middleware())
	r.POST("/test", func(c *gin.Context) {
		var req struct {
			OwnerEmail string `json:"owner_email" binding:"required,email"`
		}
		if !apiresp.BindJSON(c, &req) {
			return
		}
		apiresp.OK(c, "ok", req)
	})

	// Malformed JSON -> 400 BAD_REQUEST
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, httptest.NewRequest(http.MethodPost, "/test", bytes.NewBufferString(`{bad`)))
	if rec.Code != http.StatusBadRequest || !bytes.Contains(rec.Body.Bytes(), []byte(`"code":"BAD_REQUEST"`)) {
		t.Fatalf("expected 400 BAD_REQUEST, got %d: %s", rec.Code, rec.Body.String())
	}

	// Validation error -> 422 with top-level errors.owner_email
	rec = httptest.NewRecorder()
	r.ServeHTTP(rec, httptest.NewRequest(http.MethodPost, "/test", bytes.NewBufferString(`{"owner_email":"not-email"}`)))
	if rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422, got %d: %s", rec.Code, rec.Body.String())
	}
	var resp struct {
		Status int                 `json:"status"`
		Code   string              `json:"code"`
		Errors map[string][]string `json:"errors"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &resp); err != nil {
		t.Fatal(err)
	}
	if resp.Status != 422 || resp.Code != "VALIDATION_FAILED" || len(resp.Errors["owner_email"]) == 0 {
		t.Fatalf("unexpected 422 body: %s", rec.Body.String())
	}
}
