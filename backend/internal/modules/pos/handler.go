package pos

import (
	"errors"
	"net/http"
	"strconv"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

const (
	dateLayout   = "2006-01-02"
	defaultLimit = 50
	maxLimit     = 200
)

func writeStoreErr(c *gin.Context, err error) {
	if errors.Is(err, ErrNotFound) || errors.Is(err, tenancy.ErrNotFound) {
		apiresp.Err(c, http.StatusNotFound, "Resource not found")
		return
	}
	apiresp.Err(c, http.StatusInternalServerError, "Internal server error")
}

// handleListTransactions serves the owner's cross-branch history (synced transactions only).
func (m *Module) handleListTransactions(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	for _, key := range []string{"from", "to"} {
		if v := c.Query(key); v != "" {
			if _, err := time.Parse(dateLayout, v); err != nil {
				apiresp.Err(c, http.StatusBadRequest, key+" must be in YYYY-MM-DD format")
				return
			}
		}
	}
	page, errPage := strconv.Atoi(c.DefaultQuery("page", "1"))
	limit, errLimit := strconv.Atoi(c.DefaultQuery("limit", strconv.Itoa(defaultLimit)))
	if errPage != nil || errLimit != nil || page < 1 || limit < 1 || limit > maxLimit {
		apiresp.Err(c, http.StatusBadRequest, "page must be >= 1 and limit between 1 and 200")
		return
	}
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, c.Query("umkm_id"))
	if err != nil {
		writeStoreErr(c, err)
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
		writeStoreErr(c, err)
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
		writeStoreErr(c, err)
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
