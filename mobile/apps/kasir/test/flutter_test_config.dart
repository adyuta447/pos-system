import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pos_kasir/app/license/license.dart';
import 'package:pos_kasir/app/sale_sound.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  saleSoundEnabled = false;
  FlutterSecureStorage.setMockInitialValues({
    'license': jsonEncode(testLicense().toJson()),
  });
  await testMain();
}
