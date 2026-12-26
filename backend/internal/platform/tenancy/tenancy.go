// Package tenancy decides which UMKMs and branches a caller may access.
package tenancy

import (
	"context"

	"pos-system/backend/internal/platform/apperr"
	"pos-system/backend/internal/platform/authctx"
)

var ErrNotFound = apperr.NotFound()

// Lookup resolves ownership. Only active, non-deleted UMKMs and non-deleted
// branches are visible; anything else yields ErrNotFound.
type Lookup interface {
	OwnerUMKMIDs(ctx context.Context, ownerID string) ([]string, error)
	BranchOwner(ctx context.Context, branchID string) (umkmID, ownerID string, err error)
}

// ListScope returns the UMKM IDs the caller may list. An owner gets all owned
// UMKMs, narrowed to requestedUMKM when set; a branch_admin always gets its own UMKM.
func ListScope(ctx context.Context, l Lookup, claims authctx.Claims, requestedUMKM string) ([]string, error) {
	switch claims.Role {
	case "owner":
		ids, err := l.OwnerUMKMIDs(ctx, claims.UserID)
		if err != nil {
			return nil, err
		}
		if requestedUMKM == "" {
			if ids == nil {
				ids = []string{}
			}
			return ids, nil
		}
		for _, id := range ids {
			if id == requestedUMKM {
				return []string{id}, nil
			}
		}
		return nil, ErrNotFound
	case "branch_admin":
		return []string{claims.UMKMID}, nil
	}
	return nil, ErrNotFound
}

// BranchScope returns the UMKM ID of branchID if the caller may access it.
func BranchScope(ctx context.Context, l Lookup, claims authctx.Claims, branchID string) (string, error) {
	umkmID, ownerID, err := l.BranchOwner(ctx, branchID)
	if err != nil {
		return "", err
	}
	switch claims.Role {
	case "owner":
		if ownerID != "" && ownerID == claims.UserID {
			return umkmID, nil
		}
	case "branch_admin":
		if branchID == claims.BranchID {
			return umkmID, nil
		}
	}
	return "", ErrNotFound
}
