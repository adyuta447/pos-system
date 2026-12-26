// Package uploads stores payment-proof files on local disk.
package uploads

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"slices"
	"strings"
)

const MaxProofBytes = 5 << 20

var (
	ErrUnsupported = errors.New("unsupported file type")
	ErrTooLarge    = errors.New("file too large")
)

// ReadProof reads at most MaxProofBytes from r and detects the file type from
// its bytes (never a filename). Only PNG, JPEG, PDF and WEBP are accepted.
func ReadProof(r io.Reader) (data []byte, contentType, ext string, err error) {
	data, err = io.ReadAll(io.LimitReader(r, MaxProofBytes+1))
	if err != nil {
		return nil, "", "", err
	}
	if len(data) > MaxProofBytes {
		return nil, "", "", ErrTooLarge
	}
	// http.DetectContentType does not recognise WEBP.
	if len(data) >= 12 && bytes.Equal(data[0:4], []byte("RIFF")) && bytes.Equal(data[8:12], []byte("WEBP")) {
		return data, "image/webp", ".webp", nil
	}
	switch ct := http.DetectContentType(data); ct {
	case "image/png":
		return data, ct, ".png", nil
	case "image/jpeg":
		return data, ct, ".jpg", nil
	case "application/pdf":
		return data, ct, ".pdf", nil
	}
	return nil, "", "", ErrUnsupported
}

// resolve joins rel onto dir, rejecting anything that could escape dir.
func resolve(dir, rel string) (string, error) {
	if !filepath.IsLocal(rel) || slices.Contains(strings.Split(filepath.ToSlash(rel), "/"), "..") {
		return "", fmt.Errorf("uploads: invalid path %q", rel)
	}
	return filepath.Join(dir, rel), nil
}

// Save writes data to dir/rel atomically (temp file + rename), creating parent folders.
func Save(dir, rel string, data []byte) error {
	path, err := resolve(dir, rel)
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o750); err != nil {
		return err
	}
	f, err := os.CreateTemp(filepath.Dir(path), ".upload-*")
	if err != nil {
		return err
	}
	tmp := f.Name()
	_, err = f.Write(data)
	if err == nil {
		err = f.Sync()
	}
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err == nil {
		err = os.Rename(tmp, path)
	}
	if err != nil {
		os.Remove(tmp)
	}
	return err
}

// Open opens dir/rel for reading.
func Open(dir, rel string) (*os.File, error) {
	path, err := resolve(dir, rel)
	if err != nil {
		return nil, err
	}
	return os.Open(path)
}

// Remove deletes dir/rel.
func Remove(dir, rel string) error {
	path, err := resolve(dir, rel)
	if err != nil {
		return err
	}
	return os.Remove(path)
}
