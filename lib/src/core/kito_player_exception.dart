import 'package:flutter/foundation.dart';

/// Why the player could not load or play a video.
///
/// The player does not throw these: it stores them in
/// `KitoPlayerValue.error` and sends a `KitoErrorEvent`. Switch on the
/// subtype to react to each kind of failure:
///
/// ```dart
/// final hint = switch (controller.value.error) {
///   KitoNetworkException() => 'Check your connection',
///   KitoSourceNotFoundException() => 'This video no longer exists',
///   KitoUnsupportedFormatException() => 'Format not supported',
///   KitoPlaybackException() => 'Playback failed',
///   null => null,
/// };
/// ```
///
/// Engines classify native errors as well as they can: the platforms do not
/// always tell a network failure from a missing file.
@immutable
sealed class KitoPlayerException implements Exception {
  const new(this.message, {this.cause});

  /// Technical description, in English, meant for logs.
  ///
  /// Show `KitoPlayerStrings.errorMessage` to users instead.
  final String message;

  /// The underlying error reported by the engine, when there is one.
  final Object? cause;
}

/// The video could not be downloaded: no connection, timeout, or a server
/// error.
final class KitoNetworkException extends KitoPlayerException {
  /// Creates a network failure described by [message].
  const new(super.message, {super.cause});

  @override
  String toString() => 'KitoNetworkException: $message';
}

/// The video does not exist: missing file or asset, unknown URL, or an
/// invalid address.
final class KitoSourceNotFoundException extends KitoPlayerException {
  /// Creates a missing-source failure described by [message].
  const new(super.message, {super.cause});

  @override
  String toString() => 'KitoSourceNotFoundException: $message';
}

/// The video was found but its container or codec cannot be decoded on this
/// device.
final class KitoUnsupportedFormatException extends KitoPlayerException {
  /// Creates an unsupported-format failure described by [message].
  const new(super.message, {super.cause});

  @override
  String toString() => 'KitoUnsupportedFormatException: $message';
}

/// Any other playback failure.
final class KitoPlaybackException extends KitoPlayerException {
  /// Creates a playback failure described by [message].
  const new(super.message, {super.cause});

  @override
  String toString() => 'KitoPlaybackException: $message';
}
