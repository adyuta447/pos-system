package attendance

import (
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

const dateLayout = "2006-01-02"

// handleListAttendances lets the owner review cashier working hours across branches.
func (m *Module) handleListAttendances(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	from, errFrom := time.Parse(dateLayout, c.Query("from"))
	to, errTo := time.Parse(dateLayout, c.Query("to"))
	fields := map[string][]string{}
	if errFrom != nil {
		fields["from"] = []string{"Must be a YYYY-MM-DD date"}
	}
	if errTo != nil {
		fields["to"] = []string{"Must be a YYYY-MM-DD date"}
	}
	if errFrom == nil && errTo == nil && to.Before(from) {
		fields["to"] = []string{"Must not be before from"}
	}
	if len(fields) > 0 {
		_ = c.Error(apperr.Validation(fields))
		return
	}
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, c.Query("umkm_id"))
	if err != nil {
		_ = c.Error(err)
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
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Attendances retrieved", list)
}
