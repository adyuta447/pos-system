package licensing

import (
	"crypto/ed25519"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

// ModuleConfig holds licensing settings that come from the environment.
type ModuleConfig struct {
	UploadDir  string
	SigningKey ed25519.PrivateKey
}

// Module encapsulates branch license keys, subscriptions, and expiry notifications.
type Module struct {
	store     Store
	lookup    tenancy.Lookup
	jwtSecret string
	cfg       ModuleConfig
}

// NewModule creates a new licensing module.
func NewModule(store Store, lookup tenancy.Lookup, jwtSecret string, cfg ModuleConfig) *Module {
	return &Module{store: store, lookup: lookup, jwtSecret: jwtSecret, cfg: cfg}
}

// RegisterRoutes mounts licensing endpoints onto the given router group.
func (m *Module) RegisterRoutes(rg *gin.RouterGroup) {
	authMW := authctx.RequireAuth(m.jwtSecret)

	// Superadmin routes
	admin := rg.Group("/admin", authMW, authctx.RequireRole("superadmin"))
	admin.GET("/subscriptions", m.handleAdminListSubscriptions)
	admin.GET("/subscriptions/:id/default-expiry", m.handleDefaultExpiry)
	admin.PATCH("/subscriptions/:id/confirm", m.handleConfirmSubscription)
	admin.PATCH("/subscriptions/:id/reject", m.handleRejectSubscription)
	admin.GET("/licenses", m.handleAdminListLicenses)
	admin.PATCH("/licenses/:id/revoke", m.handleRevokeLicense)

	// Owner routes
	owner := rg.Group("", authMW, authctx.RequireRole("owner"))
	owner.POST("/branches/:id/subscriptions", m.handleCreateSubscription)
	owner.GET("/branches/:id/subscriptions", m.handleListBranchSubscriptions)
	owner.GET("/branches/:id/licenses", m.handleListBranchLicenses)
	owner.GET("/notifications", m.handleListNotifications)
	owner.PATCH("/notifications/:id/read", m.handleMarkNotificationRead)

	// Public tablet routes: no auth, the signed key is the credential.
	rg.GET("/licenses/public-key", m.handlePublicKey)
	rg.POST("/licenses/verify", m.handleVerifyLicense)

	rg.GET("/subscriptions/:id/proof", authMW, authctx.RequireRole("owner", "superadmin"), m.handleDownloadProof)
}
