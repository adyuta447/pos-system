package expenses

import (
	"strconv"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

const (
	dateLayout   = "2006-01-02"
	defaultLimit = 50
	maxLimit     = 200
	maxPage      = 1000000
)

func (m *Module) handleListExpenses(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	fields := map[string][]string{}

	for _, key := range []string{"from", "to"} {
		if v := c.Query(key); v != "" {
			if _, err := time.Parse(dateLayout, v); err != nil {
				fields[key] = []string{"Must be a YYYY-MM-DD date"}
			}
		}
	}
	if ct := c.Query("cost_type"); ct != "" && ct != "variable" && ct != "fixed" {
		fields["cost_type"] = []string{"Must be variable or fixed"}
	}
	if ps := c.Query("payment_source"); ps != "" && ps != "cash" && ps != "non_cash" {
		fields["payment_source"] = []string{"Must be cash or non_cash"}
	}

	page, errPage := strconv.Atoi(c.DefaultQuery("page", "1"))
	if errPage != nil || page < 1 || page > maxPage {
		fields["page"] = []string{"Must be between 1 and 1000000"}
	}
	limit, errLimit := strconv.Atoi(c.DefaultQuery("limit", strconv.Itoa(defaultLimit)))
	if errLimit != nil || limit < 1 || limit > maxLimit {
		fields["limit"] = []string{"Must be between 1 and 200"}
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
		apiresp.Paginated(c, "Expenses retrieved", []Expense{}, page, limit, 0)
		return
	}

	list, total, err := m.store.ListExpenses(c.Request.Context(), ListFilter{
		UMKMIDs:       ids,
		BranchID:      scopedBranchID(c, claims),
		Category:      c.Query("category"),
		CostType:      c.Query("cost_type"),
		PaymentSource: c.Query("payment_source"),
		From:          c.Query("from"),
		To:            c.Query("to"),
		Limit:         limit,
		Offset:        (page - 1) * limit,
	})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.Paginated(c, "Expenses retrieved", list, page, limit, total)
}

func scopedBranchID(c *gin.Context, claims authctx.Claims) string {
	if claims.Role == "branch_admin" {
		return claims.BranchID
	}
	return c.Query("branch_id")
}
