import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../atoms/pos_badge.dart';
import '../atoms/pos_button.dart';
import '../organisms/data_table_card.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';
import 'empty_state.dart';
import 'form_dialog.dart';
import 'illustrated_dialog.dart';
import 'name_cell.dart';
import 'pos_dialog.dart';

/// Satu pemberitahuan: judul dan penjelasan. [onTap] membawa langsung ke bagian terkait.
/// [unread] dihitung di lencana tombol bel; [urgent] = perlu ditangani (mewarnai lencana itu).
class PosNotification {
  const PosNotification({
    required this.title,
    required this.message,
    this.time,
    this.onTap,
    this.unread = true,
    this.urgent = false,
  });
  final String title;
  final String message;

  /// Waktu kejadian, di ujung kanan atas baris.
  final String? time;
  final VoidCallback? onTap;
  final bool unread;
  final bool urgent;
}

/// Tombol bel (ikon saja) dengan lencana jumlah yang belum dibaca, untuk ujung kanan top bar.
/// [onOpened] dipanggil saat daftar dibuka (mis. menandai sudah dibaca). [onClear] non-null
/// menampilkan tombol Bersihkan di daftar.
class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.items,
    this.onOpened,
    this.onClear,
  });
  final List<PosNotification> items;
  final VoidCallback? onOpened;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final unread = items.where((n) => n.unread).toList();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Notifikasi',
          icon: Icon(LucideIcons.bell, size: 22, color: PosColors.ink),
          style: IconButton.styleFrom(
            minimumSize: const Size.square(48),
            backgroundColor: PosColors.surface,
            shape: CircleBorder(side: BorderSide(color: PosColors.line)),
          ),
          onPressed: () {
            onOpened?.call();
            showNotifications(context, items, onClear: onClear);
          },
        ),
        if (unread.isNotEmpty)
          Positioned(
            top: -8,
            right: -8,
            child: IgnorePointer(
              child: PosBadge(
                '${unread.length}',
                tone: unread.any((n) => n.urgent)
                    ? PosBadgeTone.warning
                    : PosBadgeTone.neutral,
              ),
            ),
          ),
      ],
    );
  }
}

/// Daftar pemberitahuan dalam dialog, memakai tabel yang sama dengan halaman lain.
/// [PosNotification.onTap] dijalankan setelah dialog tertutup, jadi yang membuka dialog lain
/// atau pindah halaman tidak bertumpuk.
Future<void> showNotifications(
  BuildContext context,
  List<PosNotification> items, {
  VoidCallback? onClear,
}) async {
  final picked = await showPosDialog<PosNotification>(
    context: context,
    builder: (d) => PosFormDialog(
      title: 'Notifikasi',
      compact: true,
      body: DataTableCard(
        shrinkWrap: true,
        showHeader: false,
        columns: const [PosColumn('')],
        rowCount: items.length,
        empty: const EmptyState(
          illustration: PosIllustration.paymentSuccess,
          title: 'Belum ada notifikasi',
          message: 'Semuanya sudah beres.',
        ),
        rowBuilder: (i) {
          final n = items[i];
          return PosRow(
            onTap: n.onTap == null ? null : () => Navigator.pop(d, n),
            cells: [
              NameCell(
                n.title,
                caption: n.message,
                trailing: n.time == null
                    ? null
                    : Text(n.time!, style: PosText.caption),
              ),
            ],
          );
        },
      ),
      actions: [
        if (onClear != null)
          PosButton.secondary(
            label: 'Bersihkan',
            icon: LucideIcons.trash2,
            size: PosButtonSize.md,
            onPressed: () {
              onClear();
              Navigator.pop(d);
            },
          ),
        PosButton.secondary(
          label: 'Tutup',
          size: PosButtonSize.md,
          onPressed: () => Navigator.pop(d),
        ),
      ],
    ),
  );
  picked?.onTap?.call();
}
