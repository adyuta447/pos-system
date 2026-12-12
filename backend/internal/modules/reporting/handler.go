package reporting

import (
	"time"

	"github.com/gin-gonic/gin"

	"pos-system/backend/internal/platform/apiresp"
	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/tenancy"
)

const dateLayout = "2006-01-02"

// wib is Indonesia's western time zone (UTC+7, no DST); "today" for the BEP report is the WIB calendar day.
var wib = time.FixedZone("WIB", 7*60*60)

// now is replaced in tests.
var now = time.Now

// reportRange reads and validates from, to and, when withPeriod, period. It queues the validation
// error and returns ok=false when the query is invalid.
func reportRange(c *gin.Context, withPeriod bool) (from, to time.Time, period string, ok bool) {
	from, errFrom := time.Parse(dateLayout, c.Query("from"))
	to, errTo := time.Parse(dateLayout, c.Query("to"))
	fields := map[string][]string{}
	if errFrom != nil {
		fields["from"] = []string{"Must be a YYYY-MM-DD date"}
	}
	if errTo != nil {
		fields["to"] = []string{"Must be a YYYY-MM-DD date"}
	}
	if errFrom == nil && errTo == nil && to.Before(from) {
		fields["to"] = []string{"Must not be before from"}
	}
	if withPeriod {
		period = c.DefaultQuery("period", "daily")
		if period != "daily" && period != "monthly" {
			fields["period"] = []string{"Must be one of: daily monthly"}
		}
	}
	if len(fields) > 0 {
		_ = c.Error(apperr.Validation(fields))
		return from, to, period, false
	}
	return from, to, period, true
}

// handleSummary serves the owner dashboard: all branches, or one branch via ?branch_id= for drill-down.
func (m *Module) handleSummary(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	from, to, period, ok := reportRange(c, true)
	if !ok {
		return
	}
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, c.Query("umkm_id"))
	if err != nil {
		_ = c.Error(err)
		return
	}
	if len(ids) == 0 {
		apiresp.OK(c, "Report summary retrieved", Summary{
			From: from.Format(dateLayout), To: to.Format(dateLayout), Period: period,
			PaymentMethods: []PaymentMethodTotal{}, Branches: []BranchTotal{}, Series: []SeriesPoint{},
		})
		return
	}
	sum, err := m.store.Summary(c.Request.Context(), SummaryFilter{
		UMKMIDs:  ids,
		BranchID: scopedBranchID(c, claims),
		From:     from.Format(dateLayout),
		To:       to.Format(dateLayout),
		Period:   period,
	})
	if err != nil {
		_ = c.Error(err)
		return
	}
	apiresp.OK(c, "Report summary retrieved", sum)
}

// scopedBranchID pins branch admins to their own branch; owners may pick any branch via the query.
func scopedBranchID(c *gin.Context, claims authctx.Claims) string {
	if claims.Role == "branch_admin" {
		return claims.BranchID
	}
	return c.Query("branch_id")
}

// BranchBEP is one branch of GET /reports/bep.
type BranchBEP struct {
	BranchInfo
	BEP
}

// BEPReport is the response of GET /reports/bep.
type BEPReport struct {
	From     string      `json:"from"`
	To       string      `json:"to"`
	Branches []BranchBEP `json:"branches"`
}

// handleBEP serves the break-even figures of each branch in scope. period is ignored.
func (m *Module) handleBEP(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	from, to, _, ok := reportRange(c, false)
	if !ok {
		return
	}
	out := BEPReport{From: from.Format(dateLayout), To: to.Format(dateLayout), Branches: []BranchBEP{}}
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, c.Query("umkm_id"))
	if err != nil {
		_ = c.Error(err)
		return
	}
	if len(ids) == 0 {
		apiresp.OK(c, "BEP report retrieved", out)
		return
	}
	figures, err := m.store.BranchFigures(c.Request.Context(), SummaryFilter{
		UMKMIDs:  ids,
		BranchID: scopedBranchID(c, claims),
		From:     out.From,
		To:       out.To,
	})
	if err != nil {
		_ = c.Error(err)
		return
	}
	// ComputeBEP reads only the calendar date of today, in the zone it is given.
	today := now().In(wib)
	for _, f := range figures {
		out.Branches = append(out.Branches, BranchBEP{BranchInfo: f.info(), BEP: ComputeBEP(f.Figures, from, to, today)})
	}
	apiresp.OK(c, "BEP report retrieved", out)
}

// FinanceFigures are the finance numbers of one branch, or of all branches together.
type FinanceFigures struct {
	Sales              int64            `json:"sales"`
	TaxAmount          int64            `json:"tax_amount"`
	HPP                int64            `json:"hpp"`
	SalesWithoutHPP    int64            `json:"sales_without_hpp"`
	FixedCost          int64            `json:"fixed_cost"`
	Profit             int64            `json:"profit"`
	CashOut            int64            `json:"cash_out"`
	CashFlow           int64            `json:"cash_flow"`
	ExpensesByCategory map[string]int64 `json:"expenses_by_category"`
	ExpensesByCostType map[string]int64 `json:"expenses_by_cost_type"`
}

// BranchFinance is one branch of GET /reports/finance.
type BranchFinance struct {
	BranchInfo
	FinanceFigures
}

// FinanceReport is the response of GET /reports/finance.
type FinanceReport struct {
	From     string          `json:"from"`
	To       string          `json:"to"`
	Period   string          `json:"period"`
	Branches []BranchFinance `json:"branches"`
	Total    FinanceFigures  `json:"total"`
	Series   []FinancePoint  `json:"series"`
}

// financeOf derives the finance numbers of one branch. Profit is the contribution margin of the
// items with an HPP minus the fixed cost, the same as the BEP report.
func financeOf(f Figures) FinanceFigures {
	fixed := FixedCost(f)
	return FinanceFigures{
		Sales:              f.Sales,
		TaxAmount:          f.TaxAmount,
		HPP:                f.VariableCost,
		SalesWithoutHPP:    f.Sales - f.SalesWithHPP,
		FixedCost:          fixed,
		Profit:             f.SalesWithHPP - f.VariableCost - fixed,
		CashOut:            f.CashOut,
		CashFlow:           f.Sales - f.CashOut,
		ExpensesByCategory: copyAmounts(f.ExpensesByCategory),
		ExpensesByCostType: copyAmounts(f.ExpensesByCostType),
	}
}

// addFinance is the total over branches: every figure, fixed cost and profit included, is the sum of the
// per-branch values, because the PLN rule (max with zero) is applied per branch.
func addFinance(total *FinanceFigures, b FinanceFigures) {
	total.Sales += b.Sales
	total.TaxAmount += b.TaxAmount
	total.HPP += b.HPP
	total.SalesWithoutHPP += b.SalesWithoutHPP
	total.FixedCost += b.FixedCost
	total.Profit += b.Profit
	total.CashOut += b.CashOut
	total.CashFlow += b.CashFlow
	for k, v := range b.ExpensesByCategory {
		total.ExpensesByCategory[k] += v
	}
	for k, v := range b.ExpensesByCostType {
		total.ExpensesByCostType[k] += v
	}
}

// copyAmounts returns a non-nil copy so the JSON is {} and not null.
func copyAmounts(m map[string]int64) map[string]int64 {
	out := make(map[string]int64, len(m))
	for k, v := range m {
		out[k] = v
	}
	return out
}

// handleFinance serves the finance report of each branch in scope, their total and one combined series.
func (m *Module) handleFinance(c *gin.Context) {
	claims, _ := authctx.GetClaims(c)
	from, to, period, ok := reportRange(c, true)
	if !ok {
		return
	}
	out := FinanceReport{
		From: from.Format(dateLayout), To: to.Format(dateLayout), Period: period,
		Branches: []BranchFinance{}, Series: []FinancePoint{},
		Total: FinanceFigures{ExpensesByCategory: map[string]int64{}, ExpensesByCostType: map[string]int64{}},
	}
	ids, err := tenancy.ListScope(c.Request.Context(), m.lookup, claims, c.Query("umkm_id"))
	if err != nil {
		_ = c.Error(err)
		return
	}
	if len(ids) == 0 {
		apiresp.OK(c, "Finance report retrieved", out)
		return
	}
	filter := SummaryFilter{UMKMIDs: ids, BranchID: scopedBranchID(c, claims), From: out.From, To: out.To, Period: period}
	figures, err := m.store.BranchFigures(c.Request.Context(), filter)
	if err != nil {
		_ = c.Error(err)
		return
	}
	for _, f := range figures {
		b := financeOf(f.Figures)
		out.Branches = append(out.Branches, BranchFinance{BranchInfo: f.info(), FinanceFigures: b})
		addFinance(&out.Total, b)
	}
	series, err := m.store.FinanceSeries(c.Request.Context(), filter)
	if err != nil {
		_ = c.Error(err)
		return
	}
	if series != nil {
		out.Series = series
	}
	apiresp.OK(c, "Finance report retrieved", out)
}
