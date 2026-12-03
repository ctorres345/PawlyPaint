import 'package:flutter/services.dart' show appFlavor;

/// True in the Google Play build (`--flavor store`). That build has its own
/// app id and leaves out fan art and the private gift course.
const isStoreBuild = appFlavor == 'store';

/// True in a `--flavor sideload` build, the only one pubspec.yaml gives the
/// `assets/sideload/` PNGs. A build with no flavor (web, `flutter test`, an
/// iPhone hot restart) has none of them.
const isSideloadBuild = appFlavor == 'sideload';
