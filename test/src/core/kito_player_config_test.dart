import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  const custom = KitoPlayerConfig(
    autoPlay: true,
    startAt: Duration(seconds: 42),
    aspectRatio: 4 / 3,
    positionSaveInterval: Duration(seconds: 10),
    seekStep: Duration(seconds: 15),
    showMiniProgress: false,
    keepScreenOn: false,
    orientationsAfterFullscreen: [DeviceOrientation.portraitUp],
    systemUiModeAfterFullscreen: SystemUiMode.manual,
    debugLogs: true,
  );

  test('a des valeurs par défaut prudentes', () {
    const config = KitoPlayerConfig();

    expect(config.autoPlay, isFalse);
    expect(config.startAt, isNull);
    expect(config.aspectRatio, 16 / 9);
    expect(config.positionSaveInterval, const Duration(seconds: 5));
    expect(config.seekStep, const Duration(seconds: 10));
    expect(config.showMiniProgress, isTrue);
    expect(config.keepScreenOn, isTrue);
    expect(config.orientationsAfterFullscreen, isEmpty);
    expect(config.systemUiModeAfterFullscreen, SystemUiMode.edgeToEdge);
    expect(config.debugLogs, isFalse);
  });

  test('copyWith remplace chaque champ', () {
    final copy = const KitoPlayerConfig().copyWith(
      autoPlay: custom.autoPlay,
      startAt: custom.startAt,
      aspectRatio: custom.aspectRatio,
      positionSaveInterval: custom.positionSaveInterval,
      seekStep: custom.seekStep,
      showMiniProgress: custom.showMiniProgress,
      keepScreenOn: custom.keepScreenOn,
      orientationsAfterFullscreen: custom.orientationsAfterFullscreen,
      systemUiModeAfterFullscreen: custom.systemUiModeAfterFullscreen,
      debugLogs: custom.debugLogs,
    );

    expect(copy, custom);
    expect(custom.copyWith(), custom);
  });

  test('== et hashCode tiennent compte de chaque champ', () {
    expect(custom.copyWith(), custom);
    expect(custom.copyWith().hashCode, custom.hashCode);
    expect(
      custom.copyWith(
        orientationsAfterFullscreen: [DeviceOrientation.portraitUp],
      ),
      custom,
    );

    final variants = [
      custom.copyWith(autoPlay: false),
      custom.copyWith(startAt: Duration.zero),
      custom.copyWith(aspectRatio: 1),
      custom.copyWith(positionSaveInterval: Duration.zero),
      custom.copyWith(seekStep: const Duration(seconds: 5)),
      custom.copyWith(showMiniProgress: true),
      custom.copyWith(keepScreenOn: true),
      custom.copyWith(orientationsAfterFullscreen: const []),
      custom.copyWith(systemUiModeAfterFullscreen: SystemUiMode.edgeToEdge),
      custom.copyWith(debugLogs: false),
    ];
    for (final variant in variants) {
      expect(variant, isNot(custom));
    }
  });
}
