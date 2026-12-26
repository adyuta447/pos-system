import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../molecules/loading_dialog.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_theme.dart';
import '../tokens/pos_text.dart';

/// Jeda singkat sebelum aksi utama (Bayar, Simpan, Ekspor, Hapus) berjalan: dialog loading
/// (logo dan bar seperti splash) tampil, lalu aksi jalan. Proses beruntun tidak saling tabrak.
/// Sengaja pendek karena alurnya cepat.
const posActionDelay = Duration(milliseconds: 300);

class PosButton extends StatefulWidget {
  final String label;

  /// Boleh async. Tombol utama/bahaya menunggu [posActionDelay] sebelum memanggilnya dan terkunci
  /// sampai selesai; tombol sekunder/ghost (Batal, Tutup, navigasi) langsung jalan.
  final FutureOr<void> Function()? onPressed;

  final PosButtonVariant variant;

  final PosButtonSize size;

  final IconData? icon;

  /// Isi lebar penuh parent.
  final bool expand;
  const PosButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PosButtonVariant.primary,
    this.size = PosButtonSize.lg,
    this.icon,
    this.expand = false,
  });
  const PosButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = PosButtonSize.lg,
    this.icon,
    this.expand = false,
  }) : variant = PosButtonVariant.danger;
  const PosButton.ghost({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = PosButtonSize.lg,
    this.icon,
    this.expand = false,
  }) : variant = PosButtonVariant.ghost;
  const PosButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = PosButtonSize.lg,
    this.icon,
    this.expand = false,
  }) : variant = PosButtonVariant.primary;

  const PosButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = PosButtonSize.lg,
    this.icon,
    this.expand = false,
  }) : variant = PosButtonVariant.secondary;

  @override
  State<PosButton> createState() => _PosButtonState();
}

class _PosButtonState extends State<PosButton> {
  var _busy = false;

  String get label => widget.label;
  PosButtonVariant get variant => widget.variant;
  PosButtonSize get size => widget.size;
  IconData? get icon => widget.icon;
  bool get expand => widget.expand;

  bool get _delayed =>
      variant == PosButtonVariant.primary || variant == PosButtonVariant.danger;

  Future<void> _tap() async {
    if (_busy) return;
    setState(() => _busy = true);
    final route = ModalRoute.of(context);
    try {
      if (_delayed) await showPosLoading(context, posActionDelay);
      // Halaman yang ditutup selagi menunggu (mis. kunci lisensi) masih
      // terpasang selama animasi keluar; aksinya tidak boleh jalan lagi.
      if (mounted && (route?.isActive ?? true)) await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed == null ? null : _tap;
    final filled =
        variant == PosButtonVariant.primary ||
        variant == PosButtonVariant.danger;
    final style = TextButton.styleFrom(
      backgroundColor: switch (variant) {
        PosButtonVariant.primary => context.brand,
        PosButtonVariant.danger => PosColors.red,
        // Putih + garis hangat seperti kartu, supaya tetap terlihat di latar krem.
        PosButtonVariant.secondary => PosColors.surface,
        PosButtonVariant.ghost => Colors.transparent,
      },
      foregroundColor: switch (variant) {
        PosButtonVariant.primary => context.onBrand,
        PosButtonVariant.danger => PosColors.onStatus,
        _ => PosColors.ink,
      },
      disabledBackgroundColor: filled ? PosColors.disabled : Colors.transparent,
      // Putih di atas disabled hanya 1,6:1; cokelat muted tetap terbaca.
      disabledForegroundColor: filled ? PosColors.muted : PosColors.disabled,
      minimumSize: Size(size.height, size.height),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: const StadiumBorder(),
      textStyle: PosText.button.copyWith(fontSize: size.fontSize),
      // Sekunder: gradasi seperti kartu, tampak timbul tanpa bayangan.
      backgroundBuilder: variant == PosButtonVariant.secondary
          ? (context, states, child) => DecoratedBox(
              decoration: states.contains(WidgetState.disabled)
                  ? BoxDecoration(
                      border: Border.all(color: PosColors.line),
                      borderRadius: BorderRadius.circular(999),
                    )
                  : posRaised(radius: 999),
              child: child,
            )
          : null,
    );
    // Label mengecil di tombol sempit (font sistem besar), tidak dipotong dengan "...".
    final text = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1),
    );
    final button = icon == null
        ? TextButton(style: style, onPressed: onPressed, child: text)
        : TextButton.icon(
            style: style,
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: text,
          );
    return SizedBox(
      width: expand ? double.infinity : null,
      height: size.height,
      child: button,
    );
  }
}

/// Tinggi minimal 48dp (PRD: tap target).
enum PosButtonSize {
  sm(48, 14),
  md(52, 15),
  lg(56, 16);

  final double height;
  final double fontSize;
  const PosButtonSize(this.height, this.fontSize);
}

enum PosButtonVariant { primary, secondary, danger, ghost }
