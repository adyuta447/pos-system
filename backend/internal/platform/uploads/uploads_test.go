package uploads

import (
	"bytes"
	"errors"
	"io"
	"testing"
)

func TestReadProofDetectsType(t *testing.T) {
	cases := []struct {
		name, ct, ext string
		data          []byte
	}{
		{"png", "image/png", ".png", []byte("\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR")},
		{"jpeg", "image/jpeg", ".jpg", []byte("\xff\xd8\xff\xe0\x00\x10JFIF\x00")},
		{"pdf", "application/pdf", ".pdf", []byte("%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")},
		{"webp", "image/webp", ".webp", []byte("RIFF\x24\x00\x00\x00WEBPVP8 ")},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			data, ct, ext, err := ReadProof(bytes.NewReader(c.data))
			if err != nil {
				t.Fatalf("err = %v", err)
			}
			if ct != c.ct || ext != c.ext {
				t.Fatalf("got %q %q, want %q %q", ct, ext, c.ct, c.ext)
			}
			if !bytes.Equal(data, c.data) {
				t.Fatal("data mismatch")
			}
		})
	}
}

func TestReadProofRejectsUnsupported(t *testing.T) {
	for _, s := range []string{"<html><body>hi</body></html>", "just some plain text", "", "RIFF\x24\x00\x00\x00WAVEfmt "} {
		if _, _, _, err := ReadProof(bytes.NewReader([]byte(s))); !errors.Is(err, ErrUnsupported) {
			t.Fatalf("%q: err = %v, want ErrUnsupported", s, err)
		}
	}
}

func TestReadProofTooLarge(t *testing.T) {
	data := append([]byte("%PDF-1.4\n"), make([]byte, MaxProofBytes)...)
	if _, _, _, err := ReadProof(bytes.NewReader(data)); !errors.Is(err, ErrTooLarge) {
		t.Fatalf("err = %v, want ErrTooLarge", err)
	}
	// exactly the limit is accepted
	if _, _, _, err := ReadProof(bytes.NewReader(data[:MaxProofBytes])); err != nil {
		t.Fatalf("at limit: err = %v", err)
	}
}

func TestSaveOpenRemove(t *testing.T) {
	dir := t.TempDir()
	want := []byte("%PDF-1.4 content")
	if err := Save(dir, "payments/abc/proof.pdf", want); err != nil {
		t.Fatalf("Save: %v", err)
	}
	f, err := Open(dir, "payments/abc/proof.pdf")
	if err != nil {
		t.Fatalf("Open: %v", err)
	}
	got, err := io.ReadAll(f)
	f.Close()
	if err != nil || !bytes.Equal(got, want) {
		t.Fatalf("read back %q, %v", got, err)
	}
	if err := Remove(dir, "payments/abc/proof.pdf"); err != nil {
		t.Fatalf("Remove: %v", err)
	}
	if _, err := Open(dir, "payments/abc/proof.pdf"); err == nil {
		t.Fatal("Open after Remove succeeded")
	}
}

func TestRejectsEscapingPaths(t *testing.T) {
	dir := t.TempDir()
	for _, rel := range []string{"../x", "a/../../x", "/etc/passwd", "a/..", ""} {
		if err := Save(dir, rel, []byte("x")); err == nil {
			t.Errorf("Save(%q) succeeded", rel)
		}
		if f, err := Open(dir, rel); err == nil {
			f.Close()
			t.Errorf("Open(%q) succeeded", rel)
		}
		if err := Remove(dir, rel); err == nil {
			t.Errorf("Remove(%q) succeeded", rel)
		}
	}
}
