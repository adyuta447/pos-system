package app

import (
	"testing"

	"pos-system/backend/internal/platform/config"
	"pos-system/backend/internal/platform/licensekey"
)

func TestSigningKey(t *testing.T) {
	devKey, err := licensekey.PrivateKeyFromSeed(licensekey.DevSeed)
	if err != nil {
		t.Fatal(err)
	}
	const otherSeed = "AQIDBAUGBwgJCgsMDQ4PEBESExQVFhcYGRobHB0eHyA=" // bytes 1..32
	otherKey, err := licensekey.PrivateKeyFromSeed(otherSeed)
	if err != nil {
		t.Fatal(err)
	}

	for _, env := range []string{"", "production"} {
		if _, err := signingKey(config.Config{AppEnv: env}); err == nil {
			t.Fatalf("empty key with APP_ENV=%q: expected error", env)
		}
	}
	if key, err := signingKey(config.Config{AppEnv: "development"}); err != nil || !key.Equal(devKey) {
		t.Fatalf("development fallback: got err %v, dev key %v", err, key.Equal(devKey))
	}
	if key, err := signingKey(config.Config{AppEnv: "production", LicenseSigningKey: otherSeed}); err != nil || !key.Equal(otherKey) {
		t.Fatalf("configured seed: got err %v", err)
	}
	if _, err := signingKey(config.Config{AppEnv: "development", LicenseSigningKey: "not-a-seed"}); err == nil {
		t.Fatal("invalid seed: expected error")
	}
}
