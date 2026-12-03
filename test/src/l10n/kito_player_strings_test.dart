import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

String _otherSeconds(int seconds) => '$seconds';

String _otherSpeed(double speed) => '×$speed';

String _otherAuto(String? resolution) => 'Automatique';

void main() {
  const strings = KitoPlayerStrings();

  test('les textes par défaut sont en anglais', () {
    expect(strings.play, 'Play');
    expect(strings.pause, 'Pause');
    expect(strings.replay, 'Replay');
    expect(strings.retry, 'Retry');
    expect(strings.loading, 'Loading video');
    expect(strings.seekBackward, 'Rewind');
    expect(strings.seekForward, 'Fast forward');
    expect(strings.seekBar, 'Video progress');
    expect(strings.enterFullscreen, 'Full screen');
    expect(strings.exitFullscreen, 'Exit full screen');
    expect(strings.zoomToFill, 'Zoomed to fill');
    expect(strings.zoomToFit, 'Original');
    expect(strings.settings, 'Settings');
    expect(strings.quality, 'Quality');
    expect(strings.qualityAuto(null), 'Auto');
    expect(strings.qualityAuto('720p'), 'Auto (720p)');
    expect(strings.speed, 'Playback speed');
    expect(strings.speedNormal, 'Normal');
    expect(strings.speedOption(1), '1.0');
    expect(strings.speedOption(0.25), '0.25');
    expect(strings.speedOption(1.5), '1.5');
    expect(strings.speedDown, 'Slower');
    expect(strings.speedUp, 'Faster');
    expect(strings.subtitles, 'Subtitles');
    expect(strings.subtitlesOff, 'Off');
    expect(strings.back, 'Back');
    expect(strings.closeMenu, 'Close');
    expect(strings.chapters, 'Chapters');
    expect(strings.upNext, 'Up next');
    expect(strings.playNext, 'Play next video');
    expect(strings.cancel, 'Cancel');
  });

  test('seekSeconds et speedValue mettent en forme les valeurs des gestes', () {
    expect(strings.seekSeconds(10), '+10 s');
    expect(strings.seekSeconds(30), '+30 s');
    expect(strings.seekSeconds(-20), '−20 s');
    expect(strings.speedValue(2), '2x');
    expect(strings.speedValue(1.5), '1.5x');
    expect(strings.speedValue(0.25), '0.25x');
  });

  test('errorMessage donne le message de chaque type d’erreur', () {
    expect(
      strings.errorMessage(const KitoNetworkException('x')),
      strings.networkError,
    );
    expect(
      strings.errorMessage(const KitoSourceNotFoundException('x')),
      strings.sourceNotFoundError,
    );
    expect(
      strings.errorMessage(const KitoUnsupportedFormatException('x')),
      strings.unsupportedFormatError,
    );
    expect(
      strings.errorMessage(const KitoPlaybackException('x')),
      strings.playbackError,
    );
    expect(
      strings.errorMessage(const KitoSubtitleException('x')),
      strings.subtitleError,
    );
  });

  test('== et hashCode tiennent compte de chaque texte', () {
    expect(
      const KitoPlayerStrings(play: 'Lecture').hashCode,
      isNot(strings.hashCode),
    );
    // Construite à l'exécution : teste vraiment `==`, pas l'identité.
    KitoPlayerStrings withPlay(String play) => KitoPlayerStrings(play: play);
    expect(withPlay('Lecture'), const KitoPlayerStrings(play: 'Lecture'));
    expect(
      withPlay('Lecture').hashCode,
      const KitoPlayerStrings(play: 'Lecture').hashCode,
    );

    const variants = [
      KitoPlayerStrings(play: '-'),
      KitoPlayerStrings(pause: '-'),
      KitoPlayerStrings(replay: '-'),
      KitoPlayerStrings(retry: '-'),
      KitoPlayerStrings(loading: '-'),
      KitoPlayerStrings(seekBackward: '-'),
      KitoPlayerStrings(seekForward: '-'),
      KitoPlayerStrings(seekBar: '-'),
      KitoPlayerStrings(enterFullscreen: '-'),
      KitoPlayerStrings(exitFullscreen: '-'),
      KitoPlayerStrings(seekSeconds: _otherSeconds),
      KitoPlayerStrings(speedValue: _otherSpeed),
      KitoPlayerStrings(zoomToFill: '-'),
      KitoPlayerStrings(zoomToFit: '-'),
      KitoPlayerStrings(settings: '-'),
      KitoPlayerStrings(quality: '-'),
      KitoPlayerStrings(qualityAuto: _otherAuto),
      KitoPlayerStrings(speed: '-'),
      KitoPlayerStrings(speedNormal: '-'),
      KitoPlayerStrings(speedOption: _otherSpeed),
      KitoPlayerStrings(speedDown: '-'),
      KitoPlayerStrings(speedUp: '-'),
      KitoPlayerStrings(subtitles: '-'),
      KitoPlayerStrings(subtitlesOff: '-'),
      KitoPlayerStrings(back: '-'),
      KitoPlayerStrings(closeMenu: '-'),
      KitoPlayerStrings(chapters: '-'),
      KitoPlayerStrings(upNext: '-'),
      KitoPlayerStrings(playNext: '-'),
      KitoPlayerStrings(cancel: '-'),
      KitoPlayerStrings(subtitleError: '-'),
      KitoPlayerStrings(networkError: '-'),
      KitoPlayerStrings(sourceNotFoundError: '-'),
      KitoPlayerStrings(unsupportedFormatError: '-'),
      KitoPlayerStrings(playbackError: '-'),
    ];
    for (final variant in variants) {
      expect(variant, isNot(strings));
    }
  });

  testWidgets('of lit le KitoPlayerScope, sinon les valeurs par défaut', (
    tester,
  ) async {
    const french = KitoPlayerStrings(play: 'Lecture');
    late KitoPlayerStrings outside;
    late KitoPlayerStrings inside;

    await tester.pumpWidget(
      Column(
        children: [
          Builder(
            builder: (context) {
              outside = KitoPlayerStrings.of(context);
              return const SizedBox();
            },
          ),
          KitoPlayerScope(
            strings: french,
            child: Builder(
              builder: (context) {
                inside = KitoPlayerStrings.of(context);
                return const SizedBox();
              },
            ),
          ),
        ],
      ),
    );

    expect(outside, strings);
    expect(inside, french);
  });
}
