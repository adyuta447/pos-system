import 'package:material_ui/material_ui.dart';
import 'package:pos_ui/pos_ui.dart';

/// Disediakan [HomeShell]: membuka halaman Tools dari Biaya, Bahan, BEP, Laporan, WhatsApp.
class ToolsScope extends InheritedWidget {
  const ToolsScope({super.key, required this.open, required super.child});
  final VoidCallback open;

  /// Tombol kembali ke Tools untuk [PageHeader.leading]; null di luar shell.
  static Widget? backButton(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ToolsScope>();
    if (scope == null) return null;
    return IconButton(
      tooltip: 'Kembali ke Tools',
      icon: const Icon(LucideIcons.arrowLeft),
      color: PosColors.ink,
      onPressed: scope.open,
    );
  }

  @override
  bool updateShouldNotify(ToolsScope old) => false;
}
