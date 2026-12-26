import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../atoms/dialog_close_button.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_theme.dart';
import '../tokens/pos_text.dart';

/// Dialog dengan ilustrasi di atas, judul, isi, dan tombol aksi berjajar.
class IllustratedDialog extends StatelessWidget {
  final PosIllustration illustration;
  final String title;
  final Widget body;
  final List<Widget> actions;

  /// Opsional: satu aksi selebar dialog di atas baris [actions] (mis. kirim lewat WhatsApp).
  final Widget? extraAction;
  const IllustratedDialog({
    super.key,
    required this.illustration,
    required this.title,
    required this.body,
    required this.actions,
    this.extraAction,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        decoration: posRaised(radius: PosRadius.field),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PosIllustrationImage(illustration),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: PosText.dialogTitle,
                  ),
                  const SizedBox(height: 8),
                  DefaultTextStyle.merge(
                    textAlign: TextAlign.center,
                    style: PosText.body.copyWith(
                      fontSize: 15,
                      color: PosColors.muted,
                      height: 1.5,
                    ),
                    child: body,
                  ),
                  const SizedBox(height: 24),
                  if (extraAction case final e?) ...[
                    SizedBox(width: double.infinity, child: e),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      for (final (i, action) in actions.indexed) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(child: action),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Menutup tanpa memilih = batal (hasil dialog null).
            const Positioned(top: 8, right: 8, child: DialogCloseButton()),
          ],
        ),
      ),
    );
  }
}

/// Ilustrasi unDraw yang dibundel di pos_ui.
enum PosIllustration {
  paymentSuccess('payment_success'),
  paymentQris('payment_qris'),
  historyEmpty('history_empty'),
  productEmpty('product_empty'),
  ingredientEmpty('ingredient_empty'),
  priceEventEmpty('price_event_empty'),
  whatsappEmpty('whatsapp_empty'),
  warning('product_delete');

  final String file;
  const PosIllustration(this.file);
}

class PosIllustrationImage extends StatelessWidget {
  final PosIllustration illustration;
  final double height;
  const PosIllustrationImage(this.illustration, {super.key, this.height = 130});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/illustrations/${illustration.file}.svg',
    package: 'pos_ui',
    height: height,
    excludeFromSemantics: true,
  );
}
