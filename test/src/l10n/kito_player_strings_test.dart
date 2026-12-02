import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

String _otherSeconds(int seconds) => '$seconds';

String _otherSpeed(double speed) => '×$speed';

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
