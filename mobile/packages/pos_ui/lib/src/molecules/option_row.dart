import 'package:material_ui/material_ui.dart';

import '../atoms/pos_checkbox.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

/// Baris pilihan bercentang: judul dan keterangan di kiri, kontrol tambahan ([trailing]) di kanan
/// dengan lebar tetap, jadi semua baris sejajar. Tinggi baris selalu sama. Baris yang dicentang
/// berlatar warna baris terpilih.
class OptionRow extends StatelessWidget {
  const OptionRow({
    super.key,
    required this.label,
    this.caption,
    this.subtitle,
    required this.checked,
    required this.onChanged,
    this.trailing,
    this.trailingWidth = 136,
  });
  final String label;
  final String? caption;

  /// Keterangan bergaya khusus (mis. harga coret), di bawah [caption].
  final Widget? subtitle;
  final bool checked;
  final ValueChanged<bool> onChanged;
  final Widget? trailing;
  final double trailingWidth;

  @override
  Widget build(BuildContext context) {
    // Satu Material untuk seluruh baris: warna terpilih, hover, dan percikan tergambar di lapisan
    // yang sama dan terpotong rapi mengikuti sudut baris (bukan terpotong di dalam baris).
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: checked ? PosColors.rowSelected : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(!checked),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                spacing: 8,
                children: [
                  PosCheckbox(value: checked, onChanged: onChanged),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: PosText.body.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (caption != null)
                          Text(caption!, style: PosText.caption),
                        ?subtitle,
                      ],
                    ),
                  ),
                  if (checked && trailing != null)
                    SizedBox(width: trailingWidth, child: trailing),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
