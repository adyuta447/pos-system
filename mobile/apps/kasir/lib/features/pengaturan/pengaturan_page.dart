import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/backup.dart';
import '../../app/branding.dart';
import '../../app/demo_boot.dart';
import '../../app/demo_seed.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import 'backup_fields.dart';
import 'settings_forms.dart';
import 'sync_fields.dart';

class PengaturanPage extends ConsumerStatefulWidget {
  const PengaturanPage({super.key});

  @override
  ConsumerState<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends ConsumerState<PengaturanPage> {
  final _form = GlobalKey<FormState>();
  var _tab = 0;
  StoreSettings? _draft;
  var _rev = 0;
  var _seeding = false;

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(settingsProvider).value;
    if (saved == null) return const Center(child: CircularProgressIndicator());
    final draft = _draft ??= saved;
    final dirty = draft != saved;
    void set(StoreSettings s) => setState(() => _draft = s);
    // HP tidak punya panel samping: preview struk dan Tes cetak jadi tab sendiri.
    final tabs = [
      'Profil',
      'Toko',
      'Pajak',
      'Printer',
      if (backupSupported) 'Data',
      if (!isDemoBuild) 'Sync',
      if (PosBreakpoints.isPhone(context)) 'Preview',
    ];
    final tab = _tab < tabs.length ? _tab : 0;

    return SettingsLayout(
      header: PageHeader(
        title: 'Settings',
        subtitle: dirty ? 'Ada yang belum disimpan' : 'Semua sudah tersimpan',
        trailing: [
          if (kDebugMode)
            PermissionGate(
              permission: Permission.manageSettings,
              child: HeaderButton.ghost(
                label: 'Data contoh',
                icon: LucideIcons.database,
                onPressed: _seeding ? null : _seedDemo,
              ),
            ),
          if (dirty)
            HeaderButton.ghost(
              label: 'Batalkan',
              icon: LucideIcons.undo2,
              onPressed: () => _discard(saved),
            ),
          PermissionGate(
            permission: Permission.manageSettings,
            child: HeaderButton.primary(
              label: 'Simpan',
              icon: LucideIcons.save,
              onPressed: dirty ? _save : null,
            ),
          ),
        ],
      ),
      tabs: tabs,
      selected: tab,
      onTab: (i) => setState(() => _tab = i),
      body: Form(
        key: _form,
        child: tabs[tab] == 'Preview'
            ? ReceiptPreviewPanel(draft: draft)
            : ListView(
                key: ValueKey((tab, _rev)),
                padding: const EdgeInsets.all(24),
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: switch (tab) {
                      // Tanpa PermissionGate: tetap bisa saat terkunci.
                      _ when tabs[tab] == 'Sync' => const SyncFields(),
                      0 => ProfileFields(draft: draft, onChanged: set),
                      1 => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionTitle(
                            'Data toko',
                            subtitle: 'Muncul di bagian atas struk',
                          ),
                          StoreFields(draft: draft, onChanged: set),
                          const SizedBox(height: 28),
                          const SectionTitle('Nomor struk'),
                          ReceiptNumberFields(draft: draft, onChanged: set),
                          const SizedBox(height: 12),
                          ReceiptSavingsField(draft: draft, onChanged: set),
                        ],
                      ),
                      2 => TaxFields(draft: draft, onChanged: set),
                      3 => PermissionGate(
                        permission: Permission.managePrinter,
                        child: PrinterFields(draft: draft, onChanged: set),
                      ),
                      // Buat cadangan hanya membaca: tetap bisa saat terkunci.
                      // Demo tetap mengunci seluruh tab seperti sebelumnya.
                      _ =>
                        isDemoBuild
                            ? const PermissionGate(
                                permission: Permission.manageSettings,
                                child: BackupFields(),
                              )
                            : const BackupFields(),
                    },
                  ),
                  // HP menaruhnya di halaman Lainnya.
                  if (!PosBreakpoints.isPhone(context)) const PoweredBy(),
                ],
              ),
      ),
      preview: ReceiptPreviewPanel(draft: draft),
    );
  }

  Future<void> _discard(StoreSettings saved) async {
    final ok = await showConfirm(
      context,
      title: 'Batalkan perubahan?',
      message: 'Perubahan yang belum disimpan bakal hilang.',
      confirmLabel: 'Batalkan perubahan',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() {
      _draft = saved;
      _rev++;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await showConfirm(
      context,
      title: 'Simpan perubahan?',
      message: 'Data toko, struk, dan printer bakal diperbarui.',
      confirmLabel: 'Simpan',
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(settingsRepositoryProvider).save(_draft!);
      if (mounted) {
        await showNotice(
          context,
          title: 'Pengaturan tersimpan',
          message: 'Perubahan langsung berlaku.',
        );
      }
    } on Exception catch (e) {
      if (mounted) {
        await showNotice(
          context,
          title: 'Pengaturan gagal disimpan',
          message: '$e',
          error: true,
        );
      }
    }
  }

  Future<void> _seedDemo() async {
    final scheme = await showPosDialog<DemoScheme>(
      context: context,
      builder: (d) => PosFormDialog(
        title: 'Isi data contoh 1 bulan?',
        body: Text(
          'Kami tambahkan 5 menu, bahan dan resep, sekitar 1.000 transaksi, dan biaya '
          'dari tanggal 1 sampai kemarin. Data lama tetap aman.\n\n'
          'Biaya manual: sewa, listrik, dan gas dicatat sendiri-sendiri.\n'
          'Sewa all-in: listrik dan gas sudah termasuk sewa.',
          style: PosText.bodyMuted.copyWith(height: 1.5),
        ),
        actions: [
          PosButton.secondary(
            label: 'Batal',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d),
          ),
          PosButton.primary(
            label: 'Biaya manual',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d, DemoScheme.manual),
          ),
          PosButton.primary(
            label: 'Sewa all-in',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d, DemoScheme.sewaTermasuk),
          ),
        ],
      ),
    );
    if (scheme == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _seeding = true);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Lagi isi data contoh, tunggu sebentar ya…'),
      ),
    );
    try {
      final n = await seedDemoMonth(ref.read(databaseProvider), scheme: scheme);
      messenger.showSnackBar(
        SnackBar(content: Text('$n transaksi contoh ditambahkan.')),
      );
    } on StateError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }
}
