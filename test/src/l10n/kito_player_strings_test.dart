import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  const strings = KitoPlayerStrings();

  test('les textes par défaut sont en anglais', () {
    expect(strings.play, 'Play');
    expect(strings.pause, 'Pause');
    expect(strings.replay, 'Replay');
    expect(strings.retry, 'Retry');
    expect(strings.loading, 'Loading video');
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
    const french = KitoPlayerStrings(
      play: 'Lecture',
      pause: 'Mettre en pause',
      replay: 'Revoir',
      retry: 'Réessayer',
      loading: 'Chargement',
      networkError: 'Réseau',
      sourceNotFoundError: 'Introuvable',
      unsupportedFormatError: 'Format',
      playbackError: 'Lecture impossible',
    );
    expect(
      KitoPlayerStrings(
        play: french.play,
        pause: french.pause,
        replay: french.replay,
        retry: french.retry,
        loading: french.loading,
        networkError: french.networkError,
        sourceNotFoundError: french.sourceNotFoundError,
        unsupportedFormatError: french.unsupportedFormatError,
        playbackError: french.playbackError,
      ),
      french,
    );
    expect(french.hashCode, isNot(strings.hashCode));

    const variants = [
      KitoPlayerStrings(play: '-'),
      KitoPlayerStrings(pause: '-'),
      KitoPlayerStrings(replay: '-'),
      KitoPlayerStrings(retry: '-'),
      KitoPlayerStrings(loading: '-'),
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
