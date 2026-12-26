import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_theme.dart';

/// Arsir diagonal di dalam [r]: sisa/latar indikator dan batang grafik.
void paintHatch(Canvas canvas, RRect r, Color color, {double gap = 6}) {
  final rect = r.outerRect;
  final p = Paint()
    ..color = color
    ..strokeWidth = 1;
  canvas
    ..save()
    ..clipRRect(r);
  for (var x = rect.left - rect.height; x < rect.right; x += gap) {
    canvas.drawLine(
      Offset(x, rect.bottom),
      Offset(x + rect.height, rect.top),
      p,
    );
  }
  canvas.restore();
}

/// Indikator pill: isi rata di atas track berarsir. [value] null = loading (isi bergeser terus).
class PosProgressBar extends StatefulWidget {
  const PosProgressBar({super.key, this.value, this.height = 10, this.color});

  /// 0..1; di luar rentang dipotong.
  final double? value;
  final double height;

  /// Warna isi; null = warna merek.
  final Color? color;

  @override
  State<PosProgressBar> createState() => _PosProgressBarState();
}

class _PosProgressBarState extends State<PosProgressBar>
    with SingleTickerProviderStateMixin {
  AnimationController? _loop;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(PosProgressBar old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.value == null) {
      _loop ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
      )..repeat();
    } else {
      _loop?.dispose();
      _loop = null;
    }
  }

  @override
  void dispose() {
    _loop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final painter = _ProgressPainter(
      fill: widget.color ?? context.brand,
      value: widget.value?.clamp(0.0, 1.0),
      t: _loop,
    );
    return Semantics(
      value: widget.value == null
          ? null
          : '${(widget.value!.clamp(0.0, 1.0) * 100).round()}%',
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(painter: painter),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter({required this.fill, required this.value, this.t})
    : super(repaint: t);
  final Color fill;
  final double? value;
  final Animation<double>? t;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(track, Paint()..color = PosColors.subtle);
    paintHatch(canvas, track, PosColors.line);
    canvas.drawRRect(
      track,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = PosColors.line,
    );
    final Rect bar;
    if (value case final v?) {
      if (v == 0) return;
      // Minimal setinggi batang supaya nilai kecil tetap tampak sebagai pill.
      final w = (size.width * v).clamp(size.height, size.width);
      bar = Rect.fromLTWH(0, 0, w, size.height);
    } else {
      final w = size.width * 0.35;
      final x = -w + (size.width + w) * (t?.value ?? 0);
      bar = Rect.fromLTWH(x, 0, w, size.height);
    }
    canvas
      ..save()
      ..clipRRect(track)
      ..drawRRect(RRect.fromRectAndRadius(bar, radius), Paint()..color = fill)
      ..restore();
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.fill != fill || old.value != value || old.t != t;
}

/// Kerangka isi selagi data dimuat: blok berdenyut seperti kartu statistik dan baris tabel.
/// Tinggi terbatas (halaman): mengisi area; tidak terbatas (dialog): [rows] baris.
class PosSkeleton extends StatefulWidget {
  const PosSkeleton({super.key, this.rows = 4});
  final int rows;

  @override
  State<PosSkeleton> createState() => _PosSkeletonState();
}

class _PosSkeletonState extends State<PosSkeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat',
    child: LayoutBuilder(
      builder: (context, box) {
        const pad = 24.0, rowH = 44.0, gap = 12.0, statH = 72.0;
        final tall = box.hasBoundedHeight && box.maxHeight > 320;
        final n = box.hasBoundedHeight
            ? ((box.maxHeight - 2 * pad - (tall ? statH + pad : 0)) /
                      (rowH + gap))
                  .floor()
                  .clamp(0, 12)
            : widget.rows;
        return AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            final color = Color.lerp(
              PosColors.subtle,
              PosColors.line,
              _pulse.value,
            )!;
            Widget block(double h) => Container(
              height: h,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(PosRadius.lg),
              ),
            );
            return Padding(
              padding: const EdgeInsets.all(pad),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (tall) ...[
                    Row(
                      spacing: gap,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(child: block(statH)),
                      ],
                    ),
                    const SizedBox(height: pad),
                  ],
                  for (var i = 0; i < n; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: block(rowH),
                    ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}
