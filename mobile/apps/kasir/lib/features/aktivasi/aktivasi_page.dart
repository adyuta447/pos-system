import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/license/license.dart';
import '../../app/license/license_controller.dart';
import '../pengaturan/settings_forms.dart';
import 'license_key_form.dart';

/// Layar pertama di perangkat tanpa lisensi, sebelum Setup awal.
class AktivasiPage extends ConsumerWidget {
  const AktivasiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(activationFlowProvider);
    // Ditahan sejak halaman tampil: status berubah sebelum form selesai menyimpan.
    final status = ref.watch(licenseStatusProvider);
    if (status != null && status != LicenseStatus.active) {
      flow.confirming = true;
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SectionTitle(
                    'Aktivasi lisensi',
                    subtitle: 'Masukkan license key dari owner',
                  ),
                  LicenseKeyForm(
                    onActivated: (entry) => _confirm(context, flow, entry),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirm(
    BuildContext context,
    ActivationFlow flow,
    LicenseEntry entry,
  ) async {
    final expires = DateTime.parse(entry.expiresAt);
    await showPosDialog<void>(
      context: context,
      builder: (d) => PosFormDialog(
        title: entry.umkmName,
        compact: true,
        maxWidth: 440,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(entry.branchName, style: PosText.bodyMuted),
            Text(
              'Berlaku sampai ${formatShortDate(expires)}',
              style: PosText.bodyMuted,
            ),
          ],
        ),
        actions: [
          PosButton.primary(
            label: 'Lanjut ke setup',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d),
          ),
        ],
      ),
    );
    flow.confirming = false;
    // Redirect router meneruskan ke /kasir bila setup sudah selesai.
    if (context.mounted) context.go('/setup');
  }
}
