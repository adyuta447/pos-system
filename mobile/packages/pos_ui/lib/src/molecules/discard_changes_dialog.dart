import 'package:material_ui/material_ui.dart';

import '../atoms/pos_button.dart';
import 'illustrated_dialog.dart';

/// Pencegah kehilangan data: muncul saat dialog berisi perubahan akan ditutup. Pop true = buang,
/// false atau null (X) = lanjut mengisi.
class DiscardChangesDialog extends StatelessWidget {
  const DiscardChangesDialog({super.key});

  @override
  Widget build(BuildContext context) => IllustratedDialog(
    illustration: PosIllustration.warning,
    title: 'Buang perubahan?',
    body: const Text('Isian yang belum disimpan bakal hilang.'),
    actions: [
      PosButton.secondary(
        label: 'Lanjut mengisi',
        size: PosButtonSize.md,
        onPressed: () => Navigator.pop(context, false),
      ),
      PosButton.danger(
        label: 'Buang',
        size: PosButtonSize.md,
        onPressed: () => Navigator.pop(context, true),
      ),
    ],
  );
}
