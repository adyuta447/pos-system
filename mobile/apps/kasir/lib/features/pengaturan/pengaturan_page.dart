import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/demo_seed.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import 'settings_forms.dart';

class PengaturanPage extends ConsumerStatefulWidget {
  const PengaturanPage({super.key});

  @override
  ConsumerState<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends ConsumerState<PengaturanPage> {
  final _form = GlobalKey<FormState>();
  var _tab = 0;
  StoreSettings? _draft;

  /// Naik saat perubahan dibatalkan, supaya field dibuat ulang dengan nilai tersimpan.
  var _rev = 0;
  var _seeding = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await ref.read(settingsRepositoryProvider).save(_draft!);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pengaturan disimpan')));
    }
  }

  /// Debug saja: isi data contoh sebulan supaya laporan BEP bisa dicoba di database kosong.
  Future<void> _seedDemo() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Isi data contoh 1 bulan?'),
        content: const Text(
          'Menambah 5 menu, bahan & resep, ~1.000 transaksi, dan pengeluaran '
          'dari tanggal 1 sampai kemarin. Data lama tidak dihapus.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Isi')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _seeding = true);
    messenger.showSnackBar(
      const SnackBar(content: Text('Mengisi data contoh… tunggu sampai selesai.')),
    );
    try {
      final n = await seedDemoMonth(ref.read(databaseProvider));
      messenger.showSnackBar(SnackBar(content: Text('$n transaksi contoh ditambahkan.')));
    } on StateError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(settingsProvider).value;
    if (saved == null) return const Center(child: CircularProgressIndicator());
    final draft = _draft ??= saved;
    final dirty = draft != saved;
    void set(StoreSettings s) => setState(() => _draft = s);

    return SettingsLayout(
      header: PageHeader(
        title: 'Pengaturan',
        subtitle: dirty ? 'Ada perubahan yang belum disimpan' : 'Semua perubahan tersimpan',
        trailing: [
          if (kDebugMode)
            PosButton.ghost(
              label: 'Data contoh',
              size: PosButtonSize.sm,
              onPressed: _seeding ? null : _seedDemo,
            ),
          if (dirty)
            PosButton.ghost(
              label: 'Batalkan',
              size: PosButtonSize.sm,
              onPressed: () => setState(() {
                _draft = saved;
                _rev++;
              }),
            ),
          PermissionGate(
            permission: Permission.manageSettings,
            child: PosButton.primary(
              label: 'Simpan',
              size: PosButtonSize.sm,
              onPressed: dirty ? _save : null,
            ),
          ),
        ],
      ),
      tabs: const ['Profil', 'Toko', 'Pajak', 'Printer'],
      selected: _tab,
      onTab: (i) => setState(() => _tab = i),
      body: Form(
        key: _form,
        child: ListView(
          key: ValueKey((_tab, _rev)),
          padding: const EdgeInsets.all(24),
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: switch (_tab) {
                0 => ProfileFields(draft: draft, onChanged: set),
                1 => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle('Data toko', subtitle: 'Tampil di bagian atas struk'),
                    StoreFields(draft: draft, onChanged: set),
                    const SizedBox(height: 28),
                    const SectionTitle('Nomor struk'),
                    ReceiptNumberFields(draft: draft, onChanged: set),
                  ],
                ),
                2 => TaxFields(draft: draft, onChanged: set),
                _ => PermissionGate(
                  permission: Permission.managePrinter,
                  child: PrinterFields(draft: draft, onChanged: set),
                ),
              },
            ),
          ],
        ),
      ),
      preview: ReceiptPreviewPanel(draft: draft),
    );
  }
}
