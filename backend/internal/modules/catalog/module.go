package catalog

import (
	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

// Module encapsulates product catalog and branch stock management.
type Module struct {
	store     Store
	lookup    tenancy.Lookup
	jwtSecret string
}

// NewModule creates a new catalog module.
func NewModule(store Store, lookup tenancy.Lookup, jwtSecret string) *Module {
	return &Module{store: store, lookup: lookup, jwtSecret: jwtSecret}
}

// RegisterRoutes mounts catalog and stock endpoints onto the given router group.
func (m *Module) RegisterRoutes(rg *gin.RouterGroup) {
	rg.GET("/stocks", authctx.RequireAuth(m.jwtSecret), authctx.RequireRole("owner", "branch_admin"),
		authctx.RequireBranchForBranchAdmin(), m.handleListStocks)
}
