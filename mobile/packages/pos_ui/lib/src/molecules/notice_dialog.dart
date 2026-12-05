import 'package:material_ui/material_ui.dart';

import '../atoms/pos_button.dart';
import 'illustrated_dialog.dart';
import 'pos_dialog.dart';

Future<void> showNotice(
  BuildContext context, {
  required String title,
  required String message,
  bool error = false,
}) => showPosDialog<void>(
  context: context,
  builder: (_) => NoticeDialog(title: title, message: message, error: error),
);

class NoticeDialog extends StatelessWidget {
  final String title;
  final String message;
  final bool error;
  const NoticeDialog({
    super.key,
    required this.title,
    required this.message,
    this.error = false,
  });

  @override
  Widget build(BuildContext context) => IllustratedDialog(
    illustration: error
        ? PosIllustration.warning
        : PosIllustration.paymentSuccess,
    title: title,
    body: Text(message),
    actions: [
      PosButton.primary(
        label: 'OK',
        size: PosButtonSize.md,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}

/// Konfirmasi sebelum mengubah atau menghapus; true bila pengguna menekan tombol konfirmasi.
/// [danger] memberi tombol merah untuk aksi yang tidak bisa dibatalkan (hapus).
Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async =>
    await showPosDialog<bool>(
      context: context,
      builder: (d) => IllustratedDialog(
        illustration: PosIllustration.warning,
        title: title,
        body: Text(message),
        actions: [
          PosButton.secondary(
            label: 'Batal',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d, false),
          ),
          PosButton(
            label: confirmLabel,
            variant: danger
                ? PosButtonVariant.danger
                : PosButtonVariant.primary,
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d, true),
          ),
        ],
      ),
    ) ??
    false;
