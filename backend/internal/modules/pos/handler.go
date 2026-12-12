package pos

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
	// maxPage keeps (page-1)*limit far below the int range.
	maxPage = 1000000
)

// handleListTransactions serves the owner's cross-branch history (synced transactions only).
func (m *Module) handleListTransactions(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	fields := map[string][]string{}
	for _, key := range []string{"from", "to"} {
		if v := c.Query(key); v != "" {
			if _, err := time.Parse(dateLayout, v); err != nil {
				fields[key] = []string{"Must be a YYYY-MM-DD date"}
			}
		}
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
		apiresp.Paginated(c, "Transactions retrieved", []Transaction{}, page, limit, 0)
		return
	}

	list, total, err := m.store.ListTransactions(c.Request.Context(), ListFilter{
		UMKMIDs:       ids,
		BranchID:      scopedBranchID(c, claims),
		CashierID:     c.Query("cashier_id"),
		PaymentMethod: c.Query("payment_method"),
		Status:        c.Query("status"),
		From:          c.Query("from"),
		To:            c.Query("to"),
		Limit:         limit,
		Offset:        (page - 1) * limit,
	})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.Paginated(c, "Transactions retrieved", list, page, limit, total)
}

func (m *Module) handleGetTransaction(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, "")
	var t Transaction
	if err == nil {
		t, err = m.store.GetTransaction(c.Request.Context(), ids, c.Param("id"))
	}
	if err == nil && claims.Role == "branch_admin" && t.BranchID != claims.BranchID {
		err = ErrNotFound
	}
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Transaction retrieved", t)
}

// scopedBranchID pins branch admins to their own branch; owners may pick any branch via the query.
func scopedBranchID(c *gin.Context, claims authctx.Claims) string {
	if claims.Role == "branch_admin" {
		return claims.BranchID
	}
	return c.Query("branch_id")
}
