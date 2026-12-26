import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../atoms/pos_badge.dart';

/// Status event harga dengan warna solid, sama seperti [StockBadge].
class PriceEventBadge extends StatelessWidget {
  final PriceEventStatus status;
  const PriceEventBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) => PosBadge(
    status.label,
    tone: switch (status) {
      PriceEventStatus.active => PosBadgeTone.success,
      PriceEventStatus.scheduled => PosBadgeTone.warning,
      PriceEventStatus.ended => PosBadgeTone.neutral,
    },
    solid: status != PriceEventStatus.ended,
  );
}
