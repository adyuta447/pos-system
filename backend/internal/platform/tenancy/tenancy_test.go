package tenancy

import (
	"context"
	"errors"
	"reflect"
	"testing"

	"pos-system/backend/internal/platform/authctx"
)

func testLookup() FakeLookup {
	return FakeLookup{
		Owned: map[string][]string{"o-A": {"m-1", "m-2"}, "o-B": {"m-3"}},
		Branches: map[string][2]string{
			"b-1": {"m-1", "o-A"},
			"b-3": {"m-3", "o-B"},
		},
	}
}

func TestListScope(t *testing.T) {
	ctx := context.Background()
	l := testLookup()
	owner := func(id string) authctx.Claims { return authctx.Claims{UserID: id, Role: "owner"} }

	tests := []struct {
		name      string
		claims    authctx.Claims
		requested string
		want      []string
		wantErr   error
	}{
		{"owner all", owner("o-A"), "", []string{"m-1", "m-2"}, nil},
		{"owner narrowed", owner("o-A"), "m-2", []string{"m-2"}, nil},
		{"owner foreign umkm", owner("o-A"), "m-3", nil, ErrNotFound},
		{"owner without umkms", owner("o-C"), "", []string{}, nil},
		{"branch_admin ignores requested", authctx.Claims{UserID: "u-1", UMKMID: "m-1", BranchID: "b-1", Role: "branch_admin"}, "m-3", []string{"m-1"}, nil},
		{"superadmin", authctx.Claims{UserID: "s-1", Role: "superadmin"}, "", nil, ErrNotFound},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, err := ListScope(ctx, l, tt.claims, tt.requested)
			if !errors.Is(err, tt.wantErr) {
				t.Fatalf("err = %v, want %v", err, tt.wantErr)
			}
			if tt.wantErr != nil {
				return
			}
			if got == nil {
				t.Fatal("got nil slice, want non-nil")
			}
			if !reflect.DeepEqual(got, tt.want) {
				t.Fatalf("got %v, want %v", got, tt.want)
			}
		})
	}
}

func TestBranchScope(t *testing.T) {
	ctx := context.Background()
	l := testLookup()
	ownerA := authctx.Claims{UserID: "o-A", Role: "owner"}
	admin := authctx.Claims{UserID: "u-1", UMKMID: "m-1", BranchID: "b-1", Role: "branch_admin"}

	tests := []struct {
		name     string
		claims   authctx.Claims
		branchID string
		want     string
		wantErr  error
	}{
		{"owner own branch", ownerA, "b-1", "m-1", nil},
		{"owner foreign branch", ownerA, "b-3", "", ErrNotFound},
		{"owner unknown branch", ownerA, "b-x", "", ErrNotFound},
		{"branch_admin own branch", admin, "b-1", "m-1", nil},
		{"branch_admin other branch", admin, "b-3", "", ErrNotFound},
		{"superadmin", authctx.Claims{UserID: "s-1", Role: "superadmin"}, "b-1", "", ErrNotFound},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, err := BranchScope(ctx, l, tt.claims, tt.branchID)
			if !errors.Is(err, tt.wantErr) {
				t.Fatalf("err = %v, want %v", err, tt.wantErr)
			}
			if got != tt.want {
				t.Fatalf("got %q, want %q", got, tt.want)
			}
		})
	}
}
