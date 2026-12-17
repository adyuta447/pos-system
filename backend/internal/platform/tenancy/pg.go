package tenancy

import (
	"context"
	"database/sql"
	"errors"
)

type pgLookup struct{ db *sql.DB }

func NewPGLookup(db *sql.DB) Lookup { return pgLookup{db: db} }

func (p pgLookup) OwnerUMKMIDs(ctx context.Context, ownerID string) ([]string, error) {
	rows, err := p.db.QueryContext(ctx,
		`SELECT id FROM umkms WHERE owner_id = $1 AND is_active AND deleted_at IS NULL ORDER BY created_at`, ownerID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	ids := []string{}
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		ids = append(ids, id)
	}
	return ids, rows.Err()
}

func (p pgLookup) BranchOwner(ctx context.Context, branchID string) (string, string, error) {
	var umkmID, ownerID string
	err := p.db.QueryRowContext(ctx,
		`SELECT b.umkm_id, COALESCE(m.owner_id::text,'') FROM branches b JOIN umkms m ON m.id = b.umkm_id AND m.is_active AND m.deleted_at IS NULL WHERE b.id = $1 AND b.deleted_at IS NULL`,
		branchID).Scan(&umkmID, &ownerID)
	if errors.Is(err, sql.ErrNoRows) {
		return "", "", ErrNotFound
	}
	return umkmID, ownerID, err
}
