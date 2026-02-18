// lib/utils/logger.dart
import 'package:logger/logger.dart';
import 'package:flutter/foundation.dart';

class AppLogger {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      printTime: true,
    ),
    // Only log in debug mode
    level: kDebugMode ? Level.debug : Level.error,
  );

  static void d(String message, [dynamic error]) {
    if (kDebugMode) {
      _logger.d(message, error: error, stackTrace: StackTrace.current);
    }
  }

  static void i(String message, [dynamic error]) {
    _logger.i(message, error: error, stackTrace: StackTrace.current);
  }

  static void w(String message, [dynamic error]) {
    _logger.w(message, error: error, stackTrace: StackTrace.current);
  }

  static void e(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.e(
      message,
      error: error,
      stackTrace: stackTrace ?? StackTrace.current,
    );
  }

  static void v(String message, [dynamic error]) {
    if (kDebugMode) {
      _logger.v(message, error: error, stackTrace: StackTrace.current);
    }
  }
}
