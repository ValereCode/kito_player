import 'package:flutter/foundation.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/core/video_quality.dart';

/// Something that happened during playback, for analytics.
///
/// Listen to `KitoPlayerController.events` and forward what you need to
/// your analytics tool. The package itself never sends anything anywhere.
///
/// ```dart
/// controller.events.listen((event) {
///   switch (event) {
///     case KitoPlayEvent(isFirstPlay: true):
///       analytics.log('video_start');
///     case KitoBufferingEvent(:final duration):
///       analytics.log('rebuffer', duration.inMilliseconds);
///     case KitoPlayEvent() ||
///         KitoSeekEvent() ||
///         KitoQualityChangeEvent() ||
///         KitoCompletedEvent() ||
///         KitoErrorEvent():
///       break;
///   }
/// });
/// ```
@immutable
sealed class KitoPlayerEvent {
  const new({required this.position});

  /// Playback position when the event happened.
  final Duration position;
}

/// Playback started, or went on after a pause.
///
/// ```dart
/// controller.events.listen((event) {
///   if (event case KitoPlayEvent(isFirstPlay: true, :final position)) {
///     analytics.log('video_start', position.inSeconds);
///   }
/// });
/// ```
final class KitoPlayEvent extends KitoPlayerEvent {
  /// Creates a play event at [position].
  const new({required super.position, required this.isFirstPlay});

  /// Whether the video starts playing for the first time with this
  /// controller.
  final bool isFirstPlay;

  @override
  String toString() =>
      'KitoPlayEvent(position: $position, isFirstPlay: $isFirstPlay)';
}

/// The playback position was moved from [from] to [to].
///
/// ```dart
/// controller.events.listen((event) {
///   if (event case KitoSeekEvent(:final from, :final to)) {
///     analytics.log('seek', (to - from).inSeconds);
///   }
/// });
/// ```
final class KitoSeekEvent extends KitoPlayerEvent {
  /// Creates a seek event from [from] to [to].
  const new({required this.from, required Duration to}) : super(position: to);

  /// Position before the seek.
  final Duration from;

  /// Position after the seek, same as [position].
  Duration get to => position;

  @override
  String toString() => 'KitoSeekEvent(from: $from, to: $to)';
}

/// Playback reached the end of the video. Never sent while
/// `KitoPlayerConfig.loop` plays it in a loop.
///
/// ```dart
/// controller.events.listen((event) {
///   if (event is KitoCompletedEvent) analytics.log('video_complete');
/// });
/// ```
final class KitoCompletedEvent extends KitoPlayerEvent {
  /// Creates a completion event at [position], the end of the video.
  const new({required super.position});

  @override
  String toString() => 'KitoCompletedEvent(position: $position)';
}

/// Something failed: playback, a quality change, or loading subtitles.
///
/// Only a playback failure stops the player: then `KitoPlayerValue.error`
/// holds the same [error]. After a failed quality change, playback goes on
/// in the previous quality; after a [KitoSubtitleException], without
/// subtitles.
///
/// ```dart
/// controller.events.listen((event) {
///   if (event case KitoErrorEvent(:final error)) {
///     crashReporter.log(error.message, error.cause);
///   }
/// });
/// ```
final class KitoErrorEvent extends KitoPlayerEvent {
  /// Creates an error event for [error], at the last known [position].
  const new({required super.position, required this.error});

  /// What failed.
  final KitoPlayerException error;

  @override
  String toString() => 'KitoErrorEvent(position: $position, error: $error)';
}

/// The user, or your code, switched the video to another quality.
///
/// ```dart
/// controller.events.listen((event) {
///   if (event case KitoQualityChangeEvent(:final to)) {
///     analytics.log('quality', to?.label ?? 'auto');
///   }
/// });
/// ```
final class KitoQualityChangeEvent extends KitoPlayerEvent {
  /// Creates a quality change from [from] to [to], at [position].
  const new({required super.position, required this.from, required this.to});

  /// Quality before the change, `null` for the source's own URL.
  final VideoQuality? from;

  /// Quality after the change, `null` for the source's own URL.
  final VideoQuality? to;

  @override
  String toString() =>
      'KitoQualityChangeEvent(position: $position, from: $from, to: $to)';
}

/// Playback stopped to wait for data, then went on.
///
/// Sent when the buffering ends, with how long it lasted.
///
/// ```dart
/// controller.events.listen((event) {
///   if (event case KitoBufferingEvent(:final duration)) {
///     analytics.log('rebuffer_ms', duration.inMilliseconds);
///   }
/// });
/// ```
final class KitoBufferingEvent extends KitoPlayerEvent {
  /// Creates a buffering event that lasted [duration], ending at
  /// [position].
  const new({required super.position, required this.duration});

  /// How long playback waited for data.
  final Duration duration;

  @override
  String toString() =>
      'KitoBufferingEvent(position: $position, duration: $duration)';
}
