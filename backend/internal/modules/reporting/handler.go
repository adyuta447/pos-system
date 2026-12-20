package reporting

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

func writeStoreErr(c *gin.Context, err error) {
	if errors.Is(err, ErrNotFound) || errors.Is(err, tenancy.ErrNotFound) {
		apiresp.Err(c, http.StatusNotFound, "Resource not found")
		return
	}
	apiresp.Err(c, http.StatusInternalServerError, "Internal server error")
}

// handleSummary serves the owner dashboard: all branches, or one branch via ?branch_id= for drill-down.
func (m *Module) handleSummary(c *gin.Context) {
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
	period := c.DefaultQuery("period", "daily")
	if period != "daily" && period != "monthly" {
		apiresp.Err(c, http.StatusBadRequest, "period must be daily or monthly")
		return
	}
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, c.Query("umkm_id"))
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	if len(ids) == 0 {
		apiresp.OK(c, "Report summary retrieved", Summary{
			From: from.Format(dateLayout), To: to.Format(dateLayout), Period: period,
			PaymentMethods: []PaymentMethodTotal{}, Branches: []BranchTotal{}, Series: []SeriesPoint{},
		})
		return
	}
	sum, err := m.store.Summary(c.Request.Context(), SummaryFilter{
		UMKMIDs:  ids,
		BranchID: scopedBranchID(c, claims),
		From:     from.Format(dateLayout),
		To:       to.Format(dateLayout),
		Period:   period,
	})
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Report summary retrieved", sum)
}

// scopedBranchID pins branch admins to their own branch; owners may pick any branch via the query.
func scopedBranchID(c *gin.Context, claims authctx.Claims) string {
	if claims.Role == "branch_admin" {
		return claims.BranchID
	}
	return c.Query("branch_id")
}
