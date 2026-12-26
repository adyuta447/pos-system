package tabletsync

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"net/http"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgconn"

	"pos-system/backend/internal/platform/apperr"
)

// Entity names used in Result.Accepted and Rejected.Entity.
const (
	entityCategories   = "categories"
	entityProducts     = "products"
	entityTransactions = "transactions"
	entityExpenses     = "expenses"
	entitySettings     = "settings"
)

// Store defines persistence operations for tablet sync.
type Store interface {
	// CheckDevice returns a 403 LICENSE_REVOKED error for a revoked license and a 401 error when the license
	// does not belong to the branch or the branch or UMKM is deleted. Inactive branches and expired licenses pass.
	CheckDevice(ctx context.Context, licenseID, branchID string) error
	// Apply stores the batch in one database transaction. Records rejected by the database are reported in
	// Result.Rejected and do not stop the rest; invalid lists records the caller already rejected, which are
	// skipped and copied into Result.Rejected. Any other error aborts the whole batch.
	Apply(ctx context.Context, s Scope, b Batch, invalid []Rejected) (Result, error)
	// LogSync records one push in sync_logs.
	LogSync(ctx context.Context, s Scope, deviceID string, r Result) error
}

type pgStore struct {
	db *sql.DB
}

func NewPGStore(db *sql.DB) Store {
	return &pgStore{db: db}
}

var (
	errConflict          = apperr.Conflict("Resource already exists")
	errReferenceConflict = apperr.New(http.StatusConflict, apperr.CodeReferenceConflict, "Resource is referenced by other data")
	errRevoked           = apperr.New(http.StatusForbidden, apperr.CodeLicenseRevoked, "License revoked")
)

func (s *pgStore) CheckDevice(ctx context.Context, licenseID, branchID string) error {
	var status string
	var deleted bool
	err := s.db.QueryRowContext(ctx, `
		SELECT l.status, (b.deleted_at IS NOT NULL OR u.deleted_at IS NOT NULL)
		FROM branch_licenses l
		JOIN branches b ON b.id = l.branch_id
		JOIN umkms u ON u.id = b.umkm_id
		WHERE l.id = $1 AND l.branch_id = $2 AND l.deleted_at IS NULL`,
		licenseID, branchID).Scan(&status, &deleted)
	if errors.Is(err, sql.ErrNoRows) {
		return apperr.Unauthenticated()
	}
	if err != nil {
		return err
	}
	if deleted {
		return apperr.Unauthenticated()
	}
	if status == "revoked" {
		return errRevoked
	}
	return nil
}

func (s *pgStore) Apply(ctx context.Context, sc Scope, b Batch, invalid []Rejected) (Result, error) {
	res := Result{
		Accepted: map[string]int{entityCategories: 0, entityProducts: 0, entityTransactions: 0, entityExpenses: 0},
		Rejected: append([]Rejected{}, invalid...),
		SyncedAt: time.Now().UTC(),
	}
	skip := make(map[[2]string]bool, len(invalid))
	for _, r := range invalid {
		skip[[2]string{r.Entity, r.ID}] = true
	}

	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return Result{}, err
	}
	defer func() { _ = tx.Rollback() }()
	w := &writer{ctx: ctx, tx: tx, sc: sc, res: &res, skip: skip}

	// Settings have no id of their own: a caller skips them by rejecting ("settings", ""); other ids do not match.
	if b.Settings != nil && !skip[[2]string{entitySettings, ""}] {
		if err := w.record(entitySettings, sc.BranchID, false, func() error { return w.settings(*b.Settings) }); err != nil {
			return Result{}, err
		}
	}
	for _, c := range b.Categories {
		if err := w.record(entityCategories, c.ID, true, func() error { return w.category(c) }); err != nil {
			return Result{}, err
		}
	}
	if b.Products != nil {
		keep := make([]string, 0, len(*b.Products))
		for _, p := range *b.Products {
			// A malformed id cannot name a stored product, and would make the uuid cast below fail the whole batch.
			// A skipped or rejected product with a valid id stays in keep so it is not deleted.
			if id, err := uuid.Parse(p.ID); err == nil {
				keep = append(keep, id.String())
			}
			if err := w.record(entityProducts, p.ID, true, func() error { return w.product(p) }); err != nil {
				return Result{}, err
			}
		}
		// The list is complete, so a branch product missing from it is gone on the tablet.
		// Rejected products stay: they are in the list.
		if _, err := tx.ExecContext(ctx, `
			UPDATE products SET deleted_at = now(), updated_at = now()
			WHERE branch_id = $1 AND deleted_at IS NULL AND NOT (id = ANY($2::text[]::uuid[]))`,
			sc.BranchID, keep); err != nil {
			return Result{}, err
		}
	}
	for _, t := range b.Transactions {
		if err := w.record(entityTransactions, t.ID, true, func() error { return w.transaction(t) }); err != nil {
			return Result{}, err
		}
	}
	for _, e := range b.Expenses {
		if err := w.record(entityExpenses, e.ID, true, func() error { return w.expense(e) }); err != nil {
			return Result{}, err
		}
	}
	if err := tx.Commit(); err != nil {
		return Result{}, err
	}
	return res, nil
}

// writer applies the records of one batch inside one database transaction.
type writer struct {
	ctx  context.Context
	tx   *sql.Tx
	sc   Scope
	res  *Result
	skip map[[2]string]bool
}

// record runs write in its own savepoint. A record-level error rolls the savepoint back and is reported in
// Result.Rejected; any other error is returned and aborts the batch. A skipped record counts as neither.
func (w *writer) record(entity, id string, counted bool, write func() error) error {
	if w.skip[[2]string{entity, id}] {
		return nil
	}
	if _, err := w.tx.ExecContext(w.ctx, `SAVEPOINT rec`); err != nil {
		return err
	}
	err := write()
	if err == nil {
		if _, err := w.tx.ExecContext(w.ctx, `RELEASE SAVEPOINT rec`); err != nil {
			return err
		}
		if counted {
			w.res.Accepted[entity]++
		}
		return nil
	}
	code, ok := recordErrorCode(err)
	if !ok {
		return err
	}
	if _, err := w.tx.ExecContext(w.ctx, `ROLLBACK TO SAVEPOINT rec`); err != nil {
		return err
	}
	if _, err := w.tx.ExecContext(w.ctx, `RELEASE SAVEPOINT rec`); err != nil {
		return err
	}
	w.res.Rejected = append(w.res.Rejected, Rejected{Entity: entity, ID: id, Code: code})
	return nil
}

// recordErrorCode reports whether err only concerns one record: a data error (class 22), an integrity
// violation (class 23) or one of this package's own API errors.
func recordErrorCode(err error) (string, bool) {
	var ae *apperr.Error
	if errors.As(err, &ae) {
		return ae.Code, true
	}
	var pg *pgconn.PgError
	if errors.As(err, &pg) && (pg.Code[:2] == "22" || pg.Code[:2] == "23") {
		return apperr.Translate(err).Code, true
	}
	return "", false
}

func (w *writer) settings(in Settings) error {
	closed := in.ClosedDates
	if closed == nil {
		closed = []string{}
	}
	id, err := uuid.NewV7()
	if err != nil {
		return err
	}
	_, err = w.tx.ExecContext(w.ctx, `
		INSERT INTO branch_settings (id, umkm_id, branch_id, work_days_per_week, closed_dates)
		VALUES ($1, $2, $3, $4, $5::text[]::date[])
		ON CONFLICT (branch_id) WHERE deleted_at IS NULL
		DO UPDATE SET work_days_per_week = EXCLUDED.work_days_per_week, closed_dates = EXCLUDED.closed_dates, updated_at = now()`,
		id.String(), w.sc.UMKMID, w.sc.BranchID, in.WorkDaysPerWeek, closed)
	return err
}

// overwrote tells a rejected upsert from a taken one: the guarded UPDATE touches no row when the id belongs to another branch.
func overwrote(r sql.Result, err error) error {
	if err != nil {
		return err
	}
	if n, err := r.RowsAffected(); err != nil {
		return err
	} else if n == 0 {
		return errConflict
	}
	return nil
}

func (w *writer) category(c Category) error {
	return overwrote(w.tx.ExecContext(w.ctx, `
		INSERT INTO categories (id, umkm_id, branch_id, name, active, created_at, updated_at, deleted_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
		ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name, active = EXCLUDED.active,
			created_at = EXCLUDED.created_at, updated_at = EXCLUDED.updated_at, deleted_at = EXCLUDED.deleted_at
		WHERE categories.branch_id = EXCLUDED.branch_id`,
		c.ID, w.sc.UMKMID, w.sc.BranchID, c.Name, c.Active, c.CreatedAt, c.UpdatedAt, c.DeletedAt))
}

func (w *writer) product(p Product) error {
	if err := overwrote(w.tx.ExecContext(w.ctx, `
		INSERT INTO products (id, umkm_id, branch_id, category_id, name, sku, price, stock, min_stock, active,
			hpp, electricity_per_portion, created_at, updated_at, deleted_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15)
		ON CONFLICT (id) DO UPDATE SET category_id = EXCLUDED.category_id, name = EXCLUDED.name, sku = EXCLUDED.sku,
			price = EXCLUDED.price, stock = EXCLUDED.stock, min_stock = EXCLUDED.min_stock, active = EXCLUDED.active,
			hpp = EXCLUDED.hpp, electricity_per_portion = EXCLUDED.electricity_per_portion,
			created_at = EXCLUDED.created_at, updated_at = EXCLUDED.updated_at, deleted_at = EXCLUDED.deleted_at
		WHERE products.branch_id = EXCLUDED.branch_id`,
		p.ID, w.sc.UMKMID, w.sc.BranchID, p.CategoryID, p.Name, p.SKU, p.Price, p.Stock, p.MinStock, p.Active,
		p.HPP, p.ElectricityPerPortion, p.CreatedAt, p.UpdatedAt, p.DeletedAt)); err != nil {
		return err
	}
	// The foreign key only proves the category exists; it must also belong to this branch.
	return w.requireOwned("categories", []string{p.CategoryID})
}

// requireOwned fails with REFERENCE_CONFLICT unless every id is a row of table in the scope's branch.
func (w *writer) requireOwned(table string, ids []string) error {
	var found int
	// table is one of this package's own constants, never request data.
	err := w.tx.QueryRowContext(w.ctx,
		fmt.Sprintf(`SELECT count(*) FROM %s WHERE branch_id = $1 AND id = ANY($2::text[]::uuid[])`, table),
		w.sc.BranchID, ids).Scan(&found)
	if err != nil {
		return err
	}
	if found != len(ids) {
		return errReferenceConflict
	}
	return nil
}

// ownedBy returns the branch that owns the row, or "" when the row does not exist.
func (w *writer) ownedBy(table, id string) (string, error) {
	var branch string
	err := w.tx.QueryRowContext(w.ctx, fmt.Sprintf(`SELECT branch_id FROM %s WHERE id = $1`, table), id).Scan(&branch)
	if errors.Is(err, sql.ErrNoRows) {
		return "", nil
	}
	return branch, err
}

// settle turns the outcome of a guarded upsert into a result. Zero affected rows means the stored row is newer
// (skipped, still accepted) or belongs to another branch (CONFLICT).
func (w *writer) settle(table, id string, r sql.Result, err error) error {
	if err != nil {
		return err
	}
	n, err := r.RowsAffected()
	if err != nil || n > 0 {
		return err
	}
	owner, err := w.ownedBy(table, id)
	if err != nil {
		return err
	}
	if owner != w.sc.BranchID {
		return errConflict
	}
	return nil
}

func (w *writer) transaction(t Transaction) error {
	res, err := w.tx.ExecContext(w.ctx, `
		INSERT INTO transactions (id, umkm_id, branch_id, receipt_no, business_date, order_type, payment_method,
			subtotal, tax_name, tax_rate_bp, tax_inclusive, tax_amount, total, received, change_amount, status,
			void_reason, voided_at, delivery_fee, delivery_fee_charged, delivery_courier, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5::text::date, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21, $22, $23)
		ON CONFLICT (id) DO UPDATE SET receipt_no = EXCLUDED.receipt_no, business_date = EXCLUDED.business_date,
			order_type = EXCLUDED.order_type, payment_method = EXCLUDED.payment_method, subtotal = EXCLUDED.subtotal,
			tax_name = EXCLUDED.tax_name, tax_rate_bp = EXCLUDED.tax_rate_bp, tax_inclusive = EXCLUDED.tax_inclusive,
			tax_amount = EXCLUDED.tax_amount, total = EXCLUDED.total, received = EXCLUDED.received,
			change_amount = EXCLUDED.change_amount, status = EXCLUDED.status, void_reason = EXCLUDED.void_reason,
			voided_at = EXCLUDED.voided_at, delivery_fee = EXCLUDED.delivery_fee,
			delivery_fee_charged = EXCLUDED.delivery_fee_charged, delivery_courier = EXCLUDED.delivery_courier,
			created_at = EXCLUDED.created_at, updated_at = EXCLUDED.updated_at
		WHERE transactions.branch_id = EXCLUDED.branch_id AND transactions.updated_at <= EXCLUDED.updated_at`,
		t.ID, w.sc.UMKMID, w.sc.BranchID, t.ReceiptNo, t.BusinessDate, t.OrderType, t.PaymentMethod,
		t.Subtotal, t.TaxName, t.TaxRateBP, t.TaxInclusive, t.TaxAmount, t.Total, t.Received, t.ChangeAmount, t.Status,
		t.VoidReason, t.VoidedAt, t.DeliveryFee, t.DeliveryFeeCharged, t.DeliveryCourier, t.CreatedAt, t.UpdatedAt)
	if err := w.settle("transactions", t.ID, res, err); err != nil {
		return err
	}

	// Items follow the same newer-wins rule on their own: the tablet may fill an old item's HPP
	// without changing the transaction.
	productIDs := make([]string, 0, len(t.Items))
	seen := make(map[string]bool, len(t.Items))
	for _, it := range t.Items {
		if !seen[it.ProductID] {
			seen[it.ProductID] = true
			productIDs = append(productIDs, it.ProductID)
		}
	}
	if len(productIDs) > 0 {
		if err := w.requireOwned("products", productIDs); err != nil {
			return err
		}
	}
	for _, it := range t.Items {
		res, err := w.tx.ExecContext(w.ctx, `
			INSERT INTO transaction_items (id, umkm_id, branch_id, transaction_id, product_id, product_name, price, qty,
				line_total, hpp, created_at, updated_at)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
			ON CONFLICT (id) DO UPDATE SET transaction_id = EXCLUDED.transaction_id, product_id = EXCLUDED.product_id,
				product_name = EXCLUDED.product_name, price = EXCLUDED.price, qty = EXCLUDED.qty,
				line_total = EXCLUDED.line_total, hpp = EXCLUDED.hpp, created_at = EXCLUDED.created_at,
				updated_at = EXCLUDED.updated_at
			WHERE transaction_items.branch_id = EXCLUDED.branch_id
				AND transaction_items.transaction_id = EXCLUDED.transaction_id
				AND transaction_items.updated_at <= EXCLUDED.updated_at`,
			it.ID, w.sc.UMKMID, w.sc.BranchID, t.ID, it.ProductID, it.ProductName, it.Price, it.Qty, it.LineTotal,
			it.HPP, it.CreatedAt, it.UpdatedAt)
		if err := w.settle("transaction_items", it.ID, res, err); err != nil {
			return err
		}
		// An item id stays with the transaction it was first stored on: a zero-row upsert is either a newer stored
		// row (skipped, accepted) or an item that belongs to another transaction of this branch (CONFLICT).
		if n, err := res.RowsAffected(); err != nil {
			return err
		} else if n == 0 {
			var same bool
			if err := w.tx.QueryRowContext(w.ctx,
				`SELECT transaction_id = $2::text::uuid FROM transaction_items WHERE id = $1::text::uuid`,
				it.ID, t.ID).Scan(&same); err != nil {
				return err
			}
			if !same {
				return errConflict
			}
		}
	}
	return nil
}

func (w *writer) expense(e Expense) error {
	qty := int64(1)
	if e.Qty != nil {
		qty = *e.Qty
	}
	res, err := w.tx.ExecContext(w.ctx, `
		INSERT INTO expenses (id, umkm_id, branch_id, business_date, category, item, note, qty, amount, payment_source,
			cost_type, is_pln_bill, created_at, updated_at, deleted_at)
		VALUES ($1, $2, $3, $4::text::date, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15)
		ON CONFLICT (id) DO UPDATE SET business_date = EXCLUDED.business_date, category = EXCLUDED.category,
			item = EXCLUDED.item, note = EXCLUDED.note, qty = EXCLUDED.qty, amount = EXCLUDED.amount,
			payment_source = EXCLUDED.payment_source, cost_type = EXCLUDED.cost_type,
			is_pln_bill = EXCLUDED.is_pln_bill, created_at = EXCLUDED.created_at,
			updated_at = EXCLUDED.updated_at, deleted_at = EXCLUDED.deleted_at
		WHERE expenses.branch_id = EXCLUDED.branch_id AND expenses.updated_at <= EXCLUDED.updated_at`,
		e.ID, w.sc.UMKMID, w.sc.BranchID, e.BusinessDate, e.Category, e.Item, e.Note, qty, e.Amount, e.PaymentSource,
		e.CostType, e.IsPLNBill, e.CreatedAt, e.UpdatedAt, e.DeletedAt)
	return w.settle("expenses", e.ID, res, err)
}

func (s *pgStore) LogSync(ctx context.Context, sc Scope, deviceID string, r Result) error {
	id, err := uuid.NewV7()
	if err != nil {
		return err
	}
	records := 0
	for _, n := range r.Accepted {
		records += n
	}
	status, message := "success", sql.NullString{}
	if n := len(r.Rejected); n > 0 {
		status, message = "failed", sql.NullString{String: fmt.Sprintf("%d record(s) rejected", n), Valid: true}
	}
	_, err = s.db.ExecContext(ctx, `
		INSERT INTO sync_logs (id, umkm_id, branch_id, device_id, direction, records_count, status, error_message, synced_at)
		VALUES ($1, $2, $3, $4, 'push', $5, $6, $7, $8)`,
		id.String(), sc.UMKMID, sc.BranchID, deviceID, records, status, message, r.SyncedAt)
	return err
}
