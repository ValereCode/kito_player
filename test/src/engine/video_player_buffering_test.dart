import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/src/engine/video_player_buffering.dart';

/// Ce que `video_player` rapporte à 1:00 d'une vidéo de 10 min, 20 s déjà
/// chargées au-delà, lecture demandée et en cours : seuls les arguments
/// donnés changent.
bool waiting({
  bool reported = true,
  bool wantsToPlay = true,
  bool isPlaying = true,
  Duration position = const Duration(minutes: 1),
  Duration duration = const Duration(minutes: 10),
  Duration bufferedEnd = const Duration(minutes: 1, seconds: 20),
  Duration sinceLastAdvance = Duration.zero,
  TargetPlatform platform = TargetPlatform.android,
}) => isWaitingForData(
  reported: reported,
  wantsToPlay: wantsToPlay,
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
    expect(waiting(reported: false, isPlaying: false), isFalse);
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
    test('une attente rapportée pendant que le lecteur joue et que la position '
        'avance est ignorée', () {
      // Le défaut de video_player : la lecture continue, le drapeau reste.
      expect(
        waiting(sinceLastAdvance: const Duration(milliseconds: 100)),
        isFalse,
      );
    });

    test('lecture demandée mais lecteur arrêté : vraie attente, aussitôt', () {
      // ExoPlayer ne joue plus pendant un rechargement, même avec un peu de
      // données en avance.
      expect(waiting(isPlaying: false), isTrue);
    });

    test('le lecteur dit jouer mais la position reste immobile : attente '
        'au bout du délai', () {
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
      // Juste après un saut hors de la zone chargée, même en pause.
      expect(
        waiting(
          bufferedEnd: Duration.zero,
          wantsToPlay: false,
          isPlaying: false,
        ),
        isTrue,
      );
    });

    test('en pause avec des données chargées, pas d’attente', () {
      expect(
        waiting(
          wantsToPlay: false,
          isPlaying: false,
          sinceLastAdvance: const Duration(seconds: 5),
        ),
        isFalse,
      );
    });

    test('à la fin de la vidéo, plus rien à attendre', () {
      expect(
        waiting(
          isPlaying: false,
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
