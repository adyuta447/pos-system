import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_theme.dart';

/// HP: [fab] melayang di kanan bawah [child]. Tablet: hanya [child] (aksinya ada di header).
class PhoneFab extends StatelessWidget {
  const PhoneFab({super.key, required this.fab, required this.child});
  final Widget fab;
  final Widget child;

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

/// Tombol aksi utama melayang dengan ikon tambah dan label.
class PosFab extends StatelessWidget {
  const PosFab({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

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
