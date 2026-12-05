import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../atoms/pos_button.dart';
import 'pos_segmented.dart';

/// Tombol di top bar halaman. Ukuran tetap (sm) dan ikon wajib, jadi semua halaman seragam.
class HeaderButton extends StatelessWidget {
  const HeaderButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.variant = PosButtonVariant.secondary,
  });
  const HeaderButton.primary({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  }) : variant = PosButtonVariant.primary;
  const HeaderButton.ghost({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  }) : variant = PosButtonVariant.ghost;

  /// Ganti tanggal; sama di semua halaman yang datanya per hari.
  const HeaderButton.pickDate({super.key, required this.onPressed})
    : label = 'Ganti tanggal',
      icon = LucideIcons.calendar,
      variant = PosButtonVariant.secondary;

  final String label;
  final IconData icon;
  final FutureOr<void> Function()? onPressed;
  final PosButtonVariant variant;

  @override
  Widget build(BuildContext context) => PosButton(
    label: label,
    icon: icon,
    variant: variant,
    size: PosButtonSize.sm,
    onPressed: onPressed,
  );
}

/// Pilihan segmented di top bar: lebar tetap, tinggi sama dengan [HeaderButton].
class HeaderSegmented extends StatelessWidget {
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
