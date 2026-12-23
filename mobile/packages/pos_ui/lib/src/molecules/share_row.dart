import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

/// Porsi satu bagian dari total: label, nilai, persen, dan bar.
class ShareRow extends StatelessWidget {
  final String label;
  final String value;

  /// 0..1
  final double fraction;
  final IconData? icon;
  const ShareRow({
    super.key,
    required this.label,
    required this.value,
    required this.fraction,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon case final i?) ...[
              Icon(i, size: 16, color: PosColors.ink),
              const SizedBox(width: 6),
            ],
            Expanded(child: Text(label, style: PosText.body)),
            Text(value, style: PosText.bodyStrong),
            SizedBox(
              width: 48,
              child: Text(
                '${(fraction * 100).round()}%',
                textAlign: TextAlign.end,
                style: PosText.caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 8,
            color: PosColors.ink,
            backgroundColor: PosColors.subtle,
          ),
        ),
      ],
    );
  }
}
