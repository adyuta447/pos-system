package config

import (
	"os"
	"strconv"
	"strings"
	"time"
)

// DevJWTSecret is the public fallback secret, accepted only in development.
const DevJWTSecret = "dev-secret-change-in-production"

// Config holds application-level configuration loaded from environment variables.
type Config struct {
	Port        string
	AppEnv      string
	DatabaseURL string
	JWTSecret   string
	JWTExpiry   time.Duration
	// CORSAllowedOrigins lists browser origins allowed to call the API.
	CORSAllowedOrigins []string
	// LicenseSigningKey is the base64-encoded Ed25519 seed used to sign/verify license keys.
	LicenseSigningKey string
	// UploadDir is the directory on disk where uploaded files are stored.
	UploadDir string
}

// Load reads configuration from environment variables with sensible defaults.
func Load() Config {
	mins := 60 * 24 // 24h default
	if v := os.Getenv("JWT_EXPIRY_MINUTES"); v != "" {
		if parsed, err := strconv.Atoi(v); err == nil && parsed > 0 {
			mins = parsed
		}
	}
	return Config{
		Port:               getEnv("PORT", "8080"),
		AppEnv:             os.Getenv("APP_ENV"), // unset is not development: no dev signing-key fallback
		DatabaseURL:        getEnv("DATABASE_URL", "postgres://pos:pos_secret@localhost:5433/pos_umkm?sslmode=disable"),
		JWTSecret:          getEnv("JWT_SECRET", DevJWTSecret),
		JWTExpiry:          time.Duration(mins) * time.Minute,
		CORSAllowedOrigins: splitList(getEnv("CORS_ALLOWED_ORIGINS", "http://localhost:3000")),
		LicenseSigningKey:  getEnv("LICENSE_SIGNING_KEY", ""),
		UploadDir:          getEnv("UPLOAD_DIR", "./uploads"),
	}
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func splitList(v string) []string {
	var out []string
	for _, p := range strings.Split(v, ",") {
		if p = strings.TrimSpace(p); p != "" {
			out = append(out, p)
		}
	}
	return out
}
