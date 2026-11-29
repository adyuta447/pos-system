ALTER TABLE umkms ADD COLUMN owner_id UUID REFERENCES web_users(id);

CREATE INDEX idx_umkms_owner_id ON umkms(owner_id) WHERE deleted_at IS NULL;

UPDATE umkms u SET owner_id = w.id FROM web_users w WHERE w.role = 'owner' AND w.umkm_id = u.id AND w.deleted_at IS NULL;

DROP INDEX IF EXISTS idx_web_users_umkm_id;

ALTER TABLE web_users DROP COLUMN umkm_id;
