import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/backup.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import 'settings_forms.dart';

/// Tab Data: simpan salinan seluruh data ke berkas dan pulihkan darinya.
class BackupFields extends ConsumerWidget {
  const BackupFields({super.key});

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    try {
      final name = await exportBackup(ref.read(databaseProvider));
      if (name == null || !context.mounted) return;
      await showNotice(
        context,
        title: 'Cadangan tersimpan',
        message:
            '$name\nSimpan juga salinannya di luar tablet (flashdisk atau email), supaya aman '
            'walau aplikasi dihapus.',
      );
    } on Exception catch (e) {
      if (context.mounted) {
        await showNotice(
          context,
          title: 'Gagal membuat cadangan',
          message: '$e',
          error: true,
        );
      }
    }
  }

  Future<void> _restore(BuildContext context) async {
    final ok = await showConfirm(
      context,
      title: 'Pulihkan dari cadangan?',
      message:
          'Semua data sekarang diganti dengan isi cadangan, termasuk penjualan yang dicatat '
          'setelah cadangan dibuat. Data sekarang disimpan otomatis sebagai berkas '
          'sebelum-pulih di tablet.',
      confirmLabel: 'Pilih cadangan',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    try {
      final version = await pickAndStageRestore(
        PosDatabase.currentSchemaVersion,
      );
      if (version == null || !context.mounted) return;
      final close = await showConfirm(
        context,
        title: 'Cadangan siap dipulihkan',
        message:
            'Aplikasi perlu dibuka ulang untuk memakai cadangan. Jangan catat transaksi '
            'baru sebelum itu. Tutup aplikasi sekarang?',
        confirmLabel: 'Tutup aplikasi',
      );
      if (close) await SystemNavigator.pop();
    } on FormatException catch (e) {
      if (context.mounted) {
        await showNotice(
          context,
          title: 'Cadangan tidak bisa dipakai',
          message: e.message,
          error: true,
        );
      }
    } on Exception catch (e) {
      if (context.mounted) {
        await showNotice(
          context,
          title: 'Gagal memulihkan',
          message: '$e',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        const SectionTitle(
          'Cadangan data',
          subtitle:
              'Produk, penjualan, biaya, dan pengaturan disimpan dalam satu berkas. Buat '
              'cadangan sebelum memperbarui aplikasi.',
        ),
        PosButton.primary(
          label: 'Buat cadangan',
          icon: LucideIcons.download,
          onPressed: () => _backup(context, ref),
        ),
        PermissionGate(
          permission: Permission.manageSettings,
          child: PosButton.secondary(
            label: 'Pulihkan dari cadangan',
            icon: LucideIcons.upload,
            onPressed: () => _restore(context),
          ),
        ),
        Text(
          'Foto produk, logo, dan QRIS tidak ikut tersimpan di berkas cadangan.',
          style: PosText.caption,
        ),
      ],
    );
  }
}
