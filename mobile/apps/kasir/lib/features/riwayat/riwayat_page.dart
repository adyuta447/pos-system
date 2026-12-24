import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/permission_gate.dart';
import '../../app/period_filter.dart';
import '../../app/providers.dart';
import '../../app/receipt_printer.dart';
import '../kasir/delivery_fields.dart';

class RiwayatPage extends ConsumerStatefulWidget {
  const RiwayatPage({super.key});

  @override
  ConsumerState<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends ConsumerState<RiwayatPage> {
  var _period = presetPeriod(0);
  var _preset = 0;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(transactionsByRangeProvider(_period));
    final expenseList = ref.watch(expensesByRangeProvider(_period));
    final trxs = list.value ?? const <TransactionView>[];
    final expenses = expenseList.value ?? const <ExpenseView>[];
    final selected = trxs.where((t) => t.id == _selectedId).firstOrNull;
    final header = PageHeader(
      title: 'Riwayat & laporan',
      subtitle: periodLabel(_period),
      trailing: [
        PeriodFilter(
          period: _period,
          preset: _preset,
          onChanged: (period, preset) => setState(() {
            _period = period;
            _preset = preset;
            _selectedId = null;
          }),
        ),
      ],
    );
    if (trxs.isEmpty && expenses.isEmpty) {
      return Column(
        children: [
          header,
          const Divider(),
          Expanded(
            child: (list.isLoading || expenseList.isLoading)
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    illustration: PosIllustration.historyEmpty,
                    title: 'Belum ada transaksi',
                    message: 'Transaksi dan biaya di tanggal ini bakal muncul di sini.',
                  ),
          ),
        ],
      );
    }
    if (trxs.isEmpty) {
      return Column(
        children: [
          header,
          const Divider(),
          Expanded(
            child: _TransactionList(
              transactions: trxs,
              expenses: expenses,
              selectedId: null,
              dense: false,
              onSelect: (_) {},
            ),
          ),
        ],
      );
    }
    return ListDetailLayout(
      onCloseDetail: () => setState(() => _selectedId = null),
      header: header,
      list: _TransactionList(
        transactions: trxs,
        expenses: expenses,
        selectedId: selected?.id,
        // Layar kecil + detail terbuka: kolom Item disembunyikan (ada di detail).
        dense: selected != null && PosBreakpoints.isCompact(context),
        // Tap baris yang sama lagi untuk menutup detail.
        onSelect: (id) =>
            setState(() => _selectedId = _selectedId == id ? null : id),
      ),
      detail: selected == null
          ? null
          : _Detail(
              trx: selected,
              onClose: () => setState(() => _selectedId = null),
            ),
    );
  }
}

class _TransactionList extends StatelessWidget {
  const _TransactionList({
    required this.transactions,
    required this.expenses,
    required this.selectedId,
    required this.dense,
    required this.onSelect,
  });
  final List<TransactionView> transactions;
  final List<ExpenseView> expenses;
  final String? selectedId;
  final bool dense;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    // PRD: transaksi void tidak dihitung di total.
    final valid = transactions.where((t) => !t.isVoid);
    int sumTrx(Iterable<TransactionView> ts) =>
        ts.fold(0, (s, t) => s + t.total);
    int sumExp(Iterable<ExpenseView> es) => es.fold(0, (s, e) => s + e.amount);

    final pemasukan = sumTrx(valid);
    final pengeluaran = sumExp(expenses);
    final selisihBersih = pemasukan - pengeluaran;
    final tunaiMasuk = sumTrx(
      valid.where((t) => t.method == PaymentMethod.cash),
    );
    final tunaiKeluar = sumExp(
      expenses.where((e) => e.source == ExpensePaymentSource.cash),
    );
    final sisaTunaiLaci = tunaiMasuk - tunaiKeluar;
    final qrisMasuk = sumTrx(
      valid.where((t) => t.method == PaymentMethod.qrisManual),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        children: [
          StatRow(
            cards: [
              StatCard(label: 'Pemasukan', value: formatRupiah(pemasukan)),
              StatCard(label: 'Biaya', value: formatRupiah(pengeluaran)),
              StatCard(
                label: 'Selisih bersih',
                value: formatRupiah(selisihBersih),
              ),
              StatCard(label: 'Tunai laci', value: formatRupiah(sisaTunaiLaci)),
              StatCard(label: 'QRIS', value: formatRupiah(qrisMasuk)),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: transactions.isEmpty
                ? const EmptyState(
                    illustration: PosIllustration.historyEmpty,
                    title: 'Belum ada penjualan',
                    message:
                        'Biaya di tanggal ini sudah masuk ringkasan di atas.',
                  )
                : DataTableCard(
                    columns: [
                      PosColumn('No. struk', width: dense ? null : 184),
                      const PosColumn('Tanggal', width: 96),
                      // Detail terbuka di layar sempit: jam ada di detail, Total harus terlihat.
                      PosColumn('Jam', width: 48, optional: dense),
                      if (!dense) const PosColumn('Item', optional: true),
                      const PosColumn('Metode', width: 96),
                      const PosColumn('Total', width: 104, alignEnd: true),
                    ],
                    rowCount: transactions.length,
                    rowBuilder: (i) {
                      final t = transactions[i];
                      return PosRow(
                        selected: t.id == selectedId,
                        onTap: () => onSelect(t.id),
                        cells: [
                          NameCell(t.receiptNo),
                          NumText(formatShortDate(t.createdAt)),
                          NumText(formatTime(t.createdAt)),
                          if (!dense)
                            Text(
                              '${t.itemCount} item, ${t.items.map((i) => i.name).join(', ')}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          t.isVoid
                              ? const PosBadge(
                                  'Void',
                                  tone: PosBadgeTone.danger,
                                  solid: true,
                                )
                              : PaymentMethodBadge(t.method),
                          NumText(
                            formatRupiah(t.total),
                            strong: !t.isVoid,
                            color: t.isVoid ? PosColors.muted : null,
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.trx, required this.onClose});
  final TransactionView trx;
  final VoidCallback onClose;

  Future<void> _void(BuildContext context, WidgetRef ref) async {
    final reason = await showPosDialog<String>(
      context: context,
      builder: (_) => _VoidDialog(trx: trx),
    );
    if (reason == null) return;
    await ref
        .read(transactionRepositoryProvider)
        .voidTransaction(trx.id, reason);
    if (context.mounted) {
      await showNotice(
        context,
        title: 'Transaksi di-void',
        message: '${trx.receiptNo} di-void, stoknya sudah balik.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = trx;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kepala dan daftar item digulir bersama; total dan tombol aksi tetap di bawah.
        Expanded(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(t.receiptNo, style: PosText.title),
                        ),
                        if (!PosBreakpoints.isPhone(context))
                          IconButton(
                            tooltip: 'Tutup detail',
                            onPressed: onClose,
                            icon: const Icon(LucideIcons.x, size: 20),
                            color: PosColors.ink,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDate(t.createdAt)}, ${formatTime(t.createdAt)}',
                      style: PosText.subtitle,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        OrderTypeBadge(t.orderType),
                        PaymentMethodBadge(t.method),
                        if (t.isVoid)
                          const PosBadge(
                            'Void',
                            tone: PosBadgeTone.danger,
                            solid: true,
                          ),
                      ],
                    ),
                    if (t.isDelivery) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: switch (t.deliveryFee) {
                                final f? => Text(
                                  'Ongkir ${formatRupiah(f)}'
                                  '${t.deliveryCourier == null ? '' : ', ${t.deliveryCourier}'}',
                                  style: PosText.caption,
                                ),
                                null => const PosBadge(
                                  'Ongkir belum diisi',
                                  tone: PosBadgeTone.warning,
                                  solid: true,
                                ),
                              },
                            ),
                          ),
                          if (!t.isVoid)
                            PermissionGate(
                              permission: Permission.writeData,
                              child: PosButton.ghost(
                                label: t.deliveryFeeCharged
                                    ? 'Ubah kurir'
                                    : t.deliveryFee == null
                                    ? 'Isi ongkir'
                                    : 'Ubah',
                                size: PosButtonSize.sm,
                                onPressed: () => showPosDialog<void>(
                                  context: context,
                                  builder: (_) => _DeliveryDialog(trx: t),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (t.isVoid && t.voidReason != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Di-void karena "${t.voidReason}"',
                        style: PosText.caption.copyWith(color: PosColors.ink),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    for (final i in t.items)
                      LineItem(name: i.name, price: i.price, qty: i.qty),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              TotalsSummary(
                subtotal: t.subtotal,
                discount: t.discount,
                taxLabel: t.taxLabel,
                tax: t.taxAmount,
                total: t.total,
                deliveryFee: t.deliveryFeeCharged ? t.deliveryFee : null,
              ),
              if (t.method == PaymentMethod.cash) ...[
                const SizedBox(height: 12),
                SummaryRow('Tunai diterima', formatRupiah(t.received)),
                const SizedBox(height: 8),
                SummaryRow('Kembalian', formatRupiah(t.change)),
              ],
              const SizedBox(height: 16),
              // Salinan, sama seperti Cetak ulang.
              PosButton.secondary(
                label: 'Kirim struk ke WhatsApp',
                icon: LucideIcons.messageCircle,
                size: PosButtonSize.md,
                expand: true,
                onPressed: () => ref
                    .read(receiptPrinterProvider)
                    .sendWhatsapp(t, copy: true),
              ),
              const SizedBox(height: 12),
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: PosButton.secondary(
                      label: 'Cetak ulang',
                      size: PosButtonSize.md,
                      onPressed: () => ref
                          .read(receiptPrinterProvider)
                          .printTransaction(t, copy: true),
                    ),
                  ),
                  if (!t.isVoid)
                    Expanded(
                      child: PermissionGate(
                        permission: Permission.voidSale,
                        child: PosButton.danger(
                          label: 'Void',
                          size: PosButtonSize.md,
                          expand: true,
                          onPressed: () => _void(context, ref),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeliveryDialog extends ConsumerStatefulWidget {
  const _DeliveryDialog({required this.trx});
  final TransactionView trx;

  @override
  ConsumerState<_DeliveryDialog> createState() => _DeliveryDialogState();
}

class _DeliveryDialogState extends ConsumerState<_DeliveryDialog> {
  late int? _fee = widget.trx.deliveryFee;
  late String? _courier = widget.trx.deliveryCourier;

  @override
  Widget build(BuildContext context) {
    return PosFormDialog(
      title: 'Ongkir ${widget.trx.receiptNo}',
      dirty:
          _fee != widget.trx.deliveryFee ||
          _courier != widget.trx.deliveryCourier,
      body: DeliveryFields(
        feeEditable: !widget.trx.deliveryFeeCharged,
        fee: _fee,
        courier: _courier,
        onChanged: (f, c) => setState(() {
          _fee = f;
          _courier = c;
        }),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        PosButton.primary(
          label: 'Simpan',
          size: PosButtonSize.md,
          onPressed: _courier == null
              ? null
              : () async {
                  await ref
                      .read(transactionRepositoryProvider)
                      .setDelivery(widget.trx.id, fee: _fee, courier: _courier);
                  if (context.mounted) Navigator.pop(context);
                },
        ),
      ],
    );
  }
}

/// Pop dengan alasan void, atau null bila batal.
class _VoidDialog extends StatefulWidget {
  const _VoidDialog({required this.trx});
  final TransactionView trx;

  @override
  State<_VoidDialog> createState() => _VoidDialogState();
}

class _VoidDialogState extends State<_VoidDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PosFormDialog(
      title: 'Void ${widget.trx.receiptNo}?',
      formKey: _form,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transaksi ${formatRupiah(widget.trx.total)} tetap tercatat sebagai void. Stok balik lagi '
            'dan nominalnya tidak masuk total penjualan.',
            style: PosText.bodyMuted.copyWith(height: 1.5),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _reason,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Alasan void'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Alasan wajib diisi' : null,
          ),
        ],
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        PosButton.danger(
          label: 'Void transaksi',
          size: PosButtonSize.md,
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, _reason.text.trim());
            }
          },
        ),
      ],
    );
  }
}
