package umkm

import (
	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

// Module encapsulates UMKM, branch management, store setup, and staff management.
type Module struct {
	store     Store
	lookup    tenancy.Lookup
	jwtSecret string
}

// NewModule creates a new umkm module.
func NewModule(store Store, lookup tenancy.Lookup, jwtSecret string) *Module {
	return &Module{store: store, lookup: lookup, jwtSecret: jwtSecret}
}

// RegisterRoutes mounts umkm and branch endpoints onto the given router group.
func (m *Module) RegisterRoutes(rg *gin.RouterGroup) {
	authMW := authctx.RequireAuth(m.jwtSecret)

	// Superadmin routes
	owners := rg.Group("/admin/owners", authMW, authctx.RequireRole("superadmin"))
	owners.POST("", m.handleCreateOwner)
	owners.GET("", m.handleListOwners)

	admin := rg.Group("/admin/umkms", authMW, authctx.RequireRole("superadmin"))
	admin.GET("", m.handleListUMKMs)
	admin.GET("/:id", m.handleGetUMKMByID)
	admin.GET("/:id/branches", m.handleAdminListBranches)
	admin.PATCH("/:id/status", m.handleSetUMKMStatus)

	// Owner & Branch Admin UMKM profile
	rg.GET("/umkm", authMW, authctx.RequireRole("owner", "branch_admin"), m.handleGetMyUMKM)

	// Owner manages own UMKMs
	umkms := rg.Group("/umkms", authMW, authctx.RequireRole("owner"))
	umkms.POST("", m.handleCreateOwnUMKM)
	umkms.GET("", m.handleListOwnUMKMs)
	umkms.PATCH("/:id", m.handleUpdateOwnUMKM)

	// Owner lists the branch admin accounts of all branches they own (?umkm_id= narrows).
	rg.GET("/web-users", authMW, authctx.RequireRole("owner"), m.handleListBranchWebUsers)

	// Owner & Branch Admin routes
	branches := rg.Group("/branches", authMW)
	ownerOnly := branches.Group("", authctx.RequireRole("owner"))
	ownerOnly.POST("", m.handleCreateBranch)
	ownerOnly.GET("", m.handleListBranches)
	ownerOnly.PATCH("/:id", m.handleUpdateBranch)
	ownerOnly.POST("/:id/web-users", m.handleCreateBranchWebUser)
	ownerOnly.POST("/:id/staff", m.handleCreateStaff)
	ownerOnly.GET("/:id/staff", m.handleListStaff)
	ownerOnly.PATCH("/:id/staff/:staffId", m.handleUpdateStaff)
	ownerOnly.PATCH("/:id/staff/:staffId/pin", m.handleResetStaffPIN)

	settings := branches.Group("", authctx.RequireRole("owner", "branch_admin"))
	settings.GET("/:id/settings", m.handleGetBranchSettings)
	settings.PUT("/:id/settings", m.handleUpdateBranchSettings)
}
