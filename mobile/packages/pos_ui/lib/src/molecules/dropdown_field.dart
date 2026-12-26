import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';

/// Pilihan dalam form: kolom seperti isian lain, menu membulat (bukan kotak bawaan).
/// [value] hanya nilai awal; ganti `key` untuk mengatur ulang dari luar.
class PosDropdownField<T> extends StatelessWidget {
  final String label;
  final String? helperText;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;
  const PosDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.helperText,
    this.validator,
  });

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: value,
    decoration: InputDecoration(labelText: label, helperText: helperText),
    items: items,
    onChanged: onChanged,
    validator: validator,
    icon: Icon(LucideIcons.chevronDown, size: 20, color: PosColors.muted),
    dropdownColor: PosColors.surface,
    borderRadius: BorderRadius.circular(PosRadius.xl),
    // Bayangan tipis: menu melayang di atas isian yang warnanya sama.
    elevation: 2,
    menuMaxHeight: 360,
  );
}
