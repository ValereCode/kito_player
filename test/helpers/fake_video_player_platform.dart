import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// Plateforme `video_player` factice : consigne les appels au lieu de lire
/// une vidéo, pour tester le vrai `VideoPlayerEngine` sans plugin natif.
///
/// Chaque lecteur créé se dit prêt dès qu'on écoute ses événements, avec
/// une vidéo de 30 s en 1920 × 1080.
class FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  /// Appels reçus, dans l'ordre : `create`, `play`, `pause`, `seekTo`,
  /// `dispose`.
  final List<String> calls = <String>[];

  /// Options de chaque lecteur créé, avec sa source.
  final List<VideoCreationOptions> created = <VideoCreationOptions>[];

  /// Réglages de boucle reçus, dans l'ordre : video_player envoie `false` à
  /// l'initialisation de chaque lecteur, puis chaque valeur demandée.
  final List<bool> loopings = <bool>[];

  /// Position que video_player relève, toutes les 100 ms pendant la lecture.
  Duration position = Duration.zero;

  final Map<int, StreamController<VideoEvent>> _events = {};
  int _nextPlayerId = 1;

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    calls.add('create');
    created.add(options);
    final playerId = _nextPlayerId++;
    _events[playerId] = StreamController<VideoEvent>()
      ..add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: const Duration(seconds: 30),
          size: const Size(1920, 1080),
        ),
      );
    return playerId;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId]!.stream;

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<void> setLooping(int playerId, bool looping) async =>
      loopings.add(looping);

  @override
  Future<void> play(int playerId) async => calls.add('play');

  @override
  Future<void> pause(int playerId) async => calls.add('pause');

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> seekTo(int playerId, Duration position) async =>
      calls.add('seekTo');

  @override
  Future<Duration> getPosition(int playerId) async => position;

  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();

  @override
  Future<void> dispose(int playerId) async {
    calls.add('dispose');
    await _events.remove(playerId)?.close();
  }
}
