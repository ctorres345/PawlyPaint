import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

/// Android's adaptive icon: a 108 dp layer, of which launchers keep at least
/// the centred 66 dp circle (the safe zone) under any mask.
const _layerDp = 108.0;
const _safeZoneDp = 66.0;

/// Android 12+ splash, icon without an icon background: a 288 dp box cut to a
/// 192 dp circle.
const _splashBoxDp = 288.0;
const _splashCircleDp = 192.0;

double _inset(String xmlPath) {
  final xml = File(xmlPath).readAsStringSync();
  return double.parse(RegExp(r'<inset[\s\S]*?android:inset="(\d+(?:\.\d+)?)%"').firstMatch(xml)!.group(1)!) / 100;
}

/// Pixel distance from the centre of [image] to its farthest pixel that is not
/// fully transparent.
double _farthestOpaque(({int width, int height, ByteData rgba}) image) {
  final cx = (image.width - 1) / 2, cy = (image.height - 1) / 2;
  var farthest = 0.0;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (image.rgba.getUint8((y * image.width + x) * 4 + 3) > 0) {
        farthest = math.max(farthest, math.sqrt(math.pow(x - cx, 2) + math.pow(y - cy, 2)));
      }
    }
  }
  return farthest;
}

/// Checks that [image], drawn into a [boxDp] box minus [inset] on each side,
/// keeps every visible pixel inside the centred circle of [circleDp].
void _expectInsideCircle(({int width, int height, ByteData rgba}) image, double inset, double boxDp, double circleDp) {
  final pxPerDp = image.width / (boxDp * (1 - 2 * inset));
  final farthest = _farthestOpaque(image);
  expect(farthest, greaterThan(0), reason: 'the image has no opaque pixel');
  expect(farthest, lessThanOrEqualTo(circleDp / 2 * pxPerDp));
}

Future<({int width, int height, ByteData rgba})> _load(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  final rgba = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  return (width: image.width, height: image.height, rgba: rgba);
}

/// Mean red, green and blue of [image], each 0 to 255.
List<double> _mean(({int width, int height, ByteData rgba}) image) {
  final sum = [0.0, 0.0, 0.0];
  for (var i = 0; i < image.rgba.lengthInBytes; i += 4) {
    for (var c = 0; c < 3; c++) {
      sum[c] += image.rgba.getUint8(i + c);
    }
  }
  return [for (final v in sum) v / (image.width * image.height)];
}

/// `#RRGGBB` of the pixel at ([x], [y]).
String _hex(ByteData rgba, int width, int x, int y) {
  final i = (y * width + x) * 4;
  return '#${[0, 1, 2].map((c) => rgba.getUint8(i + c).toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';
}

void main() {
  test('app_icon.png is fully opaque, so remove_alpha_ios adds no black edge', () async {
    final icon = await _load('assets/art/app_icon/app_icon.png');
    final alpha = [for (var i = 3; i < icon.rgba.lengthInBytes; i += 4) icon.rgba.getUint8(i)];
    expect(alpha.where((a) => a != 255), isEmpty);
  });

  test('the adaptive foreground stays inside the 66 dp safe zone after the launcher inset', () async {
    final fg = await _load('assets/art/app_icon/app_icon_foreground.png');
    final inset = _inset('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml');
    _expectInsideCircle(fg, inset, _layerDp, _safeZoneDp);
  });

  test('the Android 12+ splash icon is the scaled foreground and stays inside its 192 dp circle', () async {
    final fg = await _load('assets/art/app_icon/app_icon_foreground.png');
    final splash = await _load('android/app/src/main/res/drawable-nodpi/splash_mochi.png');
    expect([splash.width, splash.height], [1152, 1152]);
    expect(_farthestOpaque(splash) / splash.width, closeTo(_farthestOpaque(fg) / fg.width, 0.01));
    _expectInsideCircle(
        splash, _inset('android/app/src/main/res/drawable/splash_icon.xml'), _splashBoxDp, _splashCircleDp);
    for (final styles in ['values-v31', 'values-night-v31']) {
      expect(
        File('android/app/src/main/res/$styles/styles.xml').readAsStringSync(),
        contains('<item name="android:windowSplashScreenAnimatedIcon">@drawable/splash_icon</item>'),
        reason: styles,
      );
    }
  });

  test('launch backgrounds match the icon tile, so no square edge shows around it', () async {
    final icon = await _load('assets/art/app_icon/app_icon.png');
    final tile = _hex(icon.rgba, icon.width, 0, 0);
    for (final path in [
      'android/app/src/main/res/drawable/launch_background.xml',
      'android/app/src/main/res/drawable-v21/launch_background.xml',
    ]) {
      expect(File(path).readAsStringSync(), contains('<color android:color="$tile" />'), reason: path);
    }
    final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard').readAsStringSync();
    final m = RegExp(r'key="backgroundColor" red="([\d.]+)" green="([\d.]+)" blue="([\d.]+)"').firstMatch(storyboard)!;
    final rgb = [1, 2, 3].map((g) => (double.parse(m.group(g)!) * 255).round()).toList();
    final want = [1, 3, 5].map((s) => int.parse(tile.substring(s, s + 2), radix: 16)).toList();
    expect(rgb, want);
  });

  test('the 1024 px iOS app icon is app_icon.png, pixel for pixel', () async {
    final icon = await _load('assets/art/app_icon/app_icon.png');
    final ios = await _load('ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png');
    expect([ios.width, ios.height], [icon.width, icon.height]);
    expect(ios.rgba.buffer.asUint8List(), icon.rgba.buffer.asUint8List());
  });

  test('Android launcher and launch images are the Mochi art, scaled', () async {
    const res = 'android/app/src/main/res';
    final icon = await _load('assets/art/app_icon/app_icon.png');
    final fg = await _load('assets/art/app_icon/app_icon_foreground.png');
    for (final (path, art, size) in [
      ('$res/drawable-xxxhdpi/ic_launcher_foreground.png', fg, 432),
      ('$res/mipmap-xxxhdpi/ic_launcher.png', icon, 192),
      ('$res/drawable-xxxhdpi/launch_mochi.png', icon, 640),
    ]) {
      final image = await _load(path);
      expect([image.width, image.height], [size, size], reason: path);
      final mean = _mean(image), artMean = _mean(art);
      for (var c = 0; c < 3; c++) {
        expect(mean[c], closeTo(artMean[c], 2), reason: '$path channel $c');
      }
    }
    for (final dir in ['drawable', 'drawable-v21']) {
      expect(
        File('$res/$dir/launch_background.xml').readAsStringSync(),
        contains('android:src="@drawable/launch_mochi"'),
        reason: dir,
      );
    }
  });

  test('iOS launch images are the icon art at 200, 400 and 600 px', () async {
    const dir = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
    final icon = await _load('assets/art/app_icon/app_icon.png');
    final tile = _hex(icon.rgba, icon.width, 0, 0);
    final iconMean = _mean(icon);
    for (final (name, size) in [('LaunchImage.png', 200), ('LaunchImage@2x.png', 400), ('LaunchImage@3x.png', 600)]) {
      final image = await _load('$dir/$name');
      expect([image.width, image.height], [size, size], reason: name);
      expect(_hex(image.rgba, image.width, 0, 0), tile, reason: name);
      final mean = _mean(image);
      for (var c = 0; c < 3; c++) {
        expect(mean[c], closeTo(iconMean[c], 2), reason: '$name channel $c');
      }
    }
  });
}
