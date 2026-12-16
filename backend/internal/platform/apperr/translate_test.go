package apperr_test

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"io"
	"testing"

	"github.com/gin-gonic/gin/binding"
	"github.com/jackc/pgx/v5/pgconn"

	"pos-system/backend/internal/platform/apperr"
)

func TestTranslate(t *testing.T) {
	for _, tc := range []struct {
		name    string
		err     error
		status  int
		code    string
		message string
	}{
		{"not found", apperr.NotFound(), 404, apperr.CodeNotFound, "Resource not found"},
		{"wrapped not found", fmt.Errorf("load: %w", apperr.NotFound()), 404, apperr.CodeNotFound, "Resource not found"},
		{"custom domain", apperr.New(403, apperr.CodeLicenseExpired, "License expired"), 403, "LICENSE_EXPIRED", "License expired"},
		{"unique violation", &pgconn.PgError{Code: "23505"}, 409, apperr.CodeConflict, "Resource already exists"},
		{"foreign key", &pgconn.PgError{Code: "23503"}, 409, apperr.CodeReferenceConflict, "Resource is referenced by other data"},
		{"check violation hides internals", &pgconn.PgError{Code: "23514", ConstraintName: "chk_secret", Message: "violates check"}, 422, apperr.CodeConstraintViolation, "Invalid data"},
		{"not null", &pgconn.PgError{Code: "23502"}, 422, apperr.CodeConstraintViolation, "Invalid data"},
		{"bad uuid text", &pgconn.PgError{Code: "22P02"}, 404, apperr.CodeNotFound, "Resource not found"},
		{"no rows", sql.ErrNoRows, 404, apperr.CodeNotFound, "Resource not found"},
		{"db timeout", context.DeadlineExceeded, 503, apperr.CodeServiceUnavailable, "Service temporarily unavailable"},
		{"external failure", apperr.External("email", errors.New("boom")), 502, apperr.CodeExternalService, "External service error"},
		{"external timeout", apperr.External("email", context.DeadlineExceeded), 504, apperr.CodeExternalTimeout, "External service error"},
		{"external unavailable", apperr.ExternalUnavailable("email", errors.New("down")), 503, apperr.CodeExternalUnavailable, "Service temporarily unavailable"},
		{"unknown", errors.New("boom"), 500, apperr.CodeInternal, "Internal server error"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got := apperr.Translate(tc.err)
			if got == nil || got.Status != tc.status || got.Code != tc.code || got.Message != tc.message {
				t.Fatalf("Translate(%v) = %+v, want %d %s %q", tc.err, got, tc.status, tc.code, tc.message)
			}
			if got.Err == nil {
				t.Fatal("Translate must keep the original error for logging")
			}
		})
	}
}

func TestTranslateCanceledIsNil(t *testing.T) {
	if got := apperr.Translate(context.Canceled); got != nil {
		t.Fatalf("expected nil, got %+v", got)
	}
}

func TestTranslateValidation(t *testing.T) {
	var req struct {
		OwnerEmail string `json:"owner_email" binding:"required,email"`
	}
	err := binding.JSON.BindBody([]byte(`{"owner_email":"x"}`), &req)
	got := apperr.Translate(err)
	if got == nil || got.Status != 422 || got.Code != apperr.CodeValidationFailed {
		t.Fatalf("unexpected %+v", got)
	}
	if f := got.Fields["owner_email"]; len(f) != 1 || f[0] != "Must be a valid email" {
		t.Fatalf("unexpected fields %v", got.Fields)
	}
}

// A dropped DB connection surfaces as EOF from the driver; it must not look like a bad request.
func TestTranslateDroppedConnection(t *testing.T) {
	for _, err := range []error{io.EOF, io.ErrUnexpectedEOF, fmt.Errorf("query: %w", io.ErrUnexpectedEOF)} {
		if got := apperr.Translate(err); got.Status != 503 || got.Code != apperr.CodeServiceUnavailable {
			t.Fatalf("%v: unexpected %+v", err, got)
		}
	}
}

func TestIsMatchesWrappedCopy(t *testing.T) {
	if !errors.Is(apperr.NotFound().Wrap(errors.New("x")), apperr.NotFound()) {
		t.Fatal("Wrap copy must still match the sentinel")
	}
	if errors.Is(apperr.NotFound(), apperr.Conflict("x")) {
		t.Fatal("different code must not match")
	}
}

func TestFieldErrors(t *testing.T) {
	type item struct {
		Qty int `json:"qty" binding:"min=1"`
	}
	type order struct {
		DeviceID string `json:"device_id" binding:"required"`
		Items    []item `json:"items" binding:"dive"`
	}
	err := binding.JSON.BindBody([]byte(`{"items":[{"qty":1},{"qty":0}]}`), &order{})
	got := apperr.FieldErrors(err)
	if len(got) != 2 || len(got["device_id"]) != 1 || len(got["items[1].qty"]) != 1 {
		t.Fatalf("unexpected fields %v", got)
	}
	if got["device_id"][0] != "Field is required" {
		t.Fatalf("unexpected message %v", got["device_id"])
	}
	if apperr.FieldErrors(errors.New("x")) != nil || apperr.FieldErrors(nil) != nil {
		t.Fatal("non-validation errors must give nil")
	}
	// Translate uses the same paths.
	if tr := apperr.Translate(err); len(tr.Fields["items[1].qty"]) != 1 {
		t.Fatalf("Translate fields %v", tr.Fields)
	}
}
