import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PAP-122: the screen catalog only runs on request, so the default
/// `flutter test` run (and CI on Linux, where text renders differently)
/// skips it.
void main() {
  test('dart_test.yaml skips the catalog tag by default', () {
    final config = File('dart_test.yaml').readAsStringSync();
    expect(config, matches(RegExp(r'^tags:\s*\n\s+catalog:\s*\n\s+skip:\s*"[^"]+"', multiLine: true)));
  });

  test('the catalog test carries the catalog tag', () {
    final catalog = File('test/screen_catalog/screen_catalog_test.dart').readAsStringSync();
    expect(catalog, startsWith("@Tags(['catalog'])"));
  });
}
