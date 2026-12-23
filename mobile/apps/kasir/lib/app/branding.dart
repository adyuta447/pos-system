import 'package:material_ui/material_ui.dart';
import 'package:pos_ui/pos_ui.dart';

const appVersion = '0.1.0';
class PoweredBy extends StatelessWidget {
  const PoweredBy({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      'Bayarin v$appVersion',
      textAlign: TextAlign.center,
      style: PosText.caption,
    ),
  );
}
