/// A beautiful, YouTube-style video player for Flutter with gestures,
/// chapters, thumbnails and full theming.
///
/// ```dart
/// KitoPlayer(source: VideoSource.network('https://example.com/video.m3u8'));
/// ```
library;

export 'package:kito_player/src/core/chapter.dart';
export 'package:kito_player/src/core/kito_player_config.dart';
export 'package:kito_player/src/core/kito_player_controller.dart';
export 'package:kito_player/src/core/kito_player_event.dart';
export 'package:kito_player/src/core/kito_player_exception.dart';
export 'package:kito_player/src/core/kito_player_value.dart';
export 'package:kito_player/src/core/kito_position_store.dart';
export 'package:kito_player/src/core/kito_system_controls.dart';
export 'package:kito_player/src/core/thumbnail_sprite.dart';
export 'package:kito_player/src/core/video_quality.dart';
export 'package:kito_player/src/core/video_source.dart';
export 'package:kito_player/src/engine/player_engine.dart';
export 'package:kito_player/src/engine/video_player_engine.dart';
export 'package:kito_player/src/l10n/kito_player_strings.dart';
export 'package:kito_player/src/subtitles/kito_subtitle_view.dart';
export 'package:kito_player/src/subtitles/subtitle_cue.dart';
export 'package:kito_player/src/subtitles/subtitle_track.dart';
export 'package:kito_player/src/theme/kito_icons.dart';
export 'package:kito_player/src/theme/kito_player_theme.dart';
export 'package:kito_player/src/ui/fullscreen/kito_fullscreen_button.dart';
export 'package:kito_player/src/ui/gestures/kito_gesture_layer.dart';
export 'package:kito_player/src/ui/kito_player.dart';
export 'package:kito_player/src/ui/kito_player_scope.dart';
export 'package:kito_player/src/ui/kito_video_view.dart';
export 'package:kito_player/src/ui/menus/kito_chapters_sheet.dart';
export 'package:kito_player/src/ui/menus/kito_settings_sheet.dart';
export 'package:kito_player/src/ui/menus/kito_sheet.dart';
export 'package:kito_player/src/ui/menus/kito_subtitle_button.dart';
export 'package:kito_player/src/ui/overlay/kito_controls.dart';
export 'package:kito_player/src/ui/overlay/kito_play_button.dart';
export 'package:kito_player/src/ui/overlay/kito_seek_button.dart';
export 'package:kito_player/src/ui/overlay/kito_side_action.dart';
export 'package:kito_player/src/ui/overlay/kito_state_views.dart';
export 'package:kito_player/src/ui/overlay/kito_time_label.dart';
export 'package:kito_player/src/ui/overlay/kito_up_next.dart';
export 'package:kito_player/src/ui/seek_bar/kito_mini_progress_bar.dart';
export 'package:kito_player/src/ui/seek_bar/kito_seek_bar.dart';
export 'package:kito_player/src/ui/seek_bar/kito_thumbnail.dart';
