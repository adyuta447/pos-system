package reporting

import (
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

const dateLayout = "2006-01-02"

// handleSummary serves the owner dashboard: all branches, or one branch via ?branch_id= for drill-down.
func (m *Module) handleSummary(c *gin.Context) {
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
	period := c.DefaultQuery("period", "daily")
	if period != "daily" && period != "monthly" {
		fields["period"] = []string{"Must be one of: daily monthly"}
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
		_ = c.Error(err)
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
