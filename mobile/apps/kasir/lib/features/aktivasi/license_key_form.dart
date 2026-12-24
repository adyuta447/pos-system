import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/api/pos_api.dart';
import '../../app/license/license.dart';
import '../../app/license/license_controller.dart';

/// Field license key dan tombol Verifikasi.
class LicenseKeyForm extends ConsumerStatefulWidget {
  const LicenseKeyForm({super.key, required this.onActivated});

  final void Function(LicenseEntry entry) onActivated;

  @override
  ConsumerState<LicenseKeyForm> createState() => _LicenseKeyFormState();
}

class _LicenseKeyFormState extends ConsumerState<LicenseKeyForm> {
  final _key = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final key = _key.text.trim();
    // Enter di keyboard tidak lewat kunci tombol, jadi dijaga di sini juga.
    if (_busy || key.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    LicenseEntry? entry;
    try {
      entry = await ref.read(licenseProvider.notifier).activate(key);
    } on ApiFailure catch (e) {
      error = e.message;
    } on BranchMismatch catch (e) {
      error = e.message;
    } catch (_) {
      // Mis. API_BASE_URL salah tulis atau penyimpanan perangkat gagal.
      error = 'Aktivasi gagal. Coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (entry != null) widget.onActivated(entry);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      TextField(
        controller: _key,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: 'License key',
          errorText: _error,
          errorMaxLines: 4,
        ),
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _verify(),
      ),
      PosButton.primary(
        label: _busy ? 'Memverifikasi…' : 'Verifikasi',
        size: PosButtonSize.md,
        onPressed: _busy || _key.text.trim().isEmpty ? null : _verify,
      ),
    ],
  );
}
