package tabletsync

import (
	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/authctx"
)

// Module receives data pushed by tablets.
type Module struct {
	store     Store
	jwtSecret string
}

// NewModule creates the tablet sync module.
func NewModule(store Store, jwtSecret string) *Module {
	return &Module{store: store, jwtSecret: jwtSecret}
}

// RegisterRoutes mounts the sync endpoint onto the given router group. It accepts device tokens only.
func (m *Module) RegisterRoutes(rg *gin.RouterGroup) {
	rg.POST("/sync", authctx.RequireDevice(m.jwtSecret), m.handleSync)
}
