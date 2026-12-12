package tabletsync

import (
	"encoding/json"
	"errors"
	"net/http"

	"github.com/gin-gonic/gin"
	"github.com/gin-gonic/gin/binding"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
)

const (
	maxBodyBytes    = 5 << 20
	maxTransactions = 500
)

// envelope holds the request-level fields; a failure here rejects the whole request.
type envelope struct {
	DeviceID string    `binding:"required,max=64"`
	Settings *Settings `binding:"omitempty"`
}

func (m *Module) handleSync(c *gin.Context) {
	claims, ok := authctx.GetClaims(c)
	if !ok || claims.UMKMID == "" || claims.BranchID == "" || claims.LicenseID == "" {
		_ = c.Error(apperr.Unauthenticated())
		return
	}

	// The body is decoded without the binder: the binder would validate the envelope alone and stop there,
	// while this handler also validates every record on its own so one bad record does not fail the batch.
	c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, maxBodyBytes)
	var b Batch
	if err := json.NewDecoder(c.Request.Body).Decode(&b); err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			_ = c.Error(apperr.New(http.StatusRequestEntityTooLarge, apperr.CodePayloadTooLarge, "Payload too large"))
			return
		}
		_ = c.Error(err).SetType(gin.ErrorTypeBind)
		return
	}
	if err := validateEnvelope(b); err != nil {
		_ = c.Error(err)
		return
	}

	// The tenant comes from the token only; the body is never consulted for it.
	scope := Scope{UMKMID: claims.UMKMID, BranchID: claims.BranchID}
	ctx := c.Request.Context()
	if err := m.store.CheckDevice(ctx, claims.LicenseID, claims.BranchID); err != nil {
		_ = c.Error(err)
		return
	}

	// Apply still receives the invalid records: it needs the full product list to know which products are gone.
	invalid := validateRecords(b)
	result, err := m.store.Apply(ctx, scope, b, invalid)
	if err != nil {
		_ = c.Error(err)
		return
	}
	if result.Rejected == nil {
		result.Rejected = []Rejected{}
	}
	if err := m.store.LogSync(ctx, scope, b.DeviceID, result); err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Sync processed", result)
}

// validateEnvelope returns a 422 error listing every problem in the request-level fields, or nil.
func validateEnvelope(b Batch) error {
	err := binding.Validator.ValidateStruct(envelope{DeviceID: b.DeviceID, Settings: b.Settings})
	if err != nil && apperr.FieldErrors(err) == nil {
		return err
	}
	fields := apperr.FieldErrors(err)
	if fields == nil {
		fields = map[string][]string{}
	}
	if len(b.Transactions) > maxTransactions {
		fields["transactions"] = append(fields["transactions"], "Must be at most 500 items")
	}
	if len(fields) == 0 {
		return nil
	}
	return apperr.Validation(fields)
}

// validateRecords checks every record on its own and lists those that failed.
func validateRecords(b Batch) []Rejected {
	var invalid []Rejected
	check := func(entity, id string, rec any) {
		if err := binding.Validator.ValidateStruct(rec); err != nil {
			invalid = append(invalid, Rejected{Entity: entity, ID: id, Code: apperr.CodeValidationFailed, Errors: apperr.FieldErrors(err)})
		}
	}
	for i := range b.Categories {
		check(entityCategories, b.Categories[i].ID, &b.Categories[i])
	}
	if b.Products != nil {
		for i := range *b.Products {
			check(entityProducts, (*b.Products)[i].ID, &(*b.Products)[i])
		}
	}
	for i := range b.Transactions {
		check(entityTransactions, b.Transactions[i].ID, &b.Transactions[i])
	}
	for i := range b.Expenses {
		check(entityExpenses, b.Expenses[i].ID, &b.Expenses[i])
	}
	return invalid
}
