import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../atoms/pos_badge.dart';
import '../organisms/data_table_card.dart';
import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';
import 'empty_state.dart';
import 'header_button.dart';
import 'illustrated_dialog.dart';
import 'name_cell.dart';
import 'page_header.dart';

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
/// [onPressed] biasanya membuka [NotificationCenterPage].
class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.items,
    required this.onPressed,
  });
  final List<PosNotification> items;
  final VoidCallback onPressed;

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
          onPressed: onPressed,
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

/// Halaman "Notification Center": semua pemberitahuan dalam satu tabel.
/// Ketuk baris = [PosNotification.onTap]; pemanggil yang memutuskan halaman ini ditutup atau
/// tidak (mis. pindah menu = tutup, dialog konfirmasi = tetap di atasnya).
/// [onClear] non-null menampilkan tombol Bersihkan.
class NotificationCenterPage extends StatelessWidget {
  const NotificationCenterPage({super.key, required this.items, this.onClear});
  final List<PosNotification> items;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final side = PosBreakpoints.isPhone(context) ? 16.0 : 24.0;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageHeader(
              leading: IconButton(
                tooltip: 'Kembali',
                icon: const Icon(LucideIcons.arrowLeft),
                color: PosColors.ink,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: 'Notification Center',
              subtitle: '${items.length} notifikasi',
              trailing: [
                if (onClear case final clear?)
                  HeaderButton(
                    label: 'Bersihkan',
                    icon: LucideIcons.trash2,
                    onPressed: clear,
                  ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(side, 8, side, side),
                child: DataTableCard(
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
                      onTap: n.onTap,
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
