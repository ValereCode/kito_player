import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/core/video_quality.dart';
import 'package:kito_player/src/subtitles/subtitle_cue.dart';
import 'package:kito_player/src/subtitles/subtitle_track.dart';

/// Where a player is in its lifecycle. See [KitoPlayerValue.status].
///
/// ```dart
/// ValueListenableBuilder<KitoPlayerValue>(
///   valueListenable: controller,
///   builder: (context, value, _) => switch (value.status) {
///     KitoPlayerStatus.completed => const Text('Thanks for watching'),
///     KitoPlayerStatus.error => const Text('Playback failed'),
///     _ => const SizedBox.shrink(),
///   },
/// );
/// ```
enum KitoPlayerStatus {
  /// Created, not initialized yet.
  idle,

  /// Opening the source.
  loading,

  /// Loaded and waiting at its start position: playback has not begun yet.
  ready,

  /// Playing.
  playing,

  /// Paused after playback had started.
  paused,

  /// Waiting for data before playback can go on.
  buffering,

  /// Reached the end of the video.
  completed,

  /// Failed. [KitoPlayerValue.error] tells why.
  error,
}

/// Immutable snapshot of a player's state, exposed by
/// `KitoPlayerController.value`.
///
/// A new value is published each time something changes, including the
/// [position] several times per second during playback. Widgets that only
/// care about the [status] should not rebuild on every position change.
///
/// ```dart
/// // Read it once…
/// if (controller.value.isPlaying) await controller.pause();
///
/// // …or rebuild with it.
/// ValueListenableBuilder<KitoPlayerValue>(
///   valueListenable: controller,
///   builder: (context, value, _) =>
///       Text('${value.position.inSeconds} / ${value.duration.inSeconds} s'),
/// );
/// ```
@immutable
class KitoPlayerValue {
  /// Creates a state snapshot. The defaults describe a player that has not
  /// been initialized yet.
  const new({
    this.status = KitoPlayerStatus.idle,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.buffered = Duration.zero,
    this.speed = 1,
    this.volume = 1,
    this.size = Size.zero,
    this.error,
    this.isFullscreen = false,
    this.isZoomed = false,
    this.quality,
    this.subtitle,
    this.subtitleCue,
  });

  /// Lifecycle status of the player.
  final KitoPlayerStatus status;

  /// Current playback position.
  final Duration position;

  /// Total length of the video, [Duration.zero] until it is known.
  final Duration duration;

  /// End of the loaded part of the video around [position].
  final Duration buffered;

  /// Playback speed, 1 being normal speed.
  final double speed;

  /// Volume of the player, from 0 (muted) to 1.
  final double volume;

  /// Size of the video frames in pixels, [Size.zero] until it is known.
  final Size size;

  /// Why playback failed, when [status] is [KitoPlayerStatus.error].
  final KitoPlayerException? error;

  /// Whether the player is shown full screen.
  final bool isFullscreen;

  /// Whether the video fills the player, cropping its edges, instead of
  /// fitting inside it.
  final bool isZoomed;

  /// Version of the video being played, or `null` for the source's own URL,
  /// shown as « Auto ».
  final VideoQuality? quality;

  /// Subtitle track shown, or `null` when subtitles are off.
  final SubtitleTrack? subtitle;

  /// Subtitle showing at [position], or `null` when there is none.
  final SubtitleCue? subtitleCue;

  /// Whether the video is loaded and can be played or sought.
  bool get isInitialized => switch (status) {
    KitoPlayerStatus.idle ||
    KitoPlayerStatus.loading ||
    KitoPlayerStatus.error => false,
    KitoPlayerStatus.ready ||
    KitoPlayerStatus.playing ||
    KitoPlayerStatus.paused ||
    KitoPlayerStatus.buffering ||
    KitoPlayerStatus.completed => true,
  };

  /// Whether the video is playing right now.
  bool get isPlaying => status == KitoPlayerStatus.playing;

  /// Whether playback failed.
  bool get hasError => error != null;

  /// Width divided by height of the video frames, or `null` while [size] is
  /// unknown.
  double? get aspectRatio => size.isEmpty ? null : size.width / size.height;

  /// Returns a copy of this value with the given fields replaced.
  ///
  /// Passing `null` keeps a nullable field as it is: use `clearError`,
  /// `clearQuality`, `clearSubtitle` or `clearSubtitleCue` to remove it.
  KitoPlayerValue copyWith({
    KitoPlayerStatus? status,
    Duration? position,
    Duration? duration,
    Duration? buffered,
    double? speed,
    double? volume,
    Size? size,
    KitoPlayerException? error,
    bool clearError = false,
    bool? isFullscreen,
    bool? isZoomed,
    VideoQuality? quality,
    bool clearQuality = false,
    SubtitleTrack? subtitle,
    bool clearSubtitle = false,
    SubtitleCue? subtitleCue,
    bool clearSubtitleCue = false,
  }) {
    return KitoPlayerValue(
      status: status ?? this.status,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      buffered: buffered ?? this.buffered,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      size: size ?? this.size,
      error: clearError ? null : error ?? this.error,
      isFullscreen: isFullscreen ?? this.isFullscreen,
      isZoomed: isZoomed ?? this.isZoomed,
      quality: clearQuality ? null : quality ?? this.quality,
      subtitle: clearSubtitle ? null : subtitle ?? this.subtitle,
      subtitleCue: clearSubtitleCue ? null : subtitleCue ?? this.subtitleCue,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KitoPlayerValue &&
      other.status == status &&
      other.position == position &&
      other.duration == duration &&
      other.buffered == buffered &&
      other.speed == speed &&
      other.volume == volume &&
      other.size == size &&
      other.error == error &&
      other.isFullscreen == isFullscreen &&
      other.isZoomed == isZoomed &&
      other.quality == quality &&
      other.subtitle == subtitle &&
      other.subtitleCue == subtitleCue;

  @override
  int get hashCode => Object.hash(
    status,
    position,
    duration,
    buffered,
    speed,
    volume,
    size,
    error,
    isFullscreen,
    isZoomed,
    quality,
    subtitle,
    subtitleCue,
  );

  @override
  String toString() =>
      'KitoPlayerValue(status: ${status.name}, position: $position, '
      'duration: $duration, buffered: $buffered, speed: $speed, '
      'volume: $volume, size: $size, error: $error, '
      'isFullscreen: $isFullscreen, isZoomed: $isZoomed, '
      'quality: $quality, subtitle: $subtitle)';
}
