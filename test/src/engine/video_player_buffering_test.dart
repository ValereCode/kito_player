import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/src/engine/video_player_buffering.dart';

/// Ce que `video_player` rapporte à 1:00 d'une vidéo de 10 min, 20 s déjà
/// chargées au-delà, lecture en cours : seuls les arguments donnés changent.
bool waiting({
  bool reported = true,
  bool isPlaying = true,
  Duration position = const Duration(minutes: 1),
  Duration duration = const Duration(minutes: 10),
  Duration bufferedEnd = const Duration(minutes: 1, seconds: 20),
  Duration sinceLastAdvance = Duration.zero,
  TargetPlatform platform = TargetPlatform.android,
}) => isWaitingForData(
  reported: reported,
  isPlaying: isPlaying,
  position: position,
  duration: duration,
  bufferedEnd: bufferedEnd,
  sinceLastAdvance: sinceLastAdvance,
  platform: platform,
);

void main() {
  test('sans attente rapportée, pas d’attente', () {
    expect(waiting(reported: false), isFalse);
    expect(waiting(reported: false, platform: TargetPlatform.iOS), isFalse);
  });

  test('hors Android, l’attente rapportée est crue telle quelle', () {
    expect(waiting(platform: TargetPlatform.iOS), isTrue);
    expect(
      waiting(
        platform: TargetPlatform.iOS,
        position: const Duration(minutes: 10),
      ),
      isTrue,
    );
  });

  group('sur Android', () {
    test(
      'une attente rapportée pendant que la position avance est ignorée',
      () {
        // Le défaut de video_player : la lecture continue, le drapeau reste.
        expect(
          waiting(sinceLastAdvance: const Duration(milliseconds: 100)),
          isFalse,
        );
      },
    );

    test('une position immobile pendant la lecture est une vraie attente', () {
      expect(waiting(sinceLastAdvance: videoPlayerStallDelay), isTrue);
      expect(
        waiting(
          sinceLastAdvance:
              videoPlayerStallDelay - const Duration(milliseconds: 1),
        ),
        isFalse,
      );
    });

    test('rien de chargé au-delà de la position : attente immédiate', () {
      expect(waiting(bufferedEnd: const Duration(minutes: 1)), isTrue);
      // Juste après un saut hors de la zone chargée.
      expect(waiting(bufferedEnd: Duration.zero), isTrue);
    });

    test('en pause avec des données chargées, pas d’attente', () {
      expect(
        waiting(isPlaying: false, sinceLastAdvance: const Duration(seconds: 5)),
        isFalse,
      );
    });

    test('à la fin de la vidéo, plus rien à attendre', () {
      expect(
        waiting(
          position: const Duration(minutes: 10),
          bufferedEnd: const Duration(minutes: 10),
        ),
        isFalse,
      );
    });

    test('durée encore inconnue et rien de chargé : attente', () {
      expect(
        waiting(
          position: Duration.zero,
          duration: Duration.zero,
          bufferedEnd: Duration.zero,
        ),
        isTrue,
      );
    });
  });
}
