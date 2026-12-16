package catalog

import (
	"context"
	"database/sql"
	"time"
)

// Stock is one product's stock in one branch.
type Stock struct {
	ID           string    `json:"id"`
	BranchID     string    `json:"branch_id"`
	BranchName   string    `json:"branch_name"`
	CategoryName string    `json:"category_name"`
	Name         string    `json:"name"`
	SKU          *string   `json:"sku"`
	Price        int       `json:"price"`
	Stock        int       `json:"stock"`
	MinStock     int       `json:"min_stock"`
	Active       bool      `json:"active"`
	IsLow        bool      `json:"is_low"`
	UpdatedAt    time.Time `json:"updated_at"`
}

// ListFilter narrows the stock listing; empty fields are ignored.
type ListFilter struct {
	UMKMIDs  []string
	BranchID string
	Search   string // case-insensitive "name contains", matched literally
	LowStock bool   // only products with stock <= min_stock
	Limit    int
	Offset   int
}

// Store defines persistence operations for the catalog module.
type Store interface {
	ListStocks(ctx context.Context, f ListFilter) ([]Stock, int, error)
}

type pgStore struct {
	db *sql.DB
}

func NewPGStore(db *sql.DB) Store {
	return &pgStore{db: db}
}

func (s *pgStore) ListStocks(ctx context.Context, f ListFilter) ([]Stock, int, error) {
	const from = `
		FROM products p
		JOIN branches b ON b.id = p.branch_id
		JOIN categories c ON c.id = p.category_id
		WHERE p.umkm_id = ANY($1) AND p.deleted_at IS NULL AND b.deleted_at IS NULL
		  AND ($2 = '' OR p.branch_id = NULLIF($2, '')::uuid)
		  AND ($3 = '' OR position(lower($3) in lower(p.name)) > 0)
		  AND (NOT $4 OR p.stock <= p.min_stock)`
	args := []any{f.UMKMIDs, f.BranchID, f.Search, f.LowStock}

	var total int
	if err := s.db.QueryRowContext(ctx, `SELECT COUNT(*)`+from, args...).Scan(&total); err != nil {
		return nil, 0, err
	}

	rows, err := s.db.QueryContext(ctx, `
		SELECT p.id, p.branch_id, b.name, c.name, p.name, NULLIF(p.sku, ''), p.price, p.stock, p.min_stock,
		       p.active, p.stock <= p.min_stock, p.updated_at`+from+`
		ORDER BY b.name, p.name, p.id
		LIMIT $5 OFFSET $6`, append(args, f.Limit, f.Offset)...)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()

	out := []Stock{}
	for rows.Next() {
		var it Stock
		if err := rows.Scan(&it.ID, &it.BranchID, &it.BranchName, &it.CategoryName, &it.Name, &it.SKU,
			&it.Price, &it.Stock, &it.MinStock, &it.Active, &it.IsLow, &it.UpdatedAt); err != nil {
			return nil, 0, err
		}
		out = append(out, it)
	}
	return out, total, rows.Err()
}
