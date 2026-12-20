package umkm

import (
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"
	"golang.org/x/crypto/bcrypt"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

func hashPIN(pin string) string {
	// Deterministic SHA-256 per branch_id allows UNIQUE(branch_id, pin_hash) in DB.
	sum := sha256.Sum256([]byte(pin))
	return hex.EncodeToString(sum[:])
}

func writeStoreErr(c *gin.Context, err error) {
	switch {
	case errors.Is(err, ErrNotFound), errors.Is(err, tenancy.ErrNotFound):
		apiresp.Err(c, http.StatusNotFound, "Resource not found")
	case errors.Is(err, ErrConflict):
		apiresp.Err(c, http.StatusConflict, "Resource already exists")
	default:
		apiresp.Err(c, http.StatusInternalServerError, "Internal server error")
	}
}

// branchUMKM resolves the UMKM of the :id branch for the caller, writing 404 when it is not accessible.
func (m *Module) branchUMKM(c *gin.Context) (string, bool) {
	claims, _ := authctx.GetClaims(c)
	umkmID, err := tenancy.BranchScope(c.Request.Context(), m.lookup, claims, c.Param("id"))
	if err != nil {
		writeStoreErr(c, err)
		return "", false
	}
	return umkmID, true
}

// listScope resolves the UMKM IDs the caller may access, narrowed to requested when set.
func (m *Module) listScope(c *gin.Context, requested string) ([]string, bool) {
	claims, _ := authctx.GetClaims(c)
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, requested)
	if err != nil {
		writeStoreErr(c, err)
		return nil, false
	}
	return ids, true
}

func trimPtr(s *string) *string {
	if s == nil {
		return nil
	}
	t := strings.TrimSpace(*s)
	return &t
}

// blankName writes apiresp's 422 envelope when a trimmed UMKM name is empty; binding tags do not trim.
func blankName(c *gin.Context, name *string) bool {
	if name == nil || strings.TrimSpace(*name) != "" {
		return false
	}
	c.JSON(http.StatusUnprocessableEntity, apiresp.Envelope{
		Message: "Validation failed",
		Data:    gin.H{"errors": map[string][]string{"name": {"Field is required"}}},
		Status:  http.StatusUnprocessableEntity,
	})
	return true
}

// --- Superadmin Handlers ---

func (m *Module) handleCreateOwner(c *gin.Context) {
	var req struct {
		Name     string `json:"name" binding:"required"`
		Email    string `json:"email" binding:"required,email"`
		Password string `json:"password" binding:"required,min=6"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		apiresp.Err(c, http.StatusInternalServerError, "Internal server error")
		return
	}
	o, err := m.store.CreateOwner(c.Request.Context(), strings.TrimSpace(req.Name), strings.TrimSpace(req.Email), string(hash))
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.Created(c, "Owner created", gin.H{"id": o.ID, "name": o.Name, "email": o.Email, "role": "owner", "is_active": o.IsActive})
}

func (m *Module) handleListOwners(c *gin.Context) {
	list, err := m.store.ListOwners(c.Request.Context())
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Owners retrieved", list)
}

func (m *Module) handleListUMKMs(c *gin.Context) {
	list, err := m.store.ListUMKMs(c.Request.Context())
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "UMKMs retrieved", list)
}

func (m *Module) handleGetUMKMByID(c *gin.Context) {
	u, err := m.store.GetUMKM(c.Request.Context(), c.Param("id"))
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "UMKM retrieved", u)
}

func (m *Module) handleAdminListBranches(c *gin.Context) {
	umkmID := c.Param("id")
	if _, err := m.store.GetUMKM(c.Request.Context(), umkmID); err != nil {
		writeStoreErr(c, err)
		return
	}
	list, err := m.store.ListBranches(c.Request.Context(), []string{umkmID})
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Branches retrieved", list)
}

func (m *Module) handleSetUMKMStatus(c *gin.Context) {
	var req struct {
		IsActive *bool `json:"is_active" binding:"required"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	if err := m.store.SetUMKMStatus(c.Request.Context(), c.Param("id"), *req.IsActive); err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "UMKM status updated", nil)
}

// --- Owner UMKM Handlers ---

func (m *Module) handleGetMyUMKM(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	if claims.Role == "owner" {
		apiresp.Err(c, http.StatusBadRequest, "use GET /umkms")
		return
	}
	u, err := m.store.GetUMKM(c.Request.Context(), claims.UMKMID)
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "UMKM retrieved", u)
}

func (m *Module) handleCreateOwnUMKM(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	var req struct {
		Name    string `json:"name" binding:"required"`
		Phone   string `json:"phone"`
		Address string `json:"address"`
	}
	if !apiresp.BindJSON(c, &req) || blankName(c, &req.Name) {
		return
	}
	u, err := m.store.CreateUMKM(c.Request.Context(), claims.UserID, strings.TrimSpace(req.Name), strings.TrimSpace(req.Phone), strings.TrimSpace(req.Address))
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.Created(c, "UMKM created", u)
}

func (m *Module) handleListOwnUMKMs(c *gin.Context) {
	ids, ok := m.listScope(c, "")
	if !ok {
		return
	}
	list, err := m.store.ListOwnerUMKMs(c.Request.Context(), ids)
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "UMKMs retrieved", list)
}

func (m *Module) handleUpdateOwnUMKM(c *gin.Context) {
	if _, ok := m.listScope(c, c.Param("id")); !ok {
		return
	}
	var req struct {
		Name    *string `json:"name" binding:"omitempty,min=1"`
		Phone   *string `json:"phone"`
		Address *string `json:"address"`
	}
	if !apiresp.BindJSON(c, &req) || blankName(c, req.Name) {
		return
	}
	u, err := m.store.UpdateUMKM(c.Request.Context(), c.Param("id"), trimPtr(req.Name), trimPtr(req.Phone), trimPtr(req.Address))
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "UMKM updated", u)
}

// --- Owner & Branch Admin Handlers ---

func (m *Module) handleCreateBranch(c *gin.Context) {
	var req struct {
		UMKMID  string `json:"umkm_id" binding:"required,uuid"`
		Name    string `json:"name" binding:"required"`
		Address string `json:"address"`
		Phone   string `json:"phone"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	if _, ok := m.listScope(c, req.UMKMID); !ok {
		return
	}
	b, err := m.store.CreateBranch(c.Request.Context(), req.UMKMID, strings.TrimSpace(req.Name), strings.TrimSpace(req.Address), strings.TrimSpace(req.Phone))
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.Created(c, "Branch created", b)
}

func (m *Module) handleListBranches(c *gin.Context) {
	ids, ok := m.listScope(c, c.Query("umkm_id"))
	if !ok {
		return
	}
	list, err := m.store.ListBranches(c.Request.Context(), ids)
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Branches retrieved", list)
}

func (m *Module) handleUpdateBranch(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	var req struct {
		Name     string `json:"name"`
		Address  string `json:"address"`
		Phone    string `json:"phone"`
		IsActive *bool  `json:"is_active"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	b, err := m.store.UpdateBranch(c.Request.Context(), umkmID, c.Param("id"), strings.TrimSpace(req.Name), strings.TrimSpace(req.Address), strings.TrimSpace(req.Phone), req.IsActive)
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Branch updated", b)
}

func (m *Module) handleGetBranchSettings(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	st, err := m.store.GetBranchSettings(c.Request.Context(), umkmID, c.Param("id"))
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Branch settings retrieved", st)
}

func (m *Module) handleUpdateBranchSettings(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	var st BranchSettings
	if !apiresp.BindJSON(c, &st) {
		return
	}
	st.BranchID = c.Param("id")
	if st.ReceiptPrefix == "" {
		st.ReceiptPrefix = "INV"
	}
	if st.TaxName == "" {
		st.TaxName = "PPN"
	}
	updated, err := m.store.UpsertBranchSettings(c.Request.Context(), umkmID, st)
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Branch settings updated", updated)
}

func (m *Module) handleCreateBranchWebUser(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	var req struct {
		Name     string `json:"name" binding:"required"`
		Email    string `json:"email" binding:"required,email"`
		Password string `json:"password" binding:"required,min=6"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		apiresp.Err(c, http.StatusInternalServerError, "Internal server error")
		return
	}
	id, err := m.store.CreateBranchWebUser(c.Request.Context(), CreateBranchWebUserInput{
		UMKMID:       umkmID,
		BranchID:     c.Param("id"),
		Name:         strings.TrimSpace(req.Name),
		Email:        strings.TrimSpace(req.Email),
		PasswordHash: string(hash),
	})
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.Created(c, "Branch web user created", gin.H{"id": id, "role": "branch_admin"})
}

func (m *Module) handleListBranchWebUsers(c *gin.Context) {
	ids, ok := m.listScope(c, c.Query("umkm_id"))
	if !ok {
		return
	}
	list, err := m.store.ListBranchWebUsers(c.Request.Context(), ids)
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Branch web users retrieved", list)
}

func (m *Module) handleCreateStaff(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	var req struct {
		Name string `json:"name" binding:"required"`
		Role string `json:"role" binding:"required,oneof=branch_admin cashier"`
		PIN  string `json:"pin" binding:"required,min=4,max=8"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	st, err := m.store.CreateStaff(c.Request.Context(), CreateStaffInput{
		UMKMID:   umkmID,
		BranchID: c.Param("id"),
		Name:     strings.TrimSpace(req.Name),
		Role:     req.Role,
		PINHash:  hashPIN(req.PIN),
	})
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.Created(c, "Staff created", st)
}

func (m *Module) handleListStaff(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	list, err := m.store.ListStaff(c.Request.Context(), umkmID, c.Param("id"))
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Staff retrieved", list)
}

func (m *Module) handleUpdateStaff(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	var req struct {
		Name     string `json:"name"`
		Role     string `json:"role" binding:"omitempty,oneof=branch_admin cashier"`
		IsActive *bool  `json:"is_active"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	st, err := m.store.UpdateStaff(c.Request.Context(), umkmID, c.Param("id"), c.Param("staffId"), strings.TrimSpace(req.Name), req.Role, req.IsActive)
	if err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "Staff updated", st)
}

func (m *Module) handleResetStaffPIN(c *gin.Context) {
	umkmID, ok := m.branchUMKM(c)
	if !ok {
		return
	}
	var req struct {
		PIN string `json:"pin" binding:"required,min=4,max=8"`
	}
	if !apiresp.BindJSON(c, &req) {
		return
	}
	if err := m.store.UpdateStaffPIN(c.Request.Context(), umkmID, c.Param("id"), c.Param("staffId"), hashPIN(req.PIN)); err != nil {
		writeStoreErr(c, err)
		return
	}
	apiresp.OK(c, "PIN updated", nil)
}
