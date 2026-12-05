import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_theme.dart';
import '../tokens/pos_text.dart';

/// Pilihan tunggal bergaya pill. Label tidak pernah dipotong:
/// - muat: tiap pilihan sama lebar;
/// - kurang sedikit: seluruh baris mengecil sedikit;
/// - jauh kurang (mis. 7 tab di layar sempit): baris digeser horizontal.
class PosSegmented extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  /// Opsional, satu ikon per label.
  final List<IconData>? icons;

  /// Lebih rendah (pilihan 36 bukan 40) agar muat di dalam bingkai kolom isian.
  final bool compact;
  const PosSegmented({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.icons,
    this.compact = false,
  }) : assert(icons == null || icons.length == labels.length);

  static const _pad = 4.0;
  static const _itemPad = 16.0;
  static const _iconW = 26.0;

  TextStyle get _style => PosText.body.copyWith(fontWeight: FontWeight.w500);

  /// Lebar alami satu pilihan: teks (+ ikon) dan jarak kiri-kanan.
  double _natural(BuildContext context, int i) {
    final p = TextPainter(
      text: TextSpan(text: labels[i], style: _style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = p.width + 2 * _itemPad + (icons == null ? 0 : _iconW);
    p.dispose();
    return w;
  }

  Widget _item(BuildContext context, int i) {
    final on = i == selected;
    final color = on ? context.brand : PosColors.muted;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(i),
        child: Container(
          height: compact ? 36 : 40,
          alignment: Alignment.center,
          decoration: on
              ? BoxDecoration(
                  color: PosColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                )
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icons?[i] case final icon?) ...[
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
              ],
              Text(
                labels[i],
                maxLines: 1,
                softWrap: false,
                style: _style.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(_pad),
      decoration: BoxDecoration(
        color: PosColors.subtle,
        borderRadius: BorderRadius.circular(10),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final widths = [
            for (var i = 0; i < labels.length; i++) _natural(context, i),
          ];
          final total = widths.fold(0.0, (s, w) => s + w);
          if (!box.hasBoundedWidth || total <= box.maxWidth) {
            // Sama lebar bila label terpanjang muat; kalau tidak, lebar sebanding teksnya,
            // supaya label panjang tidak meluap walau total lebar cukup.
            final longest = widths.fold(0.0, (m, w) => w > m ? w : m);
            final equal =
                !box.hasBoundedWidth || longest * labels.length <= box.maxWidth;
            return Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    flex: equal ? 1 : widths[i].ceil(),
                    child: _item(context, i),
                  ),
              ],
            );
          }
          final natural = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < labels.length; i++)
                SizedBox(width: widths[i], child: _item(context, i)),
            ],
          );
          // Kurang sedikit: kecilkan seluruh baris. Jauh kurang: geser horizontal.
          return box.maxWidth / total >= 0.8
              ? FittedBox(fit: BoxFit.scaleDown, child: natural)
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: natural,
                );
        },
      ),
    );
  }
}
