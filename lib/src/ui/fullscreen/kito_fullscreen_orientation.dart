import 'package:kito_player/src/core/kito_player_config.dart';
import 'package:kito_player/src/core/kito_player_value.dart';

/// Whether full screen shows the video of [value] in landscape: when it is
/// wider than tall or, before its size is known, when [config]'s ratio is.
///
/// `KitoPlayer` turns the device by this rule, and `KitoControls` follows it
/// to place the side actions of a vertical video.
bool kitoFullscreenIsLandscape(
  KitoPlayerValue value,
  KitoPlayerConfig config,
) => (value.aspectRatio ?? config.aspectRatio) > 1;
