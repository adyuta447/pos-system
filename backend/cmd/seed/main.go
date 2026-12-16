package main

import (
	"context"
	"crypto/ed25519"
	"crypto/sha256"
	"encoding/hex"
	"log"
	"time"

	"golang.org/x/crypto/bcrypt"

	"pos-system/backend/internal/platform/config"
	"pos-system/backend/internal/platform/db"
	"pos-system/backend/internal/platform/licensekey"
)

const (
	seedSuperadminID   = "01900000-0000-7000-8000-000000000001"
	seedUMKMID         = "01900000-0000-7000-8000-000000000010"
	seedOwnerID        = "01900000-0000-7000-8000-000000000002"
	seedBranchID       = "01900000-0000-7000-8000-000000000020"
	seedSettingsID     = "01900000-0000-7000-8000-000000000021"
	seedBranchAdmID    = "01900000-0000-7000-8000-000000000003"
	seedStaffID        = "01900000-0000-7000-8000-000000000030"
	seedBranch2ID      = "01900000-0000-7000-8000-000000000022"
	seedBranch2AdmID   = "01900000-0000-7000-8000-000000000004"
	seedSubscriptionID = "01900000-0000-7000-8000-000000000050"
	seedLicenseID      = "01900000-0000-7000-8000-000000000051"
)

// wib is the timezone license dates are expressed in (UTC+7, no DST); see internal/app's signingKey.
var wib = time.FixedZone("WIB", 7*60*60)

func main() {
	cfg := config.Load()
	// Before anything is committed: a refused run must leave the database untouched.
	if err := requireDevelopment(cfg); err != nil {
		log.Fatal(err)
	}
	ctx := context.Background()

	pool, err := db.Connect(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Fatalf("database connection failed: %v", err)
	}
	defer pool.Close()

	pwHash, err := bcrypt.GenerateFromPassword([]byte("secret123"), bcrypt.DefaultCost)
	if err != nil {
		log.Fatalf("failed to hash password: %v", err)
	}

	pinSum := sha256.Sum256([]byte("1234"))
	pinHash := hex.EncodeToString(pinSum[:])

	// Signed with the same key the API would use, so this license actually verifies.
	// Unset LICENSE_SIGNING_KEY outside development means no signing key is available: skip the license.
	var signKey ed25519.PrivateKey
	switch {
	case cfg.LicenseSigningKey != "":
		signKey, err = licensekey.PrivateKeyFromSeed(cfg.LicenseSigningKey)
		if err != nil {
			log.Fatalf("invalid LICENSE_SIGNING_KEY: %v", err)
		}
	case cfg.AppEnv == "development":
		signKey, _ = licensekey.PrivateKeyFromSeed(licensekey.DevSeed)
	default:
		log.Println("no LICENSE_SIGNING_KEY and APP_ENV != development: skipping the seeded license")
	}

	var licenseKey string
	expiresAt := time.Date(0, 1, 1, 0, 0, 0, 0, wib)
	if signKey != nil {
		expDate := time.Now().In(wib).AddDate(0, 0, 30)
		expiresAt = time.Date(expDate.Year(), expDate.Month(), expDate.Day(), 0, 0, 0, 0, wib)
		licenseKey, err = licensekey.Sign(signKey, licensekey.Payload{
			LicenseID: seedLicenseID,
			BranchID:  seedBranchID,
			Expires:   expiresAt.Format("2006-01-02"),
		})
		if err != nil {
			log.Fatalf("sign seed license: %v", err)
		}
	}

	tx, err := pool.BeginTx(ctx, nil)
	if err != nil {
		log.Fatalf("begin tx: %v", err)
	}
	defer func() { _ = tx.Rollback() }()

	queries := []struct {
		query string
		args  []any
	}{
		{
			`INSERT INTO web_users (id, name, email, password_hash, role)
			 VALUES ($1, $2, $3, $4, 'superadmin') ON CONFLICT DO NOTHING`,
			[]any{seedSuperadminID, "Superadmin POS", "admin@posumkm.id", string(pwHash)},
		},
		{
			`INSERT INTO web_users (id, name, email, password_hash, role)
			 VALUES ($1, $2, $3, $4, 'owner') ON CONFLICT DO NOTHING`,
			[]any{seedOwnerID, "Budi Owner", "owner@warung.id", string(pwHash)},
		},
		{
			`INSERT INTO umkms (id, owner_id, name, phone, address)
			 VALUES ($1, $2, $3, $4, $5) ON CONFLICT DO NOTHING`,
			[]any{seedUMKMID, seedOwnerID, "Warung Maju Jaya", "08123456789", "Jl. Merdeka No. 10, Jakarta"},
		},
		{
			`INSERT INTO branches (id, umkm_id, name, address, phone)
			 VALUES ($1, $2, $3, $4, $5) ON CONFLICT DO NOTHING`,
			[]any{seedBranchID, seedUMKMID, "Cabang Sudirman", "Jl. Sudirman No. 5", "08129998887"},
		},
		{
			`INSERT INTO branch_settings (id, umkm_id, branch_id, setup_done, store_name, address, phone, receipt_footer)
			 VALUES ($1, $2, $3, true, $4, $5, $6, $7) ON CONFLICT DO NOTHING`,
			[]any{seedSettingsID, seedUMKMID, seedBranchID, "Warung Maju - Sudirman", "Jl. Sudirman No. 5", "08129998887", "Terima kasih telah berbelanja"},
		},
		{
			`INSERT INTO web_users (id, branch_id, name, email, password_hash, role)
			 VALUES ($1, $2, $3, $4, $5, 'branch_admin') ON CONFLICT DO NOTHING`,
			[]any{seedBranchAdmID, seedBranchID, "Siti Admin Cabang", "branch@warung.id", string(pwHash)},
		},
		{
			`INSERT INTO branch_staff (id, umkm_id, branch_id, name, pin_hash, role)
			 VALUES ($1, $2, $3, $4, $5, 'cashier') ON CONFLICT DO NOTHING`,
			[]any{seedStaffID, seedUMKMID, seedBranchID, "Andi Kasir", pinHash},
		},
		{
			`INSERT INTO branches (id, umkm_id, name, address, phone)
			 VALUES ($1, $2, $3, $4, $5) ON CONFLICT DO NOTHING`,
			[]any{seedBranch2ID, seedUMKMID, "Cabang Thamrin", "Jl. Thamrin No. 1", "08121112222"},
		},
		{
			`INSERT INTO web_users (id, branch_id, name, email, password_hash, role)
			 VALUES ($1, $2, $3, $4, $5, 'branch_admin') ON CONFLICT DO NOTHING`,
			[]any{seedBranch2AdmID, seedBranch2ID, "Rudi Admin Cabang", "branch2@warung.id", string(pwHash)},
		},
	}

	if signKey != nil {
		queries = append(queries,
			struct {
				query string
				args  []any
			}{
				`INSERT INTO subscription_transactions (id, umkm_id, branch_id, payment_method, status, confirmed_by, confirmed_at, notes)
				 VALUES ($1, $2, $3, 'transfer', 'confirmed', $4, now(), 'Seed data') ON CONFLICT DO NOTHING`,
				[]any{seedSubscriptionID, seedUMKMID, seedBranchID, seedSuperadminID},
			},
			struct {
				query string
				args  []any
			}{
				`INSERT INTO branch_licenses (id, umkm_id, branch_id, subscription_transaction_id, license_key, status, duration_days, issued_by, activated_at, expires_at)
				 VALUES ($1, $2, $3, $4, $5, 'active', 30, $6, now(), $7) ON CONFLICT DO NOTHING`,
				[]any{seedLicenseID, seedUMKMID, seedBranchID, seedSubscriptionID, licenseKey, seedSuperadminID, expiresAt},
			},
		)
	}

	for _, q := range queries {
		if _, err := tx.ExecContext(ctx, q.query, q.args...); err != nil {
			log.Fatalf("seed failed: %v", err)
		}
	}

	if err := tx.Commit(); err != nil {
		log.Fatalf("commit failed: %v", err)
	}

	log.Println("Seed complete:")
	log.Println("  Superadmin   : admin@posumkm.id / secret123")
	log.Println("  Owner        : owner@warung.id / secret123 (owns umkm_id=" + seedUMKMID + ")")
	log.Println("  Branch Admin : branch@warung.id / secret123 (branch_id=" + seedBranchID + ", Cabang Sudirman)")
	log.Println("  Branch Admin : branch2@warung.id / secret123 (branch_id=" + seedBranch2ID + ", Cabang Thamrin, no license)")
	log.Println("  Tablet Staff : Andi Kasir (role=cashier, pin=1234, id=" + seedStaffID + ")")

	seedDummy(ctx, cfg, pool)
}
