import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_theme.dart';
import '../tokens/pos_text.dart';

/// Satu tombol keypad nominal. [label] '⌫' tampil sebagai ikon hapus.
class AmountKey extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const AmountKey(this.label, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: posRaised(radius: PosRadius.field),
        child: InkWell(
          borderRadius: BorderRadius.circular(PosRadius.field),
          onTap: onTap,
          child: Center(
            child: label == '⌫'
                ? Icon(
                    LucideIcons.delete,
                    size: 22,
                    color: PosColors.ink,
                    semanticLabel: 'Hapus',
                  )
                : Text(label, style: PosText.title.copyWith(fontSize: 22)),
          ),
        ),
      ),
    );
  }
}
