package licensekey

import (
	"crypto/ed25519"
	"testing"
)

func TestSignVerifyRoundTrip(t *testing.T) {
	_, priv, err := ed25519.GenerateKey(nil)
	if err != nil {
		t.Fatalf("generate key: %v", err)
	}
	pub := priv.Public().(ed25519.PublicKey)

	p := Payload{LicenseID: "lic-1", BranchID: "branch-1", Expires: "2027-01-31"}
	key, err := Sign(priv, p)
	if err != nil {
		t.Fatalf("Sign: %v", err)
	}

	if len(key) < 5 || key[:5] != "POS1." {
		t.Fatalf("key must start with POS1., got %q", key)
	}
	dots := 0
	for _, c := range key {
		if c == '.' {
			dots++
		}
	}
	if dots != 2 {
		t.Fatalf("key must contain exactly 2 dots, got %d in %q", dots, key)
	}

	got, err := Verify(pub, key)
	if err != nil {
		t.Fatalf("Verify: %v", err)
	}
	if got != p {
		t.Fatalf("round-tripped payload mismatch: got %+v want %+v", got, p)
	}
}

func TestVerifyRejectsTamperedExpiry(t *testing.T) {
	_, priv, err := ed25519.GenerateKey(nil)
	if err != nil {
		t.Fatalf("generate key: %v", err)
	}
	pub := priv.Public().(ed25519.PublicKey)

	p1 := Payload{LicenseID: "lic-1", BranchID: "branch-1", Expires: "2027-01-31"}
	key1, err := Sign(priv, p1)
	if err != nil {
		t.Fatalf("Sign: %v", err)
	}

	p2 := Payload{LicenseID: "lic-1", BranchID: "branch-1", Expires: "2099-12-31"}
	key2, err := Sign(priv, p2)
	if err != nil {
		t.Fatalf("Sign: %v", err)
	}

	parts1 := splitForTest(t, key1)
	parts2 := splitForTest(t, key2)

	// Swap the payload segment of key1 with key2's payload segment, keeping key1's signature.
	tampered := parts1[0] + "." + parts2[1] + "." + parts1[2]

	if _, err := Verify(pub, tampered); err != ErrInvalid {
		t.Fatalf("expected ErrInvalid for tampered expiry, got %v", err)
	}
}

func TestVerifyRejectsOtherKey(t *testing.T) {
	_, priv1, err := ed25519.GenerateKey(nil)
	if err != nil {
		t.Fatalf("generate key: %v", err)
	}
	_, priv2, err := ed25519.GenerateKey(nil)
	if err != nil {
		t.Fatalf("generate key: %v", err)
	}
	pub2 := priv2.Public().(ed25519.PublicKey)

	p := Payload{LicenseID: "lic-1", BranchID: "branch-1", Expires: "2027-01-31"}
	key, err := Sign(priv1, p)
	if err != nil {
		t.Fatalf("Sign: %v", err)
	}

	if _, err := Verify(pub2, key); err != ErrInvalid {
		t.Fatalf("expected ErrInvalid for signature from other key, got %v", err)
	}
}

func TestVerifyRejectsGarbage(t *testing.T) {
	_, priv, err := ed25519.GenerateKey(nil)
	if err != nil {
		t.Fatalf("generate key: %v", err)
	}
	pub := priv.Public().(ed25519.PublicKey)

	cases := []string{
		"",
		"ABCD-EFGH-IJKL-MNOP",
		"POS2.x.y",
		"POS1.!!.!!",
	}
	for _, c := range cases {
		if _, err := Verify(pub, c); err != ErrInvalid {
			t.Errorf("Verify(%q) = %v, want ErrInvalid", c, err)
		}
	}
}

func TestPrivateKeyFromSeed(t *testing.T) {
	priv, err := PrivateKeyFromSeed(DevSeed)
	if err != nil {
		t.Fatalf("PrivateKeyFromSeed(DevSeed): %v", err)
	}
	if len(priv) != ed25519.PrivateKeySize {
		t.Fatalf("expected %d byte private key, got %d", ed25519.PrivateKeySize, len(priv))
	}

	if _, err := PrivateKeyFromSeed("not-valid-base64!!"); err == nil {
		t.Fatalf("expected error for malformed base64 seed")
	}

	if _, err := PrivateKeyFromSeed("YWJj"); err == nil { // "abc" decoded, only 3 bytes
		t.Fatalf("expected error for seed of wrong length")
	}
}

func splitForTest(t *testing.T, key string) [3]string {
	t.Helper()
	var parts [3]string
	start := 0
	idx := 0
	for i, c := range key {
		if c == '.' {
			if idx >= 3 {
				t.Fatalf("too many dots in %q", key)
			}
			parts[idx] = key[start:i]
			idx++
			start = i + 1
		}
	}
	parts[idx] = key[start:]
	if idx != 2 {
		t.Fatalf("expected exactly 2 dots in %q", key)
	}
	return parts
}
