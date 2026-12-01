import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  const error = KitoPlaybackException('broken');
  const full = PlayerEngineState(
    isInitialized: true,
    isPlaying: true,
    isBuffering: true,
    isCompleted: true,
    position: Duration(seconds: 5),
    duration: Duration(minutes: 1),
    buffered: Duration(seconds: 20),
    size: Size(1920, 1080),
    speed: 2,
    volume: 0.3,
    error: error,
  );

  test('décrit par défaut un moteur qui n’a rien chargé', () {
    const state = PlayerEngineState();

    expect(state.isInitialized, isFalse);
    expect(state.isPlaying, isFalse);
    expect(state.isBuffering, isFalse);
    expect(state.isCompleted, isFalse);
    expect(state.position, Duration.zero);
    expect(state.duration, Duration.zero);
    expect(state.buffered, Duration.zero);
    expect(state.size, Size.zero);
    expect(state.speed, 1);
    expect(state.volume, 1);
    expect(state.error, isNull);
  });

  test('copyWith remplace chaque champ et garde l’erreur', () {
    final copy = const PlayerEngineState().copyWith(
      isInitialized: full.isInitialized,
      isPlaying: full.isPlaying,
      isBuffering: full.isBuffering,
      isCompleted: full.isCompleted,
      position: full.position,
      duration: full.duration,
      buffered: full.buffered,
      size: full.size,
      speed: full.speed,
      volume: full.volume,
      error: full.error,
    );

    expect(copy, full);
    expect(full.copyWith().error, same(error));
    expect(full.copyWith(clearError: true).error, isNull);
  });

  test('== et hashCode tiennent compte de chaque champ', () {
    expect(full.copyWith(), full);
    expect(full.copyWith().hashCode, full.hashCode);

    final variants = [
      full.copyWith(isInitialized: false),
      full.copyWith(isPlaying: false),
      full.copyWith(isBuffering: false),
      full.copyWith(isCompleted: false),
      full.copyWith(position: Duration.zero),
      full.copyWith(duration: Duration.zero),
      full.copyWith(buffered: Duration.zero),
      full.copyWith(size: Size.zero),
      full.copyWith(speed: 1),
      full.copyWith(volume: 1),
      full.copyWith(clearError: true),
    ];
    for (final variant in variants) {
      expect(variant, isNot(full), reason: '$variant');
    }
  });

  test('toString décrit l’état', () {
    expect(full.toString(), contains('isPlaying: true'));
  });
}
