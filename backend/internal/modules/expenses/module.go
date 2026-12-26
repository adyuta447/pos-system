package expenses

import (
	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

// Module encapsulates read-only web access to tablet-synced expenses.
type Module struct {
	store     Store
	lookup    tenancy.Lookup
	jwtSecret string
}

// NewModule creates a new expenses module.
func NewModule(store Store, lookup tenancy.Lookup, jwtSecret string) *Module {
	return &Module{store: store, lookup: lookup, jwtSecret: jwtSecret}
}

// RegisterRoutes mounts read-only expense endpoints onto the given router group.
func (m *Module) RegisterRoutes(rg *gin.RouterGroup) {
	exp := rg.Group("/expenses", authctx.RequireAuth(m.jwtSecret), authctx.RequireRole("owner", "branch_admin"), authctx.RequireBranchForBranchAdmin())
	exp.GET("", m.handleListExpenses)
}
