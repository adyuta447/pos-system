import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

/// Isi [PageHeader] berupa kolom cari atau filter: di HP pindah ke barisnya sendiri.
/// [fillsWidth]: selebar layar; selain itu selebar aslinya dan bisa digeser.
abstract interface class HeaderField {
  bool get fillsWidth;
}

/// Ada di atas tombol yang tampil di menu HP, supaya menu ditutup sebelum aksinya jalan.
class HeaderMenuScope extends InheritedWidget {
  const HeaderMenuScope({super.key, required this.close, required super.child});
  final VoidCallback close;

  static VoidCallback? closeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeaderMenuScope>()?.close;

  @override
  bool updateShouldNotify(HeaderMenuScope old) => false;
}

/// Widget yang tampil di ujung kanan setiap [PageHeader] di bawahnya (mis. tombol notifikasi),
/// jadi halaman tidak perlu menambahkannya satu per satu.
class PageHeaderScope extends InheritedWidget {
  const PageHeaderScope({super.key, required this.end, required super.child});
  final Widget end;

  static Widget? endOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageHeaderScope>()?.end;

  @override
  bool updateShouldNotify(PageHeaderScope old) => end != old.end;
}

/// Di HP: judul, aksi utama (isi terakhir [trailing] yang bukan [HeaderField]), dan aksi lain
/// di menu titik tiga; kolom cari dan filter di bawahnya.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> trailing;
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing = const [],
  });

  Widget _title([int lines = 1]) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Judul satu kata mengecil, tidak dipatahkan di tengah kata.
      if (lines > 1 && !title.contains(' '))
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(title, maxLines: 1, style: PosText.title),
        )
      else
        Text(
          title,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          style: PosText.title,
        ),
      if (subtitle case final s?) ...[
        const SizedBox(height: 2),
        Text(
          s,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          style: PosText.subtitle,
        ),
      ],
    ],
  );

  void _openMenu(BuildContext context, List<Widget> items) =>
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheet) => SafeArea(
          child: HeaderMenuScope(
            close: () => Navigator.pop(sheet),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: items,
              ),
            ),
          ),
        ),
      );

  Widget _phone(BuildContext context) {
    final others = [
      for (final w in trailing)
        if (w is! HeaderField) w,
    ];
    final primary = trailing.isNotEmpty && trailing.last is! HeaderField
        ? others.removeLast()
        : null;
    return Padding(
      padding: EdgeInsets.only(left: leading == null ? 16 : 4, right: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Row(
              spacing: 8,
              children: [
                ?leading,
                // HP: judul boleh dua baris agar tidak terpotong di samping tombol.
                Expanded(child: _title(2)),
                ?primary,
                if (others.isNotEmpty)
                  IconButton(
                    tooltip: 'Menu lainnya',
                    icon: const Icon(LucideIcons.ellipsisVertical),
                    color: PosColors.ink,
                    onPressed: () => _openMenu(context, others),
                  ),
                // Halaman rincian (ada tombol kembali) tidak perlu lonceng.
                if (leading == null) ?PageHeaderScope.endOf(context),
              ],
            ),
          ),
          for (final w in trailing)
            if (w case final HeaderField field)
              Padding(
                padding: EdgeInsets.only(
                  left: leading == null ? 0 : 12,
                  bottom: 8,
                ),
                child: field.fillsWidth
                    ? SizedBox(
                        width: MediaQuery.sizeOf(context).width - 28,
                        child: w,
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: w,
                      ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (PosBreakpoints.isPhone(context)) return _phone(context);
    return SizedBox(
      height: 72,
      child: Padding(
        padding: EdgeInsets.only(left: leading == null ? 24 : 12, right: 24),
        child: Row(
          children: [
            if (leading case final w?) ...[w, const SizedBox(width: 8)],
            Expanded(child: _title()),
            for (final (i, w) in [
              ...trailing,
              ?PageHeaderScope.endOf(context),
            ].indexed) ...[SizedBox(width: i > 0 ? 12 : 16), w],
          ],
        ),
      ),
    );
  }
}
