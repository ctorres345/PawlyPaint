import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/state/music.dart';

void main() {
  test('every music loop ships and stays small', () {
    // AAC at 128 kbps is about 16 KB a second, so a 30-65 s loop is 0.5-1.05 MB. A bigger file means a much
    // longer loop or a lossless export slipped in (a 40 s 16-bit stereo WAV is about 5 MB), which bloats the app.
    const maxBytes = 1100 * 1024;
    final assets = [for (final t in MusicTheme.values) t.asset, 'music/menu.m4a'];
    for (final asset in assets) {
      final file = File('assets/$asset');
      expect(file.existsSync(), isTrue, reason: asset);
      expect(file.lengthSync(), lessThan(maxBytes), reason: asset);
    }
  });
}
