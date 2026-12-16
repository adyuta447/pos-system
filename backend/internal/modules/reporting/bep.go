package reporting

import (
	"math/big"
	"time"
)

// defaultWorkDaysPerWeek mirrors the tablet's defaultWorkDaysPerWeek.
const defaultWorkDaysPerWeek = 6

// Figures are the raw sums of one branch over a period, the input of ComputeBEP and
// of the finance report. Money is int64 rupiah.
type Figures struct {
	Sales               int64
	SalesWithHPP        int64
	VariableCost        int64
	VariableElectricity int64
	FixedExpenses       int64
	PLNBill             int64
	CashOut             int64
	TaxAmount           int64
	MissingHPPProducts  int
	WorkDaysPerWeek     int
	ClosedDates         []time.Time
	ExpensesByCategory  map[string]int64
	ExpensesByCostType  map[string]int64
}

// BEP is the break-even result of one branch over a period. Percentages are basis
// points. Pointer fields are nil when the value cannot be computed.
type BEP struct {
	DaysOpen             int    `json:"days_open"`
	Sales                int64  `json:"sales"`
	SalesWithHPP         int64  `json:"sales_with_hpp"`
	VariableCost         int64  `json:"variable_cost"`
	FixedCost            int64  `json:"fixed_cost"`
	ContributionMargin   int64  `json:"contribution_margin"`
	ContributionRatioBP  *int64 `json:"contribution_ratio_bp"`
	BEPRupiah            *int64 `json:"bep_rupiah"`
	DailyTarget          *int64 `json:"daily_target"`
	ProgressBP           *int64 `json:"progress_bp"`
	RemainingDailyTarget *int64 `json:"remaining_daily_target"`
	Profit               int64  `json:"profit"`
	MarginOfSafetyBP     *int64 `json:"margin_of_safety_bp"`
	MissingHPP           struct {
		Products int   `json:"products"`
		Sales    int64 `json:"sales"`
	} `json:"missing_hpp"`
}

// FixedCost is the fixed expenses plus the part of the PLN bill that no appliance
// already carries through HPP, never below zero.
func FixedCost(f Figures) int64 {
	return f.FixedExpenses + max(0, f.PLNBill-f.VariableElectricity)
}

// ComputeBEP ports calculateBep and buildBepReport from the tablet. from, to and today
// are plain calendar dates; only year, month and day are used. RemainingDailyTarget is
// set only when today falls inside from..to.
func ComputeBEP(f Figures, from, to, today time.Time) BEP {
	work := f.WorkDaysPerWeek
	if work <= 0 {
		work = defaultWorkDaysPerWeek
	}
	fixed := FixedCost(f)
	cm := f.SalesWithHPP - f.VariableCost

	b := BEP{
		DaysOpen:           OpenDays(from, to, work, f.ClosedDates),
		Sales:              f.Sales,
		SalesWithHPP:       f.SalesWithHPP,
		VariableCost:       f.VariableCost,
		FixedCost:          fixed,
		ContributionMargin: cm,
		Profit:             cm - fixed,
	}
	b.MissingHPP.Products = f.MissingHPPProducts
	b.MissingHPP.Sales = f.Sales - f.SalesWithHPP

	if f.SalesWithHPP != 0 {
		b.ContributionRatioBP = i64(divRound(mul(cm, 10000), big.NewInt(f.SalesWithHPP)))
	}
	if cm <= 0 {
		return b
	}

	bep := divRound(mul(fixed, f.SalesWithHPP), big.NewInt(cm))
	b.BEPRupiah = i64(bep)
	b.MarginOfSafetyBP = i64(divRound(mul(b.Profit, 10000), big.NewInt(cm)))
	if bep.IsInt64() {
		v := bep.Int64()
		if b.DaysOpen > 0 {
			b.DailyTarget = i64(ceilDiv(big.NewInt(v), big.NewInt(int64(b.DaysOpen))))
		}
		if v > 0 {
			b.ProgressBP = i64(divRound(mul(f.SalesWithHPP, 10000), bep))
		}
		if inPeriod(today, from, to) {
			b.RemainingDailyTarget = remainingDailyTarget(v, f.SalesWithHPP, OpenDays(today, to, work, f.ClosedDates))
		}
	}
	return b
}

// remainingDailyTarget is ceil((bep - salesSoFar) / openDaysLeft): 0 once BEP is reached,
// nil when no open day is left.
func remainingDailyTarget(bep, salesSoFar int64, openDaysLeft int) *int64 {
	gap := bep - salesSoFar
	if gap <= 0 {
		v := int64(0)
		return &v
	}
	if openDaysLeft <= 0 {
		return nil
	}
	return i64(ceilDiv(big.NewInt(gap), big.NewInt(int64(openDaysLeft))))
}

// OpenDays counts the days from..to (inclusive) that are not a weekly day off and not in
// closed. 6 days a week: Sunday off; 5 or fewer: Saturday and Sunday off; 7 or more: none.
// A closed date that is already a weekly day off is not counted twice.
func OpenDays(from, to time.Time, workDaysPerWeek int, closed []time.Time) int {
	off := make(map[time.Time]struct{}, len(closed))
	for _, c := range closed {
		off[calendarDay(c)] = struct{}{}
	}
	end := calendarDay(to)
	n := 0
	for d := calendarDay(from); !d.After(end); d = d.AddDate(0, 0, 1) {
		wd := d.Weekday()
		weekly := (workDaysPerWeek <= 6 && wd == time.Sunday) || (workDaysPerWeek <= 5 && wd == time.Saturday)
		if _, closedDay := off[d]; !weekly && !closedDay {
			n++
		}
	}
	return n
}

// calendarDay drops the clock and zone: the same y-m-d at 00:00 UTC.
func calendarDay(t time.Time) time.Time {
	y, m, d := t.Date()
	return time.Date(y, m, d, 0, 0, 0, 0, time.UTC)
}

func inPeriod(day, from, to time.Time) bool {
	d := calendarDay(day)
	return !d.Before(calendarDay(from)) && !d.After(calendarDay(to))
}

func mul(a, b int64) *big.Int {
	return new(big.Int).Mul(big.NewInt(a), big.NewInt(b))
}

// divRound is n/d rounded to nearest with .5 away from zero. d must be > 0.
func divRound(n, d *big.Int) *big.Int {
	a := new(big.Int).Abs(n)
	q := new(big.Int).Mul(a, big.NewInt(2))
	q.Add(q, d)
	q.Quo(q, new(big.Int).Mul(d, big.NewInt(2)))
	if n.Sign() < 0 {
		q.Neg(q)
	}
	return q
}

// ceilDiv is ceil(n/d) for n >= 0, d > 0.
func ceilDiv(n, d *big.Int) *big.Int {
	q := new(big.Int).Add(n, d)
	q.Sub(q, big.NewInt(1))
	return q.Quo(q, d)
}

func i64(b *big.Int) *int64 {
	v := b.Int64()
	return &v
}
