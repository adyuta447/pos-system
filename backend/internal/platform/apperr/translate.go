package apperr

import (
	"context"
	"database/sql"
	"database/sql/driver"
	"errors"
	"io"
	"net"
	"net/http"
	"strings"
	"unicode"

	"github.com/gin-gonic/gin"
	"github.com/go-playground/validator/v10"
	"github.com/jackc/pgx/v5/pgconn"
)

// Translate maps any error to an API error, first match wins. It returns nil when no
// response should be written (the client went away). The original error is kept in Err.
func Translate(err error) *Error {
	var ae *Error
	if errors.As(err, &ae) {
		return withCause(ae, err)
	}
	if errors.Is(err, context.Canceled) {
		return nil
	}

	if fields := FieldErrors(err); fields != nil {
		return withCause(Validation(fields), err)
	}

	var pg *pgconn.PgError
	if errors.As(err, &pg) {
		switch pg.Code {
		case "23505":
			return withCause(Conflict("Resource already exists"), err)
		case "23503":
			return withCause(New(http.StatusConflict, CodeReferenceConflict, "Resource is referenced by other data"), err)
		case "23502", "23514":
			return withCause(New(http.StatusUnprocessableEntity, CodeConstraintViolation, "Invalid data"), err)
		case "22P02":
			return withCause(NotFound(), err)
		}
	}
	if errors.Is(err, sql.ErrNoRows) {
		return withCause(NotFound(), err)
	}
	if isUnavailable(err) {
		return withCause(New(http.StatusServiceUnavailable, CodeServiceUnavailable, "Service temporarily unavailable"), err)
	}
	return withCause(New(http.StatusInternalServerError, CodeInternal, "Internal server error"), err)
}

// FieldErrors maps a validator error to messages per field path, or returns nil when err holds no
// validation errors. Paths are snake_case with the root struct dropped, for example "items[0].qty".
func FieldErrors(err error) map[string][]string {
	var ve validator.ValidationErrors
	if !errors.As(err, &ve) {
		return nil
	}
	fields := make(map[string][]string, len(ve))
	for _, fe := range ve {
		path := fieldPath(fe.Namespace())
		fields[path] = append(fields[path], fieldMessage(fe))
	}
	return fields
}

// fieldPath turns a validator namespace such as "Order.Items[0].Qty" into "items[0].qty".
func fieldPath(namespace string) string {
	_, path, found := strings.Cut(namespace, ".")
	if !found {
		path = namespace
	}
	parts := strings.Split(path, ".")
	for i, p := range parts {
		name, index, _ := strings.Cut(p, "[")
		if index != "" {
			index = "[" + index
		}
		parts[i] = toSnakeCase(name) + index
	}
	return strings.Join(parts, ".")
}

// isUnavailable reports database or network failures, as opposed to bugs.
func isUnavailable(err error) bool {
	var ce *pgconn.ConnectError
	var ne net.Error
	return errors.Is(err, context.DeadlineExceeded) || errors.Is(err, driver.ErrBadConn) ||
		errors.Is(err, io.EOF) || errors.Is(err, io.ErrUnexpectedEOF) || // the driver reports a dropped connection as EOF
		errors.Is(err, sql.ErrConnDone) || errors.As(err, &ce) || errors.As(err, &ne)
}

// translateReported translates an error reported with c.Error. Binding errors that are not
// validator errors mean the request body could not be read or parsed.
func translateReported(ge *gin.Error) *Error {
	var ve validator.ValidationErrors
	if ge.IsType(gin.ErrorTypeBind) && !errors.As(ge.Err, &ve) {
		return BadRequest("Bad request").Wrap(ge.Err)
	}
	return Translate(ge.Err)
}

func withCause(e *Error, cause error) *Error {
	c := *e
	if c.Err == nil {
		c.Err = cause
	}
	return &c
}

func fieldMessage(fe validator.FieldError) string {
	switch fe.Tag() {
	case "required":
		return "Field is required"
	case "email":
		return "Must be a valid email"
	case "min":
		return "Must be at least " + fe.Param() + " characters"
	case "max":
		return "Must be at most " + fe.Param() + " characters"
	case "oneof":
		return "Must be one of: " + fe.Param()
	case "url":
		return "Must be a valid URL"
	default:
		return "Invalid value"
	}
}

func toSnakeCase(s string) string {
	var b strings.Builder
	runes := []rune(s)
	for i, r := range runes {
		if unicode.IsUpper(r) {
			if i > 0 && (unicode.IsLower(runes[i-1]) || (i+1 < len(runes) && unicode.IsLower(runes[i+1]))) {
				b.WriteByte('_')
			}
			b.WriteRune(unicode.ToLower(r))
		} else {
			b.WriteRune(r)
		}
	}
	return b.String()
}
