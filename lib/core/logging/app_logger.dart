import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Logger tunggal dengan tag "JQ" agar mudah dicari di logcat.
abstract final class AppLogger {
  static const String tag = 'JQ';

  static void info(String message) {
    debugPrint('[$tag] $message');
    developer.log(message, name: tag);
  }

  static void error(String message, Object error, StackTrace stack) {
    debugPrint('[$tag] $message: $error\n$stack');
    developer.log(message, name: tag, error: error, stackTrace: stack);
  }
}
