import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_ui/pos_ui.dart';

void main() {
  testWidgets('label total tidak patah di baris sempit (layar HP)', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 230,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SummaryRow('K', 'Rp0', strong: true),
                SummaryRow('Kembalian', 'Rp0', strong: true),
              ],
            ),
          ),
        ),
      ),
    );
    // Tinggi satu baris = tinggi label satu huruf.
    expect(
      t.getSize(find.text('Kembalian')).height,
      t.getSize(find.text('K')).height,
    );
  });
}
