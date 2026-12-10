// Package apperr defines API errors and translates any error into the response envelope.
package apperr

import (
	"context"
	"errors"
	"fmt"
	"net"
	"net/http"
)

// Error is an API error. Err is the cause; it is logged and never sent to clients.
type Error struct {
	Status  int
	Code    string
	Message string
	Fields  map[string][]string
	Err     error
}

func (e *Error) Error() string {
	if e.Err != nil {
		return fmt.Sprintf("%s: %v", e.Code, e.Err)
	}
	return fmt.Sprintf("%s: %s", e.Code, e.Message)
}

func (e *Error) Unwrap() error { return e.Err }

// Is matches any *Error with the same status and code, so copies made by Wrap still match sentinels.
func (e *Error) Is(target error) bool {
	t, ok := target.(*Error)
	return ok && t.Status == e.Status && t.Code == e.Code
}

func New(status int, code, message string) *Error {
	return &Error{Status: status, Code: code, Message: message}
}

// Wrap returns a copy carrying err as the cause; the receiver is never mutated.
func (e *Error) Wrap(err error) *Error {
	c := *e
	c.Err = err
	return &c
}

func NotFound() *Error { return New(http.StatusNotFound, CodeNotFound, "Resource not found") }
func Conflict(msg string) *Error {
	return New(http.StatusConflict, CodeConflict, msg)
}
func InvalidState(msg string) *Error {
	return New(http.StatusConflict, CodeInvalidState, msg)
}
func BadRequest(msg string) *Error { return New(http.StatusBadRequest, CodeBadRequest, msg) }
func Validation(fields map[string][]string) *Error {
	e := New(http.StatusUnprocessableEntity, CodeValidationFailed, "Validation failed")
	e.Fields = fields
	return e
}
func Unauthenticated() *Error {
	return New(http.StatusUnauthorized, CodeUnauthenticated, "Unauthenticated")
}
func InvalidCredentials() *Error {
	return New(http.StatusUnauthorized, CodeInvalidCredentials, "Invalid credentials")
}
func InvalidPassword() *Error {
	return New(http.StatusUnauthorized, CodeInvalidPassword, "Old password is incorrect")
}
func Forbidden() *Error {
	return New(http.StatusForbidden, CodeForbidden, "You do not have permission to perform this action")
}
func AccountInactive() *Error {
	return New(http.StatusForbidden, CodeAccountInactive, "Account, UMKM, or branch is inactive")
}
func RouteNotFound() *Error {
	return New(http.StatusNotFound, CodeRouteNotFound, "Route not found")
}
func MethodNotAllowed() *Error {
	return New(http.StatusMethodNotAllowed, CodeMethodNotAllowed, "Method not allowed")
}

// External wraps a failed call to an outside service: 504 on timeout, otherwise 502.
func External(service string, err error) *Error {
	e := New(http.StatusBadGateway, CodeExternalService, "External service error")
	var ne net.Error
	if errors.Is(err, context.DeadlineExceeded) || (errors.As(err, &ne) && ne.Timeout()) {
		e.Status, e.Code = http.StatusGatewayTimeout, CodeExternalTimeout
	}
	return e.Wrap(fmt.Errorf("%s: %w", service, err))
}

// ExternalUnavailable wraps an outside service that is known to be down: 503.
func ExternalUnavailable(service string, err error) *Error {
	e := New(http.StatusServiceUnavailable, CodeExternalUnavailable, "Service temporarily unavailable")
	return e.Wrap(fmt.Errorf("%s: %w", service, err))
}
