import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import 'split_layout.dart';

/// Daftar di kiri; [detail] item terpilih di kanan, atau null bila belum ada yang dipilih.
class ListDetailLayout extends SplitLayout {
  const ListDetailLayout({
    super.key,
    super.header,
    required Widget list,
    required Widget? detail,
  }) : super(left: list, right: detail, stackBelow: PosBreakpoints.narrow);
}
