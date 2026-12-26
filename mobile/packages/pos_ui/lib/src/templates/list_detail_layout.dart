import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../molecules/page_header.dart';
import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_colors.dart';
import 'split_layout.dart';

/// Daftar di kiri; [detail] item terpilih di kanan, atau null bila belum ada yang dipilih.
/// Di HP rincian jadi halaman penuh; tombol kembali memanggil [onCloseDetail].
class ListDetailLayout extends SplitLayout {
  const ListDetailLayout({
    super.key,
    super.header,
    super.top,
    required Widget list,
    required Widget? detail,
    required this.onCloseDetail,
  }) : super(left: list, right: detail, stackBelow: PosBreakpoints.narrow);

  final VoidCallback onCloseDetail;

  @override
  Widget build(BuildContext context) {
    final detail = right;
    if (detail == null || !PosBreakpoints.isPhone(context)) {
      return super.build(context);
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onCloseDetail();
      },
      // Naik pelan dari bawah seperti lembar keranjang.
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        builder: (_, t, child) => Opacity(
          opacity: t,
          child: FractionalTranslation(
            translation: Offset(0, (1 - t) * 0.12),
            child: child,
          ),
        ),
        child: Column(
          children: [
            PageHeader(
              leading: IconButton(
                tooltip: 'Kembali ke daftar',
                icon: const Icon(LucideIcons.arrowLeft),
                color: PosColors.ink,
                onPressed: onCloseDetail,
              ),
              title: 'Rincian',
            ),
            const Divider(),
            Expanded(child: detail),
          ],
        ),
      ),
    );
  }
}
