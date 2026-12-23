import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../atoms/pos_button.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';
import 'form_dialog.dart';
import 'pos_dialog.dart';

/// Rentang yang ikut terpilih untuk satu tanggal yang diketuk.
typedef PeriodFor = ({DateTime start, DateTime end}) Function(DateTime picked);

/// Pilih satu tanggal, tapi kalender langsung menandai seluruh periode yang akan dilaporkan
/// ([rangeFor]), jadi pengguna tidak menebak-nebak. [format] menulis tanggal di ringkasan bawah.
/// Mengembalikan tanggal yang diketuk (tanpa jam), atau null bila dibatalkan.
Future<DateTime?> showPosPeriodPicker(
  BuildContext context, {
  required String title,
  required DateTime initial,
  required DateTime lastDate,
  required PeriodFor rangeFor,
  required String Function(DateTime) format,
}) async => (await showPosDialog<_Picked>(
  context: context,
  builder: (_) => _CalendarDialog(
    title: title,
    initialFrom: initial,
    initialTo: initial,
    lastDate: lastDate,
    rangeFor: rangeFor,
    format: format,
  ),
))?.picked;

/// Pilih rentang bebas: ketuk tanggal awal lalu tanggal akhir (kalender menandai rentangnya).
/// Satu ketukan lalu Pilih = satu hari. Mengembalikan null bila dibatalkan.
Future<DateSpan?> showPosRangePicker(
  BuildContext context, {
  required String title,
  required DateSpan initial,
  required DateTime lastDate,
  required String Function(DateTime) format,
}) async {
  final r = await showPosDialog<_Picked>(
    context: context,
    builder: (_) => _CalendarDialog(
      title: title,
      initialFrom: initial.from,
      initialTo: initial.to,
      lastDate: lastDate,
      format: format,
    ),
  );
  return r == null ? null : (from: r.start, to: r.end);
}

typedef _Picked = ({DateTime picked, DateTime start, DateTime end});

// shortcut: inisial hari Indonesia saja, tambahkan bila aplikasi perlu bahasa lain.
const _weekdays = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

class _CalendarDialog extends StatefulWidget {
  const _CalendarDialog({
    required this.title,
    required this.initialFrom,
    required this.initialTo,
    required this.lastDate,
    required this.format,
    this.rangeFor,
  });
  final String title;
  final DateTime initialFrom;
  final DateTime initialTo;
  final DateTime lastDate;
  final PeriodFor? rangeFor;
  final String Function(DateTime) format;

  @override
  State<_CalendarDialog> createState() => _CalendarDialogState();
}

class _CalendarDialogState extends State<_CalendarDialog> {
  // Mode periode tetap: _from = tanggal yang diketuk. Mode bebas: _from..._to = rentang.
  late DateTime _from = dateOnly(widget.initialFrom);
  late DateTime _to = dateOnly(widget.initialTo);
  late DateTime _month = DateTime(
    widget.initialTo.year,
    widget.initialTo.month,
  );
  var _awaitingEnd = false;

  bool get _canNext =>
      DateTime(_month.year, _month.month + 1).isBefore(widget.lastDate);

  ({DateTime start, DateTime end}) get _range =>
      widget.rangeFor?.call(_from) ?? (start: _from, end: _to);

  String get _hint => widget.rangeFor != null
      ? 'Periode laporan'
      : _awaitingEnd
      ? 'Ketuk tanggal akhir, atau Pilih untuk satu hari'
      : 'Ketuk tanggal awal, lalu tanggal akhir';

  void _tap(DateTime d) => setState(() {
    if (widget.rangeFor != null) {
      _from = d;
    } else if (_awaitingEnd && !d.isBefore(_from)) {
      _to = d;
      _awaitingEnd = false;
    } else {
      _from = _to = d;
      _awaitingEnd = true;
    }
  });

  @override
  Widget build(BuildContext context) {
    final range = _range;
    final last = dateOnly(widget.lastDate);
    final lead = DateTime(_month.year, _month.month).weekday - 1;
    final days = endOfMonth(_month).day;
    final rows = (lead + days + 6) ~/ 7;
    return PosFormDialog(
      compact: true,
      title: widget.title,
      maxWidth: 400,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Bulan sebelumnya',
                icon: const Icon(LucideIcons.chevronLeft, size: 18),
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1),
                ),
              ),
              Expanded(
                child: Text(
                  '${monthNames[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: PosText.bodyStrong,
                ),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                icon: const Icon(LucideIcons.chevronRight, size: 18),
                onPressed: _canNext
                    ? () => setState(
                        () => _month = DateTime(_month.year, _month.month + 1),
                      )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final w in _weekdays)
                Expanded(
                  child: Center(child: Text(w, style: PosText.caption)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var r = 0; r < rows; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _cell(r * 7 + c - lead + 1, days, range, last),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PosColors.rowSelected,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_hint, style: PosText.caption),
                const SizedBox(height: 2),
                Text(
                  range.start == range.end
                      ? widget.format(range.start)
                      : '${widget.format(range.start)} – ${widget.format(range.end)}',
                  style: PosText.bodyStrong,
                ),
              ],
            ),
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
          label: 'Pilih',
          size: PosButtonSize.md,
          onPressed: () => Navigator.pop<_Picked>(context, (
            picked: _from,
            start: range.start,
            end: range.end,
          )),
        ),
      ],
    );
  }

  Widget _cell(
    int n,
    int days,
    ({DateTime start, DateTime end}) range,
    DateTime last,
  ) {
    if (n < 1 || n > days) return const SizedBox(height: 40);
    final d = DateTime(_month.year, _month.month, n);
    final picked = d == range.start || d == range.end;
    // Mode tetap: hanya tanggal yang diketuk yang berlingkaran, bukan ujung pita.
    final circled = widget.rangeFor == null ? picked : d == _from;
    final inRange = !d.isBefore(range.start) && !d.isAfter(range.end);
    final enabled = !d.isAfter(last);
    final edge = BorderRadius.horizontal(
      left: Radius.circular(d == range.start || d.weekday == 1 ? 20 : 0),
      right: Radius.circular(d == range.end || d.weekday == 7 ? 20 : 0),
    );
    return Container(
      height: 40,
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        // Pita rentang menyambung antarhari; ujung dan awal pekan dibulatkan.
        color: inRange ? PosColors.rowSelected : null,
        borderRadius: edge,
      ),
      child: InkResponse(
        radius: 20,
        onTap: enabled ? () => _tap(d) : null,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: circled ? context.brand : null,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$n',
              style: PosText.body.copyWith(
                color: circled
                    ? context.onBrand
                    : enabled
                    ? PosColors.ink
                    : PosColors.disabled,
                fontWeight: circled || inRange ? FontWeight.w700 : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
