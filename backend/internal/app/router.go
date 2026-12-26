package app

import (
	"crypto/ed25519"
	"database/sql"
	"errors"
	"fmt"
	"log"
	"net/http"
	"strings"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"pos-system/backend/internal/modules/attendance"
	"pos-system/backend/internal/modules/auth"
	"pos-system/backend/internal/modules/catalog"
	"pos-system/backend/internal/modules/expenses"
	"pos-system/backend/internal/modules/licensing"
	"pos-system/backend/internal/modules/pos"
	"pos-system/backend/internal/modules/reporting"
	"pos-system/backend/internal/modules/tabletsync"
	"pos-system/backend/internal/modules/umkm"
	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/config"
	"pos-system/backend/internal/platform/licensekey"
	"pos-system/backend/internal/platform/tenancy"
)

// ModuleRegistrar is implemented by each domain module to register its HTTP routes.
type ModuleRegistrar interface {
	RegisterRoutes(rg *gin.RouterGroup)
}

// signingKey loads the license signing key; only development may fall back to the public dev seed.
func signingKey(cfg config.Config) (ed25519.PrivateKey, error) {
	seed := cfg.LicenseSigningKey
	if seed == "" {
		if cfg.AppEnv != "development" {
			return nil, errors.New("LICENSE_SIGNING_KEY is not set: set LICENSE_SIGNING_KEY, or APP_ENV=development for local dev")
		}
		log.Println("WARNING: LICENSE_SIGNING_KEY not set; using the public development seed")
		seed = licensekey.DevSeed
	}
	key, err := licensekey.PrivateKeyFromSeed(seed)
	if err != nil {
		return nil, fmt.Errorf("invalid LICENSE_SIGNING_KEY: %w", err)
	}
	return key, nil
}

// checkJWTSecret refuses a guessable token secret outside development: anyone holding it can forge logins.
func checkJWTSecret(cfg config.Config) error {
	if cfg.AppEnv == "development" {
		return nil
	}
	if cfg.JWTSecret == config.DevJWTSecret || len(cfg.JWTSecret) < 32 {
		return errors.New("JWT_SECRET must be set to a random value of at least 32 characters, or APP_ENV=development for local dev")
	}
	return nil
}

// NewRouter wires all domain modules and Gin middleware into an http.Handler.
func NewRouter(cfg config.Config, pool *sql.DB) http.Handler {
	r := gin.New()
	r.HandleMethodNotAllowed = true
	r.Use(gin.Logger(), apperr.Recovery(), cors.New(cors.Config{
		AllowOrigins: cfg.CORSAllowedOrigins,
		AllowMethods: []string{"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"},
		AllowHeaders: []string{"Authorization", "Content-Type"},
	}), apperr.Middleware(), requireUUIDs)
	r.NoRoute(func(c *gin.Context) { _ = c.Error(apperr.RouteNotFound()) })
	r.NoMethod(func(c *gin.Context) { _ = c.Error(apperr.MethodNotAllowed()) })

	r.GET("/health", func(c *gin.Context) {
		apiresp.OK(c, "Service healthy", gin.H{"status": "ok"})
	})

	key, err := signingKey(cfg)
	if err != nil {
		log.Fatal(err)
	}

	if err := checkJWTSecret(cfg); err != nil {
		log.Fatal(err)
	}

	v1 := r.Group("/api/v1")
	lookup := tenancy.NewPGLookup(pool)
	modules := []ModuleRegistrar{
		auth.NewModule(auth.NewPGStore(pool), cfg.JWTSecret, cfg.JWTExpiry),
		umkm.NewModule(umkm.NewPGStore(pool), lookup, cfg.JWTSecret),
		licensing.NewModule(licensing.NewPGStore(pool), lookup, cfg.JWTSecret,
			licensing.ModuleConfig{UploadDir: cfg.UploadDir, SigningKey: key}),
		catalog.NewModule(catalog.NewPGStore(pool), lookup, cfg.JWTSecret),
		pos.NewModule(pos.NewPGStore(pool), lookup, cfg.JWTSecret),
		attendance.NewModule(attendance.NewPGStore(pool), lookup, cfg.JWTSecret),
		reporting.NewModule(reporting.NewPGStore(pool), lookup, cfg.JWTSecret),
		expenses.NewModule(expenses.NewPGStore(pool), lookup, cfg.JWTSecret),
		tabletsync.NewModule(tabletsync.NewPGStore(pool), cfg.JWTSecret),
	}

	for _, m := range modules {
		m.RegisterRoutes(v1)
	}

	return r
}

// requireUUIDs answers 404 for any ID that is not a UUID (path :id/:staffId, query *_id),
// since no such resource can exist and Postgres would otherwise fail the query with a 500.
func requireUUIDs(c *gin.Context) {
	isID := func(key string) bool {
		return key == "id" || strings.HasSuffix(key, "Id") || strings.HasSuffix(key, "_id")
	}
	for _, p := range c.Params {
		if isID(p.Key) && uuid.Validate(p.Value) != nil {
			_ = c.Error(apperr.NotFound())
			c.Abort()
			return
		}
	}
	for key, vals := range c.Request.URL.Query() {
		for _, v := range vals {
			if isID(key) && v != "" && uuid.Validate(v) != nil {
				_ = c.Error(apperr.NotFound())
				c.Abort()
				return
			}
		}
	}
	c.Next()
}
