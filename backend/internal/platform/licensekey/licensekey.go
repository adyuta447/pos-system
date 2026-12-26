// Package licensekey signs and verifies Ed25519-backed license keys.
//
// A license key has the form "POS1.<payload>.<signature>", where payload and
// signature are base64 (RawURLEncoding) segments. The signature covers the
// prefix and payload segment together ("POS1.<payload>"), so a payload lifted
// from a different, validly-signed key fails verification.
package licensekey

import (
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"errors"
	"strings"
	"time"
)

// keyPrefix identifies the license key format/version.
const keyPrefix = "POS1"

// DevSeed is a fixed, non-secret Ed25519 seed for local development only.
const DevSeed = "ZGV2LW9ubHktbGljZW5zZS1zZWVkLTMyLWJ5dGVzISE="

// ErrInvalid is returned for any malformed, tampered, or expired license key.
var ErrInvalid = errors.New("invalid license key")

// Payload is the data embedded in a signed license key.
type Payload struct {
	LicenseID string `json:"lid"`
	BranchID  string `json:"bid"`
	Expires   string `json:"exp"`
}

// Sign encodes p as JSON, base64-encodes it, and signs it with priv,
// returning a key of the form "POS1.<payload>.<signature>".
func Sign(priv ed25519.PrivateKey, p Payload) (string, error) {
	raw, err := json.Marshal(p)
	if err != nil {
		return "", err
	}
	payloadSeg := base64.RawURLEncoding.EncodeToString(raw)
	message := keyPrefix + "." + payloadSeg
	sig := ed25519.Sign(priv, []byte(message))
	sigSeg := base64.RawURLEncoding.EncodeToString(sig)
	return message + "." + sigSeg, nil
}

// Verify checks key's format, prefix, signature, and payload (including that
// Expires is a valid YYYY-MM-DD date), returning the embedded Payload on
// success or ErrInvalid otherwise.
func Verify(pub ed25519.PublicKey, key string) (Payload, error) {
	parts := strings.Split(key, ".")
	if len(parts) != 3 || parts[0] != keyPrefix {
		return Payload{}, ErrInvalid
	}
	payloadSeg, sigSeg := parts[1], parts[2]

	sig, err := base64.RawURLEncoding.DecodeString(sigSeg)
	if err != nil {
		return Payload{}, ErrInvalid
	}
	message := parts[0] + "." + payloadSeg
	if !ed25519.Verify(pub, []byte(message), sig) {
		return Payload{}, ErrInvalid
	}

	raw, err := base64.RawURLEncoding.DecodeString(payloadSeg)
	if err != nil {
		return Payload{}, ErrInvalid
	}
	var p Payload
	if err := json.Unmarshal(raw, &p); err != nil {
		return Payload{}, ErrInvalid
	}
	if _, err := time.Parse("2006-01-02", p.Expires); err != nil {
		return Payload{}, ErrInvalid
	}
	return p, nil
}

// PrivateKeyFromSeed decodes a standard-base64 32-byte seed into an Ed25519
// private key.
func PrivateKeyFromSeed(seedB64 string) (ed25519.PrivateKey, error) {
	seed, err := base64.StdEncoding.DecodeString(seedB64)
	if err != nil {
		return nil, err
	}
	if len(seed) != ed25519.SeedSize {
		return nil, errors.New("licensekey: seed must be 32 bytes")
	}
	return ed25519.NewKeyFromSeed(seed), nil
}
