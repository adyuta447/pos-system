import 'package:material_ui/material_ui.dart';

import '../atoms/pos_progress.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';

class SalesBarChart extends StatelessWidget {
  static const _ticks = 4;
  static const _axisWidth = 48.0;
  static const _maxBarWidth = 56.0;
  final List<({String label, int value})> bars;
  final String Function(int value) format;
  final double height;
  final String seriesLabel;
  final bool line;
  final List<int>? compare;
  final String compareLabel;
  const SalesBarChart({
    super.key,
    required this.bars,
    required this.format,
    this.height = 220,
    this.seriesLabel = 'Penjualan',
    this.line = false,
    this.compare,
    this.compareLabel = 'Target',
  });

  @override
  Widget build(BuildContext context) {
    final max = bars.fold(0, (m, b) => b.value > m ? b.value : m);
    final second = line ? compare : null;
    final top = niceMax(
      (second ?? const <int>[]).fold(max, (m, v) => v > m ? v : m),
    );
    final showValues = !line && bars.length <= 12;
    final step = (bars.length / 12).ceil().clamp(1, bars.length);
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
                  if (second != null)
                    Positioned.fill(
                      left: _axisWidth,
                      child: CustomPaint(
                        painter: _LinePainter(
                          values: [for (final v in second) v / top],
                          raw: second,
                          max: 0,
                          color: PosColors.amber,
                          onColor: context.onBrand,
                          plain: true,
                        ),
                      ),
                    ),
                  if (line)
                    Positioned.fill(
                      left: _axisWidth,
                      child: CustomPaint(
                        painter: _LinePainter(
                          values: [for (final b in bars) b.value / top],
                          max: max,
                          raw: [for (final b in bars) b.value],
                          color: context.brand,
                          onColor: context.onBrand,
                        ),
                      ),
                    ),
                  Positioned.fill(
                    left: _axisWidth,
                    child: Row(
                      children: [
                        for (final b in bars)
                          Expanded(
                            child: Tooltip(
                              message: '${b.label}: ${format(b.value)}',
                              triggerMode: TooltipTriggerMode.tap,
                              child: line
                                  ? const SizedBox.expand()
                                  : _Bar(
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
          if (second != null)
            // Dua garis: legenda per baris dengan nilai terakhirnya.
            for (final (color, label, values) in [
              (context.brand, seriesLabel, [for (final b in bars) b.value]),
              (PosColors.amber, compareLabel, second),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _LegendItem(color: color, label: label),
                      ),
                    ),
                    Text(
                      values.isEmpty ? '—' : format(values.last),
                      style: PosText.bodyStrong,
                    ),
                  ],
                ),
              )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 16,
              children: [
                if (line)
                  _LegendItem(color: context.brand, label: seriesLabel)
                else ...[
                  _LegendItem(color: barColor(false), label: seriesLabel),
                  _LegendItem(color: barColor(true), label: 'Tertinggi'),
                ],
              ],
            ),
        ],
      ),
    );
  }

  /// Warna batang; dipakai juga oleh legenda supaya selalu sama.
  static Color barColor(bool highlight) =>
      highlight ? PosColors.muted : PosColors.disabled;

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
}

class _Bar extends StatelessWidget {
  final double heightFactor;
  final bool highlight;
  final String? label;
  const _Bar({required this.heightFactor, required this.highlight, this.label});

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
              // Terang supaya tidak berat; batang tertinggi lebih tegas.
              CustomPaint(
                painter: _BarPainter(
                  SalesBarChart.barColor(highlight),
                  highlight,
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

/// Batang timbul tanpa bayangan: sudut bulat, arsir diagonal (kecuali yang disorot), garis tepi,
/// dan garis kecil terang di puncak.
class _BarPainter extends CustomPainter {
  final Color color;
  final bool highlight;
  _BarPainter(this.color, this.highlight);

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(8),
    );
    canvas.drawRRect(r, Paint()..color = color);
    if (!highlight) paintHatch(canvas, r, PosColors.line);
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = PosColors.line,
    );
    if (size.height > 14) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(size.width / 2, 6),
            width: size.width * 0.45,
            height: 3,
          ),
          const Radius.circular(2),
        ),
        Paint()
          ..color = PosColors.brightness == Brightness.dark
              ? PosColors.ink
              : PosColors.background,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.color != color || old.highlight != highlight;
}

/// Penanda warna batang beserta artinya.
class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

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

/// Garis penjualan seperti referensi: garis tegas, area bawah berarsir, dan hari tertinggi
/// ditandai lingkaran, garis putus-putus ke alas, serta label nilai.
class _LinePainter extends CustomPainter {
  /// Garis saja, tanpa arsir area dan penanda nilai tertinggi (garis pembanding).
  final bool plain;

  /// 0..1 terhadap batas atas sumbu.
  final List<double> values;

  final List<int> raw;
  final int max;
  final Color color;

  /// Teks di atas [color] (label nilai tertinggi).
  final Color onColor;

  _LinePainter({
    required this.values,
    required this.raw,
    required this.max,
    required this.color,
    required this.onColor,
    this.plain = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final slot = size.width / values.length;
    final pts = [
      for (final (i, v) in values.indexed)
        Offset(slot * (i + 0.5), size.height * (1 - v.clamp(0.0, 1.0))),
    ];
    // Kurva halus: titik kontrol di tengah antar-titik, jadi tidak melampaui nilai aslinya.
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final mid = (a.dx + b.dx) / 2;
      line.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Garis pembanding lurus antar-titik: kurva halus membuat garis yang naik rata jadi berundak.
    if (plain) {
      return canvas.drawPath(Path()..addPolygon(pts, false), stroke);
    }
    final area = Path.from(line)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();
    canvas
      ..drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.45),
              color.withValues(alpha: 0.02),
            ],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(line, stroke);

    final peak = raw.indexOf(max);
    if (max <= 0 || peak < 0) return;
    final p = pts[peak];
    final dash = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var y = p.dy + 8; y < size.height; y += 6) {
      canvas.drawLine(
        Offset(p.dx, y),
        Offset(p.dx, (y + 3).clamp(0, size.height)),
        dash,
      );
    }
    canvas
      ..drawCircle(p, 5, Paint()..color = PosColors.surface)
      ..drawCircle(
        p,
        5,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    final text = TextPainter(
      text: TextSpan(
        text: SalesBarChart.compact(max),
        style: PosText.caption.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: onColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = text.width + 16, h = text.height + 8;
    // Di atas titik; digeser masuk bila mepet tepi.
    final left = (p.dx - w / 2).clamp(0.0, size.width - w);
    final top = p.dy - h - 10 < -18 ? p.dy + 10 : p.dy - h - 10;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, w, h),
        Radius.circular(h / 2),
      ),
      Paint()..color = color,
    );
    text
      ..paint(canvas, Offset(left + 8, top + 4))
      ..dispose();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.color != color || old.max != max || old.values != values;
}
