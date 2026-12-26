import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_colors.dart';
import 'page_header.dart';
import 'pos_dialog.dart';

/// Buka [page] sebagai halaman penuh; hasil `Navigator.pop(context, x)` dikembalikan.
/// Navigator root, sama seperti dialog: ikut tertutup saat app menutup semua route
/// (mis. lisensi habis), tidak tertinggal di navigator tab.
Future<T?> pushFormPage<T>(BuildContext context, Widget page) => Navigator.of(
  context,
  rootNavigator: true,
).push<T>(MaterialPageRoute(builder: (_) => page));

/// Halaman isian (pengganti [PosFormDialog] untuk tambah/ubah data): judul dengan tombol
/// kembali, isian selebar halaman (tanpa kartu), tombol aksi tetap di bawah.
///
/// Pencegah kesalahan sama dengan [PosFormDialog]: isian yang berubah ([formKey] atau
/// [dirty]) bertanya "Buang perubahan?" sebelum kembali; [busy] mengunci kembali.
class PosFormPage extends StatefulWidget {
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget> actions;
  final GlobalKey<FormState>? formKey;
  final bool dirty;
  final bool busy;

  /// Tetap terlihat di atas tombol aksi saat isi digulir.
  final Widget? footer;
  const PosFormPage({
    super.key,
    required this.title,
    required this.body,
    required this.actions,
    this.subtitle,
    this.formKey,
    this.dirty = false,
    this.busy = false,
    this.footer,
  });

  @override
  State<PosFormPage> createState() => _PosFormPageState();
}

class _PosFormPageState extends State<PosFormPage> {
  var _touched = false;

  bool get _dirty => widget.dirty || _touched;

  Future<void> _onBlocked(bool didPop, Object? _) async {
    if (didPop || widget.busy) return;
    final discard = await confirmDiscard(context);
    if (discard && mounted) Navigator.of(context).pop();
  }

  /// Isian langsung di latar halaman (tanpa kartu): isinya timbul ([PosColors.surface]),
  /// kebalikan dari isian cekung di atas kartu/dialog.
  Widget _onPage(BuildContext context, Widget child) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          fillColor: PosColors.surface,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final key = widget.formKey;
    final phone = PosBreakpoints.isPhone(context);
    final side = phone ? 16.0 : 24.0;
    final body = key == null
        ? widget.body
        : Form(
            key: key,
            onChanged: () {
              if (!_touched) setState(() => _touched = true);
            },
            child: widget.body,
          );
    return PopScope(
      canPop: !_dirty && !widget.busy,
      onPopInvokedWithResult: _onBlocked,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              PageHeader(
                leading: IconButton(
                  tooltip: 'Kembali',
                  icon: const Icon(LucideIcons.arrowLeft),
                  color: PosColors.ink,
                  onPressed: widget.busy
                      ? null
                      : () => Navigator.of(context).maybePop(),
                ),
                title: widget.title,
                subtitle: widget.subtitle,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(side, 8, side, 16),
                  child: _onPage(context, body),
                ),
              ),
              if (widget.footer case final f?)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  child: f,
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(side, 12, side, side),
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
