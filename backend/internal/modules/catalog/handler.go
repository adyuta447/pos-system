package catalog

import (
	"slices"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

const (
	defaultLimit = 50
	maxLimit     = 200
	// maxPage keeps (page-1)*limit far below the int range.
	maxPage = 1000000
)

// handleListStocks serves the product stock of every branch in the caller's scope.
func (m *Module) handleListStocks(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	fields := map[string][]string{}
	page, errPage := strconv.Atoi(c.DefaultQuery("page", "1"))
	if errPage != nil || page < 1 || page > maxPage {
		fields["page"] = []string{"Must be between 1 and 1000000"}
	}
	limit, errLimit := strconv.Atoi(c.DefaultQuery("limit", strconv.Itoa(defaultLimit)))
	if errLimit != nil || limit < 1 || limit > maxLimit {
		fields["limit"] = []string{"Must be between 1 and 200"}
	}
	lowStock := false
	switch c.Query("low_stock") {
	case "", "false":
	case "true":
		lowStock = true
	default:
		fields["low_stock"] = []string{"Must be true or false"}
	}
	// Postgres rejects NUL in text parameters (SQLSTATE 22021), which would surface as a 500.
	if strings.ContainsRune(c.Query("search"), 0) {
		fields["search"] = []string{"Must not contain NUL characters"}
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
		apiresp.Paginated(c, "Stocks retrieved", []Stock{}, page, limit, 0)
		return
	}
	branchID, err := m.scopedBranchID(c, claims, ids)
	if err != nil {
		_ = c.Error(err)
		return
	}

	list, total, err := m.store.ListStocks(c.Request.Context(), ListFilter{
		UMKMIDs:  ids,
		BranchID: branchID,
		Search:   c.Query("search"),
		LowStock: lowStock,
		Limit:    limit,
		Offset:   (page - 1) * limit,
	})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.Paginated(c, "Stocks retrieved", list, page, limit, total)
}

// scopedBranchID pins branch admins to their own branch. An owner's branch_id must be a branch of
// the UMKMs in scope (so an umkm_id filter also bounds it); anything else is a 404.
func (m *Module) scopedBranchID(c *gin.Context, claims authctx.Claims, umkmIDs []string) (string, error) {
	if claims.Role == "branch_admin" {
		return claims.BranchID, nil
	}
	branchID := c.Query("branch_id")
	if branchID == "" {
		return "", nil
	}
	umkmID, err := tenancy.BranchScope(c.Request.Context(), m.lookup, claims, branchID)
	if err != nil {
		return "", err
	}
	if !slices.Contains(umkmIDs, umkmID) {
		return "", tenancy.ErrNotFound
	}
	return branchID, nil
}
