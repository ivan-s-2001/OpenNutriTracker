import 'dart:io' show Platform;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart';

/// The actual device/browser locale, independent of the app language.
String get deviceLocaleName => kIsWeb
    ? PlatformDispatcher.instance.locale.toString()
    : Platform.localeName;
