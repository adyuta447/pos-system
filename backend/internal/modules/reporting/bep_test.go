package reporting

import (
	"testing"
	"time"
)

func bepDay(y int, m time.Month, d int) time.Time {
	return time.Date(y, m, d, 0, 0, 0, 0, time.UTC)
}

func ptrVal(t *testing.T, name string, p *int64, want int64) {
	t.Helper()
	if p == nil {
		t.Fatalf("%s = nil, want %d", name, want)
	}
	if *p != want {
		t.Fatalf("%s = %d, want %d", name, *p, want)
	}
}

func ptrNil(t *testing.T, name string, p *int64) {
	t.Helper()
	if p != nil {
		t.Fatalf("%s = %d, want nil", name, *p)
	}
}

var (
	decFrom = bepDay(2026, time.December, 1)
	decTo   = bepDay(2026, time.December, 31)
)

func TestComputeBEPGolden(t *testing.T) {
	f := Figures{Sales: 24000000, SalesWithHPP: 24000000, VariableCost: 13267200, FixedExpenses: 7400000, WorkDaysPerWeek: 6}
	b := ComputeBEP(f, decFrom, decTo, bepDay(2027, time.January, 15))

	if b.ContributionMargin != 10732800 {
		t.Errorf("ContributionMargin = %d", b.ContributionMargin)
	}
	if b.Profit != 3332800 {
		t.Errorf("Profit = %d", b.Profit)
	}
	if b.DaysOpen != 27 {
		t.Errorf("DaysOpen = %d", b.DaysOpen)
	}
	if b.FixedCost != 7400000 || b.Sales != 24000000 || b.SalesWithHPP != 24000000 || b.VariableCost != 13267200 {
		t.Errorf("passthrough fields wrong: %+v", b)
	}
	ptrVal(t, "ContributionRatioBP", b.ContributionRatioBP, 4472)
	ptrVal(t, "BEPRupiah", b.BEPRupiah, 16547406)
	ptrVal(t, "MarginOfSafetyBP", b.MarginOfSafetyBP, 3105)
	ptrVal(t, "DailyTarget", b.DailyTarget, 612867)
	ptrVal(t, "ProgressBP", b.ProgressBP, 14504)
	ptrNil(t, "RemainingDailyTarget", b.RemainingDailyTarget)
}

func TestFixedElectricity(t *testing.T) {
	if got := FixedCost(Figures{PLNBill: 500000, VariableElectricity: 150000}); got != 350000 {
		t.Errorf("PLN 500000 var 150000 = %d, want 350000", got)
	}
	if got := FixedCost(Figures{PLNBill: 100000, VariableElectricity: 150000}); got != 0 {
		t.Errorf("PLN 100000 var 150000 = %d, want 0", got)
	}
	if got := FixedCost(Figures{FixedExpenses: 7400000, PLNBill: 500000, VariableElectricity: 150000}); got != 7750000 {
		t.Errorf("FixedCost = %d, want 7750000", got)
	}
}

func TestComputeBEPNoSales(t *testing.T) {
	b := ComputeBEP(Figures{FixedExpenses: 1000000, WorkDaysPerWeek: 6}, decFrom, decTo, decFrom)
	ptrNil(t, "BEPRupiah", b.BEPRupiah)
	ptrNil(t, "ProgressBP", b.ProgressBP)
	ptrNil(t, "DailyTarget", b.DailyTarget)
	ptrNil(t, "ContributionRatioBP", b.ContributionRatioBP)
	ptrNil(t, "MarginOfSafetyBP", b.MarginOfSafetyBP)
	ptrNil(t, "RemainingDailyTarget", b.RemainingDailyTarget)
	if b.Profit != -1000000 {
		t.Errorf("Profit = %d, want -1000000", b.Profit)
	}

	empty := ComputeBEP(Figures{}, decFrom, decTo, decFrom)
	if empty.Profit != -FixedCost(Figures{}) || empty.Profit != 0 {
		t.Errorf("empty Profit = %d", empty.Profit)
	}
	ptrNil(t, "empty BEPRupiah", empty.BEPRupiah)
}

func TestComputeBEPLossNegativeMargin(t *testing.T) {
	b := ComputeBEP(Figures{Sales: 1000000, SalesWithHPP: 1000000, VariableCost: 1200000, FixedExpenses: 500000, WorkDaysPerWeek: 6}, decFrom, decTo, decFrom)
	ptrNil(t, "BEPRupiah", b.BEPRupiah)
	ptrNil(t, "MarginOfSafetyBP", b.MarginOfSafetyBP)
	ptrNil(t, "ProgressBP", b.ProgressBP)
	ptrNil(t, "DailyTarget", b.DailyTarget)
	ptrNil(t, "RemainingDailyTarget", b.RemainingDailyTarget)
	ptrVal(t, "ContributionRatioBP", b.ContributionRatioBP, -2000)
	if b.ContributionMargin != -200000 || b.Profit != -700000 {
		t.Errorf("margin %d profit %d", b.ContributionMargin, b.Profit)
	}
}

func TestComputeBEPBigNumbers(t *testing.T) {
	f := Figures{FixedExpenses: 3000000000, SalesWithHPP: 4000000000, Sales: 4000000000, VariableCost: 1000000000, WorkDaysPerWeek: 7}
	b := ComputeBEP(f, decFrom, decTo, decFrom)
	ptrVal(t, "BEPRupiah", b.BEPRupiah, 4000000000)
	ptrVal(t, "MarginOfSafetyBP", b.MarginOfSafetyBP, 0)
	ptrVal(t, "ProgressBP", b.ProgressBP, 10000)
	ptrVal(t, "ContributionRatioBP", b.ContributionRatioBP, 7500)
}

func TestComputeBEPRounding(t *testing.T) {
	// BEP = 1 * 3 / 2 = 1.5 -> 2 (half up).
	b := ComputeBEP(Figures{FixedExpenses: 1, Sales: 3, SalesWithHPP: 3, VariableCost: 1, WorkDaysPerWeek: 7}, decFrom, decTo, decFrom)
	ptrVal(t, "BEPRupiah", b.BEPRupiah, 2)

	// Negative margin of safety rounds half away from zero: profit -1 on cm 16000 is -0.625 bp -> -1.
	b = ComputeBEP(Figures{FixedExpenses: 16001, Sales: 16000, SalesWithHPP: 16000, VariableCost: 0, WorkDaysPerWeek: 7}, decFrom, decTo, decFrom)
	ptrVal(t, "MarginOfSafetyBP", b.MarginOfSafetyBP, -1)
	// Exactly -0.5 bp (profit -1 on cm 20000) goes to -1, not 0.
	b = ComputeBEP(Figures{FixedExpenses: 20001, Sales: 20000, SalesWithHPP: 20000, WorkDaysPerWeek: 7}, decFrom, decTo, decFrom)
	ptrVal(t, "MarginOfSafetyBP", b.MarginOfSafetyBP, -1)
}

func TestComputeBEPZeroFixedCost(t *testing.T) {
	b := ComputeBEP(Figures{Sales: 100, SalesWithHPP: 100, VariableCost: 40, WorkDaysPerWeek: 6}, decFrom, decTo, decFrom)
	ptrVal(t, "BEPRupiah", b.BEPRupiah, 0)
	ptrVal(t, "DailyTarget", b.DailyTarget, 0)
	ptrNil(t, "ProgressBP", b.ProgressBP)
}

func TestComputeBEPMissingHPP(t *testing.T) {
	b := ComputeBEP(Figures{Sales: 5000, SalesWithHPP: 3000, VariableCost: 1000, MissingHPPProducts: 2, WorkDaysPerWeek: 6}, decFrom, decTo, decFrom)
	if b.MissingHPP.Products != 2 || b.MissingHPP.Sales != 2000 {
		t.Errorf("MissingHPP = %+v", b.MissingHPP)
	}
}

func TestComputeBEPNoOpenDays(t *testing.T) {
	// Period is a single Sunday with a 6-day week: zero open days -> no daily target.
	sun := bepDay(2026, time.December, 6)
	b := ComputeBEP(Figures{Sales: 100, SalesWithHPP: 100, VariableCost: 40, FixedExpenses: 30, WorkDaysPerWeek: 6}, sun, sun, sun)
	if b.DaysOpen != 0 {
		t.Fatalf("DaysOpen = %d", b.DaysOpen)
	}
	ptrNil(t, "DailyTarget", b.DailyTarget)
	ptrVal(t, "BEPRupiah", b.BEPRupiah, 50)
	// Sales 100 already exceed BEP 50.
	ptrVal(t, "RemainingDailyTarget", b.RemainingDailyTarget, 0)
}

func TestRemainingDailyTarget(t *testing.T) {
	today := bepDay(2026, time.December, 11)
	// BEP = 7400000 * 5000000 / 2236000 = 16547406 (same ratio as the golden example).
	f := Figures{Sales: 5000000, SalesWithHPP: 5000000, VariableCost: 2764000, FixedExpenses: 7400000, WorkDaysPerWeek: 6}

	b := ComputeBEP(f, decFrom, decTo, today)
	ptrVal(t, "BEPRupiah", b.BEPRupiah, 16547406)
	if open := OpenDays(today, decTo, 6, nil); open != 18 {
		t.Fatalf("open days Dec 11..31 = %d, want 18", open)
	}
	// ceil((16547406 - 5000000) / 18) = ceil(11547406 / 18) = 641523.
	ptrVal(t, "RemainingDailyTarget", b.RemainingDailyTarget, 641523)

	// Today outside the period.
	ptrNil(t, "before", ComputeBEP(f, decFrom, decTo, bepDay(2026, time.November, 30)).RemainingDailyTarget)
	ptrNil(t, "after", ComputeBEP(f, decFrom, decTo, bepDay(2027, time.January, 1)).RemainingDailyTarget)

	// Boundary days are inside the period.
	if ComputeBEP(f, decFrom, decTo, decFrom).RemainingDailyTarget == nil {
		t.Error("first day: want a value")
	}
	if ComputeBEP(f, decFrom, decTo, decTo).RemainingDailyTarget == nil {
		t.Error("last day: want a value")
	}

	// Today carrying a clock time still counts as the same calendar day.
	late := time.Date(2026, time.December, 31, 23, 59, 0, 0, time.UTC)
	if ComputeBEP(f, decFrom, decTo, late).RemainingDailyTarget == nil {
		t.Error("last day with clock time: want a value")
	}

	// Sales at or above BEP -> 0.
	done := Figures{Sales: 20000000, SalesWithHPP: 20000000, VariableCost: 5000000, FixedExpenses: 3000000, WorkDaysPerWeek: 6}
	ptrVal(t, "achieved", ComputeBEP(done, decFrom, decTo, today).RemainingDailyTarget, 0)

	// No BEP -> nil.
	ptrNil(t, "noBEP", ComputeBEP(Figures{FixedExpenses: 100}, decFrom, decTo, today).RemainingDailyTarget)
}

func TestOpenDays(t *testing.T) {
	cases := []struct {
		name   string
		work   int
		closed []time.Time
		want   int
	}{
		{"7 days", 7, nil, 31},
		{"6 days", 6, nil, 27},
		{"5 days", 5, nil, 23},
		{"6 days with Christmas closed", 6, []time.Time{bepDay(2026, time.December, 25)}, 26},
		{"closed on a Sunday not counted twice", 6, []time.Time{bepDay(2026, time.December, 6)}, 27},
		{"closed outside the period ignored", 6, []time.Time{bepDay(2026, time.November, 25)}, 27},
		{"duplicate closed dates", 6, []time.Time{bepDay(2026, time.December, 25), bepDay(2026, time.December, 25)}, 26},
		{"closed date with a clock time", 6, []time.Time{time.Date(2026, time.December, 25, 17, 30, 0, 0, time.UTC)}, 26},
		{"fewer than 5 acts as 5", 4, nil, 23},
		{"more than 7 acts as 7", 8, nil, 31},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			if got := OpenDays(decFrom, decTo, c.work, c.closed); got != c.want {
				t.Errorf("got %d, want %d", got, c.want)
			}
		})
	}
	if got := OpenDays(decTo, decFrom, 7, nil); got != 0 {
		t.Errorf("reversed range = %d, want 0", got)
	}
	if got := OpenDays(decFrom, decFrom, 7, nil); got != 1 {
		t.Errorf("single day = %d, want 1", got)
	}
}

func TestOpenDaysDefaultsWorkDays(t *testing.T) {
	// WorkDaysPerWeek 0 (never set) falls back to the tablet default, 6.
	b := ComputeBEP(Figures{Sales: 10, SalesWithHPP: 10, VariableCost: 1}, decFrom, decTo, decFrom)
	if b.DaysOpen != 27 {
		t.Errorf("DaysOpen = %d, want 27", b.DaysOpen)
	}
}
