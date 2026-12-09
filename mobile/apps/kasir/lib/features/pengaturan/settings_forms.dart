import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_printer/pos_printer.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/brand_color.dart';
import '../../app/format.dart';
import '../../app/images.dart';
import '../../app/providers.dart';
import '../../app/receipt_printer.dart';
import '../../app/whatsapp_receipt_dialog.dart';
import 'holiday_picker.dart';

FormFieldValidator<String> _required(String field) =>
    (v) => (v ?? '').trim().isEmpty ? '$field wajib diisi' : null;

typedef SettingsChanged = ValueChanged<StoreSettings>;

class BepFields extends StatelessWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  const BepFields({super.key, required this.draft, required this.onChanged});

  void _add(List<DateTime> days) {
    final have = {for (final d in draft.closedDates) dateOnly(d)};
    onChanged(
      draft.copyWith(
        closedDates: [
          ...draft.closedDates,
          for (final d in days)
            if (have.add(dateOnly(d))) dateOnly(d),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(
          'Biaya & BEP',
          subtitle: 'Buat hitung listrik alat dan target harian',
        ),
        TextFormField(
          initialValue: formatSen(draft.plnTariffSen),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [DecimalThousandsInputFormatter()],
          decoration: const InputDecoration(
            labelText: 'Tarif listrik PLN',
            prefixText: 'Rp ',
            suffixText: '/ kWh',
            helperText: 'Cek di tagihan atau struk token, misalnya 1.444,70',
          ),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) =>
              parseSen(v ?? '') == null ? 'Angka, maks 2 desimal (koma)' : null,
          onChanged: (v) {
            if (parseSen(v) case final sen?) {
              onChanged(draft.copyWith(plnTariffSen: sen));
            }
          },
        ),
        Text('Hari kerja per minggu', style: PosText.label),
        PosSegmented(
          labels: const ['5 hari', '6 hari', '7 hari'],
          selected: draft.workDaysPerWeek - 5,
          onChanged: (i) => onChanged(draft.copyWith(workDaysPerWeek: i + 5)),
        ),
        Text(
          '5 hari: Sabtu dan Minggu libur. 6 hari: Minggu libur. '
          'Target harian = BEP dibagi hari buka.',
          style: PosText.bodyMuted,
        ),
        Text('Libur tambahan (tanggal merah, cuti)', style: PosText.label),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in ([...draft.closedDates]..sort()))
              InputChip(
                label: Text(formatShortDate(d)),
                onDeleted: () => onChanged(
                  draft.copyWith(
                    closedDates: [...draft.closedDates]
                      ..removeWhere((x) => dateOnly(x) == dateOnly(d)),
                  ),
                ),
              ),
            PosButton.secondary(
              label: 'Tambah tanggal',
              icon: LucideIcons.calendar,
              size: PosButtonSize.sm,
              onPressed: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                  context: context,
                  initialDate: now,
                  firstDate: DateTime(now.year - 1),
                  lastDate: DateTime(now.year + 2),
                );
                if (d != null) _add([d]);
              },
            ),
            PosButton.secondary(
              label: 'Ambil dari internet',
              icon: LucideIcons.globe,
              size: PosButtonSize.sm,
              onPressed: () async {
                final days = await showHolidayPicker(context, draft);
                if (days != null) _add(days);
              },
            ),
            PosButton.secondary(
              label: 'Tanggal merah tetap ${DateTime.now().year}',
              size: PosButtonSize.sm,
              onPressed: () => _add(fixedHolidays(DateTime.now().year)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Warna merek untuk aksen app dan Excel: otomatis dari logo atau pilih dari palet.
class BrandColorField extends StatelessWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  const BrandColorField({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final current = draft.brandColor;
    final options = [
      if (current != null && !brandPresets.any((p) => p.$2 == current))
        ('Dari logo', current),
      ...brandPresets,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Warna merek',
                    style: PosText.body.copyWith(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    'Tombol, menu aktif, dan Excel ikut warna ini. Berlaku setelah disimpan.',
                    style: PosText.caption,
                  ),
                ],
              ),
            ),
            if (draft.logoPath != null)
              PosButton.ghost(
                label: 'Ambil dari logo',
                icon: LucideIcons.pipette,
                size: PosButtonSize.sm,
                onPressed: () async {
                  final color = await brandColorFromLogo(
                    fileImage(draft.logoPath),
                  );
                  if (color != null) {
                    onChanged(draft.copyWith(brandColor: color));
                  }
                },
              ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (label, argb) in options)
              _Swatch(
                label: label,
                color: Color(argb ?? PosColors.ink.toARGB32()),
                selected: argb == current,
                onTap: () => onChanged(draft.copyWith(brandColor: argb)),
              ),
          ],
        ),
      ],
    );
  }
}

class PrinterFields extends ConsumerStatefulWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  const PrinterFields({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  @override
  ConsumerState<PrinterFields> createState() => _PrinterFieldsState();
}

class ProfileFields extends StatelessWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  const ProfileFields({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ImagePickerRow(
          label: 'Foto profil',
          preview: PosAvatar(
            name: draft.userName,
            image: fileImage(draft.userPhotoPath),
            radius: 40,
          ),
          hasImage: draft.userPhotoPath != null,
          onPicked: (path) => onChanged(draft.copyWith(userPhotoPath: path)),
        ),
        TextFormField(
          initialValue: draft.userName,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nama pengguna'),
          validator: _required('Nama'),
          onChanged: (v) => onChanged(draft.copyWith(userName: v.trim())),
        ),
      ],
    );
  }
}

class ReceiptNumberFields extends StatelessWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  const ReceiptNumberFields({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final prefix = draft.receiptPrefix.isEmpty ? 'INV' : draft.receiptPrefix;
    final example = draft.dailyReset
        ? '$prefix-${_yymmdd(DateTime.now())}-0001'
        : '$prefix-000001';
    return Column(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          initialValue: draft.receiptPrefix,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: 'Prefix nomor struk',
            counterText: '',
          ),
          validator: (v) => RegExp(r'^[A-Za-z0-9]{1,6}$').hasMatch(v ?? '')
              ? null
              : 'Isi 1 sampai 6 huruf atau angka',
          onChanged: (v) =>
              onChanged(draft.copyWith(receiptPrefix: v.trim().toUpperCase())),
        ),
        _SwitchRow(
          label: 'Reset nomor setiap hari',
          subtitle: 'Nomornya jadi seperti $example',
          value: draft.dailyReset,
          onChanged: (v) => onChanged(draft.copyWith(dailyReset: v)),
        ),
      ],
    );
  }

  static String _yymmdd(DateTime d) => [
    d.year % 100,
    d.month,
    d.day,
  ].map((n) => n.toString().padLeft(2, '0')).join();
}

class ReceiptSavingsField extends StatelessWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  const ReceiptSavingsField({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => _SwitchRow(
    label: 'Tampilkan potongan harga di struk',
    subtitle: 'Muncul saat menu dijual dengan harga event yang lebih murah',
    value: draft.showSavings,
    onChanged: (v) => onChanged(draft.copyWith(showSavings: v)),
  );
}

class ReceiptPreviewPanel extends ConsumerWidget {
  final StoreSettings draft;
  const ReceiptPreviewPanel({super.key, required this.draft});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ReceiptLayout.build(
      trx: ReceiptLayout.sample(draft),
      store: draft,
    );
    return ColoredBox(
      color: PosColors.subtle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                Text('Preview struk', style: PosText.heading),
                const Spacer(),
                Text(
                  draft.paper == PaperWidth.mm58 ? '58 mm' : '80 mm',
                  style: PosText.subtitle,
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ReceiptPreview(
                lines: lines,
                chars: draft.paper.chars,
                logo: fileImage(draft.logoPath),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PosButton.secondary(
              label: 'Tes cetak',
              icon: LucideIcons.printer,
              size: PosButtonSize.md,
              expand: true,
              onPressed: () async {
                final ok = await ref
                    .read(receiptPrinterProvider)
                    .printTest(draft);
                if (ok && context.mounted) {
                  await showNotice(
                    context,
                    title: 'Tes cetak terkirim',
                    message: 'Cek struk contoh yang keluar dari printer.',
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Tema warna aplikasi: Hangat, Terang, atau Gelap.
class SchemeField extends StatelessWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  const SchemeField({super.key, required this.draft, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final schemes = PosScheme.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          'Tema warna',
          style: PosText.body.copyWith(fontWeight: FontWeight.w500),
        ),
        Text(
          'Pilih yang paling nyaman di mata. '
          'Berlaku setelah disimpan.',
          style: PosText.caption,
        ),
        PosSegmented(
          labels: [for (final s in schemes) s.label],
          selected: PosScheme.fromDb(draft.colorScheme).index,
          onChanged: (i) =>
              onChanged(draft.copyWith(colorScheme: schemes[i].dbValue)),
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const SectionTitle(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: PosText.heading),
        if (subtitle case final s?) ...[
          const SizedBox(height: 2),
          Text(s, style: PosText.subtitle),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class StoreFields extends StatelessWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  final bool showLogo;
  const StoreFields({
    super.key,
    required this.draft,
    required this.onChanged,
    this.showLogo = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldRow(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: draft.storeName,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama toko'),
                validator: _required('Nama toko'),
                onChanged: (v) =>
                    onChanged(draft.copyWith(storeName: v.trim())),
              ),
            ),
            Expanded(
              child: TextFormField(
                initialValue: draft.phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor HP / WhatsApp',
                  hintText: '0812xxxxxxxx',
                  helperText:
                      'Muncul di struk. Struk dikirim ke nomor ini kalau nomor '
                      'pelanggan kosong. $whatsappFormatHint',
                  helperMaxLines: 4,
                  errorMaxLines: 3,
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ||
                        normalizeWhatsappNumber(v!) != null
                    ? null
                    : 'Nomornya belum pas. $whatsappFormatHint',
                onChanged: (v) => onChanged(draft.copyWith(phone: v.trim())),
              ),
            ),
          ],
        ),
        TextFormField(
          initialValue: draft.address,
          decoration: const InputDecoration(labelText: 'Alamat'),
          onChanged: (v) => onChanged(draft.copyWith(address: v.trim())),
        ),
        // Logo, warna merek, dan tema ditumpuk ke bawah.
        if (showLogo) ...[
          _ImagePickerRow(
            label: 'Logo struk',
            hint: 'Otomatis dikecilkan dan dicetak hitam putih',
            preview: Container(
              width: 56,
              height: 56,
              decoration: posOutlined(),
              clipBehavior: Clip.antiAlias,
              child: switch (fileImage(draft.logoPath)) {
                final img? => Image(
                  image: img,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                null => Icon(LucideIcons.store, color: PosColors.muted),
              },
            ),
            hasImage: draft.logoPath != null,
            onPicked: (path) async {
              onChanged(draft.copyWith(logoPath: path));
              // Logo baru: warna merek ikut otomatis, tetap bisa diganti di bawah.
              final color = await brandColorFromLogo(fileImage(path));
              if (color != null) {
                onChanged(draft.copyWith(logoPath: path, brandColor: color));
              }
            },
          ),
          BrandColorField(draft: draft, onChanged: onChanged),
        ],
        if (showLogo) SchemeField(draft: draft, onChanged: onChanged),
        if (showLogo)
          _ImagePickerRow(
            label: 'Gambar QRIS',
            hint: 'Muncul saat bayar QRIS dan bisa dikirim ke pelanggan',
            preview: Container(
              width: 56,
              height: 56,
              decoration: posOutlined(),
              clipBehavior: Clip.antiAlias,
              child: switch (fileImage(draft.qrisImagePath)) {
                final img? => Image(
                  image: img,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                null => Icon(LucideIcons.qrCode, color: PosColors.muted),
              },
            ),
            hasImage: draft.qrisImagePath != null,
            // Resolusi lebih besar dari logo: kode QR harus tetap tajam saat dipindai.
            maxWidth: 1600,
            onPicked: (path) => onChanged(draft.copyWith(qrisImagePath: path)),
          ),
        FieldRow(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: draft.receiptHeader,
                decoration: const InputDecoration(
                  labelText: 'Header struk (opsional)',
                ),
                onChanged: (v) =>
                    onChanged(draft.copyWith(receiptHeader: v.trim())),
              ),
            ),
            Expanded(
              child: TextFormField(
                initialValue: draft.receiptFooter,
                decoration: const InputDecoration(labelText: 'Footer struk'),
                onChanged: (v) =>
                    onChanged(draft.copyWith(receiptFooter: v.trim())),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class TaxFields extends StatelessWidget {
  final StoreSettings draft;
  final SettingsChanged onChanged;
  const TaxFields({super.key, required this.draft, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final tax = draft.tax;
    void set(TaxSettings t) => onChanged(draft.copyWith(tax: t));
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SwitchRow(
          label: 'Aktifkan pajak',
          subtitle: 'Kalau mati, pajak tidak muncul di keranjang dan struk',
          value: tax.enabled,
          onChanged: (v) => set(tax.copyWith(enabled: v)),
        ),
        if (tax.enabled) ...[
          FieldRow(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: tax.name,
                  decoration: const InputDecoration(
                    labelText: 'Nama pajak',
                    hintText: 'PPN, PB1, …',
                  ),
                  validator: _required('Nama pajak'),
                  onChanged: (v) => set(tax.copyWith(name: v.trim())),
                ),
              ),
              Expanded(
                child: TextFormField(
                  initialValue: formatRate(tax.rateBp),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Persentase',
                    suffixText: '%',
                  ),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) => parseRate(v ?? '') == null
                      ? '0 sampai 100, maksimal 2 desimal'
                      : null,
                  onChanged: (v) {
                    if (parseRate(v) case final bp?) {
                      set(tax.copyWith(rateBp: bp));
                    }
                  },
                ),
              ),
            ],
          ),
          Text('Harga produk', style: PosText.label),
          PosSegmented(
            labels: const ['Belum termasuk pajak', 'Sudah termasuk pajak'],
            selected: tax.inclusive ? 1 : 0,
            onChanged: (i) => set(tax.copyWith(inclusive: i == 1)),
          ),
        ],
      ],
    );
  }
}

class _ImagePickerRow extends StatelessWidget {
  final String label;
  final String? hint;
  final double maxWidth;
  final Widget preview;
  final bool hasImage;
  final ValueChanged<String?> onPicked;
  const _ImagePickerRow({
    required this.label,
    required this.preview,
    required this.hasImage,
    required this.onPicked,
    this.hint,
    this.maxWidth = 1024,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        preview,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: PosText.body.copyWith(fontWeight: FontWeight.w500),
              ),
              if (hint case final h?) Text(h, style: PosText.caption),
            ],
          ),
        ),
        if (hasImage)
          PosButton.ghost(
            label: 'Hapus',
            size: PosButtonSize.sm,
            onPressed: () async {
              final ok = await showConfirm(
                context,
                title: 'Hapus ${label.toLowerCase()}?',
                message: 'Gambar dihapus setelah pengaturan disimpan.',
                confirmLabel: 'Hapus',
                danger: true,
              );
              if (ok) onPicked(null);
            },
          ),
        PosButton.secondary(
          label: hasImage ? 'Ganti' : 'Pilih',
          size: PosButtonSize.sm,
          onPressed: () async {
            final path = await pickAndStoreImage(maxWidth: maxWidth);
            if (path != null) onPicked(path);
          },
        ),
      ],
    );
  }
}

class _PrinterFieldsState extends ConsumerState<PrinterFields> {
  List<PrinterDevice>? _devices;
  var _scanning = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final devices = _devices;
    return Column(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lebar kertas', style: PosText.label),
        PosSegmented(
          labels: const ['58 mm', '80 mm'],
          selected: d.paper.index,
          onChanged: (i) =>
              widget.onChanged(d.copyWith(paper: PaperWidth.values[i])),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Printer', style: PosText.label),
                  Text(
                    d.printerName ?? 'Belum dipilih',
                    style: PosText.bodyStrong,
                  ),
                ],
              ),
            ),
            PosButton.secondary(
              label: _scanning ? 'Mencari…' : 'Cari printer',
              icon: LucideIcons.bluetoothSearching,
              size: PosButtonSize.sm,
              onPressed: _scanning ? null : _scan,
            ),
          ],
        ),
        if (devices != null && devices.isEmpty)
          Text(
            'Printer belum ketemu. Pastikan printer nyala, Bluetooth aktif, dan sudah di-pair di pengaturan Android.',
            style: PosText.caption.copyWith(height: 1.5),
          ),
        for (final dev in devices ?? const <PrinterDevice>[])
          PosButton(
            label: '${dev.name}, ${dev.address}',
            variant: dev.address == d.printerAddress
                ? PosButtonVariant.primary
                : PosButtonVariant.secondary,
            size: PosButtonSize.sm,
            expand: true,
            onPressed: () => widget.onChanged(
              d.copyWith(printerAddress: dev.address, printerName: dev.name),
            ),
          ),
      ],
    );
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    try {
      final found = await ref.read(printerServiceProvider).scan();
      setState(() => _devices = found);
    } on Exception catch (e) {
      if (mounted) {
        await showNotice(
          context,
          title: 'Gagal mencari printer',
          message: '$e',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }
}

class _Swatch extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _Swatch({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: 'Warna $label',
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? PosColors.ink : PosColors.line,
                width: 2,
              ),
            ),
            child: selected
                ? Icon(LucideIcons.check, size: 18, color: onBrandColor(color))
                : null,
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: PosText.body.copyWith(fontWeight: FontWeight.w500),
                  ),
                  Text(subtitle, style: PosText.caption),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
