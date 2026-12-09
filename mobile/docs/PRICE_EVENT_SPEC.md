# Event Harga — shared spec (mobile-dev + tester)

Status: **draft, belum dikerjakan**. Owner: brainstorm (main). Next: mobile-dev implement, tester verify.

Repo: `mobile/` (branch `feat/mobile-dev`). Money = `int` rupiah. Schema now v14 → this adds **v15**.

## What the owner wants

Use case: a competitor drops their price, so the owner needs to match it **fast**.

- Owner creates an **event** (e.g. "Lawan harga sebelah"), picks **several menus at once**, and changes their
  price **in one batch**.
- Every event has a start and an **end date+time** (required). After the end, prices go back to normal on
  their own, so a forgotten event cannot keep selling cheap. The form pre-fills the end with 22:00 tonight
  (22:00 tomorrow if that has passed). The owner can still end it early with **Kembalikan ke harga normal**.
- Every product card with an event price gets a **corner ribbon** (like a discount ribbon) showing the event
  price and when it ends ("s/d 12 Des 22:00").
- The product's normal price is never changed.

## Business rules

1. **Window** = `startAt` (default: now) to `endAt` (exclusive). The form always sets `endAt`; null only exists in events saved by earlier builds and still means until reset.
   No daily-hours or weekday repeats.
2. **Batch price modes** (form only): `Harga baru (Rp)`, `Potong %`, `Potong Rp`. Applying a mode to the
   selected menus computes each **final price** (half up, min 0). Each row can then be edited by hand.
   Only the **final price** is stored, so later changes to the normal price do not move the event price.
3. Event price may be **lower or higher** than normal. Must be `>= 0`. The form warns (does not block)
   when it is below the product's HPP.
4. **Overlap** (rare): if one product is in 2+ active events, the **most recently saved** event wins
   (`updatedAt` latest).
5. **Kembalikan ke harga normal** = set `endAt = now` (the event stays in history as `Selesai`).
   Soft delete is also allowed.
6. Inactive/deleted products are ignored, as now.
7. Clock = device local time (`DateTime.now()`).
8. **Transactions** keep snapshotting `price` from the cart (`transaction_items.price`), plus the new
   `normalPrice` snapshot (null when no event applied).
9. **"Potongan harga RpX" on the receipt is optional**: setting `Tampilkan potongan harga di struk`
   (Pengaturan → Toko, under Nomor struk; default off). When on and the sum of `(normalPrice - price) * qty` over lines with a lower event price is
   > 0, print one line `Potongan harga RpX` under the total (printed receipt and WhatsApp receipt text). Event prices higher than normal are never printed as savings.

## Data — `pos_data/lib/src/tables.dart`, migration `from < 15`

```dart
@DataClassName('PriceEventRow')
class PriceEvents extends Table with SyncColumns {
  TextColumn get name => text()();
  DateTimeColumn get startAt => dateTime()();
  DateTimeColumn get endAt => dateTime().nullable()(); // null = until reset; > startAt
}

@TableIndex(name: 'idx_price_event_items_event_id', columns: {#eventId})
@DataClassName('PriceEventItemRow')
class PriceEventItems extends Table with SyncColumns {
  TextColumn get eventId => text().references(PriceEvents, #id)();
  TextColumn get productId => text().references(Products, #id)();
  IntColumn get price => integer()(); // final event price
}
```

Also in v15:
- `transaction_items.normalPrice` → `integer().nullable()` (snapshot, like `hpp`).
- `store_settings.showSavings` → `boolean().withDefault(const Constant(false))`.

Items are replaced whole on save (same pattern as `ProductCostComponents`). Repository validates rules 1–3 and
throws `ArgumentError` on bad input. Log to `ActivityLog` like other entities.

## Pure-Dart contract — `pos_core/lib/src/price_event.dart`

```dart
class PriceEventRule { // plain data, built from rows
  final String id, name; final DateTime startAt; final DateTime? endAt; final DateTime updatedAt;
  final Map<String, int> prices; // productId -> final price
}

bool isActiveAt(PriceEventRule e, DateTime now); // startAt <= now < endAt (or endAt null)

/// productId -> active event price at [now]; newest updatedAt wins.
Map<String, ({int price, String eventName, DateTime? endAt})> eventPricesAt(
    List<PriceEventRule> events, DateTime now);

int applyBatch({required int normalPrice, required BatchMode mode, required int value}); // half up, min 0
```

## Price in the cashier (no timer)

- No timer or polling. The effective price is computed with `DateTime.now()` whenever products/events are
  read (stream emits on DB change) and **again when an item is added to the cart and at checkout**.
- `ProductView` gains `normalPrice`, `eventName`, `eventEndAt` (nullable); `price` = event price when active.
- The ribbon shows the end time, so the cashier can see when the price ends. If the screen was open past
  `endAt`, the next add-to-cart/checkout already uses the normal price (`CartController.add` and checkout
  re-evaluate; cart lines are re-priced on checkout and the payment total updates).

## UI

- **Produk → Event Harga** list: name, window, number of menus, status chip `Aktif` / `Terjadwal` / `Selesai`,
  button **Kembalikan ke harga normal** on active ones.
- **Form**: name; date+time from/to (both required); menu picker with checkboxes + the
  existing category/subcategory filter + "pilih semua"; batch bar `[mode] [nilai] Terapkan ke terpilih`;
  per-menu row: normal price struck through, editable event price, HPP warning.
- **Kasir**: product tile gets a corner ribbon with the end time ("s/d 12 Des 22:00"); price
  shows event price with the normal price struck through. Cart line shows the same.

## Out of scope (v1)

Daily-hour windows, weekday repeats, buy-X-get-Y, % off whole bill, event sales report, normal price per line on
the receipt, a live timer that switches prices on screen at the exact second.

## Tester checklist

- `isActiveAt`: before start, at start, just before end, at end (exclusive), no end.
- Overlap: two active events on the same product → the newer `updatedAt` wins.
- `applyBatch`: each mode, rounding .5 up, discount larger than price → 0.
- Migration v14 → v15 on a seeded DB keeps all data.
- Fake clock past `endAt` with the cashier open → add-to-cart and checkout use the normal price.
- "Kembalikan ke harga normal" → price back to normal at once; event listed as `Selesai`.
- Edit normal price during event → event price unchanged; after event → new normal price.
- Receipt: `showSavings` off → no savings line; on → `Potongan harga RpX` equals the sum of lowered lines only;
  no event lines → no savings line.
- Ribbon shows the right end time.
- A new event always has an end; the default is 22:00 tonight, or tomorrow after 22:00.

## Open questions for the owner

None.
