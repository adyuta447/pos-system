package licensing

import (
	"crypto/ed25519"
	"encoding/base64"
	"errors"
	"io/fs"
	"log"
	"net/http"
	"path/filepath"
	"strings"
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/licensekey"
	"pos-system/backend/internal/platform/tenancy"
	"pos-system/backend/internal/platform/uploads"
)

// wib is Indonesia's western time zone (UTC+7, no DST); license dates are WIB calendar days.
var wib = time.FixedZone("WIB", 7*60*60)

// now is the clock; tests replace it to pin "today".
var now = time.Now

const dateLayout = "2006-01-02"

// todayWIB returns 00:00 WIB of the current WIB date.
func todayWIB() time.Time {
	y, mo, d := now().In(wib).Date()
	return time.Date(y, mo, d, 0, 0, 0, 0, wib)
}

// --- Superadmin Handlers ---

func (m *Module) handleAdminListSubscriptions(c *gin.Context) {
	status := c.Query("status")
	if status != "" && status != "pending" && status != "confirmed" && status != "rejected" {
		_ = c.Error(apperr.Validation(map[string][]string{"status": {"Must be one of: pending confirmed rejected"}}))
		return
	}
	list, err := m.store.ListSubscriptions(c.Request.Context(), Filter{
		UMKMID: c.Query("umkm_id"), BranchID: c.Query("branch_id"), Status: status,
	})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Subscriptions retrieved", list)
}

func (m *Module) handleConfirmSubscription(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	var req struct {
		ExpiresAt string `json:"expires_at"`
		Notes     string `json:"notes"`
	}
	if !apiresp.BindOptionalJSON(c, &req) {
		return
	}
	today := todayWIB()
	exp, err := time.ParseInLocation(dateLayout, req.ExpiresAt, wib)
	if err != nil || !exp.After(today) || exp.After(today.AddDate(0, 0, 366)) {
		_ = c.Error(apperr.Validation(map[string][]string{"expires_at": {"Must be a YYYY-MM-DD date after today and at most 366 days ahead"}}))
		return
	}
	sub, err := m.store.GetSubscription(c.Request.Context(), c.Param("id"))
	if err != nil {
		_ = c.Error(err)
		return
	}
	licenseID, err := newID()
	if err != nil {
		_ = c.Error(err)
		return
	}
	key, err := licensekey.Sign(m.cfg.SigningKey, licensekey.Payload{LicenseID: licenseID, BranchID: sub.BranchID, Expires: exp.Format(dateLayout)})
	if err != nil {
		_ = c.Error(err)
		return
	}
	l, err := m.store.ConfirmSubscription(c.Request.Context(), ConfirmInput{
		SubscriptionID: sub.ID,
		AdminID:        claims.UserID,
		Notes:          strings.TrimSpace(req.Notes),
		LicenseID:      licenseID,
		LicenseKey:     key,
		ExpiresAt:      exp,
		DurationDays:   int(exp.Sub(today).Hours() / 24), // fixed zone, so every day is 24h
	})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Subscription confirmed", l)
}

// handleDefaultExpiry suggests an expiry 30 days after the later of today and the branch's current paid period.
func (m *Module) handleDefaultExpiry(c *gin.Context) {
	sub, err := m.store.GetSubscription(c.Request.Context(), c.Param("id"))
	if err != nil {
		_ = c.Error(err)
		return
	}
	latest, err := m.store.LatestExpiry(c.Request.Context(), sub.BranchID)
	if err != nil {
		_ = c.Error(err)
		return
	}
	base := todayWIB()
	if latest != nil {
		y, mo, d := latest.In(wib).Date()
		if l := time.Date(y, mo, d, 0, 0, 0, 0, wib); l.After(base) {
			base = l
		}
	}
	apiresp.OK(c, "Default expiry calculated", gin.H{"expires_at": base.AddDate(0, 0, 30).Format(dateLayout)})
}

func (m *Module) handleRejectSubscription(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	var req struct {
		Notes string `json:"notes" binding:"required"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	if err := m.store.RejectSubscription(c.Request.Context(), c.Param("id"), claims.UserID, strings.TrimSpace(req.Notes)); err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Subscription rejected", nil)
}

func (m *Module) handleAdminListLicenses(c *gin.Context) {
	list, err := m.store.ListLicenses(c.Request.Context(), Filter{
		UMKMID: c.Query("umkm_id"), BranchID: c.Query("branch_id"), Status: c.Query("status"),
	})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Licenses retrieved", list)
}

func (m *Module) handleRevokeLicense(c *gin.Context) {
	if err := m.store.RevokeLicense(c.Request.Context(), c.Param("id")); err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "License revoked", nil)
}

// --- Owner Handlers ---

// branchUMKM resolves the UMKM of a branch the caller owns; it writes the error response and returns false otherwise.
func (m *Module) branchUMKM(c *gin.Context) (string, bool) {
	claims, _ := authctx.GetClaims(c)
	umkmID, err := tenancy.BranchScope(c.Request.Context(), m.lookup, claims, c.Param("id"))
	if err != nil {
		_ = c.Error(err)
		return "", false
	}
	return umkmID, true
}

// formOverheadBytes allows for multipart boundaries and text fields on top of the proof file.
const formOverheadBytes = 1 << 20

func (m *Module) handleCreateSubscription(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	// Cut off huge uploads before multipart parsing buffers them.
	c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, uploads.MaxProofBytes+formOverheadBytes)
	if _, err := c.MultipartForm(); err != nil {
		_ = c.Error(apperr.Validation(map[string][]string{"proof": {"Must be a multipart upload of at most 5 MB"}}))
		return
	}
	method := strings.TrimSpace(c.PostForm("payment_method"))
	if method != "transfer" && method != "qris" {
		_ = c.Error(apperr.Validation(map[string][]string{"payment_method": {"Must be one of: transfer qris"}}))
		return
	}
	fh, err := c.FormFile("proof")
	if err != nil {
		_ = c.Error(apperr.Validation(map[string][]string{"proof": {"Field is required"}}))
		return
	}
	branchID := c.Param("id")
	pending, err := m.store.HasPendingSubscription(c.Request.Context(), branchID)
	if err != nil {
		_ = c.Error(err)
		return
	}
	if pending {
		_ = c.Error(apperr.Conflict("Payment already pending"))
		return
	}

	f, err := fh.Open()
	if err != nil {
		_ = c.Error(err)
		return
	}
	data, _, ext, err := uploads.ReadProof(f)
	f.Close()
	if errors.Is(err, uploads.ErrUnsupported) || errors.Is(err, uploads.ErrTooLarge) {
		_ = c.Error(apperr.Validation(map[string][]string{"proof": {"Must be a JPEG, PNG, WEBP or PDF file of at most 5 MB"}}))
		return
	}
	if err != nil {
		_ = c.Error(err)
		return
	}

	id, err := newID()
	if err != nil {
		_ = c.Error(err)
		return
	}
	rel := "subscriptions/" + id + ext
	if err := uploads.Save(m.cfg.UploadDir, rel, data); err != nil {
		_ = c.Error(err)
		return
	}
	sub, err := m.store.CreateSubscription(c.Request.Context(), CreateSubscriptionInput{
		ID:              id,
		UMKMID:          umkmID,
		BranchID:        branchID,
		PaymentMethod:   method,
		PaymentProofURL: rel,
		Notes:           strings.TrimSpace(c.PostForm("notes")),
	})
	if err != nil {
		if rmErr := uploads.Remove(m.cfg.UploadDir, rel); rmErr != nil && !errors.Is(rmErr, fs.ErrNotExist) {
			log.Printf("licensing: remove orphaned proof %s: %v", rel, rmErr)
		}
		_ = c.Error(err)
		return
	}
	apiresp.Created(c, "Subscription submitted", sub)
}

// proofContentTypes maps the extensions ReadProof assigns (from file bytes) to their content types.
var proofContentTypes = map[string]string{
	".png": "image/png", ".jpg": "image/jpeg", ".webp": "image/webp", ".pdf": "application/pdf",
}

// handleDownloadProof serves a payment proof to superadmins and to the owner of the subscription's branch.
func (m *Module) handleDownloadProof(c *gin.Context) {
	sub, err := m.store.GetSubscription(c.Request.Context(), c.Param("id"))
	if err != nil {
		_ = c.Error(err)
		return
	}
	if claims, _ := authctx.GetClaims(c); claims.Role != "superadmin" {
		if _, err := tenancy.BranchScope(c.Request.Context(), m.lookup, claims, sub.BranchID); err != nil {
			_ = c.Error(err)
			return
		}
	}
	ct, ok := proofContentTypes[filepath.Ext(sub.PaymentProofURL)]
	if !ok {
		_ = c.Error(apperr.NotFound())
		return
	}
	f, err := uploads.Open(m.cfg.UploadDir, sub.PaymentProofURL)
	if errors.Is(err, fs.ErrNotExist) {
		_ = c.Error(apperr.NotFound())
		return
	}
	if err != nil {
		_ = c.Error(err)
		return
	}
	defer f.Close()
	info, err := f.Stat()
	if err != nil {
		_ = c.Error(err)
		return
	}
	c.DataFromReader(http.StatusOK, info.Size(), ct, f, map[string]string{
		"Content-Disposition":    "inline",
		"X-Content-Type-Options": "nosniff",
	})
}

func (m *Module) handleListBranchSubscriptions(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	list, err := m.store.ListSubscriptions(c.Request.Context(), Filter{UMKMID: umkmID, BranchID: c.Param("id")})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Subscriptions retrieved", list)
}

func (m *Module) handleListBranchLicenses(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	list, err := m.store.ListLicenses(c.Request.Context(), Filter{UMKMID: umkmID, BranchID: c.Param("id")})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Licenses retrieved", gin.H{"licenses": list, "active_until": activeUntil(list, now())})
}

// activeUntil returns the end of the branch's paid period, or nil when it has none left.
func activeUntil(list []License, now time.Time) *time.Time {
	var until *time.Time
	for _, l := range list {
		if l.Status == "active" && l.ExpiresAt != nil && l.ExpiresAt.After(now) && (until == nil || l.ExpiresAt.After(*until)) {
			until = l.ExpiresAt
		}
	}
	return until
}

func (m *Module) handleListNotifications(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, c.Query("umkm_id"))
	if err != nil {
		_ = c.Error(err)
		return
	}
	if len(ids) == 0 {
		apiresp.OK(c, "Notifications retrieved", []Notification{})
		return
	}
	list, err := m.store.ListNotifications(c.Request.Context(), ids)
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Notifications retrieved", list)
}

func (m *Module) handleMarkNotificationRead(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, "")
	if err == nil {
		err = m.store.MarkNotificationRead(c.Request.Context(), ids, c.Param("id"))
	}
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Notification marked as read", nil)
}

// --- Public (tablet) Handlers ---

func (m *Module) handlePublicKey(c *gin.Context) {
	pub := m.cfg.SigningKey.Public().(ed25519.PublicKey)
	apiresp.OK(c, "Public key retrieved", gin.H{"algorithm": "ed25519", "public_key": base64.StdEncoding.EncodeToString(pub)})
}

// handleVerifyLicense unlocks a tablet. Expiry comes from the signed payload, never from the DB.
func (m *Module) handleVerifyLicense(c *gin.Context) {
	var req struct {
		LicenseKey string `json:"license_key"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	key := strings.TrimSpace(req.LicenseKey)
	p, err := licensekey.Verify(m.cfg.SigningKey.Public().(ed25519.PublicKey), key)
	if err != nil {
		_ = c.Error(apperr.New(http.StatusUnprocessableEntity, apperr.CodeLicenseInvalid, "Invalid license key"))
		return
	}
	rec, err := m.store.FindLicenseForVerify(c.Request.Context(), key)
	if errors.Is(err, ErrNotFound) || (err == nil && (rec.License.ID != p.LicenseID || rec.License.BranchID != p.BranchID)) {
		_ = c.Error(apperr.New(http.StatusUnprocessableEntity, apperr.CodeLicenseInvalid, "Invalid license key"))
		return
	}
	if err != nil {
		_ = c.Error(err)
		return
	}
	if rec.License.Status == "revoked" {
		_ = c.Error(apperr.New(http.StatusForbidden, apperr.CodeLicenseRevoked, "License revoked"))
		return
	}
	exp, err := time.ParseInLocation(dateLayout, p.Expires, wib)
	if err != nil {
		_ = c.Error(apperr.New(http.StatusUnprocessableEntity, apperr.CodeLicenseInvalid, "Invalid license key"))
		return
	}
	if !todayWIB().Before(exp) {
		_ = c.Error(apperr.New(http.StatusForbidden, apperr.CodeLicenseExpired, "License expired"))
		return
	}
	if !rec.BranchActive || !rec.UMKMActive {
		_ = c.Error(apperr.New(http.StatusForbidden, apperr.CodeBranchInactive, "Branch inactive"))
		return
	}
	if err := m.store.MarkLicenseActivated(c.Request.Context(), rec.License.ID); err != nil {
		_ = c.Error(err)
		return
	}
	syncToken, err := authctx.GenerateToken(m.jwtSecret, authctx.Claims{
		Role: authctx.RoleDevice, UMKMID: rec.License.UMKMID, BranchID: rec.License.BranchID, LicenseID: rec.License.ID,
	}, authctx.DeviceTokenTTL(exp, now()))
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "License verified", gin.H{
		"branch_id": rec.License.BranchID, "branch_name": rec.BranchName, "umkm_name": rec.UMKMName, "expires_at": p.Expires,
		"sync_token": syncToken,
	})
}
