import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../atoms/pos_badge.dart';

class PaymentMethodBadge extends StatelessWidget {
  final PaymentMethod method;
  const PaymentMethodBadge(this.method, {super.key});

  @override
  Widget build(BuildContext context) =>
      PosBadge(method.label, icon: method.icon);
}

extension PaymentMethodIcon on PaymentMethod {
  IconData get icon => switch (this) {
    PaymentMethod.cash => LucideIcons.banknote,
    PaymentMethod.qrisManual => LucideIcons.qrCode,
  };
}
