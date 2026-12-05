import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<String> _plistArray(String plist, String key) {
  final match = RegExp('<key>${RegExp.escape(key)}</key>\\s*<array>(.*?)</array>', dotAll: true).firstMatch(plist);
  expect(match, isNotNull, reason: '$key is missing from Info.plist');
  return RegExp('<string>(.*?)</string>').allMatches(match!.group(1)!).map((m) => m.group(1)!).toList();
}

void main() {
  test('Android locks MainActivity to portrait', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync()
        .replaceAll(RegExp('<!--.*?-->', dotAll: true), '');
    final activity = RegExp('<activity\\b[^>]*android:name="\\.MainActivity"[^>]*>').firstMatch(manifest);
    expect(activity, isNotNull, reason: 'MainActivity is missing from AndroidManifest.xml');
    expect(activity!.group(0), contains('android:screenOrientation="portrait"'));
  });

  test('iOS allows portrait only, on iPhone and iPad', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(_plistArray(plist, 'UISupportedInterfaceOrientations'), ['UIInterfaceOrientationPortrait']);
    expect(_plistArray(plist, 'UISupportedInterfaceOrientations~ipad'), ['UIInterfaceOrientationPortrait']);
    expect(plist, matches(RegExp(r'<key>UIRequiresFullScreen</key>\s*<true/>')));
  });

  test('main() asks for portraitUp before runApp', () {
    final main = File('lib/main.dart').readAsStringSync();
    final lock = main.indexOf('SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])');
    expect(lock, isNonNegative);
    expect(lock, lessThan(main.indexOf('runApp(')));
  });
}
