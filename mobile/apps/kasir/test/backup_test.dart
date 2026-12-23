import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/app/backup_io.dart';

Uint8List _header(int version) {
  final b = Uint8List(100);
  b.setRange(0, 16, 'SQLite format 3\u0000'.codeUnits);
  ByteData.sublistView(b).setUint32(60, version);
  return b;
}

void main() {
  late Directory dir;
  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = Directory.systemTemp.createTempSync('backup_test');
    databaseDirectory = () async => dir;
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'VACUUM INTO menghasilkan berkas yang lolos pemeriksaan cadangan',
    () async {
      final db = PosDatabase(NativeDatabase.memory());
      await db.customSelect('SELECT 1').get(); // buka dan migrasi
      final out = File('${dir.path}/out.sqlite');
      await db.customStatement('VACUUM INTO ?', [out.path]);
      await db.close();
      final bytes = out.readAsBytesSync();
      expect(schemaOfBackup(bytes), PosDatabase.currentSchemaVersion);
      expect(String.fromCharCodes(bytes).contains('store_settings'), isTrue);
    },
  );

  test('schemaOfBackup menolak berkas yang bukan SQLite', () {
    expect(schemaOfBackup(Uint8List(100)), isNull);
    expect(schemaOfBackup(Uint8List(10)), isNull);
  });

  test(
    'cadangan yang menunggu menggantikan database; yang lama disimpan',
    () async {
      File('${dir.path}/pos.sqlite').writeAsBytesSync(_header(13)..[99] = 1);
      File('${dir.path}/pos.restore').writeAsBytesSync(_header(13)..[99] = 2);
      await prepareDatabaseFile(13);
      expect(File('${dir.path}/pos.sqlite').readAsBytesSync()[99], 2);
      expect(
        File('${dir.path}/pos.sebelum-pulih.bak').readAsBytesSync()[99],
        1,
      );
      expect(File('${dir.path}/pos.restore').existsSync(), isFalse);
    },
  );

  test(
    'database lebih lama disalin dulu sebelum migrasi; yang terbaru tidak',
    () async {
      final db = File('${dir.path}/pos.sqlite')..writeAsBytesSync(_header(12));
      await prepareDatabaseFile(13);
      expect(File('${dir.path}/pos.v12.bak').existsSync(), isTrue);
      db.writeAsBytesSync(_header(13));
      File('${dir.path}/pos.v12.bak').deleteSync();
      await prepareDatabaseFile(13);
      expect(File('${dir.path}/pos.v13.bak').existsSync(), isFalse);
    },
  );
}
