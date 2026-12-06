import 'package:flutter/foundation.dart';

/// How long the position must stand still, while the player says it plays,
/// before a stall reported on Android is believed. See [isWaitingForData].
const videoPlayerStallDelay = Duration(milliseconds: 500);

/// Whether playback really waits for data, from what `video_player` reports.
///
/// On Android, `video_player` can keep reporting buffering while the video
/// plays: the start of a stall reaches it, not always its end. Trusted as
/// is, the player would show its spinner over a playing video, and keep it
/// animating. So, on Android, a reported stall is believed when:
///
/// - nothing is loaded past [position] ([bufferedEnd] is the end of the
///   loaded range around it);
/// - or playback is wanted ([wantsToPlay], asked by the controller) but the
///   native player does not play ([isPlaying]);
/// - or the native player says it plays, yet the position has stood still
///   for [videoPlayerStallDelay] ([sinceLastAdvance]).
///
/// Other platforms report buffering faithfully, and at the end of the video
/// there is nothing left to wait for.
bool isWaitingForData({
  required bool reported,
  required bool wantsToPlay,
  required bool isPlaying,
  required Duration position,
  required Duration duration,
  required Duration bufferedEnd,
  required Duration sinceLastAdvance,
  required TargetPlatform platform,
}) {
  if (!reported) return false;
  if (platform != TargetPlatform.android) return true;
  if (duration > Duration.zero && position >= duration) return false;
  if (position >= bufferedEnd) return true;
  if (!wantsToPlay) return false;
  if (!isPlaying) return true;
  return sinceLastAdvance >= videoPlayerStallDelay;
}
