import 'dart:async';

import 'package:pos_kasir/app/sale_sound.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  saleSoundEnabled = false;
  await testMain();
}
