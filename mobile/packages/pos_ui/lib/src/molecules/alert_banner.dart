import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

enum AlertTone { warning, danger, success }

/// Pemberitahuan satu blok warna penuh dengan teks putih; teks tidak dipotong, [action] opsional.
class AlertBanner extends StatelessWidget {
  const AlertBanner(
    this.text, {
    super.key,
    this.tone = AlertTone.warning,
    this.action,
  });
  final String text;
  final AlertTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: switch (tone) {
          AlertTone.warning => PosColors.amber,
          AlertTone.danger => PosColors.red,
          AlertTone.success => PosColors.green,
        },
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 12,
        children: [
          Icon(
            tone == AlertTone.success
                ? LucideIcons.circleCheck
                : LucideIcons.triangleAlert,
            size: 18,
            color: PosColors.onStatus,
          ),
          Expanded(
            child: Text(
              text,
              style: PosText.body.copyWith(
                color: PosColors.onStatus,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
