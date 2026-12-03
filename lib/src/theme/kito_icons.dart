import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

/// The icons of the player, each one replaceable.
///
/// A `KitoPlayerTheme` carries a set in its `icons`. Replace a few of them,
/// or all, for instance with your own icon font:
///
/// ```dart
/// KitoPlayerTheme(
///   icons: const KitoIcons(
///     fullscreen: Icons.open_in_full_rounded,
///     exitFullscreen: Icons.close_fullscreen_rounded,
///   ),
/// );
/// ```
///
/// The play button morphs between [play] and [pause] with the Material
/// animation while both are the defaults; with your own icons, it fades from
/// one to the other.
@immutable
class KitoIcons {
  /// Creates a set of icons. Every icon has a rounded Material default.
  const new({
    this.play = Icons.play_arrow_rounded,
    this.pause = Icons.pause_rounded,
    this.replay = Icons.replay_rounded,
    this.seekBackward10 = Icons.replay_10_rounded,
    this.seekForward10 = Icons.forward_10_rounded,
    this.seekBackward = Icons.fast_rewind_rounded,
    this.seekForward = Icons.fast_forward_rounded,
    this.seekChevron = Icons.play_arrow_rounded,
    this.speedBoost = Icons.fast_forward_rounded,
    this.fullscreen = Icons.fullscreen_rounded,
    this.exitFullscreen = Icons.fullscreen_exit_rounded,
    this.settings = Icons.settings_outlined,
    this.quality = Icons.high_quality_outlined,
    this.speed = Icons.slow_motion_video_rounded,
    this.subtitles = Icons.closed_caption_outlined,
    this.subtitlesOn = Icons.closed_caption,
    this.subtitlesOff = Icons.closed_caption_off_outlined,
    this.next = Icons.skip_next_rounded,
    this.back = Icons.arrow_back_rounded,
    this.selected = Icons.check_rounded,
    this.more = Icons.chevron_right_rounded,
    this.decrease = Icons.remove_rounded,
    this.increase = Icons.add_rounded,
    this.error = Icons.error_outline_rounded,
    this.retry = Icons.refresh_rounded,
    this.brightnessLow = Icons.brightness_low_rounded,
    this.brightnessMedium = Icons.brightness_medium_rounded,
    this.brightnessHigh = Icons.brightness_high_rounded,
    this.volumeOff = Icons.volume_off_rounded,
    this.volumeDown = Icons.volume_down_rounded,
    this.volumeUp = Icons.volume_up_rounded,
  });

  /// Play button, while the video is paused.
  final IconData play;

  /// Play button, while the video plays.
  final IconData pause;

  /// Play button, at the end of the video.
  final IconData replay;

  /// Backward button, when the seek step is 10 s.
  final IconData seekBackward10;

  /// Forward button, when the seek step is 10 s.
  final IconData seekForward10;

  /// Backward button, for any other seek step.
  final IconData seekBackward;

  /// Forward button, for any other seek step.
  final IconData seekForward;

  /// Arrows lighting up in turn beside the double-tap ripple. They point
  /// forward; backward, they are mirrored.
  final IconData seekChevron;

  /// Beside the speed shown while the video is long pressed.
  final IconData speedBoost;

  /// Button that enters full screen.
  final IconData fullscreen;

  /// Button that leaves full screen.
  final IconData exitFullscreen;

  /// Button that opens the settings menu.
  final IconData settings;

  /// Quality entry of the settings menu.
  final IconData quality;

  /// Speed entry of the settings menu.
  final IconData speed;

  /// Subtitles entry of the settings menu.
  final IconData subtitles;

  /// Subtitles button, while subtitles show.
  final IconData subtitlesOn;

  /// Subtitles button, while subtitles are off.
  final IconData subtitlesOff;

  /// « Up next » button of the end screen.
  final IconData next;

  /// Goes back from a sub-menu.
  final IconData back;

  /// Marks the current choice of a menu.
  final IconData selected;

  /// Says that a menu entry opens another menu, or that a label opens a
  /// list.
  final IconData more;

  /// Lowers the speed by one step.
  final IconData decrease;

  /// Raises the speed by one step.
  final IconData increase;

  /// Error screen.
  final IconData error;

  /// « Retry » button of the error screen.
  final IconData retry;

  /// Brightness gauge, under a third.
  final IconData brightnessLow;

  /// Brightness gauge, between a third and two thirds.
  final IconData brightnessMedium;

  /// Brightness gauge, above two thirds.
  final IconData brightnessHigh;

  /// Volume gauge, muted.
  final IconData volumeOff;

  /// Volume gauge, under half.
  final IconData volumeDown;

  /// Volume gauge, from half.
  final IconData volumeUp;

  List<IconData> get _all => [
    play,
    pause,
    replay,
    seekBackward10,
    seekForward10,
    seekBackward,
    seekForward,
    seekChevron,
    speedBoost,
    fullscreen,
    exitFullscreen,
    settings,
    quality,
    speed,
    subtitles,
    subtitlesOn,
    subtitlesOff,
    next,
    back,
    selected,
    more,
    decrease,
    increase,
    error,
    retry,
    brightnessLow,
    brightnessMedium,
    brightnessHigh,
    volumeOff,
    volumeDown,
    volumeUp,
  ];

  @override
  bool operator ==(Object other) =>
      other is KitoIcons && listEquals(other._all, _all);

  @override
  int get hashCode => Object.hashAll(_all);
}
