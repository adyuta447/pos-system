package licensing

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"time"

	"github.com/google/uuid"

	"pos-system/backend/internal/platform/apperr"
)

var (
	ErrNotFound     = apperr.NotFound()
	ErrInvalidState = apperr.InvalidState("Resource is not in a valid state for this action")
)

type Subscription struct {
	ID              string     `json:"id"`
	UMKMID          string     `json:"umkm_id"`
	UMKMName        string     `json:"umkm_name,omitempty"`
	BranchID        string     `json:"branch_id"`
	BranchName      string     `json:"branch_name,omitempty"`
	Amount          int        `json:"amount"`
	PaymentMethod   string     `json:"payment_method"`
	PaymentProofURL string     `json:"-"` // path under UploadDir; served only via GET /subscriptions/:id/proof
	HasProof        bool       `json:"has_proof"`
	Status          string     `json:"status"`
	ConfirmedAt     *time.Time `json:"confirmed_at"`
	Notes           string     `json:"notes"`
	CreatedAt       time.Time  `json:"created_at"`
	LicenseKey      string     `json:"license_key,omitempty"`
	ExpiresAt       *time.Time `json:"expires_at,omitempty"`
	LicenseStatus   string     `json:"license_status,omitempty"`
}

type License struct {
	ID             string     `json:"id"`
	UMKMID         string     `json:"umkm_id"`
	BranchID       string     `json:"branch_id"`
	SubscriptionID string     `json:"subscription_transaction_id"`
	LicenseKey     string     `json:"license_key"`
	Status         string     `json:"status"`
	DurationDays   int        `json:"duration_days"`
	ActivatedAt    *time.Time `json:"activated_at"`
	ExpiresAt      *time.Time `json:"expires_at"`
	CreatedAt      time.Time  `json:"created_at"`
}

// VerifyRecord is a license plus the branch and UMKM state a tablet needs to unlock.
type VerifyRecord struct {
	License                  License
	BranchName, UMKMName     string
	BranchActive, UMKMActive bool
}

type Notification struct {
	ID        string     `json:"id"`
	BranchID  string     `json:"branch_id"`
	Title     string     `json:"title"`
	Message   string     `json:"message"`
	SentAt    *time.Time `json:"sent_at"`
	ReadAt    *time.Time `json:"read_at"`
	CreatedAt time.Time  `json:"created_at"`
}

type CreateSubscriptionInput struct {
	ID              string
	UMKMID          string
	BranchID        string
	PaymentMethod   string
	PaymentProofURL string
	Notes           string
}

// ConfirmInput carries a confirmed payment and the signed license issued for it.
type ConfirmInput struct {
	SubscriptionID, AdminID, Notes, LicenseID, LicenseKey string
	ExpiresAt                                             time.Time
	DurationDays                                          int
}

// Filter narrows list queries; empty fields are ignored.
type Filter struct {
	UMKMID   string
	BranchID string
	Status   string
}

// Store defines persistence operations for the licensing module.
type Store interface {
	CreateSubscription(ctx context.Context, in CreateSubscriptionInput) (Subscription, error)
	ListSubscriptions(ctx context.Context, f Filter) ([]Subscription, error)
	HasPendingSubscription(ctx context.Context, branchID string) (bool, error)
	// GetSubscription returns ErrNotFound when the subscription does not exist.
	GetSubscription(ctx context.Context, id string) (Subscription, error)
	// ConfirmSubscription marks a pending payment confirmed and stores its active license in one transaction.
	ConfirmSubscription(ctx context.Context, in ConfirmInput) (License, error)
	RejectSubscription(ctx context.Context, id, adminID, notes string) error

	ListLicenses(ctx context.Context, f Filter) ([]License, error)
	RevokeLicense(ctx context.Context, id string) error
	// FindLicenseForVerify returns ErrNotFound when no license has this key.
	FindLicenseForVerify(ctx context.Context, key string) (VerifyRecord, error)
	// MarkLicenseActivated sets activated_at on the license's first successful verification.
	MarkLicenseActivated(ctx context.Context, licenseID string) error
	// LatestExpiry returns the latest expires_at among the branch's non-revoked licenses, or nil when there is none.
	LatestExpiry(ctx context.Context, branchID string) (*time.Time, error)

	ListNotifications(ctx context.Context, umkmIDs []string) ([]Notification, error)
	MarkNotificationRead(ctx context.Context, umkmIDs []string, id string) error
}

type pgStore struct {
	db *sql.DB
}

func NewPGStore(db *sql.DB) Store {
	return &pgStore{db: db}
}

func newID() (string, error) {
	id, err := uuid.NewV7()
	if err != nil {
		return "", err
	}
	return id.String(), nil
}

// An active license past expires_at is reported as expired; no job rewrites the stored status.
const licenseColumns = `id, umkm_id, branch_id, subscription_transaction_id, license_key,
	CASE WHEN status = 'active' AND expires_at < now() THEN 'expired' ELSE status END,
	duration_days, activated_at, expires_at, created_at`

func scanLicense(row interface{ Scan(...any) error }) (License, error) {
	var l License
	err := row.Scan(&l.ID, &l.UMKMID, &l.BranchID, &l.SubscriptionID, &l.LicenseKey,
		&l.Status, &l.DurationDays, &l.ActivatedAt, &l.ExpiresAt, &l.CreatedAt)
	return l, err
}

// stateErr tells a missing row apart from a row in the wrong state after a guarded UPDATE matched nothing.
func (s *pgStore) stateErr(ctx context.Context, q *sql.Tx, query string, args ...any) error {
	var exists bool
	if err := q.QueryRowContext(ctx, query, args...).Scan(&exists); err != nil {
		return err
	}
	if exists {
		return ErrInvalidState
	}
	return ErrNotFound
}

func (s *pgStore) CreateSubscription(ctx context.Context, in CreateSubscriptionInput) (Subscription, error) {
	var sub Subscription
	err := s.db.QueryRowContext(ctx, `
		INSERT INTO subscription_transactions (id, umkm_id, branch_id, payment_method, payment_proof_url, notes)
		SELECT $1, b.umkm_id, b.id, NULLIF($2, ''), NULLIF($3, ''), NULLIF($4, '')
		FROM branches b WHERE b.id = $5 AND b.umkm_id = $6 AND b.deleted_at IS NULL
		RETURNING id, umkm_id, branch_id, amount, status, created_at`,
		in.ID, in.PaymentMethod, in.PaymentProofURL, in.Notes, in.BranchID, in.UMKMID,
	).Scan(&sub.ID, &sub.UMKMID, &sub.BranchID, &sub.Amount, &sub.Status, &sub.CreatedAt)
	if errors.Is(err, sql.ErrNoRows) {
		return Subscription{}, ErrNotFound
	}
	sub.PaymentMethod, sub.PaymentProofURL, sub.Notes = in.PaymentMethod, in.PaymentProofURL, in.Notes
	sub.HasProof = sub.PaymentProofURL != ""
	return sub, err
}

func (s *pgStore) HasPendingSubscription(ctx context.Context, branchID string) (bool, error) {
	var pending bool
	err := s.db.QueryRowContext(ctx, `SELECT EXISTS (
		SELECT 1 FROM subscription_transactions WHERE branch_id = $1 AND status = 'pending' AND deleted_at IS NULL)`,
		branchID).Scan(&pending)
	return pending, err
}

const subscriptionSelect = `
		SELECT t.id, t.umkm_id, m.name, t.branch_id, b.name, t.amount, COALESCE(t.payment_method, ''),
		       COALESCE(t.payment_proof_url, ''), t.status, t.confirmed_at, COALESCE(t.notes, ''), t.created_at,
		       COALESCE(l.license_key, ''), l.expires_at, COALESCE(l.status, '')
		FROM subscription_transactions t
		JOIN umkms m ON m.id = t.umkm_id
		JOIN branches b ON b.id = t.branch_id
		LEFT JOIN branch_licenses l ON l.subscription_transaction_id = t.id AND l.deleted_at IS NULL
		WHERE t.deleted_at IS NULL`

func scanSubscription(row interface{ Scan(...any) error }) (Subscription, error) {
	var sub Subscription
	err := row.Scan(&sub.ID, &sub.UMKMID, &sub.UMKMName, &sub.BranchID, &sub.BranchName, &sub.Amount, &sub.PaymentMethod,
		&sub.PaymentProofURL, &sub.Status, &sub.ConfirmedAt, &sub.Notes, &sub.CreatedAt,
		&sub.LicenseKey, &sub.ExpiresAt, &sub.LicenseStatus)
	sub.HasProof = sub.PaymentProofURL != ""
	return sub, err
}

func (s *pgStore) GetSubscription(ctx context.Context, id string) (Subscription, error) {
	sub, err := scanSubscription(s.db.QueryRowContext(ctx, subscriptionSelect+` AND t.id = $1`, id))
	if errors.Is(err, sql.ErrNoRows) {
		return Subscription{}, ErrNotFound
	}
	return sub, err
}

func (s *pgStore) ListSubscriptions(ctx context.Context, f Filter) ([]Subscription, error) {
	q := subscriptionSelect
	var args []any
	q, args = applyFilter(q, args, "t", f)
	rows, err := s.db.QueryContext(ctx, q+` ORDER BY t.created_at DESC`, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	out := []Subscription{}
	for rows.Next() {
		sub, err := scanSubscription(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, sub)
	}
	return out, rows.Err()
}

func applyFilter(q string, args []any, alias string, f Filter) (string, []any) {
	for col, val := range map[string]string{"umkm_id": f.UMKMID, "branch_id": f.BranchID, "status": f.Status} {
		if val != "" {
			args = append(args, val)
			q += fmt.Sprintf(" AND %s.%s = $%d", alias, col, len(args))
		}
	}
	return q, args
}

func (s *pgStore) ConfirmSubscription(ctx context.Context, in ConfirmInput) (License, error) {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return License{}, err
	}
	defer func() { _ = tx.Rollback() }()

	var umkmID, branchID string
	err = tx.QueryRowContext(ctx, `
		UPDATE subscription_transactions
		SET status = 'confirmed', confirmed_by = $1, confirmed_at = now(), notes = COALESCE(NULLIF($2, ''), notes), updated_at = now()
		WHERE id = $3 AND status = 'pending' AND deleted_at IS NULL
		RETURNING umkm_id, branch_id`,
		in.AdminID, in.Notes, in.SubscriptionID,
	).Scan(&umkmID, &branchID)
	if errors.Is(err, sql.ErrNoRows) {
		return License{}, s.stateErr(ctx, tx, `SELECT EXISTS (SELECT 1 FROM subscription_transactions WHERE id = $1 AND deleted_at IS NULL)`, in.SubscriptionID)
	}
	if err != nil {
		return License{}, err
	}

	l, err := scanLicense(tx.QueryRowContext(ctx, `
		INSERT INTO branch_licenses (id, umkm_id, branch_id, subscription_transaction_id, license_key, status, duration_days, expires_at, issued_by)
		VALUES ($1, $2, $3, $4, $5, 'active', $6, $7, $8)
		RETURNING `+licenseColumns,
		in.LicenseID, umkmID, branchID, in.SubscriptionID, in.LicenseKey, in.DurationDays, in.ExpiresAt, in.AdminID,
	))
	if err != nil {
		return License{}, err
	}
	return l, tx.Commit()
}

func (s *pgStore) RejectSubscription(ctx context.Context, id, adminID, notes string) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()

	res, err := tx.ExecContext(ctx, `
		UPDATE subscription_transactions
		SET status = 'rejected', confirmed_by = $1, confirmed_at = now(), notes = $2, updated_at = now()
		WHERE id = $3 AND status = 'pending' AND deleted_at IS NULL`,
		adminID, notes, id,
	)
	if err != nil {
		return err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return s.stateErr(ctx, tx, `SELECT EXISTS (SELECT 1 FROM subscription_transactions WHERE id = $1 AND deleted_at IS NULL)`, id)
	}
	return tx.Commit()
}

func (s *pgStore) ListLicenses(ctx context.Context, f Filter) ([]License, error) {
	q := `SELECT ` + licenseColumns + ` FROM branch_licenses l WHERE l.deleted_at IS NULL`
	var args []any
	status := f.Status
	f.Status = "" // status is derived (see licenseColumns), so filter it after scanning
	q, args = applyFilter(q, args, "l", f)
	rows, err := s.db.QueryContext(ctx, q+` ORDER BY l.created_at DESC`, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	out := []License{}
	for rows.Next() {
		l, err := scanLicense(rows)
		if err != nil {
			return nil, err
		}
		if status == "" || l.Status == status {
			out = append(out, l)
		}
	}
	return out, rows.Err()
}

func (s *pgStore) RevokeLicense(ctx context.Context, id string) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()

	res, err := tx.ExecContext(ctx, `
		UPDATE branch_licenses SET status = 'revoked', updated_at = now()
		WHERE id = $1 AND status IN ('unused', 'active') AND deleted_at IS NULL`, id)
	if err != nil {
		return err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return s.stateErr(ctx, tx, `SELECT EXISTS (SELECT 1 FROM branch_licenses WHERE id = $1 AND deleted_at IS NULL)`, id)
	}
	return tx.Commit()
}

func (s *pgStore) FindLicenseForVerify(ctx context.Context, key string) (VerifyRecord, error) {
	var r VerifyRecord
	l := &r.License
	err := s.db.QueryRowContext(ctx, `
		SELECT l.id, l.umkm_id, l.branch_id, l.subscription_transaction_id, l.license_key, l.status,
			l.duration_days, l.activated_at, l.expires_at, l.created_at,
			b.name, u.name, b.is_active AND b.deleted_at IS NULL, u.is_active AND u.deleted_at IS NULL
		FROM branch_licenses l
		JOIN branches b ON b.id = l.branch_id
		JOIN umkms u ON u.id = l.umkm_id
		WHERE l.license_key = $1 AND l.deleted_at IS NULL`, key,
	).Scan(&l.ID, &l.UMKMID, &l.BranchID, &l.SubscriptionID, &l.LicenseKey, &l.Status,
		&l.DurationDays, &l.ActivatedAt, &l.ExpiresAt, &l.CreatedAt,
		&r.BranchName, &r.UMKMName, &r.BranchActive, &r.UMKMActive)
	if errors.Is(err, sql.ErrNoRows) {
		return VerifyRecord{}, ErrNotFound
	}
	return r, err
}

func (s *pgStore) MarkLicenseActivated(ctx context.Context, licenseID string) error {
	_, err := s.db.ExecContext(ctx, `
		UPDATE branch_licenses SET activated_at = now(), updated_at = now()
		WHERE id = $1 AND activated_at IS NULL AND deleted_at IS NULL`, licenseID)
	return err
}

func (s *pgStore) LatestExpiry(ctx context.Context, branchID string) (*time.Time, error) {
	var latest *time.Time
	err := s.db.QueryRowContext(ctx, `
		SELECT MAX(expires_at) FROM branch_licenses
		WHERE branch_id = $1 AND status <> 'revoked' AND deleted_at IS NULL`, branchID).Scan(&latest)
	return latest, err
}

func (s *pgStore) ListNotifications(ctx context.Context, umkmIDs []string) ([]Notification, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT id, COALESCE(branch_id::text, ''), title, message, sent_at, read_at, created_at
		FROM notifications
		WHERE umkm_id = ANY($1) AND channel = 'web' AND deleted_at IS NULL
		ORDER BY created_at DESC
		LIMIT 100`, umkmIDs)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	out := []Notification{}
	for rows.Next() {
		var n Notification
		if err := rows.Scan(&n.ID, &n.BranchID, &n.Title, &n.Message, &n.SentAt, &n.ReadAt, &n.CreatedAt); err != nil {
			return nil, err
		}
		out = append(out, n)
	}
	return out, rows.Err()
}

func (s *pgStore) MarkNotificationRead(ctx context.Context, umkmIDs []string, id string) error {
	res, err := s.db.ExecContext(ctx, `
		UPDATE notifications SET read_at = COALESCE(read_at, now()), updated_at = now()
		WHERE id = $1 AND umkm_id = ANY($2) AND channel = 'web' AND deleted_at IS NULL`, id, umkmIDs)
	if err != nil {
		return err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return ErrNotFound
	}
	return nil
}
