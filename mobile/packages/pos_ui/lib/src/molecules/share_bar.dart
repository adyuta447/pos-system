import 'package:material_ui/material_ui.dart';

import '../atoms/num_text.dart';
import '../atoms/pos_progress.dart';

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
          child: PosProgressBar(value: fraction, height: 6),
        ),
      ],
    );
  }
}
