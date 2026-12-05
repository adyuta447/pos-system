import 'package:material_ui/material_ui.dart';

import '../atoms/dialog_close_button.dart';
import '../tokens/pos_breakpoints.dart';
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
    // Layar pendek (landscape): pratinjau ikut digulir agar isian tidak tinggal sedikit.
    final short = PosBreakpoints.isShort(context);
    final footer = widget.footer;
    return PopScope(
      canPop: !_dirty && !widget.busy,
      onPopInvokedWithResult: _onBlocked,
      child: Dialog(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.maxWidth),
          // Judul dengan X dan tombol aksi tetap di tempat; hanya isi yang bisa digulir.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 16, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(widget.title, style: PosText.dialogTitle),
                    ),
                    DialogCloseButton(enabled: !widget.busy),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 12, 28, 8),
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
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 0),
                  child: footer,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 28),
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
          ),
        ),
      ),
    );
  }
}
