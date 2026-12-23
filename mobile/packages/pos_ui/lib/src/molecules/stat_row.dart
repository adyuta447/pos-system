import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';

/// Deretan [StatCard] sama lebar dan sama tinggi dengan jarak seragam. Bila satu baris membuat
/// kartu lebih sempit dari [minCardWidth], kartu dibagi ke beberapa baris (tidak ada teks yang
/// terpotong); baris terakhir yang tidak penuh tetap selebar kartu lain.
class StatRow extends StatelessWidget {
  static const _gap = 16.0;
  final List<Widget> cards;
  final double minCardWidth;

  const StatRow({super.key, required this.cards, this.minCardWidth = 150});

  @override
  Widget build(BuildContext context) {
    // HP: satu baris, geser ke samping (tidak menumpuk).
    if (PosBreakpoints.isPhone(context)) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [for (final c in cards) SizedBox(width: 150, child: c)],
          ),
        ),
      );
    }
    return _grid();
  }

  Widget _grid() => LayoutBuilder(
    builder: (context, box) {
      final min = minCardWidth;
      final fit = ((box.maxWidth + _gap) / (min + _gap)).floor().clamp(
        1,
        cards.length,
      );
      final rows = (cards.length / fit).ceil();
      final perRow = (cards.length / rows).ceil();
      return Column(
        spacing: _gap,
        children: [
          for (var r = 0; r < rows; r++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _gap,
                children: [
                  for (var c = 0; c < perRow; c++)
                    Expanded(
                      child: r * perRow + c < cards.length
                          ? cards[r * perRow + c]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
