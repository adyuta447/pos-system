import 'package:material_ui/material_ui.dart';
import 'package:pos_ui/pos_ui.dart';

/// Sama dengan `version` di pubspec.yaml; dijaga oleh branding_test.
const appVersion = '0.1.0';

/// Merek aplikasi di layar saja, tidak pernah di struk atau pesan WhatsApp.
class PoweredBy extends StatelessWidget {
  const PoweredBy({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      'Didukung oleh Bayarin · v$appVersion',
      textAlign: TextAlign.center,
      style: PosText.caption,
    ),
  );
}
