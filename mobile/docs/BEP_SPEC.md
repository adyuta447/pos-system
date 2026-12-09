# BEP & HPP — shared spec (mobile-dev + tester)

Repo: `mobile/` in pos-system (Dart pub workspace, branch `feat/mobile-dev`).
Packages: `pos_core` (pure Dart logic), `pos_data` (drift DB + repositories), `pos_ui`, `apps/kasir` (Flutter app).
All money is `int` rupiah (see `pos_core/lib/src/money.dart`). Percentages are basis points (bp): 44,72% = 4472 (same as `taxRateBp`).

## Business rules (agreed with the owner)

- **Biaya Variabel (VC)** = anything that can be computed per portion: bahan baku, kemasan, minyak, gas
  (yield-based), electricity of a specific appliance (rice cooker, blender).
- **Biaya Tetap (FC) = overhead**: everything not computable per portion: sewa, gaji tetap, internet, air,
  penyusutan, and the rest of the PLN bill (fridge, lights).
- Owner never types a percentage. They enter only things they can see/count: purchase price, portions per
  unit, appliance watt (sticker), minutes per cook, portions per cook. Percentages are derived.
- HPP of a product = sum of its variable cost components per portion (variable costing).
- Products without any HPP set are flagged "HPP belum diatur" — never treated as 0 cost / 100% margin.
- Raw-material purchases recorded in Pengeluaran are **cash out**, not profit cost. Profit view uses HPP of
  what was sold. The report shows both views (Arus Kas vs Laba) so nothing is counted twice.

## Pure-Dart contract — `pos_core/lib/src/bep.dart` (exported from `pos_core.dart`)

Rounding: "half up" = nearest rupiah/bp, .5 rounds up (inputs are non-negative unless noted).
Invalid inputs (divisor <= 0, negative counts) throw `ArgumentError` unless a nullable return is specified.

```dart
enum CostType { variable, fixed } // Biaya Variabel / Biaya Tetap

/// Gas/minyak: price per portion = purchasePrice * weight / portionsPerUnit, half up.
/// portionsPerUnit <= 0 or weight < 1 -> ArgumentError.
int yieldCostPerPortion({required int purchasePrice, required int portionsPerUnit, int weight = 1});

/// Helper for "berapa kali masak × berapa porsi per masak".
int portionsPerUnit({required int usesPerUnit, required int portionsPerUse}); // product; <=0 -> ArgumentError

/// Appliance electricity. Tariff in sen (1/100 rupiah): Rp1.444,70/kWh = 144470.
/// wattMinutes = watt*cookMinutes + warmWatt*warmMinutes
/// per cook (rupiah, half up)   = wattMinutes * tariffSenPerKwh / (60 * 1000 * 100)
/// per portion (rupiah, half up) = wattMinutes * tariffSenPerKwh / (60 * 1000 * 100 * portionsPerCook)
/// Round ONCE from the exact fraction (do not round per-cook first). portionsPerCook <= 0 -> ArgumentError.
int applianceCostPerCook({required int watt, required int cookMinutes, int warmWatt = 0, int warmMinutes = 0, required int tariffSenPerKwh});
int applianceCostPerPortion({required int watt, required int cookMinutes, int warmWatt = 0, int warmMinutes = 0, required int tariffSenPerKwh, required int portionsPerCook});

/// Remaining PLN bill that is Biaya Tetap. Clamped at 0.
int fixedElectricity({required int monthlyBill, required int variableElectricityUsed});

/// Per-product unit BEP: ceil(fixedCost / (price - variableCostPerUnit)). null if price <= VC.
int? bepUnits({required int fixedCost, required int price, required int variableCostPerUnit});

/// ceil(value / daysOpen). daysOpen <= 0 -> ArgumentError.
int perDay(int monthlyValue, int daysOpen);

class BepResult {
  final int contributionMargin;   // sales - variableCost (may be negative)
  final int? contributionRatioBp; // CM/sales half up; null if sales == 0
  final int? bepRupiah;           // FC * sales / CM half up; null if CM <= 0
  final int profit;               // CM - FC (may be negative)
  final int? marginOfSafetyBp;    // (CM - FC) / CM half up (== (sales - BEP)/sales exactly); null if CM <= 0; may be negative
}

/// Multi-product (sales mix) BEP over a period:
/// BEP (Rp) = FC / (1 - ΣVC/ΣPenjualan). Use exact integer fractions, round once.
BepResult calculateBep({required int fixedCost, required int sales, required int variableCost});

/// Estimate-vs-actual for a yield item over a period.
/// actual cost per portion = totalPurchased / weightedPortionsSold, half up; null if portions == 0.
int? actualCostPerPortion({required int totalPurchased, required int weightedPortionsSold});
/// suggested portions per unit = weightedPortionsSold / unitsPurchased, half up; null if units == 0.
int? suggestedPortionsPerUnit({required int unitsPurchased, required int weightedPortionsSold});
```

Negative-number half-up: for possibly negative results (marginOfSafetyBp), round half away from zero.

## Golden example — Nasi Ayam Goreng (tests MUST use these exact numbers)

Harga jual P = 20.000. Components per porsi:
| Komponen | Input | Rp |
|---|---|---|
| Ayam | direct | 7.000 |
| Nasi | 120 g × Rp14.000/kg | 1.680 |
| Bumbu | direct | 800 |
| Kemasan | box + sendok | 1.200 |
| Minyak | yieldCostPerPortion(36000, 150) | 240 |
| Gas | yieldCostPerPortion(22000, 200) ; portionsPerUnit(5, 40) = 200 | 110 |
| Listrik rice cooker | watt 400, cook 30 min, warm 40 W × 240 min, tariff 144470, 20 porsi | 26 (per cook 520) |
| **HPP (VC)** | | **11.056** |

- MK/unit = 8.944; rasio = 4472 bp
- FC/bulan = 2.500.000 + 4.000.000 + 350.000 + 250.000 + 300.000 = 7.400.000
- bepUnits(7400000, 20000, 11056) = 828 ; perDay(828, 26) = 32
- Q = 1.200 → sales 24.000.000, VC 13.267.200
- calculateBep(7400000, 24000000, 13267200): CM 10.732.800, ratio 4472, bepRupiah 16.547.406, profit 3.332.800, MoS 3105
- actualCostPerPortion(220000, 1800) = 122 ; suggestedPortionsPerUnit(10, 1800) = 180
- fixedElectricity(500000, 150000) = 350000 ; fixedElectricity(100000, 150000) = 0

## Data layer (pos_data) — schema v4 -> v5 (mobile-dev owns design; keep these semantics)

- `consumables`: name, kind (`yield` | `appliance`), unit label, lastPrice, portionsPerUnit (yield);
  watt, cookMinutes, warmWatt, warmMinutes, portionsPerCook (appliance).
- product cost: direct components (name, cost per portion) + linked consumables with weight (default 1).
- `products.hpp` derived/cached nullable int; null = "belum diatur".
- `transaction_items.hpp` nullable snapshot taken at checkout (like `price`). Editing product HPP later must NOT
  change past items.
- `expenses.costType` ('variable' | 'fixed'), defaulted per category; optional `consumableId` — recording a
  purchase linked to a consumable updates its lastPrice.
- `store_settings`: plnTariffSen (default 144470), workDaysPerWeek (5, 6 or 7; default 6), closedDates (extra days off,
  one `yyyy-MM-dd` per line). `daysOpenPerMonth` (v5-v15) is no longer read; v16 maps it to the nearest
  workDaysPerWeek (>= 27 -> 7, <= 22 -> 5, else 6).

### Open days (v16)

`daysOpen` of a report = `openDaysBetween(start, end, workDaysPerWeek, closedDates)`: the days of the report period
that are not a weekly day off (6 days: Sunday; 5 days: Saturday and Sunday) and not in `closedDates`. A month report
therefore changes with the calendar (Dec 2026 with 6 days = 27), and a 7-day report divides by its own open days.
Public holidays that move every year (Lebaran, Nyepi, ...) are entered by the owner; "Tanggal merah tetap" adds the
fixed ones (1 Jan, 1 May, 1 Jun, 17 Aug, 25 Dec) of the current year. Actual trading days are not used as a divisor
(early in the month it would blow the target up).

"Ambil dari internet" (Pengaturan BEP) reads the public Google calendar "Hari Libur di Indonesia" (iCal, no key) and
lists national holidays and cuti bersama (entries whose description is "Hari libur nasional"; "Perayaan" entries are
skipped) of this and next year, minus dates that are already off. The owner unticks what the shop stays open for, then
adds them to `closedDates`. Google's dates can differ by a day from the official SKB, so nothing is added unseen. Needs
internet (INTERNET permission in the release manifest); not available on the web build (CORS).

`remainingDailyTarget(bepRupiah, salesSoFar, remainingOpenDays)` = ceil((BEP - sales so far) / open days left, today
included): 0 once BEP is reached, null without BEP or without days left. Shown as "Sisa target per hari" while the
report period contains today.
- Migration must preserve existing rows; existing products get hpp = null; existing expenses get a costType
  from the category default.

## Report + Excel (apps/kasir)

- Kasir: small card "Hari ini: X% menuju BEP harian" + Laporan BEP page with period picker (bulan).
- Export `.xlsx` (Indonesian labels) with sheets: **Ringkasan**, **Per Produk**, **Pengeluaran**,
  **BEP Harian**, **Biaya Variabel** (estimasi vs aktual per consumable), **Cara Hitung**.
- Cells that are derived must be real Excel formulas (MK, rasio, BEP unit `=ROUNDUP(..,0)`, BEP rupiah,
  margin keamanan) so the owner can edit inputs; inputs are plain values.
- Products with no HPP are listed with "HPP belum diatur" and excluded from BEP totals with a visible warning.

## Delivery: ongkir driver ojek online (added 2026-11-28)

Rule from the owner (revised): the customer pays food + ongkir. The delivery provider holds ongkir from the UMKM
as a temporary deposit ("pegangan"/talangan) and **returns it after the order completes**. Net cost to the UMKM = 0.
The feature only **records** how much ongkir each delivery order had, for clarity.

- Ongkir is **not** sales, **not** Biaya Variabel, **not** Biaya Tetap. It never enters HPP, margin or BEP.
- The food total, the tax base (PPN/PB1) and the shop's revenue do not include ongkir.
- The kasir enters the amount freely (no fixed tariff), with "Rp" thousands formatting like other price inputs.
  Show the last 5 distinct amounts as quick chips.
- The input appears only when `orderType == 'Delivery'`. Courier chips: Gojek, Grab, Maxim, Kurir sendiri, Lainnya.
- Ongkir can be empty at checkout, because the driver quote often comes later. Empty = "Ongkir belum diisi".
  The kasir can fill in or edit ongkir later from Riwayat while the transaction is not voided.
- A voided transaction drops its ongkir from every report.
- Receipt: ongkir is not part of the shop total and is not shown on the receipt (D1: no).

### Data

- `transactions`: `deliveryFee` int nullable (null = belum diisi), `deliveryCourier` text nullable.
  Both columns are already in schema v5 (added in Step 2); `deliveryFeeSource` also exists in v5 as an unused
  legacy column and is ignored by Step 5 (no v6 migration needed).
- No talangan return-tracking column (`D2: no`).
- Store ongkir **only** on the transaction. Never create an `expenses` row for it.
- No change to `pos_core/lib/src/bep.dart`.

### Report

- BEP, HPP, margin and Laba ignore ongkir completely.
- Laporan BEP and Excel show an info block **Ongkir Delivery**: jumlah order delivery, total ongkir, rata-rata ongkir
  per order, total per kurir, and count of "Ongkir belum diisi".
- Excel adds a 7th sheet **Delivery**: no. struk, tanggal, kurir, total makanan, ongkir. Sheet header note:
  "Ongkir adalah dana talangan yang dikembalikan, tidak dihitung sebagai biaya."

### Golden example — delivery

- 3 orders: Gojek 12.000, Grab 9.000, Gojek empty → total ongkir 21.000, rata-rata 10.500 (from the 2 filled
  orders), Gojek 12.000, Grab 9.000, "belum diisi" 1.
- BEP numbers of the Nasi Ayam Goreng example do not change when delivery orders carry ongkir.

### Out of scope (later)

- Platform apps (GoFood/GrabFood/ShopeeFood) with commission % and separate online prices.

## Status (2026-11-28)

- [x] Step 1 — `pos_core/lib/src/bep.dart` + export; `pos_core/test/bep_test.dart` (49 tests, passing). Written by a
      stopped background agent. Reviewed by mobile-dev 2026-11-28: matches the contract and all golden numbers.
      Extras beyond the contract: `CostType.label`/`fromDb`; `perDay` also rejects a negative value.
- [x] Step 2 — pos_data schema v5 + repositories (mobile-dev, 2026-11-28). New tables `consumables`,
      `product_cost_components`, `product_consumables`; `LocalBepRepository`; pure report builder
      `pos_core/lib/src/bep_report.dart`. Schema snapshots in `pos_data/drift_schemas/` (v4 dumped from HEAD).
      Step 5's `transactions.deliveryFee/deliveryCourier/deliveryFeeSource` columns are already in v5 (columns only).
- [x] Step 3 — kasir UI: HPP form, consumables, Pengeluaran costType, Pengaturan, BEP card, Laporan BEP (mobile-dev, 2026-11-28)
- [x] Step 4 — Excel export (mobile-dev, 2026-11-28). `kasir/lib/app/xlsx.dart` + `features/laporan/bep_export.dart`.
      Formulas checked against a LibreOffice full recalculation: 130 formula cells equal the app's values.
- Dev smoke tests (not `bep_*`; tester may absorb or replace them): `pos_data/test/schema_v5_smoke_test.dart`
  (golden HPP via DB, snapshot, lastPrice, real v4 -> v5 migration), `kasir/test/excel_export_test.dart`,
  `kasir/test/hpp_screens_test.dart`.
- [ ] Data-layer tests + manual QA plan `docs/BEP_TEST_PLAN.md` (tester)
- [ ] Step 5 — Delivery ongkir (record only, revised 2026-11-28): transaction columns, kasir + Riwayat input,
      info block and Excel sheet (mobile-dev); tests + QA cases (tester). No `minDeliveryPortions`.
      mobile-dev 2026-11-29: built as record-only. Kasir input (amount, last-5 amount chips, courier chips),
      fill in or edit later from Riwayat, "Ongkir Delivery" info panel in Laporan BEP, Excel sheet 7 **Delivery**
      (summary as formulas). BEP, HPP, laba and cash out ignore ongkir. Golden delivery checked in
      `schema_v5_smoke_test.dart` and `excel_export_test.dart`. QRIS link request postponed (owner).

## Session roles

- **Brainstorm session**: ideas, rules, spec changes. Only that session edits the rules/contract sections above.
- **mobile-dev session**: owns `lib/`, pubspecs, generated code. Never edits `bep_*` tests.
- **tester session**: owns `test/**/bep_*` files and `docs/BEP_TEST_PLAN.md`. Never edits `lib/`.
- Spec contradiction found by dev or tester: note it under "Open questions" below, do not silently change the contract.
- Nobody commits without the user asking.

## Biaya yang sudah termasuk sewa (schema v15)

Some stalls pay rent that already includes electricity, gas and the stall, within a quota.

- `consumables.includedInRent` (bool, default false) and `consumables.monthlyQuota` (int, nullable):
  purchase units for gas/oil-type items (e.g. cylinders), kWh for appliances. Not offered for raw materials.
- Included item: `ConsumableView.costPerPortion` = 0, so rent is the only cost. Cached `products.hpp` is
  recomputed on save. A product whose only cost is included has HPP 0, not "HPP belum diatur".
- No HPP cost means no variable electricity: a PLN bill, if any, is entirely Biaya Tetap.
- A purchase linked to an included item (over quota) is allowed; the form warns and the repository stores it
  as Biaya Tetap, because no HPP covers it.
- BEP report warns when weighted portions sold in the period exceed what the quota covers:
  gas/oil `quota * portionsPerUnit`; appliance `quota * 60000 * portionsPerCook ~/ (watt*cookMinutes +
  warmWatt*warmMinutes)`. No quota or incomplete data = no warning. The quota is per item, and the period is
  taken as one month.
- Limit: changing the flag mid-period does not rewrite HPP snapshots or old expense types, while variable
  electricity uses the current setting, so that one period can be off.

## Open questions

Raised by tester, 2026-11-28. Owner of the answer in brackets.

1. **[mobile-dev, urgent]** v4→v5 migration test needs a v4 schema snapshot. `pos_data` has no
   `drift_schemas/` yet. Please run `dart run drift_dev make-migrations` (or `schema dump`) for v4
   **before** changing `tables.dart`; otherwise the test has to rebuild v4 by hand with raw SQL.
   → mobile-dev: done. `pos_data/drift_schemas/drift_schema_v4.json` is dumped from the committed (HEAD) v4
   source, plus `drift_schema_v5.json`. `schema_v5_smoke_test.dart` also shows a raw-SQL downgrade approach.
2. **[brainstorm]** costType default per category is not defined. Presets are Bahan baku, Logistik,
   Operasional, Kemasan, Lainnya. Assumed: Bahan baku/Kemasan = variable, the rest = fixed. What about
   Logistik, and custom (free-text) categories? (`CostType.fromDb` treats unknown values as fixed.)
3. **[brainstorm]** Negative rounding: the spec says "half away from zero" only for `marginOfSafetyBp`, but
   `contributionRatioBp` can be negative too (CM < 0). Example: sales 20.000, VC 20.001 → −0,5 bp. The
   implementation gives −1 (away from zero); a strict "half up" gives 0. Confirm away-from-zero for all signed results.
4. **[brainstorm]** Negative money inputs (`fixedCost`, `sales`, `variableCost`, `purchasePrice`,
   `tariffSenPerKwh`): the implementation throws `ArgumentError`, but the spec only says "inputs are non-negative".
   `fixedElectricity` does not validate negatives at all. Not tested until confirmed.
5. **[brainstorm]** Where does FC for a period come from: the sum of `expenses` with costType fixed in that
   month, or a configured monthly figure? If expenses, does a fixed expense paid once a year (e.g. annual rent) get
   spread across months?
6. **[brainstorm]** "Excluded from BEP totals" for products without HPP: are their **sales** excluded too?
   Excluding only VC would inflate the ratio. Tester assumes both sales and VC are excluded.
7. **[brainstorm]** "Hari ini: X% menuju BEP harian": is X today's revenue / (bepRupiah / daysOpen), or
   units / perDay(bepUnits)? With several products only the rupiah version works. Is X capped at 100%?
8. **[brainstorm/mobile-dev]** `products.hpp` is cached. Is it recomputed automatically when a consumable's
   lastPrice changes (via a linked expense) or when plnTariffSen changes? Test plan EX-04 assumes yes.
   → mobile-dev: yes. Recomputed on save of the product cost, a consumable (edit or delete), a linked purchase
   that becomes the latest one, and a plnTariffSen change. Past `transaction_items.hpp` never change.
9. **[brainstorm]** Removing every cost component from a product: does it go back to hpp = null
   ("belum diatur") or to hpp = 0? Test plan HP-04 assumes null.

**How mobile-dev built the items still waiting on brainstorm** (so tests can target it; change on request):
#2 Bahan baku and Kemasan = variable; everything else (Logistik, custom categories) = fixed. #3 away from zero.
#4 negative money inputs throw `ArgumentError` (as in `bep.dart`). #5 FC = sum of the month's fixed expenses, no
spreading. #6 products without an HPP snapshot are excluded from both sales and VC. #7 X = today's sales ÷
⌈bepRupiah / daysOpen⌉, rounded to a whole %, not capped. #9 null.

Raised by mobile-dev, 2026-11-28.

10. **[brainstorm]** How the PLN bill is identified. The spec subtracts variable electricity from "the PLN bill"
    but doesn't say how that expense is recognised. Built: `expenses.isPlnBill` (checkbox "Tagihan listrik PLN"
    on fixed expenses). The migration sets it to false, so PLN bills recorded before v5 must be ticked by hand.
    OK, or should the migration guess from the item name ("listrik"/"PLN")?
11. **[brainstorm]** Units per purchase. lastPrice is per unit and `suggestedPortionsPerUnit` needs
    `unitsPurchased`, but an expense has no unit count. Built: `expenses.qty` (default 1, used only with
    `consumableId`). lastPrice = amount ÷ qty (half up), from the latest linked purchase by business date, so
    editing an old purchase doesn't overwrite a newer price.
12. **[brainstorm]** Weight on appliances. Links have a weight, but `applianceCostPerPortion` has none. Built:
    weight multiplies `watt` and `warmWatt` before the call (exact, still rounded once). Does weight apply to
    appliances at all?
13. **[brainstorm]** Daily BEP early in the month. `bepRupiah` needs this month's sales mix, so before the first
    HPP sale the card shows "BEP harian belum bisa dihitung". FC counts only expenses recorded so far, so rent
    recorded late makes early-month targets too low. Fall back to last month's ratio and/or FC?
14. **[brainstorm]** What the daily card compares. The card and the BEP Harian sheet compare *all* of today's sales
    (including products without HPP) with a target computed from HPP products only. Compare HPP sales only?
15. **[brainstorm]** Tax-inclusive prices. Sales = Σ `lineTotal` (price × qty). With inclusive tax the price
    contains tax, so sales and CM are overstated by the tax. Should BEP use sales net of inclusive tax?
16. **[brainstorm]** Links are not snapshotted. Weighted portions per consumable (estimate vs actual) and the
    variable electricity subtracted from the PLN bill use the *current* links, appliance settings and tariff, so
    editing a link changes those numbers for past months. Snapshot them too?
17. **[brainstorm]** Excel "Per Produk" totals are values. Penjualan and Biaya variabel come from the snapshots
    (price and HPP can change mid-month), not `=Harga×Terjual`. Editing Harga/HPP in Excel updates MK, rasio, and
    BEP unit per product, but not the totals or the sales-mix BEP. OK?

Raised by brainstorm, 2026-11-28 (delivery ongkir).

D1. **[owner]** Should the receipt show ongkir as an info line ("Ongkir driver: RpX, dibayar ke driver")? Default: no.
    → owner: no. Receipt does not show ongkir.
D2. **[owner]** Track whether each talangan has come back ("Sudah kembali" toggle + "Talangan belum kembali: RpX")?
    Default: no, assume every completed order is returned.
    → owner: no. No return-tracking column or toggle.

**Owner decision 2026-11-29 (recorded by mobile-dev):** the Produk flow stays fast (finished menu and price
only). Every BEP input lives in the BEP section (admin): shared raw materials, gas/minyak/listrik alat, and a
recipe per product, set by tapping a product row in Laporan BEP. Built: new consumable kind `ingredient`
("Bahan baku"). It reuses existing columns: `unitLabel` = measuring unit (g/ml/pcs), `portionsPerUnit` = pack
content, link `weight` = amount per portion × 1000 (`ingredientAmountScale`, so 0,5 pcs = 500).
Cost = `yieldCostPerPortion(price, packContent × 1000, weight: amount × 1000)`, still rounded once, so
120 g × Rp14.000/1.000 g = 1.680 (golden). Schema v6 (2026-11-29): no table change, the migration multiplies
existing ingredient link weights by 1000; snapshot `pos_data/drift_schemas/drift_schema_v6.json`. Changing one raw material's price updates the HPP of every
product that uses it. No schema change.
