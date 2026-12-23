import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../atoms/pos_button.dart';
import '../tokens/pos_breakpoints.dart';
import 'page_header.dart';
import 'pos_segmented.dart';

/// Tombol di top bar halaman. Ukuran tetap (sm) dan ikon wajib, jadi semua halaman seragam.
class HeaderButton extends StatelessWidget {
  const HeaderButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.variant = PosButtonVariant.secondary,
    this.shortLabel,
  });
  const HeaderButton.primary({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.shortLabel,
  }) : variant = PosButtonVariant.primary;
  const HeaderButton.ghost({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  }) : variant = PosButtonVariant.ghost,
       shortLabel = null;

  /// Ganti tanggal; sama di semua halaman yang datanya per hari.
  const HeaderButton.pickDate({super.key, required this.onPressed})
    : label = 'Ganti tanggal',
      icon = LucideIcons.calendar,
      variant = PosButtonVariant.secondary,
      shortLabel = null;

  final String label;
  final IconData icon;
  final FutureOr<void> Function()? onPressed;
  final PosButtonVariant variant;

  /// Label ringkas di baris judul HP.
  final String? shortLabel;

  @override
  Widget build(BuildContext context) {
    final close = HeaderMenuScope.closeOf(context);
    final action = onPressed;
    return PosButton(
      label: close == null && PosBreakpoints.isPhone(context)
          ? shortLabel ?? label
          : label,
      icon: icon,
      variant: variant,
      size: PosButtonSize.sm,
      expand: close != null,
      onPressed: close == null || action == null
          ? action
          : () {
              close();
              action();
            },
    );
  }
}

/// Pilihan segmented di top bar: lebar tetap, tinggi sama dengan [HeaderButton].
class HeaderSegmented extends StatelessWidget implements HeaderField {
  const HeaderSegmented({
    super.key,
    required this.width,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.icons,
  });
  final double width;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final List<IconData>? icons;

  @override
  bool get fillsWidth => false;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: PosSegmented(
      labels: labels,
      icons: icons,
      selected: selected,
      onChanged: onChanged,
    ),
  );
}
