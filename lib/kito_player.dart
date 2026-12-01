/// A beautiful, YouTube-style video player for Flutter with gestures,
/// chapters, thumbnails and full theming.
///
/// ```dart
/// KitoPlayer(source: VideoSource.network('https://example.com/video.m3u8'));
/// ```
library;

export 'package:kito_player/src/core/kito_player_config.dart';
export 'package:kito_player/src/core/kito_player_controller.dart';
export 'package:kito_player/src/core/kito_player_event.dart';
export 'package:kito_player/src/core/kito_player_exception.dart';
export 'package:kito_player/src/core/kito_player_value.dart';
export 'package:kito_player/src/core/kito_position_store.dart';
export 'package:kito_player/src/core/video_source.dart';
export 'package:kito_player/src/engine/player_engine.dart';
export 'package:kito_player/src/engine/video_player_engine.dart';
export 'package:kito_player/src/l10n/kito_player_strings.dart';
export 'package:kito_player/src/theme/kito_player_theme.dart';
export 'package:kito_player/src/ui/kito_player.dart';
export 'package:kito_player/src/ui/kito_player_scope.dart';
export 'package:kito_player/src/ui/kito_video_view.dart';
