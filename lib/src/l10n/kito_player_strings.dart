import 'package:flutter/widgets.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';

/// Texts of the player: messages, and the labels that screen readers
/// announce for each button.
///
/// The player widgets take every text from here. Pass your own to
/// `KitoPlayer.strings` to reword or translate them:
///
/// ```dart
/// KitoPlayer(
///   source: source,
///   strings: const KitoPlayerStrings(play: 'Lecture', retry: 'Réessayer'),
/// );
/// ```
@immutable
class KitoPlayerStrings {
  /// Creates the texts of the player. Every text has an English default.
  const new({
    this.play = 'Play',
    this.pause = 'Pause',
    this.replay = 'Replay',
    this.retry = 'Retry',
    this.loading = 'Loading video',
    this.seekBackward = 'Rewind',
    this.seekForward = 'Fast forward',
    this.seekBar = 'Video progress',
    this.enterFullscreen = 'Full screen',
    this.exitFullscreen = 'Exit full screen',
    this.networkError = 'Unable to load the video. Check your connection.',
    this.sourceNotFoundError = 'This video is unavailable.',
    this.unsupportedFormatError =
        'This video format is not supported on this device.',
    this.playbackError = 'Something went wrong while playing this video.',
  });

  /// Texts in effect at [context]: the ones of the nearest
  /// `KitoPlayerScope` (set by `KitoPlayer.strings`), else the defaults.
  factory of(BuildContext context) =>
      KitoPlayerScope.maybeOf(context)?.strings ?? const KitoPlayerStrings();

  /// Label of the play button.
  final String play;

  /// Label of the pause button.
  final String pause;

  /// Label of the button that starts the video over from its end.
  final String replay;

  /// Label of the button that loads the video again after an error.
  final String retry;

  /// Announced while the video loads.
  final String loading;

  /// Label of the button that moves playback backward.
  final String seekBackward;

  /// Label of the button that moves playback forward.
  final String seekForward;

  /// Label of the progress bar.
  final String seekBar;

  /// Label of the button that enters full screen.
  final String enterFullscreen;

  /// Label of the button that leaves full screen.
  final String exitFullscreen;

  /// Message for a [KitoNetworkException].
  final String networkError;

  /// Message for a [KitoSourceNotFoundException].
  final String sourceNotFoundError;

  /// Message for a [KitoUnsupportedFormatException].
  final String unsupportedFormatError;

  /// Message for a [KitoPlaybackException].
  final String playbackError;

  /// Short message telling users what went wrong with [error].
  String errorMessage(KitoPlayerException error) => switch (error) {
    KitoNetworkException() => networkError,
    KitoSourceNotFoundException() => sourceNotFoundError,
    KitoUnsupportedFormatException() => unsupportedFormatError,
    KitoPlaybackException() => playbackError,
  };

  @override
  bool operator ==(Object other) =>
      other is KitoPlayerStrings &&
      other.play == play &&
      other.pause == pause &&
      other.replay == replay &&
      other.retry == retry &&
      other.loading == loading &&
      other.seekBackward == seekBackward &&
      other.seekForward == seekForward &&
      other.seekBar == seekBar &&
      other.enterFullscreen == enterFullscreen &&
      other.exitFullscreen == exitFullscreen &&
      other.networkError == networkError &&
      other.sourceNotFoundError == sourceNotFoundError &&
      other.unsupportedFormatError == unsupportedFormatError &&
      other.playbackError == playbackError;

  @override
  int get hashCode => Object.hash(
    play,
    pause,
    replay,
    retry,
    loading,
    seekBackward,
    seekForward,
    seekBar,
    enterFullscreen,
    exitFullscreen,
    networkError,
    sourceNotFoundError,
    unsupportedFormatError,
    playbackError,
  );
}
