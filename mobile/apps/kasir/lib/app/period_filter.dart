import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import 'format.dart';

const _presets = [
  ('Hari ini', 0, 1),
  ('Kemarin', 1, 1),
  ('3 hari', 0, 3),
  ('7 hari', 0, 7),
  ('30 hari', 0, 30),
];

String periodLabel(DateSpan p) {
  if (p.from != p.to) {
    return '${formatShortDate(p.from)} sampai ${formatShortDate(p.to)}';
  }
  return p.from == dateOnly(DateTime.now())
      ? 'Hari ini, ${formatShortDate(p.from)}'
      : formatDate(p.from);
}

DateSpan presetPeriod(int i) {
  final (_, back, days) = _presets[i];
  final to = dateOnly(DateTime.now()).subtract(Duration(days: back));
  return (from: to.subtract(Duration(days: days - 1)), to: to);
}

class PeriodFilter extends StatelessWidget implements HeaderField {
  final DateSpan period;
  final int preset;

  final void Function(DateSpan period, int preset) onChanged;
  const PeriodFilter({
    super.key,
    required this.period,
    required this.preset,
    required this.onChanged,
  });

  @override
  bool get fillsWidth => true;

  @override
  Widget build(BuildContext context) {
    final presets = HeaderSegmented(
      width: 420,
      labels: [for (final p in _presets) p.$1],
      selected: preset,
      onChanged: (i) => onChanged(presetPeriod(i), i),
    );
    final pick = HeaderButton.pickDate(onPressed: () => _pickDay(context));
    // HP: tombol ganti tanggal menempel di kanan, hanya pilihan hari yang bisa digeser.
    if (PosBreakpoints.isPhone(context)) {
      return Row(
        spacing: 12,
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: presets,
            ),
          ),
          pick,
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [presets, pick],
    );
  }

  Future<void> _pickDay(BuildContext context) async {
    final picked = await pickPeriod(context, period);
    if (picked != null) onChanged(picked, -1);
  }
}

/// Dialog rentang bebas yang sama untuk Riwayat, Biaya, dan Laporan.
Future<DateSpan?> pickPeriod(BuildContext context, DateSpan current) =>
    showPosRangePicker(
      context,
      title: 'Pilih tanggal',
      initial: current,
      lastDate: dateOnly(DateTime.now()),
      format: formatShortDate,
    );
