import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import 'format.dart';

/// Cara ubah harga (persen, potong rupiah, harga baru) dan nilainya. Dipakai diskon pesanan di
/// Kasir dan ubah harga sekaligus di Event Harga. [trailing] = tombol di samping nilai.
class PriceCutFields extends StatelessWidget {
  final String label;
  final List<BatchMode> modes;
  final BatchMode mode;
  final TextEditingController controller;
  final ValueChanged<BatchMode> onModeChanged;
  final VoidCallback onChanged;
  final FormFieldValidator<String>? validator;
  final bool autofocus;
  final Widget? trailing;
  const PriceCutFields({
    super.key,
    required this.label,
    required this.modes,
    required this.mode,
    required this.controller,
    required this.onModeChanged,
    required this.onChanged,
    this.validator,
    this.autofocus = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final percent = mode == BatchMode.cutPercent;
    return Column(
      spacing: 16,
      children: [
        PosSegmentedField(
          label: label,
          labels: [for (final m in modes) m.label],
          selected: modes.indexOf(mode),
          onChanged: (i) {
            if (modes[i] == mode) return;
            // 20.000 rupiah tidak boleh terbaca sebagai 20.000 persen.
            controller.clear();
            onModeChanged(modes[i]);
          },
        ),
        FieldRow(
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                autofocus: autofocus,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  if (percent) ...[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ] else
                    ThousandsInputFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: 'Nilai',
                  prefixText: percent ? null : 'Rp ',
                  suffixText: percent ? '%' : null,
                ),
                validator: validator,
                onChanged: (_) => onChanged(),
              ),
            ),
            ?trailing,
          ],
        ),
      ],
    );
  }
}
