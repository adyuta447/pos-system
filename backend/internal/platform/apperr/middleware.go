package apperr

import (
	"log/slog"
	"net/http"
	"runtime/debug"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
)

// Write sends e as the standard error envelope.
func Write(c *gin.Context, e *Error) {
	c.JSON(e.Status, apiresp.Envelope{
		Message: e.Message,
		Data:    nil,
		Status:  e.Status,
		Code:    e.Code,
		Errors:  e.Fields,
	})
}

// Middleware translates the last error reported with c.Error and writes it,
// unless the handler already wrote a response (then it only logs).
func Middleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Next()
		if len(c.Errors) == 0 {
			return
		}
		e := translateReported(c.Errors.Last())
		if e == nil {
			return
		}
		written := c.Writer.Written()
		if written || e.Status >= http.StatusInternalServerError || e.Code == CodeConstraintViolation {
			logError(c, e, written)
		}
		if !written {
			Write(c, e)
		}
	}
}

// Recovery turns a panic into a 500 envelope. It must sit outside Middleware, so it writes itself.
func Recovery() gin.HandlerFunc {
	return func(c *gin.Context) {
		defer func() {
			rec := recover()
			if rec == nil {
				return
			}
			if rec == http.ErrAbortHandler {
				panic(rec)
			}
			slog.Error("panic recovered", "method", c.Request.Method, "path", c.Request.URL.Path, "panic", rec, "stack", string(debug.Stack()))
			if !c.Writer.Written() {
				Write(c, New(http.StatusInternalServerError, CodeInternal, "Internal server error"))
			}
			c.Abort()
		}()
		c.Next()
	}
}

func logError(c *gin.Context, e *Error, discarded bool) {
	slog.Error("request error",
		"method", c.Request.Method,
		"path", c.Request.URL.Path,
		"status", e.Status,
		"code", e.Code,
		"cause", e.Err,
		"response_already_written", discarded,
	)
}
