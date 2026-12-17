package attendance

import (
	"errors"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

const dateLayout = "2006-01-02"

// handleListAttendances lets the owner review cashier working hours across branches.
func (m *Module) handleListAttendances(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	from, errFrom := time.Parse(dateLayout, c.Query("from"))
	to, errTo := time.Parse(dateLayout, c.Query("to"))
	if errFrom != nil || errTo != nil {
		apiresp.Err(c, http.StatusBadRequest, "from and to are required in YYYY-MM-DD format")
		return
	}
	if to.Before(from) {
		apiresp.Err(c, http.StatusBadRequest, "to must not be before from")
		return
	}
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, c.Query("umkm_id"))
	if errors.Is(err, tenancy.ErrNotFound) {
		apiresp.Err(c, http.StatusNotFound, "Resource not found")
		return
	}
	if err != nil {
		apiresp.Err(c, http.StatusInternalServerError, "Internal server error")
		return
	}
	if len(ids) == 0 {
		apiresp.OK(c, "Attendances retrieved", []Attendance{})
		return
	}
	list, err := m.store.ListAttendances(c.Request.Context(), ListFilter{
		UMKMIDs:  ids,
		BranchID: c.Query("branch_id"),
		StaffID:  c.Query("staff_id"),
		From:     from.Format(dateLayout),
		To:       to.Format(dateLayout),
	})
	if err != nil {
		apiresp.Err(c, http.StatusInternalServerError, "Internal server error")
		return
	}
	apiresp.OK(c, "Attendances retrieved", list)
}
