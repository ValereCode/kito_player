import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  test('la bibliothèque publique exporte l’API du lecteur', () {
    // Chaque type est référencé : la compilation échoue s'il n'est plus
    // exporté par lib/kito_player.dart.
    const exported = <Type>[
      KitoPlayer,
      KitoPlayerController,
      KitoPlayerValue,
      KitoPlayerStatus,
      KitoPlayerConfig,
      KitoPlayerEvent,
      KitoPlayerException,
      KitoPositionStore,
      KitoMemoryPositionStore,
      VideoSource,
      PlayerEngine,
      PlayerEngineState,
      VideoPlayerEngine,
      KitoPlayerTheme,
      KitoIcons,
      KitoPlayerStrings,
      KitoPlayerScope,
      KitoVideoView,
      KitoSystemControls,
      KitoControls,
      KitoPlayButton,
      KitoSeekButton,
      KitoSeekDirection,
      KitoSeekBar,
      KitoTimeLabel,
      KitoMiniProgressBar,
      KitoFullscreenButton,
      KitoLoadingIndicator,
      KitoErrorView,
      KitoGestureLayer,
      VideoQuality,
      Chapter,
      ThumbnailSprite,
      SubtitleTrack,
      SubtitleCue,
      KitoSubtitleView,
      KitoSettingsButton,
      KitoSettingsSheet,
      KitoChaptersSheet,
      KitoChapterLabel,
      KitoSubtitleButton,
      KitoSheetRow,
      KitoSheetHeader,
      KitoThumbnail,
      KitoUpNext,
    ];

    expect(exported.toSet(), hasLength(45));
  });
}
