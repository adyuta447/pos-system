import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pos_data/pos_data.dart';

const backupSupported = true;

const _magic = 'SQLite format 3\u0000';

/// Folder database; tes menggantinya.
@visibleForTesting
Future<Directory> Function() databaseDirectory =
    getApplicationDocumentsDirectory;

Future<File> _dbFile() async =>
    File('${(await databaseDirectory()).path}/pos.sqlite');

/// Versi skema (PRAGMA user_version, 4 byte di offset 60 header SQLite), atau null bila
/// berkas bukan SQLite.
@visibleForTesting
int? schemaOfBackup(Uint8List head) {
  if (head.length < 100) return null;
  if (String.fromCharCodes(head.sublist(0, 16)) != _magic) return null;
  return ByteData.sublistView(head).getUint32(60);
}

Future<void> _deleteDb(File db) async {
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final f = File('${db.path}$suffix');
    if (await f.exists()) await f.delete();
  }
}

/// Dipanggil di main() sebelum database dibuka:
/// 1. Ada cadangan yang menunggu (`pos.restore`) → gantikan database dengannya; yang lama
///    disimpan di `pos.sebelum-pulih.bak`.
/// 2. Database lebih lama dari [schemaVersion] (akan dimigrasi) → simpan salinan
///    `pos.v<versi>.bak` dulu, supaya migrasi yang gagal tidak menghilangkan data.
/// Kegagalan di sini tidak boleh menghalangi aplikasi terbuka.
Future<void> prepareDatabaseFile(int schemaVersion) async {
  try {
    final db = await _dbFile();
    final pending = File('${db.parent.path}/pos.restore');
    if (await pending.exists()) {
      if (await db.exists()) {
        await db.copy('${db.parent.path}/pos.sebelum-pulih.bak');
      }
      await _deleteDb(db);
      await pending.rename(db.path);
      return;
    }
    if (!await db.exists()) return;
    final raf = await db.open();
    final head = await raf.read(100);
    await raf.close();
    final version = schemaOfBackup(head);
    if (version != null && version > 0 && version < schemaVersion) {
      await db.copy('${db.parent.path}/pos.v$version.bak');
    }
  } on Object catch (e) {
    debugPrint('prepareDatabaseFile gagal: $e');
  }
}

String _stamp(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}${two(d.month)}${two(d.day)}-${two(d.hour)}${two(d.minute)}';
}

/// Simpan salinan database lewat dialog simpan perangkat (pilih folder yang aman, mis. Unduhan,
/// supaya tetap ada walau aplikasi dihapus). Mengembalikan nama berkas, null bila dibatalkan.
Future<String?> exportBackup(PosDatabase db) async {
  final dir = await getTemporaryDirectory();
  final tmp = File('${dir.path}/pos.export.tmp');
  if (await tmp.exists()) await tmp.delete();
  try {
    // VACUUM INTO: salinan utuh yang konsisten walau database sedang dipakai.
    await db.customStatement('VACUUM INTO ?', [tmp.path]);
    final bytes = await tmp.readAsBytes();
    final name = 'kasir-cadangan-${_stamp(DateTime.now())}.sqlite';
    final uri = await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      dialogTitle: 'Simpan cadangan data',
    );
    return uri == null ? null : name;
  } finally {
    if (await tmp.exists()) await tmp.delete();
  }
}

/// Pilih berkas cadangan, periksa, lalu tandai untuk dipulihkan saat aplikasi dibuka lagi
/// (database yang sedang berjalan tidak diganti langsung). Mengembalikan versi skema cadangan,
/// null bila dibatalkan; [FormatException] (pesan siap tampil) bila berkas tidak layak.
Future<int?> pickAndStageRestore(int schemaVersion) async {
  final picked = await FilePicker.pickFiles(
    dialogTitle: 'Pilih berkas cadangan',
  );
  if (picked.isEmpty) return null;
  final bytes = await picked.first.readAsBytes();
  final version = schemaOfBackup(bytes);
  if (version == null || version == 0) {
    throw const FormatException('Ini bukan berkas cadangan data kasir.');
  }
  // Nama tabel pengaturan toko tersimpan apa adanya di skema SQLite.
  if (!_containsAscii(bytes, 'store_settings')) {
    throw const FormatException('Ini bukan berkas cadangan data kasir.');
  }
  if (version > schemaVersion) {
    throw const FormatException(
      'Cadangan ini dibuat oleh versi aplikasi yang lebih baru. Perbarui aplikasi dulu.',
    );
  }
  final db = await _dbFile();
  await File('${db.parent.path}/pos.restore').writeAsBytes(bytes, flush: true);
  return version;
}

/// Cari teks ASCII langsung di byte, tanpa menyalin seluruh berkas jadi String.
bool _containsAscii(Uint8List bytes, String text) {
  final pattern = text.codeUnits;
  outer:
  for (var i = 0; i + pattern.length <= bytes.length; i++) {
    for (var j = 0; j < pattern.length; j++) {
      if (bytes[i + j] != pattern[j]) continue outer;
    }
    return true;
  }
  return false;
}
