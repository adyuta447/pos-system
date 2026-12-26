package apiresp

import (
	"errors"
	"io"
	"net/http"

	"github.com/gin-gonic/gin"
)

// Envelope is the standard API response wrapper.
type Envelope struct {
	Message string `json:"message"`
	Data    any    `json:"data"`
	Meta    *Meta  `json:"meta,omitempty"`
	Status  int    `json:"status"`
	// Code and Errors are set on error responses only.
	Code   string              `json:"code,omitempty"`
	Errors map[string][]string `json:"errors,omitempty"`
}

// Meta describes offset pagination metadata.
type Meta struct {
	CurrentPage int  `json:"current_page"`
	PerPage     int  `json:"per_page"`
	Total       int  `json:"total"`
	LastPage    int  `json:"last_page"`
	From        *int `json:"from"`
	To          *int `json:"to"`
}

func OK(c *gin.Context, message string, data any) {
	c.JSON(http.StatusOK, Envelope{Message: message, Data: data, Status: http.StatusOK})
}

func Created(c *gin.Context, message string, data any) {
	c.JSON(http.StatusCreated, Envelope{Message: message, Data: data, Status: http.StatusCreated})
}

func Paginated(c *gin.Context, message string, data any, page, perPage, total int) {
	lastPage := 1
	if total > 0 && perPage > 0 {
		lastPage = (total + perPage - 1) / perPage
	}
	var fromPtr, toPtr *int
	if total > 0 {
		from := (page-1)*perPage + 1
		to := min(page*perPage, total)
		if from <= total {
			fromPtr = &from
			toPtr = &to
		}
	}
	c.JSON(http.StatusOK, Envelope{
		Message: message,
		Data:    data,
		Meta: &Meta{
			CurrentPage: page,
			PerPage:     perPage,
			Total:       total,
			LastPage:    lastPage,
			From:        fromPtr,
			To:          toPtr,
		},
		Status: http.StatusOK,
	})
}

// BindJSON binds JSON into dst, returning 422 for validation errors and 400 for malformed JSON.
func BindJSON(c *gin.Context, dst any) bool {
	if err := c.ShouldBindJSON(dst); err != nil {
		_ = c.Error(err).SetType(gin.ErrorTypeBind)
		return false
	}
	return true
}

// BindOptionalJSON binds JSON into dst, allowing an empty body (io.EOF).
func BindOptionalJSON(c *gin.Context, dst any) bool {
	if err := c.ShouldBindJSON(dst); err != nil && !errors.Is(err, io.EOF) {
		_ = c.Error(err).SetType(gin.ErrorTypeBind)
		return false
	}
	return true
}
