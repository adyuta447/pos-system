package tenancy

import "context"

// FakeLookup is an in-memory Lookup for tests.
// Owned maps ownerID to UMKM IDs; Branches maps branchID to {umkmID, ownerID}.
type FakeLookup struct {
	Owned    map[string][]string
	Branches map[string][2]string
}

func (f FakeLookup) OwnerUMKMIDs(_ context.Context, ownerID string) ([]string, error) {
	return append([]string{}, f.Owned[ownerID]...), nil
}

func (f FakeLookup) BranchOwner(_ context.Context, branchID string) (string, string, error) {
	b, ok := f.Branches[branchID]
	if !ok {
		return "", "", ErrNotFound
	}
	return b[0], b[1], nil
}
