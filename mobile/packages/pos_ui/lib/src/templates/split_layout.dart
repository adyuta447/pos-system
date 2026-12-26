import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';

/// [header] di atas; [left] mengisi sisa lebar, [right] panel samping selebar
/// [PosBreakpoints.sidePanel]. [right] null: [left] memakai lebar penuh.
///
/// Di HP tanpa [stackBelow], hanya [left] yang tampil; halaman membuka isi [right] sendiri.
///
/// [stackBelow]: di bawah lebar layar ini [right] (bila ada) mengganti [left] selebar layar,
/// bukan menghimpitnya; tombol tutup di panel mengembalikan ke [left].
class SplitLayout extends StatelessWidget {
  final Widget? header;
  final Widget left;
  final Widget? right;
  final double? stackBelow;
  const SplitLayout({
    super.key,
    this.header,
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
          if (header case final h?) ...[h, const Divider()],
          Expanded(child: right!),
        ],
      );
    }
    if (PosBreakpoints.isPhone(context)) {
      return Column(
        children: [
          if (header case final h?) ...[h, const Divider()],
          Expanded(child: left),
        ],
      );
    }
    return Column(
      children: [
        if (header case final h?) ...[h, const Divider()],
        Expanded(
          child: Row(
            children: [
              Expanded(child: left),
              if (right case final r?) ...[
                const VerticalDivider(width: 1),
                SizedBox(width: PosBreakpoints.sidePanel(context), child: r),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
