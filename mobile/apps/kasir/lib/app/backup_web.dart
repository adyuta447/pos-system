import 'package:pos_data/pos_data.dart';

/// Web (demo): data hanya di browser, tidak ada cadangan berkas.
const backupSupported = false;

Future<void> prepareDatabaseFile(int schemaVersion) async {}

Future<String?> exportBackup(PosDatabase db) async => null;

Future<int?> pickAndStageRestore(int schemaVersion) async => null;
