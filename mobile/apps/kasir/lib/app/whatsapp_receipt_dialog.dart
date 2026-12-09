import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

const whatsappFormatHint =
    'Pakai 08xx, +62 8xx, atau 628xx. Misalnya 081234567890';

/// Tujuan kirim: nomor ternormalisasi (628…) dan apakah gambar QRIS toko ikut dilampirkan.
class WhatsappTarget {
  const WhatsappTarget(this.phone, {this.withQris = false});
  final String phone;
  final bool withQris;
}

class WhatsappReceiptDialog extends StatefulWidget {
  final String storePhone;
  final String title;

  /// Gambar QRIS toko sudah dipasang: tampilkan pilihan melampirkannya.
  final bool qrisAvailable;
  final String? initialPhone;
  const WhatsappReceiptDialog({
    super.key,
    this.initialPhone,
    required this.storePhone,
    this.title = 'Kirim struk ke WhatsApp',
    this.qrisAvailable = false,
  });

  @override
  State<WhatsappReceiptDialog> createState() => _WhatsappReceiptDialogState();
}

class _WhatsappReceiptDialogState extends State<WhatsappReceiptDialog> {
  final _form = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.initialPhone);
  var _withQris = true;

  @override
  Widget build(BuildContext context) {
    final hasStore = normalizeWhatsappNumber(widget.storePhone) != null;
    return PosFormDialog(
      title: widget.title,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _phone,
              autofocus: true,
              keyboardType: TextInputType.phone,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Nomor WhatsApp pelanggan',
                hintText: '0812xxxxxxxx',
                helperText: hasStore
                    ? '$whatsappFormatHint\nKosongkan kalau mau kirim ke nomor toko ${widget.storePhone}.'
                    : whatsappFormatHint,
                helperMaxLines: 3,
                errorMaxLines: 2,
              ),
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) {
                  return hasStore
                      ? null
                      : 'Isi nomor pelanggan dulu. Nomor toko belum diatur di Pengaturan.';
                }
                return normalizeWhatsappNumber(text) == null
                    ? 'Nomornya belum pas. $whatsappFormatHint'
                    : null;
              },
            ),
            if (widget.qrisAvailable)
              OptionRow(
                label: 'Sertakan gambar QRIS',
                caption: 'Gambar QRIS toko ikut terkirim.',
                checked: _withQris,
                onChanged: (v) => setState(() => _withQris = v),
              ),
          ],
        ),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.pop(context),
        ),
        PosButton.primary(
          label: 'Kirim',
          icon: LucideIcons.messageCircle,
          size: PosButtonSize.md,
          onPressed: _submit,
        ),
      ],
    );
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final phone =
        normalizeWhatsappNumber(_phone.text) ??
        normalizeWhatsappNumber(widget.storePhone);
    Navigator.pop(
      context,
      phone == null
          ? null
          : WhatsappTarget(phone, withQris: widget.qrisAvailable && _withQris),
    );
  }
}
