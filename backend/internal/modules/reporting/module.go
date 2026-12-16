package reporting

import (
	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

// Module encapsulates branch financial reports and owner multi-branch dashboards.
type Module struct {
	store     Store
	lookup    tenancy.Lookup
	jwtSecret string
}

// NewModule creates a new reporting module.
func NewModule(store Store, lookup tenancy.Lookup, jwtSecret string) *Module {
	return &Module{store: store, lookup: lookup, jwtSecret: jwtSecret}
}

// RegisterRoutes mounts reporting endpoints onto the given router group.
func (m *Module) RegisterRoutes(rg *gin.RouterGroup) {
	reports := rg.Group("/reports", authctx.RequireAuth(m.jwtSecret), authctx.RequireRole("owner", "branch_admin"), authctx.RequireBranchForBranchAdmin())
	reports.GET("/summary", m.handleSummary)
	reports.GET("/bep", m.handleBEP)
	reports.GET("/finance", m.handleFinance)
}
