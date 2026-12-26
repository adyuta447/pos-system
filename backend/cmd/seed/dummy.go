package main

import (
	"context"
	"database/sql"
	"fmt"
	"log"
	"math/rand/v2"
	"strconv"
	"strings"
	"time"

	"github.com/google/uuid"

	"pos-system/backend/internal/modules/tabletsync"
	"pos-system/backend/internal/platform/authctx"
	"pos-system/backend/internal/platform/config"
	"pos-system/backend/internal/platform/licensekey"
)

const (
	seedKemangBranchID   = "01900000-0000-7000-8000-000000000040"
	seedKemangSettingsID = "01900000-0000-7000-8000-000000000041"
	seedSubscriptionID   = "01900000-0000-7000-8000-000000000050"
	seedLicenseID        = "01900000-0000-7000-8000-000000000051"

	dummyDays        = 30
	deviceTokenTTL   = 90 * 24 * time.Hour
	licenseValidDays = 90
	dateLayout       = "2006-01-02"
)

// wib is Western Indonesia Time, the zone of every business date.
var wib = time.FixedZone("WIB", 7*60*60)

// dummyNS namespaces the ids of the dummy rows: the same name always gives the same id, so reruns change nothing.
var dummyNS = uuid.MustParse("6f0c1d3e-5a7b-4c8d-9e1f-2a3b4c5d6e7f")

func dummyID(parts ...string) string {
	return uuid.NewSHA1(dummyNS, []byte(strings.Join(parts, "/"))).String()
}

type dummyProduct struct {
	name, category, sku string
	price, hpp, power   int64 // power is electricity_per_portion
	eventPrice          int64 // price on Fridays, 0 for none
}

// dummyCatalog is the menu every branch starts from. Branches differ in stock, popularity and the one product without HPP.
var dummyCatalog = []dummyProduct{
	{"Nasi Ayam Goreng", "Makanan", "MKN-001", 20000, 11056, 26, 17000},
	{"Mie Goreng Spesial", "Makanan", "MKN-002", 18000, 9500, 30, 0},
	{"Nasi Goreng Kampung", "Makanan", "MKN-003", 17000, 8800, 28, 0},
	{"Soto Ayam", "Makanan", "MKN-004", 16000, 8200, 20, 0},
	{"Es Teh Manis", "Minuman", "MNM-001", 5000, 1500, 5, 0},
	{"Kopi Susu", "Minuman", "MNM-002", 15000, 6200, 12, 12000},
	{"Es Jeruk", "Minuman", "MNM-003", 8000, 3200, 6, 0},
	{"Pisang Goreng", "Camilan", "CML-001", 10000, 4500, 14, 0},
	{"Tahu Isi", "Camilan", "CML-002", 8000, 3600, 12, 0},
	{"Roti Bakar Coklat", "Camilan", "CML-003", 12000, 5200, 10, 0},
}

type dummyBranch struct {
	id, name, device string
	seed             uint64
	minTx, spanTx    int // transactions on an open day: minTx + [0, spanTx)
	maxItems, maxQty int
	closedAgo        int // days before today of the one closed date
	noHPP            string
	weight           []int      // popularity per catalog entry
	stock            [][2]int64 // stock and min_stock per catalog entry
	rent, salary     int64
	pln              int64
	purchase         int64 // base cost of one raw-material purchase
}

var dummyBranches = []dummyBranch{
	{
		id: seedBranchID, name: "Cabang Sudirman", device: "tablet-sudirman-01", seed: 1,
		minTx: 6, spanTx: 5, maxItems: 4, maxQty: 3, closedAgo: 0, noHPP: "Roti Bakar Coklat",
		weight: []int{10, 8, 8, 5, 12, 9, 5, 5, 3, 4},
		stock:  [][2]int64{{35, 10}, {22, 10}, {28, 10}, {6, 8}, {80, 20}, {5, 15}, {40, 12}, {30, 10}, {18, 10}, {16, 10}},
		rent:   900000, salary: 800000, pln: 300000, purchase: 700000,
	},
	{
		id: seedKemangBranchID, name: "Cabang Kemang", device: "tablet-kemang-01", seed: 2,
		minTx: 4, spanTx: 3, maxItems: 3, maxQty: 2, closedAgo: 10, noHPP: "Pisang Goreng",
		weight: []int{5, 4, 4, 3, 12, 5, 6, 6, 4, 3},
		stock:  [][2]int64{{9, 10}, {14, 10}, {5, 5}, {12, 8}, {30, 20}, {18, 15}, {25, 10}, {20, 10}, {12, 10}, {15, 10}},
		rent:   1000000, salary: 800000, pln: 350000, purchase: 300000,
	},
}

// dummyBatches builds the dummy sync batch of every branch for the 30 days ending today (WIB).
// It is pure: the same date always gives the same batch, whatever the time of day.
func dummyBatches(today time.Time) map[string]tabletsync.Batch {
	y, m, d := today.Date()
	day := time.Date(y, m, d, 0, 0, 0, 0, wib)
	out := make(map[string]tabletsync.Batch, len(dummyBranches))
	for _, br := range dummyBranches {
		out[br.id] = br.batch(day)
	}
	return out
}

func (br dummyBranch) batch(today time.Time) tabletsync.Batch {
	start := today.AddDate(0, 0, -(dummyDays - 1))
	closed := []string{}
	if br.closedAgo > 0 {
		c := today.AddDate(0, 0, -br.closedAgo)
		for c.Weekday() == time.Sunday {
			c = c.AddDate(0, 0, -1)
		}
		closed = append(closed, c.Format(dateLayout))
	}

	b := tabletsync.Batch{
		DeviceID: br.device,
		Settings: &tabletsync.Settings{WorkDaysPerWeek: 6, ClosedDates: closed},
	}
	b.Categories = br.categories(today)
	products := br.products(today)
	b.Products = &products
	for i := 0; i < dummyDays; i++ {
		date := start.AddDate(0, 0, i)
		if date.Weekday() == time.Sunday || (len(closed) > 0 && date.Format(dateLayout) == closed[0]) {
			continue
		}
		b.Transactions = append(b.Transactions, br.transactions(date, products)...)
	}
	b.Expenses = br.expenses(start, today)
	return b
}

func (br dummyBranch) categories(today time.Time) []tabletsync.Category {
	created := today.AddDate(0, 0, -40).Add(8 * time.Hour)
	var out []tabletsync.Category
	seen := map[string]bool{}
	for _, p := range dummyCatalog {
		if seen[p.category] {
			continue
		}
		seen[p.category] = true
		out = append(out, tabletsync.Category{
			ID: dummyID(br.id, "category", p.category), Name: p.category, Active: true,
			CreatedAt: created, UpdatedAt: created,
		})
	}
	return out
}

func (br dummyBranch) products(today time.Time) []tabletsync.Product {
	created := today.AddDate(0, 0, -40).Add(8 * time.Hour)
	updated := today.Add(8 * time.Hour)
	out := make([]tabletsync.Product, 0, len(dummyCatalog))
	for i, c := range dummyCatalog {
		sku := c.sku
		p := tabletsync.Product{
			ID: dummyID(br.id, "product", c.name), CategoryID: dummyID(br.id, "category", c.category),
			Name: c.name, SKU: &sku, Price: c.price, Stock: br.stock[i][0], MinStock: br.stock[i][1], Active: true,
			ElectricityPerPortion: c.power, CreatedAt: created, UpdatedAt: updated,
		}
		if c.name != br.noHPP {
			hpp := c.hpp
			p.HPP = &hpp
		}
		out = append(out, p)
	}
	return out
}

// transactions builds one open day. Its randomness depends on the branch and the date only.
func (br dummyBranch) transactions(date time.Time, products []tabletsync.Product) []tabletsync.Transaction {
	dayNo := uint64(time.Date(date.Year(), date.Month(), date.Day(), 0, 0, 0, 0, time.UTC).Unix() / 86400)
	rng := rand.New(rand.NewPCG(br.seed, dayNo))
	dateStr := date.Format(dateLayout)
	n := br.minTx + rng.IntN(br.spanTx)

	total := 0
	for _, w := range br.weight {
		total += w
	}
	pick := func() int {
		r := rng.IntN(total)
		for i, w := range br.weight {
			if r < w {
				return i
			}
			r -= w
		}
		return 0
	}

	var out []tabletsync.Transaction
	clock := date.Add(9 * time.Hour)
	for seq := 1; seq <= n; seq++ {
		clock = clock.Add(time.Duration(20+rng.IntN(41)) * time.Minute)
		seqStr := strconv.Itoa(seq)
		tx := tabletsync.Transaction{
			ID:           dummyID(br.id, "transaction", dateStr, seqStr),
			ReceiptNo:    fmt.Sprintf("INV-%s-%04d", date.Format("060102"), seq),
			BusinessDate: dateStr,
			Status:       "completed",
			CreatedAt:    clock,
			UpdatedAt:    clock,
		}

		used := map[int]bool{}
		for k, want := 0, 1+rng.IntN(br.maxItems); k < want; k++ {
			idx := pick()
			if used[idx] {
				continue
			}
			used[idx] = true
			p, c := products[idx], dummyCatalog[idx]
			price := p.Price
			if date.Weekday() == time.Friday && c.eventPrice > 0 {
				price = c.eventPrice
			}
			qty := int64(1 + rng.IntN(br.maxQty))
			var hpp *int64
			if p.HPP != nil {
				v := *p.HPP
				hpp = &v
			}
			tx.Items = append(tx.Items, tabletsync.Item{
				ID:        dummyID(br.id, "item", dateStr, seqStr, p.Name),
				ProductID: p.ID, ProductName: p.Name, Price: price, Qty: qty, LineTotal: price * qty, HPP: hpp,
				CreatedAt: clock, UpdatedAt: clock,
			})
			tx.Subtotal += price * qty
		}

		tx.TaxName = "PPN"
		if rng.IntN(100) < 40 {
			tx.TaxRateBP = 1100
			tx.TaxAmount = (tx.Subtotal*tx.TaxRateBP + 5000) / 10000 // half up
		}
		tx.Total = tx.Subtotal + tx.TaxAmount

		switch r := rng.IntN(100); {
		case r < 14:
			tx.OrderType = "Delivery"
			fee := int64(8000 + 2000*rng.IntN(3))
			courier := []string{"Gojek", "GrabFood", "ShopeeFood"}[rng.IntN(3)]
			tx.DeliveryFee, tx.DeliveryCourier = &fee, &courier
			if rng.IntN(100) < 65 {
				tx.DeliveryFeeCharged = true
				tx.Total += fee
			}
		case r < 57:
			tx.OrderType = "Dine In"
		default:
			tx.OrderType = "Take Away"
		}

		if rng.IntN(100) < 60 {
			tx.PaymentMethod = "cash"
			tx.Received = ceilTo(tx.Total, []int64{1, 5000, 10000, 50000}[rng.IntN(4)])
		} else {
			tx.PaymentMethod = "qris_manual"
			tx.Received = tx.Total
		}
		tx.ChangeAmount = tx.Received - tx.Total

		// One void a week: the first sale of every Wednesday.
		if date.Weekday() == time.Wednesday && seq == 1 {
			reason := "Pelanggan membatalkan pesanan"
			voided := clock.Add(8 * time.Minute)
			tx.Status, tx.VoidReason, tx.VoidedAt, tx.UpdatedAt = "void", &reason, &voided, voided
		}
		out = append(out, tx)
	}
	return out
}

// ceilTo rounds v up to a multiple of step.
func ceilTo(v, step int64) int64 {
	return (v + step - 1) / step * step
}

// expenses builds the fixed costs of each month inside the window (rent on the 1st, salary on the 2nd, the
// PLN bill on the 5th) and the raw-material purchases on Mondays and Thursdays.
func (br dummyBranch) expenses(start, today time.Time) []tabletsync.Expense {
	var out []tabletsync.Expense
	add := func(date time.Time, key, category, item string, amount int64, source, costType string, pln bool) {
		at := date.Add(18 * time.Hour)
		it := item
		out = append(out, tabletsync.Expense{
			ID: dummyID(br.id, "expense", date.Format(dateLayout), key), BusinessDate: date.Format(dateLayout),
			Category: category, Item: &it, Amount: amount, PaymentSource: source, CostType: costType, IsPLNBill: pln,
			CreatedAt: at, UpdatedAt: at,
		})
	}
	for i := 0; i < dummyDays; i++ {
		date := start.AddDate(0, 0, i)
		month := date.Format("January 2006")
		switch date.Day() {
		case 1:
			add(date, "rent", "Sewa", "Sewa kios "+month, br.rent, "non_cash", "fixed", false)
		case 2:
			add(date, "salary", "Gaji", "Gaji karyawan "+month, br.salary, "cash", "fixed", false)
		case 5:
			add(date, "pln", "Listrik", "Tagihan PLN "+month, br.pln, "non_cash", "fixed", true)
		}
		switch date.Weekday() {
		case time.Monday:
			add(date, "raw-ayam", "Bahan Baku", "Ayam dan bumbu", br.purchase, "cash", "variable", false)
		case time.Thursday:
			add(date, "raw-beras", "Bahan Baku", "Beras, minyak dan sayur", br.purchase*6/10, "non_cash", "variable", false)
		}
	}
	return out
}

// salesSince returns the revenue and count of completed transactions with business_date >= from.
func salesSince(b tabletsync.Batch, from string) (sales int64, count int) {
	for _, tx := range b.Transactions {
		if tx.Status != "completed" || tx.BusinessDate < from {
			continue
		}
		count++
		for _, it := range tx.Items {
			sales += it.LineTotal
		}
	}
	return sales, count
}

// rupiah formats an amount as Rp 1.234.567.
func rupiah(v int64) string {
	s := strconv.FormatInt(v, 10)
	neg := strings.HasPrefix(s, "-")
	s = strings.TrimPrefix(s, "-")
	var parts []string
	for len(s) > 3 {
		parts = append([]string{s[len(s)-3:]}, parts...)
		s = s[:len(s)-3]
	}
	parts = append([]string{s}, parts...)
	out := "Rp " + strings.Join(parts, ".")
	if neg {
		out = "-" + out
	}
	return out
}

// requireDevelopment refuses to seed anything outside APP_ENV=development: the accounts use the password
// secret123 and the dummy step prints a long-lived device token.
func requireDevelopment(cfg config.Config) error {
	if cfg.AppEnv != "development" {
		return fmt.Errorf("seed refused: APP_ENV is %q, it must be \"development\" (the seed uses default passwords and prints a device token)", cfg.AppEnv)
	}
	return nil
}

// licenseSigningKey follows the same rule as the API: only development may fall back to the public dev seed.
func licenseSigningKey(cfg config.Config) (string, error) {
	if cfg.LicenseSigningKey != "" {
		return cfg.LicenseSigningKey, nil
	}
	if cfg.AppEnv != "development" {
		return "", fmt.Errorf("LICENSE_SIGNING_KEY is not set: set LICENSE_SIGNING_KEY, or APP_ENV=development for local dev")
	}
	return licensekey.DevSeed, nil
}

// seedDummy adds the second branch, the license, and the dummy sales, expenses and stock of both branches.
// Rows have fixed ids, so a rerun changes nothing; the sync log gets one row per run, like a real tablet.
func seedDummy(ctx context.Context, cfg config.Config, pool *sql.DB) {
	seed, err := licenseSigningKey(cfg)
	if err != nil {
		log.Fatalf("dummy data: %v", err)
	}
	priv, err := licensekey.PrivateKeyFromSeed(seed)
	if err != nil {
		log.Fatalf("dummy data: invalid LICENSE_SIGNING_KEY: %v", err)
	}

	now := time.Now().In(wib)
	today := time.Date(now.Year(), now.Month(), now.Day(), 0, 0, 0, 0, wib)
	expires := today.AddDate(0, 0, licenseValidDays)
	key, err := licensekey.Sign(priv, licensekey.Payload{
		LicenseID: seedLicenseID, BranchID: seedBranchID, Expires: expires.Format(dateLayout),
	})
	if err != nil {
		log.Fatalf("dummy data: sign license: %v", err)
	}

	statements := []struct {
		query string
		args  []any
	}{
		{
			`INSERT INTO branches (id, umkm_id, name, address, phone)
			 VALUES ($1, $2, $3, $4, $5) ON CONFLICT DO NOTHING`,
			[]any{seedKemangBranchID, seedUMKMID, "Cabang Kemang", "Jl. Kemang Raya No. 21", "08127776665"},
		},
		{
			`INSERT INTO branch_settings (id, umkm_id, branch_id, setup_done, store_name, address, phone, receipt_footer)
			 VALUES ($1, $2, $3, true, $4, $5, $6, $7) ON CONFLICT DO NOTHING`,
			[]any{seedKemangSettingsID, seedUMKMID, seedKemangBranchID, "Warung Maju - Kemang", "Jl. Kemang Raya No. 21", "08127776665", "Terima kasih telah berbelanja"},
		},
		{
			`INSERT INTO subscription_transactions (id, umkm_id, branch_id, payment_method, status, confirmed_by, confirmed_at, notes)
			 VALUES ($1, $2, $3, 'transfer', 'confirmed', $4, now(), 'Dummy data') ON CONFLICT DO NOTHING`,
			[]any{seedSubscriptionID, seedUMKMID, seedBranchID, seedSuperadminID},
		},
		{
			`INSERT INTO branch_licenses (id, umkm_id, branch_id, subscription_transaction_id, license_key, status,
				duration_days, issued_by, activated_at, expires_at)
			 VALUES ($1, $2, $3, $4, $5, 'active', $6, $7, now(), $8) ON CONFLICT DO NOTHING`,
			[]any{seedLicenseID, seedUMKMID, seedBranchID, seedSubscriptionID, key, licenseValidDays, seedSuperadminID, expires},
		},
	}
	for _, s := range statements {
		if _, err := pool.ExecContext(ctx, s.query, s.args...); err != nil {
			log.Fatalf("dummy data: %v", err)
		}
	}

	store := tabletsync.NewPGStore(pool)
	monthStart := today.AddDate(0, 0, 1-today.Day()).Format(dateLayout)
	windowStart := today.AddDate(0, 0, -(dummyDays - 1)).Format(dateLayout)
	batches := dummyBatches(today)

	log.Println("Dummy data:")
	for _, br := range dummyBranches {
		b := batches[br.id]
		scope := tabletsync.Scope{UMKMID: seedUMKMID, BranchID: br.id}
		res, err := store.Apply(ctx, scope, b, nil)
		if err != nil {
			log.Fatalf("dummy data: sync %s: %v", br.name, err)
		}
		if len(res.Rejected) > 0 {
			log.Fatalf("dummy data: sync %s rejected %d record(s): %+v", br.name, len(res.Rejected), res.Rejected)
		}
		if err := store.LogSync(ctx, scope, b.DeviceID, res); err != nil {
			log.Fatalf("dummy data: sync log %s: %v", br.name, err)
		}
		window, windowN := salesSince(b, windowStart)
		month, monthN := salesSince(b, monthStart)
		log.Printf("  %s (branch_id=%s)", br.name, br.id)
		log.Printf("    %s to %s : sales %s, %d transactions", windowStart, today.Format(dateLayout), rupiah(window), windowN)
		log.Printf("    %s to %s : sales %s, %d transactions", monthStart, today.Format(dateLayout), rupiah(month), monthN)
	}
	log.Printf("  Check: GET /api/v1/reports/bep?from=%s&to=%s (and /reports/finance, /stocks) as owner@warung.id", monthStart, today.Format(dateLayout))

	token, err := authctx.GenerateToken(cfg.JWTSecret, authctx.Claims{
		Role: authctx.RoleDevice, UMKMID: seedUMKMID, BranchID: seedBranchID, LicenseID: seedLicenseID,
	}, deviceTokenTTL)
	if err != nil {
		log.Fatalf("dummy data: device token: %v", err)
	}
	log.Println("  License      : " + seedLicenseID + " (Cabang Sudirman, active until " + expires.Format(dateLayout) + ")")
	log.Println("  Device token (DEV ONLY, never use outside development): paste as sync_token in Postman (Cabang Sudirman, 90 days)")
	log.Println("    " + token)
}
