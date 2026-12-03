import 'package:flutter/widgets.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';

/// Texts of the player: messages, and the labels that screen readers
/// announce for each button.
///
/// The player widgets take every text from here. English and French are
/// built in, as [KitoPlayerStrings.en] and [KitoPlayerStrings.fr]: the
/// player picks the language of the app's `Localizations`, and English for
/// any other. Pass your own texts to `KitoPlayer.strings` to reword or
/// translate them:
///
/// ```dart
/// KitoPlayer(
///   source: source,
///   strings: const KitoPlayerStrings(
///     play: 'Reproducir',
///     pause: 'Pausa',
///     retry: 'Reintentar',
///   ),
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
    this.seekSeconds = _seekSeconds,
    this.speedValue = _speedValue,
    this.zoomToFill = 'Zoomed to fill',
    this.zoomToFit = 'Original',
    this.settings = 'Settings',
    this.quality = 'Quality',
    this.qualityAuto = _qualityAuto,
    this.speed = 'Playback speed',
    this.speedNormal = 'Normal',
    this.speedOption = _speedOption,
    this.speedDown = 'Slower',
    this.speedUp = 'Faster',
    this.subtitles = 'Subtitles',
    this.subtitlesOff = 'Off',
    this.back = 'Back',
    this.closeMenu = 'Close',
    this.chapters = 'Chapters',
    this.upNext = 'Up next',
    this.playNext = 'Play next video',
    this.cancel = 'Cancel',
    this.subtitleError = 'Unable to load the subtitles.',
    this.networkError = 'Unable to load the video. Check your connection.',
    this.sourceNotFoundError = 'This video is unavailable.',
    this.unsupportedFormatError =
        'This video format is not supported on this device.',
    this.playbackError = 'Something went wrong while playing this video.',
  });

  /// Texts in effect at [context]: the ones of the nearest
  /// `KitoPlayerScope` (set by `KitoPlayer.strings`), else the built-in
  /// texts for the language of the app's `Localizations`.
  factory of(BuildContext context) =>
      KitoPlayerScope.maybeOf(context)?.strings ??
      forLocale(Localizations.maybeLocaleOf(context));

  /// The English texts, the defaults.
  static const KitoPlayerStrings en = KitoPlayerStrings();

  /// The French texts.
  static const KitoPlayerStrings fr = KitoPlayerStrings(
    // `pause` is the same word in French: it keeps the English default.
    play: 'Lecture',
    replay: 'Revoir',
    retry: 'Réessayer',
    loading: 'Chargement de la vidéo',
    seekBackward: 'Retour rapide',
    seekForward: 'Avance rapide',
    seekBar: 'Progression de la vidéo',
    enterFullscreen: 'Plein écran',
    exitFullscreen: 'Quitter le plein écran',
    speedValue: _frenchSpeedValue,
    zoomToFill: 'Zoom pour remplir',
    zoomToFit: 'Taille d’origine',
    settings: 'Paramètres',
    quality: 'Qualité',
    speed: 'Vitesse de lecture',
    speedNormal: 'Normale',
    speedOption: _frenchSpeedOption,
    speedDown: 'Plus lent',
    speedUp: 'Plus rapide',
    subtitles: 'Sous-titres',
    subtitlesOff: 'Désactivés',
    back: 'Retour',
    closeMenu: 'Fermer',
    chapters: 'Chapitres',
    upNext: 'À suivre',
    playNext: 'Lancer la vidéo suivante',
    cancel: 'Annuler',
    subtitleError: 'Impossible de charger les sous-titres.',
    networkError: 'Impossible de charger la vidéo. Vérifiez votre connexion.',
    sourceNotFoundError: 'Cette vidéo n’est pas disponible.',
    unsupportedFormatError:
        'Ce format vidéo n’est pas pris en charge sur cet appareil.',
    playbackError: 'Un problème est survenu pendant la lecture de la vidéo.',
  );

  /// The built-in texts, by language code. To contribute a language, add
  /// its texts beside [en] and [fr], and list them here.
  static const Map<String, KitoPlayerStrings> builtIn = {'en': en, 'fr': fr};

  /// The built-in texts for the language of [locale], or [en] when that
  /// language is not built in.
  static KitoPlayerStrings forLocale(Locale? locale) =>
      builtIn[locale?.languageCode] ?? en;

  static String _seekSeconds(int seconds) =>
      seconds < 0 ? '−${-seconds} s' : '+$seconds s';

  static String _qualityAuto(String? resolution) =>
      resolution == null ? 'Auto' : 'Auto ($resolution)';

  static String _speedOption(double speed) => speed == speed.roundToDouble()
      ? speed.toStringAsFixed(1)
      : speed.toString();

  static String _speedValue(double speed) {
    final value = speed == speed.roundToDouble()
        ? speed.round().toString()
        : speed.toString();
    return '${value}x';
  }

  // French writes decimals with a comma: 1,5x, 0,25.
  static String _frenchSpeedOption(double speed) =>
      _speedOption(speed).replaceAll('.', ',');

  static String _frenchSpeedValue(double speed) =>
      _speedValue(speed).replaceAll('.', ',');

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

  /// How far double taps moved playback, from the seconds skipped, negative
  /// backward. Shown beside the ripple: `+10 s`, `−20 s`…
  final String Function(int seconds) seekSeconds;

  /// A playback speed, as shown while the video is long pressed: `2x`,
  /// `1.5x`…
  final String Function(double speed) speedValue;

  /// Shown when a pinch makes the video fill the screen.
  final String zoomToFill;

  /// Shown when a pinch makes the whole video fit the screen again.
  final String zoomToFit;

  /// Label of the button that opens the settings menu.
  final String settings;

  /// Quality entry of the settings menu.
  final String quality;

  /// Automatic quality, with the resolution playing when known: `Auto`,
  /// `Auto (720p)`.
  final String Function(String? resolution) qualityAuto;

  /// Speed entry of the settings menu.
  final String speed;

  /// Name of the normal speed, 1, shown under its shortcut in the speed
  /// menu.
  final String speedNormal;

  /// A speed shortcut of the speed menu: `0.25`, `1.0`, `1.5`…
  final String Function(double speed) speedOption;

  /// Label of the button that lowers the speed by one step.
  final String speedDown;

  /// Label of the button that raises the speed by one step.
  final String speedUp;

  /// Subtitles entry of the settings menu, and label of the subtitles
  /// button.
  final String subtitles;

  /// Choice that turns subtitles off.
  final String subtitlesOff;

  /// Label of the button that goes back to the previous menu.
  final String back;

  /// Announced on the area that closes a menu.
  final String closeMenu;

  /// Title of the chapters menu.
  final String chapters;

  /// Shown above the countdown to the next video.
  final String upNext;

  /// Label of the button that starts the next video at once.
  final String playNext;

  /// Label of the button that cancels the countdown to the next video.
  final String cancel;

  /// Message for a [KitoSubtitleException].
  final String subtitleError;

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
    KitoSubtitleException() => subtitleError,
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
      other.seekSeconds == seekSeconds &&
      other.speedValue == speedValue &&
      other.zoomToFill == zoomToFill &&
      other.zoomToFit == zoomToFit &&
      other.settings == settings &&
      other.quality == quality &&
      other.qualityAuto == qualityAuto &&
      other.speed == speed &&
      other.speedNormal == speedNormal &&
      other.speedOption == speedOption &&
      other.speedDown == speedDown &&
      other.speedUp == speedUp &&
      other.subtitles == subtitles &&
      other.subtitlesOff == subtitlesOff &&
      other.back == back &&
      other.closeMenu == closeMenu &&
      other.chapters == chapters &&
      other.upNext == upNext &&
      other.playNext == playNext &&
      other.cancel == cancel &&
      other.subtitleError == subtitleError &&
      other.networkError == networkError &&
      other.sourceNotFoundError == sourceNotFoundError &&
      other.unsupportedFormatError == unsupportedFormatError &&
      other.playbackError == playbackError;

  @override
  int get hashCode => Object.hashAll([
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
    seekSeconds,
    speedValue,
    zoomToFill,
    zoomToFit,
    settings,
    quality,
    qualityAuto,
    speed,
    speedNormal,
    speedOption,
    speedDown,
    speedUp,
    subtitles,
    subtitlesOff,
    back,
    closeMenu,
    chapters,
    upNext,
    playNext,
    cancel,
    subtitleError,
    networkError,
    sourceNotFoundError,
    unsupportedFormatError,
    playbackError,
  ]);
}
