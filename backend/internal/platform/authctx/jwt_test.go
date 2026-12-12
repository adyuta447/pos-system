package authctx

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apperr"
)

func TestAuthAndRoleMiddleware(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"

	r := gin.New()
	r.Use(apperr.Middleware())
	r.GET("/admin", RequireAuth(secret), RequireRole("superadmin"), func(c *gin.Context) {
		claims, ok := GetClaims(c)
		if !ok || claims.UserID != "u1" {
			t.Fatalf("unexpected claims: %+v", claims)
		}
		c.Status(http.StatusOK)
	})

	// Missing token -> 401
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/admin", nil))
	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("expected 401, got %d", rec.Code)
	}

	// Wrong role -> 403
	ownerTok, err := GenerateToken(secret, Claims{UserID: "u1", UMKMID: "m1", Role: "owner"}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	rec = httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/admin", nil)
	req.Header.Set("Authorization", "Bearer "+ownerTok)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403, got %d", rec.Code)
	}

	// Valid role -> 200
	adminTok, err := GenerateToken(secret, Claims{UserID: "u1", Role: "superadmin"}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	rec = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/admin", nil)
	req.Header.Set("Authorization", "Bearer "+adminTok)
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
}

func deviceRouter(secret string) *gin.Engine {
	r := gin.New()
	r.Use(apperr.Middleware())
	r.GET("/device", RequireDevice(secret), func(c *gin.Context) {
		claims, ok := GetClaims(c)
		if !ok || claims.LicenseID != "l1" {
			c.Status(http.StatusInternalServerError)
			return
		}
		c.Status(http.StatusOK)
	})
	r.GET("/user", RequireAuth(secret), func(c *gin.Context) { c.Status(http.StatusOK) })
	return r
}

func getWithToken(r *gin.Engine, path, tok string) *httptest.ResponseRecorder {
	rec := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, path, nil)
	if tok != "" {
		req.Header.Set("Authorization", "Bearer "+tok)
	}
	r.ServeHTTP(rec, req)
	return rec
}

func TestRequireDevice(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	r := deviceRouter(secret)

	dev, err := GenerateToken(secret, Claims{UMKMID: "m1", BranchID: "b1", LicenseID: "l1", Role: RoleDevice}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	if rec := getWithToken(r, "/device", dev); rec.Code != http.StatusOK {
		t.Fatalf("device token: expected 200, got %d %s", rec.Code, rec.Body.String())
	}

	owner, err := GenerateToken(secret, Claims{UserID: "u1", UMKMID: "m1", Role: "owner"}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	rec := getWithToken(r, "/device", owner)
	if rec.Code != http.StatusForbidden || !strings.Contains(rec.Body.String(), `"FORBIDDEN"`) {
		t.Fatalf("owner token: expected 403 FORBIDDEN, got %d %s", rec.Code, rec.Body.String())
	}

	rec = getWithToken(r, "/device", "")
	if rec.Code != http.StatusUnauthorized || !strings.Contains(rec.Body.String(), `"UNAUTHENTICATED"`) {
		t.Fatalf("no header: expected 401 UNAUTHENTICATED, got %d %s", rec.Code, rec.Body.String())
	}

	rec = getWithToken(r, "/device", "garbage")
	if rec.Code != http.StatusUnauthorized || !strings.Contains(rec.Body.String(), `"UNAUTHENTICATED"`) {
		t.Fatalf("invalid token: expected 401 UNAUTHENTICATED, got %d %s", rec.Code, rec.Body.String())
	}
}

func TestRequireAuthRejectsDevice(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := "test-secret"
	r := deviceRouter(secret)

	dev, err := GenerateToken(secret, Claims{UMKMID: "m1", BranchID: "b1", LicenseID: "l1", Role: RoleDevice}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	rec := getWithToken(r, "/user", dev)
	if rec.Code != http.StatusUnauthorized || !strings.Contains(rec.Body.String(), `"UNAUTHENTICATED"`) {
		t.Fatalf("expected 401 UNAUTHENTICATED, got %d %s", rec.Code, rec.Body.String())
	}
}

func TestDeviceTokenTTL(t *testing.T) {
	wib := time.FixedZone("WIB", 7*60*60)
	expires := time.Date(2026, 12, 31, 0, 0, 0, 0, wib)
	now := time.Date(2026, 12, 11, 0, 0, 0, 0, wib)
	want := time.Duration(110*24) * time.Hour
	if got := DeviceTokenTTL(expires, now); got != want {
		t.Fatalf("expected %v, got %v", want, got)
	}
}
