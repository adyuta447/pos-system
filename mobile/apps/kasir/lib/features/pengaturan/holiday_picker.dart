import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/holiday_fetch.dart';

/// Tarik tanggal merah dari internet, tampilkan dengan centang, kembalikan yang dipilih pemilik.
/// Tanggal yang sudah libur (hari libur mingguan atau sudah ada di daftar) tidak ditampilkan.
Future<List<DateTime>?> showHolidayPicker(
  BuildContext context,
  StoreSettings draft, {
  Future<List<PublicHoliday>> Function() fetch = fetchPublicHolidays,
}) => showPosDialog<List<DateTime>>(
  context: context,
  builder: (d) => _HolidayPicker(draft: draft, fetch: fetch),
);

class _HolidayPicker extends StatefulWidget {
  const _HolidayPicker({required this.draft, required this.fetch});
  final StoreSettings draft;
  final Future<List<PublicHoliday>> Function() fetch;

  @override
  State<_HolidayPicker> createState() => _HolidayPickerState();
}

class _HolidayPickerState extends State<_HolidayPicker> {
  List<PublicHoliday>? _all;
  String? _error;
  final _off = <DateTime>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final year = DateTime.now().year;
      final all = [
        for (final h in await widget.fetch())
          if (h.date.year >= year &&
              openDaysBetween(
                    h.date,
                    h.date,
                    workDaysPerWeek: widget.draft.workDaysPerWeek,
                    closed: widget.draft.closedDates,
                  ) >
                  0)
            h,
      ];
      if (!mounted) return;
      setState(() {
        _all = all;
        _off.addAll(all.map((h) => h.date));
      });
    } on Object {
      if (mounted) {
        setState(() => _error = 'Tidak bisa terhubung ke internet. Coba lagi.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    return PosFormDialog(
      title: 'Tanggal merah dari internet',
      maxWidth: 520,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            'Sumber: Kalender Google "Hari Libur di Indonesia" (libur nasional dan cuti '
            'bersama). Cocokkan dengan SKB 3 Menteri, lalu hilangkan centang yang toko '
            'Anda tetap buka.',
            style: PosText.bodyMuted,
          ),
          if (_error != null) ...[
            AlertBanner(_error!),
            PosButton.secondary(
              label: 'Coba lagi',
              size: PosButtonSize.sm,
              onPressed: _load,
            ),
          ] else if (all == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (all.isEmpty)
            Text('Tidak ada tanggal baru.', style: PosText.body)
          else
            for (final h in all)
              OptionRow(
                label: h.name,
                caption: formatShortDate(h.date),
                checked: _off.contains(h.date),
                onChanged: (on) =>
                    setState(() => on ? _off.add(h.date) : _off.remove(h.date)),
              ),
        ],
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.pop(context),
        ),
        PosButton.primary(
          label: 'Tambahkan (${_off.length})',
          size: PosButtonSize.md,
          onPressed: _off.isEmpty
              ? null
              : () => Navigator.pop(context, _off.toList()),
        ),
      ],
    );
  }
}
