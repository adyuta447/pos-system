import 'package:material_ui/material_ui.dart';

import '../tokens/pos_text.dart';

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

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: Padding(
        padding: EdgeInsets.only(left: leading == null ? 24 : 12, right: 24),
        child: Row(
          children: [
            if (leading case final w?) ...[w, const SizedBox(width: 8)],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PosText.title,
                  ),
                  if (subtitle case final s?) ...[
                    const SizedBox(height: 2),
                    Text(
                      s,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PosText.subtitle,
                    ),
                  ],
                ],
              ),
            ),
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
