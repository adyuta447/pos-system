import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos_kasir/app/branding.dart';

void main() {
  test('appVersion sama dengan versi di pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      pubspec,
      contains(RegExp('^version: $appVersion[+]', multiLine: true)),
    );
  });
}
