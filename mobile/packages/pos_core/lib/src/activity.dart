/// Data yang dicatat di pusat notifikasi.
enum ActivityEntity {
  product('Produk'),
  category('Kategori'),
  subcategory('Subkategori'),
  consumable('Bahan'),
  priceEvent('Event harga'),
  expense('Pengeluaran'),
  sale('Transaksi'),
  settings('Pengaturan');

  const ActivityEntity(this.label);
  final String label;
}

enum ActivityAction {
  created('ditambah'),
  updated('diubah'),
  deleted('dihapus');

  const ActivityAction(this.label);
  final String label;
}

/// Satu catatan tambah/ubah/hapus. [title] = nama data saat itu (tetap terbaca setelah dihapus).
class ActivityView {
  const ActivityView({
    required this.id,
    required this.entity,
    required this.entityId,
    required this.action,
    required this.title,
    required this.at,
    required this.seen,
  });
  final String id;
  final ActivityEntity entity;
  final String entityId;
  final ActivityAction action;
  final String title;
  final DateTime at;
  final bool seen;
}
