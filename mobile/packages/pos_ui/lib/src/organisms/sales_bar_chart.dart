import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

/// Grafik batang dengan sumbu nilai, garis bantu, dan alas. Tap atau tahan batang untuk nilai
/// lengkap; bila batangnya sedikit, nilainya juga tertulis di atas batang.
class SalesBarChart extends StatelessWidget {
  final List<({String label, int value})> bars;
  final String Function(int value) format;

  /// Tinggi minimal; di dalam induk yang tingginya pasti, grafik mengisi seluruh tingginya.
  final double height;

  /// Arti batang biasa di legenda.
  final String seriesLabel;
  const SalesBarChart({
    super.key,
    required this.bars,
    required this.format,
    this.height = 220,
    this.seriesLabel = 'Penjualan',
  });

  static const _ticks = 4;
  static const _axisWidth = 48.0;
  static const _maxBarWidth = 56.0;

  /// Batas atas sumbu dibulatkan ke 1, 2, 2,5, 5 × 10^n supaya garis bantunya angka bulat.
  static int niceMax(int max) {
    if (max <= 0) return 1;
    var unit = 1;
    while (unit * 10 <= max) {
      unit *= 10;
    }
    for (final m in const [1, 2, 2.5, 5, 10]) {
      if (unit * m >= max) return (unit * m).ceil();
    }
    return unit * 10;
  }

  /// 1500000 → "1,5jt", 25000 → "25rb".
  static String compact(int v) {
    String n(double x) => x
        .toStringAsFixed(1)
        .replaceAll(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
    if (v >= 1000000) return '${n(v / 1000000)}jt';
    if (v >= 1000) return '${n(v / 1000)}rb';
    return '$v';
  }

  @override
  Widget build(BuildContext context) {
    final max = bars.fold(0, (m, b) => b.value > m ? b.value : m);
    final top = niceMax(max);
    final showValues = bars.length <= 12;
    // Label sumbu maksimal ~12 supaya tidak berdempet di 30 hari.
    final step = (bars.length / 12).ceil().clamp(1, bars.length);
    // Posisi pada tinggi area grafik dipakai lewat Alignment/faktor tinggi (bukan piksel), jadi
    // grafik mengisi tinggi kartu yang ditentukan induknya dan [height] hanya batas bawah.
    double y(int t) => 1 - 2 * t / _ticks;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var t = 0; t <= _ticks; t++) ...[
                    Positioned.fill(
                      left: _axisWidth,
                      child: Align(
                        alignment: Alignment(0, y(t)),
                        child: Divider(
                          height: 1,
                          thickness: t == 0 ? 1.5 : 1,
                          color: t == 0 ? PosColors.disabled : PosColors.line,
                        ),
                      ),
                    ),
                    // Label sejajar dengan garisnya: tengah label tepat di garis.
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment(-1, y(t)),
                        child: FractionalTranslation(
                          translation: Offset(0, y(t) / 2),
                          child: SizedBox(
                            width: _axisWidth - 8,
                            height: 14,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                compact(top * t ~/ _ticks),
                                style: PosText.caption.copyWith(fontSize: 11),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  Positioned.fill(
                    left: _axisWidth,
                    child: Row(
                      children: [
                        for (final b in bars)
                          Expanded(
                            child: Tooltip(
                              message: '${b.label}: ${format(b.value)}',
                              triggerMode: TooltipTriggerMode.tap,
                              child: _Bar(
                                heightFactor: b.value <= 0
                                    ? 0
                                    : (b.value / top).clamp(0.01, 1.0),
                                highlight: b.value == max && max > 0,
                                label: showValues && b.value > 0
                                    ? compact(b.value)
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: _axisWidth),
            child: Row(
              children: [
                for (final (i, b) in bars.indexed)
                  Expanded(
                    child: SizedBox(
                      height: 16,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          i % step == 0 ? b.label : '',
                          style: PosText.caption.copyWith(fontSize: 11),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 16,
            children: [
              _LegendItem(color: barColor(false), label: seriesLabel),
              _LegendItem(color: barColor(true), label: 'Tertinggi'),
            ],
          ),
        ],
      ),
    );
  }

  /// Warna batang; dipakai juga oleh legenda supaya selalu sama.
  static Color barColor(bool highlight) =>
      highlight ? PosColors.muted : PosColors.disabled;
}

/// Penanda warna batang beserta artinya.
class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      Text(label, style: PosText.caption),
    ],
  );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.heightFactor, required this.highlight, this.label});
  final double heightFactor;
  final bool highlight;
  final String? label;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: FractionallySizedBox(
      heightFactor: heightFactor,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: SalesBarChart._maxBarWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  // Terang supaya tidak berat; batang tertinggi lebih tegas.
                  color: SalesBarChart.barColor(highlight),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ),
              if (label case final l?)
                Positioned(
                  top: -17,
                  left: -4,
                  right: -4,
                  height: 14,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l,
                      style: PosText.caption.copyWith(
                        fontSize: 11,
                        color: PosColors.ink,
                        fontWeight: highlight
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
