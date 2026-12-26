package reporting

import (
	"context"
	"database/sql"
	"strings"
	"time"

	"pos-system/backend/internal/platform/apperr"
)

var ErrNotFound = apperr.NotFound()

type Totals struct {
	Revenue      int `json:"revenue"`
	Transactions int `json:"transactions"`
	TaxAmount    int `json:"tax_amount"`
}

type PaymentMethodTotal struct {
	PaymentMethod string `json:"payment_method"`
	Revenue       int    `json:"revenue"`
	Transactions  int    `json:"transactions"`
}

type BranchTotal struct {
	BranchID     string `json:"branch_id"`
	BranchName   string `json:"branch_name"`
	Revenue      int    `json:"revenue"`
	Transactions int    `json:"transactions"`
}

type SeriesPoint struct {
	Date         string `json:"date"`
	Revenue      int    `json:"revenue"`
	Transactions int    `json:"transactions"`
}

type Summary struct {
	From           string               `json:"from"`
	To             string               `json:"to"`
	Period         string               `json:"period"`
	Totals         Totals               `json:"totals"`
	PaymentMethods []PaymentMethodTotal `json:"payment_methods"`
	Branches       []BranchTotal        `json:"branches"`
	Series         []SeriesPoint        `json:"series"`
}

// SummaryFilter selects completed transactions by business_date; BranchID is optional.
type SummaryFilter struct {
	UMKMIDs  []string
	BranchID string
	From     string // YYYY-MM-DD, inclusive
	To       string // YYYY-MM-DD, inclusive
	Period   string // daily | monthly
}

// BranchInfo identifies a branch in the BEP and finance reports. LastSyncedAt is the newest
// sync_logs.synced_at of the branch, nil when the tablet never synced.
type BranchInfo struct {
	BranchID     string     `json:"branch_id"`
	BranchName   string     `json:"branch_name"`
	UMKMID       string     `json:"umkm_id"`
	LastSyncedAt *time.Time `json:"last_synced_at"`
}

// BranchFigures are the raw sums of one branch over the filter's period, the input of ComputeBEP.
type BranchFigures struct {
	BranchID     string
	BranchName   string
	UMKMID       string
	LastSyncedAt *time.Time
	Figures
}

func (b BranchFigures) info() BranchInfo {
	return BranchInfo{BranchID: b.BranchID, BranchName: b.BranchName, UMKMID: b.UMKMID, LastSyncedAt: b.LastSyncedAt}
}

// FinancePoint is one bucket (a day or a month) of the combined finance series. Fixed cost and
// profit are left out on purpose: rent and the PLN bill fall on one date, so a daily figure misleads.
type FinancePoint struct {
	Date     string `json:"date"`
	Sales    int64  `json:"sales"`
	HPP      int64  `json:"hpp"`
	CashOut  int64  `json:"cash_out"`
	CashFlow int64  `json:"cash_flow"`
}

// Store defines persistence operations for the reporting module.
type Store interface {
	Summary(ctx context.Context, f SummaryFilter) (Summary, error)
	// BranchFigures returns one entry per branch in scope, oldest branch first, branches without data included.
	// A branch_id that matches no branch in scope is ErrNotFound.
	BranchFigures(ctx context.Context, f SummaryFilter) ([]BranchFigures, error)
	// FinanceSeries returns one combined series over all branches in scope, bucketed by f.Period.
	FinanceSeries(ctx context.Context, f SummaryFilter) ([]FinancePoint, error)
}

type pgStore struct {
	db *sql.DB
}

func NewPGStore(db *sql.DB) Store {
	return &pgStore{db: db}
}

// Shared predicate for all summary queries: $1 umkm ids, $2 branch (” = all), $3 from, $4 to. Rows of a soft-deleted branch are excluded.
// txRevenue is a transaction's revenue: the total without a delivery fee charged to the customer.
const txRevenue = `(t.total - CASE WHEN t.delivery_fee_charged THEN COALESCE(t.delivery_fee, 0) ELSE 0 END)`

const txScope = `t.umkm_id = ANY($1) AND ($2 = '' OR t.branch_id::text = $2)
	AND t.business_date BETWEEN $3::date AND $4::date
	AND t.status = 'completed' AND t.deleted_at IS NULL
	AND EXISTS (SELECT 1 FROM branches bd WHERE bd.id = t.branch_id AND bd.deleted_at IS NULL)`

func (s *pgStore) Summary(ctx context.Context, f SummaryFilter) (Summary, error) {
	out := Summary{From: f.From, To: f.To, Period: f.Period, PaymentMethods: []PaymentMethodTotal{}, Branches: []BranchTotal{}, Series: []SeriesPoint{}}
	args := []any{f.UMKMIDs, f.BranchID, f.From, f.To}

	// Branch rows come first so a foreign or missing branch_id is a 404, and branches with no sales still show as zero.
	rows, err := s.db.QueryContext(ctx, `
		SELECT b.id, b.name, COALESCE(SUM(`+txRevenue+`), 0), COUNT(t.id)
		FROM branches b
		LEFT JOIN transactions t ON t.branch_id = b.id AND `+txScope+`
		WHERE b.umkm_id = ANY($1) AND ($2 = '' OR b.id::text = $2) AND b.deleted_at IS NULL
		GROUP BY b.id, b.name, b.created_at
		ORDER BY b.created_at ASC`, args...)
	if err != nil {
		return Summary{}, err
	}
	for rows.Next() {
		var b BranchTotal
		if err := rows.Scan(&b.BranchID, &b.BranchName, &b.Revenue, &b.Transactions); err != nil {
			rows.Close()
			return Summary{}, err
		}
		out.Branches = append(out.Branches, b)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return Summary{}, err
	}
	if f.BranchID != "" && len(out.Branches) == 0 {
		return Summary{}, ErrNotFound
	}

	err = s.db.QueryRowContext(ctx, `
		SELECT COALESCE(SUM(`+txRevenue+`), 0), COUNT(*), COALESCE(SUM(t.tax_amount), 0)
		FROM transactions t WHERE `+txScope, args...,
	).Scan(&out.Totals.Revenue, &out.Totals.Transactions, &out.Totals.TaxAmount)
	if err != nil {
		return Summary{}, err
	}

	rows, err = s.db.QueryContext(ctx, `
		SELECT t.payment_method, SUM(`+txRevenue+`), COUNT(*)
		FROM transactions t WHERE `+txScope+`
		GROUP BY t.payment_method ORDER BY t.payment_method`, args...)
	if err != nil {
		return Summary{}, err
	}
	for rows.Next() {
		var p PaymentMethodTotal
		if err := rows.Scan(&p.PaymentMethod, &p.Revenue, &p.Transactions); err != nil {
			rows.Close()
			return Summary{}, err
		}
		out.PaymentMethods = append(out.PaymentMethods, p)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return Summary{}, err
	}

	unit := "day"
	if f.Period == "monthly" {
		unit = "month"
	}
	rows, err = s.db.QueryContext(ctx, `
		SELECT to_char(date_trunc($5, t.business_date), 'YYYY-MM-DD'), SUM(`+txRevenue+`), COUNT(*)
		FROM transactions t WHERE `+txScope+`
		GROUP BY 1 ORDER BY 1`, append(args, unit)...)
	if err != nil {
		return Summary{}, err
	}
	defer rows.Close()
	for rows.Next() {
		var p SeriesPoint
		if err := rows.Scan(&p.Date, &p.Revenue, &p.Transactions); err != nil {
			return Summary{}, err
		}
		out.Series = append(out.Series, p)
	}
	return out, rows.Err()
}

// expenseScope is the predicate for expense queries: $1 umkm ids, $2 branch (” = all), $3 from, $4 to.
const expenseScope = `e.umkm_id = ANY($1) AND ($2 = '' OR e.branch_id::text = $2)
	AND e.business_date BETWEEN $3::date AND $4::date AND e.deleted_at IS NULL
	AND EXISTS (SELECT 1 FROM branches bd WHERE bd.id = e.branch_id AND bd.deleted_at IS NULL)`

func (s *pgStore) BranchFigures(ctx context.Context, f SummaryFilter) ([]BranchFigures, error) {
	args := []any{f.UMKMIDs, f.BranchID, f.From, f.To}

	// Branch rows come first so a foreign or missing branch_id is a 404 and a branch without data still shows.
	rows, err := s.db.QueryContext(ctx, `
		SELECT b.id, b.name, b.umkm_id,
			(SELECT max(l.synced_at) FROM sync_logs l WHERE l.branch_id = b.id AND l.deleted_at IS NULL),
			COALESCE(bs.work_days_per_week, 6),
			COALESCE((SELECT string_agg(to_char(d, 'YYYY-MM-DD'), ',') FROM unnest(bs.closed_dates) d), '')
		FROM branches b
		LEFT JOIN branch_settings bs ON bs.branch_id = b.id AND bs.deleted_at IS NULL
		WHERE b.umkm_id = ANY($1) AND ($2 = '' OR b.id::text = $2) AND b.deleted_at IS NULL
		ORDER BY b.created_at ASC, b.id ASC`, args[:2]...)
	if err != nil {
		return nil, err
	}
	out := []BranchFigures{}
	byID := map[string]*BranchFigures{}
	for rows.Next() {
		var b BranchFigures
		var synced sql.NullTime
		var closed string
		if err := rows.Scan(&b.BranchID, &b.BranchName, &b.UMKMID, &synced, &b.WorkDaysPerWeek, &closed); err != nil {
			rows.Close()
			return nil, err
		}
		if synced.Valid {
			b.LastSyncedAt = &synced.Time
		}
		if b.ClosedDates, err = parseClosedDates(closed); err != nil {
			rows.Close()
			return nil, err
		}
		b.ExpensesByCategory = map[string]int64{}
		b.ExpensesByCostType = map[string]int64{}
		out = append(out, b)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}
	if f.BranchID != "" && len(out) == 0 {
		return nil, ErrNotFound
	}
	for i := range out {
		byID[out[i].BranchID] = &out[i]
	}

	// Items: sales is the sum of line_total (the price actually paid, event prices included), the rest only counts
	// items that carry an HPP.
	rows, err = s.db.QueryContext(ctx, `
		SELECT t.branch_id,
			COALESCE(SUM(i.line_total), 0),
			COALESCE(SUM(i.line_total) FILTER (WHERE i.hpp IS NOT NULL), 0),
			COALESCE(SUM(i.hpp::bigint * i.qty) FILTER (WHERE i.hpp IS NOT NULL), 0),
			COALESCE(SUM(i.qty::bigint * p.electricity_per_portion) FILTER (WHERE i.hpp IS NOT NULL), 0)
		FROM transactions t
		JOIN transaction_items i ON i.transaction_id = t.id AND i.deleted_at IS NULL
		JOIN products p ON p.id = i.product_id
		WHERE `+txScope+`
		GROUP BY t.branch_id`, args...)
	if err != nil {
		return nil, err
	}
	for rows.Next() {
		var id string
		var sales, withHPP, variable, electricity int64
		if err := rows.Scan(&id, &sales, &withHPP, &variable, &electricity); err != nil {
			rows.Close()
			return nil, err
		}
		if b := byID[id]; b != nil {
			b.Sales, b.SalesWithHPP, b.VariableCost, b.VariableElectricity = sales, withHPP, variable, electricity
		}
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}

	// Tax comes from the transaction rows, not the item join, so a many-item sale is not counted per item.
	rows, err = s.db.QueryContext(ctx, `
		SELECT t.branch_id, COALESCE(SUM(t.tax_amount), 0)
		FROM transactions t WHERE `+txScope+`
		GROUP BY t.branch_id`, args...)
	if err != nil {
		return nil, err
	}
	for rows.Next() {
		var id string
		var tax int64
		if err := rows.Scan(&id, &tax); err != nil {
			rows.Close()
			return nil, err
		}
		if b := byID[id]; b != nil {
			b.TaxAmount = tax
		}
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}

	rows, err = s.db.QueryContext(ctx, `
		SELECT e.branch_id, e.category, e.cost_type, e.is_pln_bill, SUM(e.amount)
		FROM expenses e WHERE `+expenseScope+`
		GROUP BY e.branch_id, e.category, e.cost_type, e.is_pln_bill`, args...)
	if err != nil {
		return nil, err
	}
	for rows.Next() {
		var id, category, costType string
		var pln bool
		var amount int64
		if err := rows.Scan(&id, &category, &costType, &pln, &amount); err != nil {
			rows.Close()
			return nil, err
		}
		b := byID[id]
		if b == nil {
			continue
		}
		b.CashOut += amount
		b.ExpensesByCategory[category] += amount
		b.ExpensesByCostType[costType] += amount
		// Like the tablet: a PLN bill is its own figure whatever its cost type.
		if pln {
			b.PLNBill += amount
		} else if costType == "fixed" {
			b.FixedExpenses += amount
		}
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}

	// Products that cannot be costed: active ones without an HPP, and any product sold in the period
	// on an item without an HPP snapshot (even a product that has since been deactivated).
	rows, err = s.db.QueryContext(ctx, `
		SELECT u.branch_id, COUNT(*) FROM (
			SELECT p.branch_id, p.id AS product_id FROM products p
			WHERE p.umkm_id = ANY($1) AND ($2 = '' OR p.branch_id::text = $2)
				AND p.deleted_at IS NULL AND p.active AND p.hpp IS NULL
			UNION
			SELECT t.branch_id, i.product_id FROM transactions t
			JOIN transaction_items i ON i.transaction_id = t.id AND i.deleted_at IS NULL
			WHERE `+txScope+` AND i.hpp IS NULL
		) u GROUP BY u.branch_id`, args...)
	if err != nil {
		return nil, err
	}
	for rows.Next() {
		var id string
		var n int
		if err := rows.Scan(&id, &n); err != nil {
			rows.Close()
			return nil, err
		}
		if b := byID[id]; b != nil {
			b.MissingHPPProducts = n
		}
	}
	rows.Close()
	return out, rows.Err()
}

func (s *pgStore) FinanceSeries(ctx context.Context, f SummaryFilter) ([]FinancePoint, error) {
	unit := "day"
	if f.Period == "monthly" {
		unit = "month"
	}
	rows, err := s.db.QueryContext(ctx, `
		WITH sales AS (
			SELECT date_trunc($5, t.business_date::timestamp)::date AS d,
				SUM(i.line_total) AS sales,
				COALESCE(SUM(i.hpp::bigint * i.qty) FILTER (WHERE i.hpp IS NOT NULL), 0) AS hpp
			FROM transactions t
			JOIN transaction_items i ON i.transaction_id = t.id AND i.deleted_at IS NULL
			WHERE `+txScope+`
			GROUP BY 1
		), spend AS (
			SELECT date_trunc($5, e.business_date::timestamp)::date AS d, SUM(e.amount) AS cash_out
			FROM expenses e WHERE `+expenseScope+`
			GROUP BY 1
		)
		SELECT to_char(COALESCE(sales.d, spend.d), 'YYYY-MM-DD'),
			COALESCE(sales.sales, 0), COALESCE(sales.hpp, 0), COALESCE(spend.cash_out, 0)
		FROM sales FULL JOIN spend ON spend.d = sales.d
		ORDER BY 1`, f.UMKMIDs, f.BranchID, f.From, f.To, unit)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []FinancePoint{}
	for rows.Next() {
		var p FinancePoint
		if err := rows.Scan(&p.Date, &p.Sales, &p.HPP, &p.CashOut); err != nil {
			return nil, err
		}
		p.CashFlow = p.Sales - p.CashOut
		out = append(out, p)
	}
	return out, rows.Err()
}

// parseClosedDates reads the comma separated YYYY-MM-DD list built by BranchFigures.
func parseClosedDates(list string) ([]time.Time, error) {
	if list == "" {
		return nil, nil
	}
	var out []time.Time
	for _, part := range strings.Split(list, ",") {
		d, err := time.Parse(dateLayout, part)
		if err != nil {
			return nil, err
		}
		out = append(out, d)
	}
	return out, nil
}
