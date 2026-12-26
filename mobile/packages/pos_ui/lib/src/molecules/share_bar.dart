import 'package:material_ui/material_ui.dart';

import '../atoms/num_text.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_theme.dart';

/// Persentase dengan batang tipis di bawahnya, rata kanan seperti kolom angka lain.
class ShareBar extends StatelessWidget {
  const ShareBar({
    super.key,
    required this.label,
    required this.fraction,
    this.width = 96,
  });
  final String label;

  /// 0..1; di luar rentang dipotong.
  final double fraction;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 4,
      children: [
        NumText(label),
        SizedBox(
          width: width,
          height: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PosColors.line,
              borderRadius: BorderRadius.circular(2),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.brand,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
