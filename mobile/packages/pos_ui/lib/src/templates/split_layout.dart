import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_theme.dart';

/// [header] di atas; [left] mengisi sisa lebar, [right] panel samping selebar
/// [PosBreakpoints.sidePanel]. [right] null: [left] memakai lebar penuh.
///
/// Di HP tanpa [stackBelow], hanya [left] yang tampil; halaman membuka isi [right] sendiri.
///
/// [stackBelow]: di bawah lebar layar ini [right] (bila ada) mengganti [left] selebar layar,
/// bukan menghimpitnya; tombol tutup di panel mengembalikan ke [left].
///
/// [top]: selebar penuh di bawah [header] (mis. kartu statistik dan filter); tidak ikut
/// menyempit saat [right] terbuka, dan [right] sejajar dengan [left] saja. Di layar pendek
/// [top] ikut kolom [left] supaya [right] memakai tinggi penuh dan isinya tetap terlihat.
class SplitLayout extends StatelessWidget {
  final Widget? header;
  final Widget? top;
  final Widget left;
  final Widget? right;
  final double? stackBelow;
  const SplitLayout({
    super.key,
    this.header,
    this.top,
    required this.left,
    required this.right,
    this.stackBelow,
  });

  @override
  Widget build(BuildContext context) {
    final stacked =
        right != null &&
        stackBelow != null &&
        MediaQuery.sizeOf(context).width < stackBelow!;
    if (stacked) {
      return Column(
        children: [
          ?header,
          Expanded(child: right!),
        ],
      );
    }
    if (PosBreakpoints.isPhone(context)) {
      return Column(
        children: [
          ?header,
          ?top,
          Expanded(child: left),
        ],
      );
    }
    // Tidak bergantung pada [right]: posisi gulir [left] bertahan saat panel dibuka.
    final topInLeft = top != null && PosBreakpoints.isShort(context);
    final row = Row(
      children: [
        Expanded(
          child: topInLeft
              ? Column(
                  children: [
                    top!,
                    Expanded(child: left),
                  ],
                )
              : left,
        ),
        if (right case final r?)
          // Dengan [top]: tepi panel sejajar tepi kartu di atas atau di sampingnya.
          top == null
              ? SidePanel(child: r)
              : SidePanel(
                  margin: EdgeInsets.only(top: topInLeft ? 20 : 0, right: 24),
                  child: r,
                ),
      ],
    );
    return Column(
      children: [
        ?header,
        if (!topInLeft) ?top,
        Expanded(
          child: top == null
              ? row
              : Padding(padding: const EdgeInsets.only(bottom: 16), child: row),
        ),
      ],
    );
  }
}

/// Panel samping tablet: kartu timbul di kanan, lebar total tetap [PosBreakpoints.sidePanel].
class SidePanel extends StatelessWidget {
  const SidePanel({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.fromLTRB(0, 8, 8, 8),
  });
  final Widget child;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Container(
    width: PosBreakpoints.sidePanel(context) - margin.horizontal,
    margin: margin,
    decoration: posRaised(radius: 24),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
