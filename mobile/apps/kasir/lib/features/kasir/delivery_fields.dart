import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../../app/format.dart';
import '../../app/providers.dart';

typedef DeliveryChanged = void Function(int? fee, String? courier);

/// Ongkir driver: nominal bebas dan kurir. Hanya dicatat (dana talangan yang dikembalikan),
/// tidak masuk total pelanggan, struk, maupun BEP. Kosong boleh, diisi nanti dari Riwayat.
class DeliveryFields extends ConsumerStatefulWidget {
  const DeliveryFields({
    super.key,
    required this.fee,
    required this.courier,
    required this.onChanged,
  });
  final int? fee;
  final String? courier;
  final DeliveryChanged onChanged;

  @override
  ConsumerState<DeliveryFields> createState() => _DeliveryFieldsState();
}

class _DeliveryFieldsState extends ConsumerState<DeliveryFields> {
  late final _fee = TextEditingController(
    text: widget.fee == null ? '' : formatThousands(widget.fee!),
  );
  List<int> _recent = const [];

  @override
  void initState() {
    super.initState();
    ref.read(transactionRepositoryProvider).recentDeliveryFees().then((v) {
      if (mounted) setState(() => _recent = v);
    });
  }

  @override
  void didUpdateWidget(DeliveryFields old) {
    super.didUpdateWidget(old);
    // Keranjang dikosongkan setelah bayar: kosongkan juga field-nya.
    if (widget.fee == null && _fee.text.isNotEmpty) _fee.clear();
  }

  @override
  void dispose() {
    _fee.dispose();
    super.dispose();
  }

  void _setFee(int fee) {
    _fee.text = formatThousands(fee);
    widget.onChanged(fee, widget.courier);
  }

  @override
  Widget build(BuildContext context) {
    final fee = parseFormattedInt(_fee.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        TextField(
          controller: _fee,
          keyboardType: TextInputType.number,
          inputFormatters: [ThousandsInputFormatter(maxDigits: 7)],
          decoration: const InputDecoration(
            labelText: 'Ongkir driver',
            hintText: 'Boleh diisi nanti',
            prefixText: 'Rp ',
            isDense: true,
          ),
          onChanged: (_) => widget.onChanged(parseFormattedInt(_fee.text), widget.courier),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final f in _recent)
              ChoiceChip(
                label: Text(formatThousands(f)),
                visualDensity: VisualDensity.compact,
                selected: fee == f,
                onSelected: (_) => _setFee(f),
              ),
            for (final c in deliveryCouriers)
              ChoiceChip(
                label: Text(c),
                visualDensity: VisualDensity.compact,
                selected: widget.courier == c,
                onSelected: (on) => widget.onChanged(fee, on ? c : null),
              ),
          ],
        ),
      ],
    );
  }
}
