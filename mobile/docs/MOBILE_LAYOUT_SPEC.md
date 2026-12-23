# Phone layout — shared spec (mobile-dev + tester)

Status: **draft**. Owner: brainstorm (main). Next: mobile-dev implement, tester verify.

The app today is tablet-first: 88dp `PosSidebar`, `SplitLayout` with a side panel, centered `PosFormDialog`.
This spec adds a **phone layout** for the same app. Tablet stays exactly as it is.

## Rule zero

- One codebase, one set of pages. Each page switches layout by width; no `*_phone_page.dart` copies.
- Logic stays in controllers/providers. Only templates/organisms in `pos_ui` change.
- Phone = width `< 600`. Add `PosBreakpoints.phone = 600` and `isPhone(context)`.
  Existing `narrow` (840) and `tablet` (1200) keep their meaning.
- Phone is portrait only (lock orientation when `isPhone` at startup). Tablet keeps both orientations.
- Tap targets ≥ 48dp. Bottom actions sit above the system gesture bar (`SafeArea`).

## Navigation

- Phone: replace `PosSidebar` with a bottom `NavigationBar` of **5**: `Kasir`, `Riwayat`, `Produk`,
  `Laporan`, `Lainnya`.
- `Lainnya` opens a full page list: `Biaya`, `Bahan`, `BEP`, `WhatsApp`, `Pengaturan`, then the profile
  (avatar from the sidebar footer), then at the bottom in grey: `Didukung oleh Bayarin · v<version>`.
- Same page indexes as `HomeShell` today, so page state is kept the same way.
- The bottom bar hides on the Kasir cart sheet and the payment page.

## Templates

| Template | Tablet (today) | Phone |
|---|---|---|
| `SplitLayout` (`right` = side panel, e.g. cart) | side by side | `left` full width; `right` opened as a bottom sheet / page by the page itself |
| `ListDetailLayout` | list + detail panel | list full width; tap row pushes detail as a full page with back button |
| `PosFormDialog` | centered dialog | full-screen page: app bar with X + title, action button fixed at the bottom. Keep "Buang perubahan?" |
| `SettingsLayout` tabs | tabs on top | same tabs, horizontally scrollable |
| `DataTableCard` | table | list of cards: main value right, 2–3 key fields below. Columns marked as secondary are hidden |
| `PageHeader` actions | buttons with labels | primary action stays (icon + short label); the rest move to a `⋮` menu |
| Filter bars (category/subcategory/period) | row | single horizontal scroll row, no wrapping |

## Kasir (most important)

- Product grid full width, 2 columns (`ProductGrid` already drops to 1 column below 316dp; keep 2 down to
  360dp phones by lowering that to ~300).
- Search + category chips stick at the top while the grid scrolls.
- Tap tile = add 1, same as tablet. Event-price ribbon (see `PRICE_EVENT_SPEC.md`) must fit a 2-column tile.
- **Cart bar**: fixed at the bottom when the cart has items: `3 item · Rp45.000   [Lihat keranjang]`.
  Hidden when empty.
- Cart bar opens the cart as a full-height sheet (`ConnectedCartPanel` reused as-is): items, qty, order type,
  delivery fields, `Bayar RpX` fixed at the bottom.
- `Bayar` opens the payment page full screen. Number keypad (`AmountKey`) fills the width.
- After success: receipt preview full screen, then back to the empty Kasir.

## Other pages

- **Riwayat / Biaya / Produk / Bahan**: list full width, detail as a pushed page; add/edit as full-screen form.
- **Laporan / BEP**: stat cards 2 per row, charts full width with horizontal scroll if too narrow,
  BEP detail tabs scrollable.
- **WhatsApp**: list + compose as pushed page.
- **Pengaturan**: same tabs; save button in the app bar.

## Out of scope

Phone landscape, a different feature set on phone, gestures (swipe to delete), bottom bar customisation.

## Tester checklist

- Sizes: 360×780 (small Android), 393×852, 412×915, plus 800×1280 and 1280×800 to prove tablet unchanged.
- Every nav destination reachable on phone; back button returns to the list, then to the previous tab.
- Kasir full flow on 360dp: search, add, open cart, change qty, delivery fields, pay cash and QRIS, receipt.
- No overflow stripes on any page at 360dp; text scale 1.3 does not cut the `Bayar` button.
- Form with changes + back gesture → "Buang perubahan?" appears.
- Keyboard open in a form does not hide the focused field or the save button.

## Open questions for the owner

1. Bottom bar 5 items OK, or should `Biaya` replace `Laporan` (which do cashiers open more)?
2. Should phone allow landscape at all (e.g. phone on a stand at the counter)?
