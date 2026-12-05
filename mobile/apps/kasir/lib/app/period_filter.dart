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

class PeriodFilter extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        HeaderSegmented(
          width: 420,
          labels: [for (final p in _presets) p.$1],
          selected: preset,
          onChanged: (i) => onChanged(presetPeriod(i), i),
        ),
        HeaderButton.pickDate(onPressed: () => _pickDay(context)),
      ],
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
