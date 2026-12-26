import 'package:material_ui/material_ui.dart';

import '../atoms/dialog_close_button.dart';
import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_theme.dart';
import '../tokens/pos_text.dart';
import 'pos_dialog.dart';

/// Dialog isian: judul, tombol X, isi, dan tombol aksi.
///
/// Pencegah kesalahan:
/// - Tidak tertutup oleh sentuhan di luar dialog (lihat [showPosDialog]).
/// - [formKey] diberikan: dialog membungkus [body] dengan Form dan mengingat bila ada isian
///   yang diubah. [dirty] untuk perubahan di luar Form (pilihan, centang, foto).
/// - Dialog yang berubah bertanya "Buang perubahan?" sebelum ditutup lewat X, Batal
///   (`Navigator.maybePop`), tombol kembali, atau Esc.
/// - [busy] (sedang menyimpan) mengunci penutupan.
class PosFormDialog extends StatefulWidget {
  final String title;
  final Widget body;
  final List<Widget> actions;
  final double maxWidth;
  final GlobalKey<FormState>? formKey;
  final bool dirty;
  final bool busy;

  /// HP: dialog biasa dengan X di kanan, bukan halaman penuh (untuk isi pendek).
  final bool compact;

  /// Tetap terlihat di atas tombol aksi saat isi digulir (mis. pratinjau hasil hitung).
  final Widget? footer;
  const PosFormDialog({
    super.key,
    required this.title,
    required this.body,
    required this.actions,
    this.maxWidth = 480,
    this.formKey,
    this.dirty = false,
    this.busy = false,
    this.compact = false,
    this.footer,
  });

  @override
  State<PosFormDialog> createState() => _PosFormDialogState();
}

class _PosFormDialogState extends State<PosFormDialog> {
  var _touched = false;

  bool get _dirty => widget.dirty || _touched;

  Future<void> _onBlocked(bool didPop, Object? _) async {
    if (didPop || widget.busy) return;
    final discard = await confirmDiscard(context);
    if (discard && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final key = widget.formKey;
    // HP: halaman penuh dengan X di kiri judul; tombol aksi tetap di atas keyboard.
    final phone = PosBreakpoints.isPhone(context) && !widget.compact;
    final side = phone ? 16.0 : 28.0;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // Layar pendek (landscape): pratinjau ikut digulir agar isian tidak tinggal sedikit.
    final short = PosBreakpoints.isShort(context) || (phone && keyboard > 0);
    final footer = widget.footer;
    final title = Expanded(
      child: Text(widget.title, style: PosText.dialogTitle),
    );
    final close = DialogCloseButton(enabled: !widget.busy);
    // Judul dengan X dan tombol aksi tetap di tempat; hanya isi yang bisa digulir.
    final content = Column(
      mainAxisSize: phone ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: phone
              ? const EdgeInsets.fromLTRB(4, 8, 16, 0)
              : const EdgeInsets.fromLTRB(28, 16, 16, 0),
          child: Row(children: phone ? [close, title] : [title, close]),
        ),
        Flexible(
          fit: phone ? FlexFit.tight : FlexFit.loose,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(side, 12, side, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (key == null)
                  widget.body
                else
                  Form(
                    key: key,
                    onChanged: () {
                      if (!_touched) setState(() => _touched = true);
                    },
                    child: widget.body,
                  ),
                if (short && footer != null) ...[
                  const SizedBox(height: 16),
                  footer,
                ],
              ],
            ),
          ),
        ),
        if (!short && footer != null)
          Padding(
            padding: EdgeInsets.fromLTRB(side, 8, side, 0),
            child: footer,
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(side, 16, side, side),
          child: Row(
            children: [
              for (final (i, action) in widget.actions.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: action),
              ],
            ],
          ),
        ),
      ],
    );
    return PopScope(
      canPop: !_dirty && !widget.busy,
      onPopInvokedWithResult: _onBlocked,
      child: phone
          ? Dialog.fullscreen(
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(bottom: keyboard),
                  child: content,
                ),
              ),
            )
          : Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                constraints: BoxConstraints(maxWidth: widget.maxWidth),
                decoration: posRaised(radius: PosRadius.field),
                clipBehavior: Clip.antiAlias,
                child: content,
              ),
            ),
    );
  }
}
