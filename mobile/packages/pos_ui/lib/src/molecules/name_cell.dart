import 'package:material_ui/material_ui.dart';

import '../tokens/pos_text.dart';

/// Sel nama di tabel: judul, lalu keterangan kecil atau badge status di bawahnya. [trailing]
/// (mis. waktu) di ujung kanan, sejajar judul.
class NameCell extends StatelessWidget {
  const NameCell(
    this.title, {
    super.key,
    this.caption,
    this.badge,
    this.trailing,
  });
  final String title;
  final String? caption;
  final Widget? badge;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: PosText.bodyStrong,
        ),
        if (caption case final c?)
          Text(
            c,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: PosText.caption,
          ),
        ?badge,
      ],
    );
    if (trailing == null) return column;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(child: column),
        trailing!,
      ],
    );
  }
}
