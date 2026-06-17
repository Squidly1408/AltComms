import 'package:flutter/foundation.dart';

enum LogLevel { debug, info, warning, error }

abstract final class AppLogger {
  static void debug(String message, {Object? error, StackTrace? stack}) =>
      _log(LogLevel.debug, message, error: error, stack: stack);

  static void info(String message, {Object? error, StackTrace? stack}) =>
      _log(LogLevel.info, message, error: error, stack: stack);

  static void warning(String message, {Object? error, StackTrace? stack}) =>
      _log(LogLevel.warning, message, error: error, stack: stack);

  static void error(String message, {Object? error, StackTrace? stack}) =>
      _log(LogLevel.error, message, error: error, stack: stack);

  static void _log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stack,
  }) {
    if (!kDebugMode) return;

    final prefix = switch (level) {
      LogLevel.debug => '🔍 DEBUG',
      LogLevel.info => '✅ INFO ',
      LogLevel.warning => '⚠️  WARN ',
      LogLevel.error => '🔴 ERROR',
    };

    final timestamp = DateTime.now().toIso8601String().substring(11, 23);
    debugPrint('[$timestamp] $prefix | $message');

    if (error != null) debugPrint('  Error: $error');
    if (stack != null) debugPrint('  Stack: $stack');
  }
}
