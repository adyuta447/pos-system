import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_theme.dart';

class PhoneFab extends StatelessWidget {
  final Widget fab;
  final Widget child;
  const PhoneFab({super.key, required this.fab, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!PosBreakpoints.isPhone(context)) return child;
    return Stack(
      children: [
        child,
        Positioned(right: 16, bottom: 16, child: fab),
      ],
    );
  }
}

class PosFab extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const PosFab({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
    heroTag: null,
    onPressed: onPressed,
    backgroundColor: context.brand,
    foregroundColor: context.onBrand,
    icon: const Icon(LucideIcons.plus),
    label: Text(label),
  );
}
