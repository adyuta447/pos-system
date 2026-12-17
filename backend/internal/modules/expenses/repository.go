package expenses

import (
	"context"
	"database/sql"
	"fmt"
	"strings"
	"time"
)

// Expense represents a tablet-synced expense record returned to the web dashboard.
type Expense struct {
	ID            string    `json:"id"`
	UMKMID        string    `json:"umkm_id"`
	BranchID      string    `json:"branch_id"`
	BranchName    string    `json:"branch_name"`
	BusinessDate  string    `json:"business_date"`
	Category      string    `json:"category"`
	Item          *string   `json:"item"`
	Note          *string   `json:"note"`
	Qty           int       `json:"qty"`
	Amount        int       `json:"amount"`
	PaymentSource string    `json:"payment_source"`
	CostType      string    `json:"cost_type"`
	IsPLNBill     bool      `json:"is_pln_bill"`
	CreatedAt     time.Time `json:"created_at"`
	UpdatedAt     time.Time `json:"updated_at"`
}

// ListFilter narrows the owner's or branch admin's expense history; empty fields are ignored.
type ListFilter struct {
	UMKMIDs       []string
	BranchID      string
	Category      string
	CostType      string
	PaymentSource string
	From          string
	To            string
	Limit         int
	Offset        int
}

// Store defines read access to synced expenses.
type Store interface {
	ListExpenses(ctx context.Context, f ListFilter) ([]Expense, int, error)
}

type pgStore struct{ db *sql.DB }

// NewPGStore creates a Postgres-backed Store for expenses.
func NewPGStore(db *sql.DB) *pgStore {
	return &pgStore{db: db}
}

func (s *pgStore) ListExpenses(ctx context.Context, f ListFilter) ([]Expense, int, error) {
	where := []string{"e.deleted_at IS NULL", "e.umkm_id = ANY($1)"}
	args := []any{f.UMKMIDs}
	add := func(cond string, val any) {
		args = append(args, val)
		where = append(where, fmt.Sprintf(cond, len(args)))
	}
	if f.BranchID != "" {
		add("e.branch_id = $%d", f.BranchID)
	}
	if f.Category != "" {
		add("e.category = $%d", f.Category)
	}
	if f.CostType != "" {
		add("e.cost_type = $%d", f.CostType)
	}
	if f.PaymentSource != "" {
		add("e.payment_source = $%d", f.PaymentSource)
	}
	if f.From != "" {
		add("e.business_date >= $%d::date", f.From)
	}
	if f.To != "" {
		add("e.business_date <= $%d::date", f.To)
	}

	clause := strings.Join(where, " AND ")

	var total int
	countQ := "SELECT COUNT(*) FROM expenses e WHERE " + clause
	if err := s.db.QueryRowContext(ctx, countQ, args...).Scan(&total); err != nil {
		return nil, 0, err
	}

	args = append(args, f.Limit, f.Offset)
	listQ := fmt.Sprintf(`
		SELECT e.id, e.umkm_id, e.branch_id, b.name, to_char(e.business_date, 'YYYY-MM-DD'),
			e.category, e.item, e.note, e.qty, e.amount, e.payment_source, e.cost_type,
			e.is_pln_bill, e.created_at, e.updated_at
		FROM expenses e
		JOIN branches b ON b.id = e.branch_id
		WHERE %s
		ORDER BY e.business_date DESC, e.created_at DESC
		LIMIT $%d OFFSET $%d`, clause, len(args)-1, len(args))

	rows, err := s.db.QueryContext(ctx, listQ, args...)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()

	out := []Expense{}
	for rows.Next() {
		var e Expense
		if err := rows.Scan(
			&e.ID, &e.UMKMID, &e.BranchID, &e.BranchName, &e.BusinessDate,
			&e.Category, &e.Item, &e.Note, &e.Qty, &e.Amount, &e.PaymentSource, &e.CostType,
			&e.IsPLNBill, &e.CreatedAt, &e.UpdatedAt,
		); err != nil {
			return nil, 0, err
		}
		out = append(out, e)
	}
	return out, total, rows.Err()
}
