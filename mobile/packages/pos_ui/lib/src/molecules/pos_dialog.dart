import 'package:material_ui/material_ui.dart';

import 'discard_changes_dialog.dart';

Future<bool> confirmDiscard(BuildContext context) async =>
    await showPosDialog<bool>(
      context: context,
      builder: (_) => const DiscardChangesDialog(),
    ) ??
    false;

Future<T?> showPosDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showDialog<T>(
  context: context,
  barrierDismissible: false,
  builder: builder,
);
