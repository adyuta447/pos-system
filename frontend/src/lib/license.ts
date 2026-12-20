/** "ABCD…MNOP": kunci lengkap terlalu panjang untuk tabel. */
export function shortKey(key: string): string {
  return key.length <= 9 ? key : `${key.slice(0, 4)}…${key.slice(-4)}`;
}

/** Sisa hari kalender (hari ini = 0, negatif bila lewat). Menerima "YYYY-MM-DD" atau RFC3339. */
export function daysLeft(expiresAt: string, today: Date = new Date()): number | null {
  if (!expiresAt) return null;
  const end = new Date(expiresAt.length === 10 ? `${expiresAt}T00:00:00` : expiresAt);
  const day = (d: Date) => Date.UTC(d.getFullYear(), d.getMonth(), d.getDate());
  return Math.round((day(end) - day(today)) / 86_400_000);
}

const STATUS_LABEL: Record<string, string> = { active: "Aktif", unused: "Belum dipakai", expired: "Kedaluwarsa", revoked: "Dicabut" };

export const licenseStatusLabel = (status: string): string => STATUS_LABEL[status] ?? status;
