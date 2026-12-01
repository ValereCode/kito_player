import 'dart:developer' as developer;

/// Receives one log line.
typedef KitoLogSink = void Function(String message);

/// Internal logger, switched on by `KitoPlayerConfig.debugLogs`.
///
/// Messages are built lazily, so that a disabled logger costs nothing.
class KitoLogger {
  /// Creates a logger that writes to [sink], the debug console by default,
  /// only when [enabled] is true.
  new({required this.enabled, KitoLogSink? sink})
    : _sink = sink ?? _writeToConsole;

  /// Whether messages are written at all.
  final bool enabled;

  final KitoLogSink _sink;

  /// Writes the message returned by [message], when the logger is enabled.
  void log(String Function() message) {
    if (enabled) _sink(message());
  }

  static void _writeToConsole(String message) =>
      developer.log(message, name: 'kito_player');
}
