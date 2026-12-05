import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_theme.dart';

/// Kotak centang: kosong berbingkai, tercentang berisi warna merek dengan tanda centang.
/// Area sentuh 40dp.
class PosCheckbox extends StatelessWidget {
  const PosCheckbox({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: value,
    inMutuallyExclusiveGroup: false,
    child: InkResponse(
      onTap: () => onChanged(!value),
      radius: 20,
      child: SizedBox.square(
        dimension: 40,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: value ? context.brand : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: value ? context.brand : PosColors.muted,
                width: 1.5,
              ),
            ),
            child: value
                ? Icon(LucideIcons.check, size: 16, color: context.onBrand)
                : null,
          ),
        ),
      ),
    ),
  );
}
