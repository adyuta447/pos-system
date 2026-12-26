import 'package:material_ui/material_ui.dart';

import '../../app/license/license.dart';
import '../aktivasi/license_key_form.dart';
import '../pengaturan/settings_forms.dart';

/// Pengganti halaman Kasir selama lisensi tidak aktif. Key baru yang valid
/// mengubah status, lalu Kasir membangun ulang dirinya sendiri.
class LicenseLockPanel extends StatelessWidget {
  const LicenseLockPanel({super.key, required this.status});

  final LicenseStatus status;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SectionTitle(
              switch (status) {
                LicenseStatus.expired => 'Lisensi habis',
                LicenseStatus.revoked => 'Lisensi dicabut',
                _ => 'Lisensi belum aktif',
              },
              subtitle: 'Data lama tetap bisa dilihat di Riwayat dan Laporan.',
            ),
            LicenseKeyForm(onActivated: (_) {}),
          ],
        ),
      ),
    ),
  );
}
