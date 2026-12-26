import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';

class DataTableCard extends StatelessWidget {
  /// Jarak antar kolom, sama di semua tabel.
  static const columnGap = 24.0;
  final List<PosColumn> columns;
  final int rowCount;
  final PosRow Function(int index) rowBuilder;
  final Widget? empty;

  /// Setinggi isinya (untuk tabel di dalam halaman yang digulir), bukan mengisi sisa ruang.
  final bool shrinkWrap;

  /// Baris judul kolom dan garis di bawahnya; false untuk daftar pendek tanpa kolom.
  final bool showHeader;

  const DataTableCard({
    super.key,
    required this.columns,
    required this.rowCount,
    required this.rowBuilder,
    this.empty,
    this.shrinkWrap = false,
    this.showHeader = true,
  });

  /// Skala font sistem (pengaturan "Ukuran font" tablet): lebar kolom ikut membesar supaya angka
  /// seperti "Rp1.500.000" tidak terpotong.
  static double fontScale(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10).clamp(10.0, 16.0) / 10;

  static double _need(Iterable<PosColumn> cols, double scale) {
    final list = cols.toList();
    return list.fold(
      32.0 + (list.length - 1) * columnGap,
      (s, c) => s + (c.width ?? 140) * scale,
    );
  }

  /// Lebar terkecil agar semua kolom terbaca; kolom lebar-bebas dihitung 140.
  double minWidth([double scale = 1]) => _need(columns, scale);

  /// Lebar terkecil bila kolom opsional disembunyikan.
  double essentialWidth([double scale = 1]) =>
      _need(columns.where((c) => !c.optional), scale);

  /// Indeks kolom yang tampil di [width]: kolom opsional dilepas dari kanan sampai muat.
  List<int> _visible(double width, double scale) {
    final keep = [for (var i = 0; i < columns.length; i++) i];
    while (_need(keep.map((i) => columns[i]), scale) > width) {
      final drop = keep.lastIndexWhere((i) => columns[i].optional);
      if (drop < 0) break;
      keep.removeAt(drop);
    }
    return keep;
  }

  /// HP: satu kartu per baris. Judul = kolom lebar-bebas pertama, nilai utama (kolom rata
  /// kanan) di kanannya, kolom lain di bawahnya; kolom opsional disembunyikan.
  Widget _cards() {
    if (rowCount == 0 && empty != null) return empty!;
    final first = columns.first;
    // Kolom centang tanpa judul tetap di kiri kartu.
    final lead =
        (first.label.isEmpty || first.label == '#') && (first.width ?? 49) <= 48
        ? 0
        : null;
    final shown = [
      for (var i = 0; i < columns.length; i++)
        if (i != lead && !columns[i].optional) i,
    ];
    final title = shown.firstWhere(
      (i) => columns[i].width == null,
      orElse: () => shown.first,
    );
    final main = shown
        .where(
          (i) =>
              i != title && columns[i].alignEnd && columns[i].label != 'Aksi',
        )
        .firstOrNull;
    final rest = [
      for (final i in shown)
        if (i != title && i != main) i,
    ];
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: rowCount,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final row = rowBuilder(i);
        return Material(
          color: row.selected ? PosColors.rowSelected : PosColors.row,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: row.onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: DefaultTextStyle.merge(
                style: PosText.body,
                child: Row(
                  spacing: 12,
                  children: [
                    if (lead != null) row.cells[lead],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Row(
                            spacing: 12,
                            children: [
                              Expanded(child: row.cells[title]),
                              if (main != null) row.cells[main],
                            ],
                          ),
                          if (rest.isNotEmpty)
                            Wrap(
                              spacing: 28,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.start,
                              children: [
                                for (final k in rest)
                                  // Label di atas nilai: rata kiri, tinggi nilai (mis. tanggal + jam) tidak menggeser label.
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 2,
                                    children: [
                                      if (columns[k].label.isNotEmpty &&
                                          columns[k].label != 'Aksi')
                                        Text(
                                          columns[k].label,
                                          style: PosText.caption,
                                        ),
                                      IntrinsicWidth(child: row.cells[k]),
                                    ],
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final layout = _layout();
    // shrinkWrap = sudah di dalam kartu atau dialog; HP memakai kartu per baris.
    if (shrinkWrap || PosBreakpoints.isPhone(context)) return layout;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: posRaised(),
      clipBehavior: Clip.antiAlias,
      child: layout,
    );
  }

  Widget _layout() => LayoutBuilder(
    builder: (context, box) {
      if (PosBreakpoints.isPhone(context)) return _cards();
      final scale = fontScale(context);
      final keep = _visible(box.maxWidth, scale);
      final need = _need(keep.map((i) => columns[i]), scale);
      final table = _buildTable(
        [for (final i in keep) columns[i]],
        keep,
        scale,
      );
      // Kolom wajib pun tidak muat: tabel digeser horizontal, bukan dihimpit.
      return need <= box.maxWidth
          ? table
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: need, child: table),
            );
    },
  );

  Widget _buildTable(List<PosColumn> cols, List<int> keep, double scale) {
    final list = rowCount == 0 && empty != null
        ? empty!
        : ListView.separated(
            shrinkWrap: shrinkWrap,
            physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: rowCount,
            separatorBuilder: (_, _) => const Divider(indent: 8, endIndent: 8),
            itemBuilder: (_, i) {
              final row = rowBuilder(i);
              return _TableRow(
                scale: scale,
                columns: cols,
                row: PosRow(
                  cells: [for (final k in keep) row.cells[k]],
                  onTap: row.onTap,
                  selected: row.selected,
                ),
              );
            },
          );
    return Column(
      mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (showHeader) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: _Cells(
              scale: scale,
              columns: cols,
              cells: [
                for (var i = 0; i < cols.length; i++)
                  i == 0
                      ? Text(cols[i].label, maxLines: 1, style: PosText.label)
                      : Center(
                          child: Text(
                            cols[i].label,
                            maxLines: 1,
                            style: PosText.label,
                          ),
                        ),
              ],
            ),
          ),
          const Divider(),
        ],
        if (shrinkWrap) list else Expanded(child: list),
      ],
    );
  }
}

class PosColumn {
  final String label;
  final double? width;
  final bool alignEnd;

  /// Disembunyikan otomatis (dari kolom paling kanan) bila ruang tabel sempit.
  final bool optional;
  const PosColumn(
    this.label, {
    this.width,
    this.alignEnd = false,
    this.optional = false,
  });
}

class PosRow {
  final List<Widget> cells;
  final VoidCallback? onTap;
  final bool selected;
  const PosRow({required this.cells, this.onTap, this.selected = false});
}

class _Cells extends StatelessWidget {
  final List<PosColumn> columns;
  final List<Widget> cells;
  final double scale;
  const _Cells({required this.columns, required this.cells, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: DataTableCard.columnGap,
      children: [
        for (final (i, c) in columns.indexed)
          if (c.width case final w?)
            SizedBox(
              width: w * scale,
              child: Align(
                alignment: i == 0
                    ? (c.alignEnd
                          ? Alignment.centerRight
                          : Alignment.centerLeft)
                    : Alignment.center,
                child: cells[i],
              ),
            )
          else
            Expanded(
              child: Align(
                alignment: i == 0
                    ? (c.alignEnd
                          ? Alignment.centerRight
                          : Alignment.centerLeft)
                    : Alignment.center,
                child: cells[i],
              ),
            ),
      ],
    );
  }
}

class _TableRow extends StatelessWidget {
  final List<PosColumn> columns;
  final PosRow row;
  final double scale;
  const _TableRow({required this.columns, required this.row, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    // Baris rata seperti daftar di dalam kartu; terpilih = blok berwarna.
    return Material(
      color: row.selected ? PosColors.rowSelected : Colors.transparent,
      borderRadius: BorderRadius.circular(PosRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(PosRadius.lg),
        onTap: row.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: DefaultTextStyle.merge(
              style: PosText.body,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: _Cells(columns: columns, cells: row.cells, scale: scale),
            ),
          ),
        ),
      ),
    );
  }
}
