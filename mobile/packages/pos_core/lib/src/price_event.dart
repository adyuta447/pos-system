// Event harga: harga sementara untuk beberapa menu. Harga normal produk tidak pernah diubah.

import 'dates.dart';
import 'models.dart';

class PriceEventRule {
  const PriceEventRule({
    required this.id,
    required this.name,
    required this.startAt,
    required this.updatedAt,
    required this.prices,
    this.endAt,
  });
  final String id;
  final String name;
  final DateTime startAt;

  /// Eksklusif. Null = sampai dikembalikan.
  final DateTime? endAt;
  final DateTime updatedAt;

  /// productId -> harga event final.
  final Map<String, int> prices;
}

typedef EventPrice = ({int price, String eventName, DateTime? endAt});

bool isActiveAt(PriceEventRule e, DateTime now) =>
    !now.isBefore(e.startAt) && (e.endAt == null || now.isBefore(e.endAt!));

enum PriceEventStatus {
  active('Aktif'),
  scheduled('Terjadwal'),
  ended('Selesai');

  const PriceEventStatus(this.label);
  final String label;
}

PriceEventStatus eventStatusAt(PriceEventRule e, DateTime now) =>
    isActiveAt(e, now)
    ? PriceEventStatus.active
    : now.isBefore(e.startAt)
    ? PriceEventStatus.scheduled
    : PriceEventStatus.ended;

/// productId -> harga event yang aktif pada [now]. Yang terakhir disimpan menang
/// (seri di detik yang sama: id v7 yang lebih baru).
Map<String, EventPrice> eventPricesAt(
  List<PriceEventRule> events,
  DateTime now,
) {
  final active =
      [
        for (final e in events)
          if (isActiveAt(e, now)) e,
      ]..sort((a, b) {
        final c = a.updatedAt.compareTo(b.updatedAt);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
  return {
    for (final e in active)
      for (final MapEntry(:key, :value) in e.prices.entries)
        key: (price: value, eventName: e.name, endAt: e.endAt),
  };
}

/// Produk dengan harga yang berlaku menurut [active]. Aman dipanggil berulang: harga normal
/// diambil dari [ProductView.normalPrice] bila produk sudah pernah diberi harga event.
ProductView withEventPrice(ProductView p, Map<String, EventPrice> active) {
  final normal = p.normalPrice ?? p.price;
  final e = active[p.id];
  return p.copyWith(
    price: e?.price ?? normal,
    normalPrice: e == null ? null : normal,
    eventName: e?.eventName,
    eventEndAt: e?.endAt,
  );
}

enum BatchMode {
  newPrice('Harga baru (Rp)'),
  cutPercent('Potong %'),
  cutAmount('Potong Rp');

  const BatchMode(this.label);
  final String label;
}

/// Diskon untuk seluruh pesanan; hanya [BatchMode.cutPercent] atau [BatchMode.cutAmount].
typedef Discount = ({BatchMode mode, int value});

/// Harga final dari satu aksi massal; [value] bilangan bulat (rupiah atau persen).
/// Half up, minimum 0.
int applyBatch({
  required int normalPrice,
  required BatchMode mode,
  required int value,
}) {
  final result = switch (mode) {
    BatchMode.newPrice => value,
    BatchMode.cutPercent =>
      value >= 100 ? 0 : (normalPrice * (100 - value) + 50) ~/ 100,
    BatchMode.cutAmount => normalPrice - value,
  };
  return result < 0 ? 0 : result;
}

/// Isi pita di kartu produk: "s/d 12 Des 22:00" atau "Harga event".
String eventEndLabel(DateTime? endAt) {
  if (endAt == null) return 'Harga event';
  String two(int n) => n.toString().padLeft(2, '0');
  return 's/d ${endAt.day} ${shortMonthNames[endAt.month - 1]} '
      '${two(endAt.hour)}:${two(endAt.minute)}';
}
