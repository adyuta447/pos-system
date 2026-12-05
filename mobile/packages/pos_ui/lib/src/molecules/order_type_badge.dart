import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../atoms/pos_badge.dart';

IconData orderTypeIcon(String type) =>
    type == 'Take away' ? LucideIcons.shoppingBag : LucideIcons.utensils;

class OrderTypeBadge extends StatelessWidget {
  final String type;
  const OrderTypeBadge(this.type, {super.key});

  @override
  Widget build(BuildContext context) =>
      PosBadge(type, icon: orderTypeIcon(type));
}
