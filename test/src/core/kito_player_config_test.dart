import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  const custom = KitoPlayerConfig(
    autoPlay: true,
    startAt: Duration(seconds: 42),
    loop: true,
    aspectRatio: 4 / 3,
    positionSaveInterval: Duration(seconds: 10),
    seekStep: Duration(seconds: 15),
    showMiniProgress: false,
    keepScreenOn: false,
    pauseInBackground: false,
    orientationsAfterFullscreen: [DeviceOrientation.portraitUp],
    systemUiModeAfterFullscreen: SystemUiMode.manual,
    enableGestures: false,
    doubleTapWindow: Duration(seconds: 1),
    longPressSpeed: 3,
    dragStartDistance: 20,
    dragSeekRange: Duration(minutes: 2),
    volumeBrightnessInline: true,
    swipeToToggleFullscreen: false,
    swipeFullscreenThreshold: 0.5,
    pinchToZoom: false,
    speeds: [0.5, 1, 3],
    nextCountdown: Duration(seconds: 10),
    debugLogs: true,
  );

  test('a des valeurs par défaut prudentes', () {
    const config = KitoPlayerConfig();

    expect(config.autoPlay, isFalse);
    expect(config.startAt, isNull);
    expect(config.loop, isFalse);
    expect(config.aspectRatio, 16 / 9);
    expect(config.positionSaveInterval, const Duration(seconds: 5));
    expect(config.seekStep, const Duration(seconds: 10));
    expect(config.showMiniProgress, isTrue);
    expect(config.keepScreenOn, isTrue);
    expect(config.pauseInBackground, isTrue);
    expect(config.orientationsAfterFullscreen, isEmpty);
    expect(config.systemUiModeAfterFullscreen, SystemUiMode.edgeToEdge);
    expect(config.debugLogs, isFalse);
  });

  test('les gestes suivent par défaut les standards UI du lecteur', () {
    const config = KitoPlayerConfig();

    expect(config.enableGestures, isTrue);
    expect(config.doubleTapWindow, const Duration(milliseconds: 600));
    expect(config.longPressSpeed, 2);
    expect(config.dragStartDistance, 12);
    expect(config.dragSeekRange, const Duration(seconds: 90));
    expect(config.volumeBrightnessInline, isFalse);
    expect(config.swipeToToggleFullscreen, isTrue);
    expect(config.swipeFullscreenThreshold, 0.2);
    expect(config.pinchToZoom, isTrue);
  });

  test('les menus et l’écran de fin suivent la spec et les standards', () {
    const config = KitoPlayerConfig();

    // Les cinq raccourcis du menu de vitesse de YouTube.
    expect(config.speeds, [0.25, 1, 1.25, 1.5, 2]);
    expect(config.nextCountdown, const Duration(seconds: 5));
  });

  test('copyWith remplace chaque champ', () {
    final copy = const KitoPlayerConfig().copyWith(
      autoPlay: custom.autoPlay,
      startAt: custom.startAt,
      loop: custom.loop,
      aspectRatio: custom.aspectRatio,
      positionSaveInterval: custom.positionSaveInterval,
      seekStep: custom.seekStep,
      showMiniProgress: custom.showMiniProgress,
      keepScreenOn: custom.keepScreenOn,
      pauseInBackground: custom.pauseInBackground,
      orientationsAfterFullscreen: custom.orientationsAfterFullscreen,
      systemUiModeAfterFullscreen: custom.systemUiModeAfterFullscreen,
      enableGestures: custom.enableGestures,
      doubleTapWindow: custom.doubleTapWindow,
      longPressSpeed: custom.longPressSpeed,
      dragStartDistance: custom.dragStartDistance,
      dragSeekRange: custom.dragSeekRange,
      volumeBrightnessInline: custom.volumeBrightnessInline,
      swipeToToggleFullscreen: custom.swipeToToggleFullscreen,
      swipeFullscreenThreshold: custom.swipeFullscreenThreshold,
      pinchToZoom: custom.pinchToZoom,
      speeds: custom.speeds,
      nextCountdown: custom.nextCountdown,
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
        speeds: [0.5, 1, 3],
      ),
      custom,
    );

    final variants = [
      custom.copyWith(autoPlay: false),
      custom.copyWith(startAt: Duration.zero),
      custom.copyWith(loop: false),
      custom.copyWith(aspectRatio: 1),
      custom.copyWith(positionSaveInterval: Duration.zero),
      custom.copyWith(seekStep: const Duration(seconds: 5)),
      custom.copyWith(showMiniProgress: true),
      custom.copyWith(keepScreenOn: true),
      custom.copyWith(pauseInBackground: true),
      custom.copyWith(orientationsAfterFullscreen: const []),
      custom.copyWith(systemUiModeAfterFullscreen: SystemUiMode.edgeToEdge),
      custom.copyWith(enableGestures: true),
      custom.copyWith(doubleTapWindow: Duration.zero),
      custom.copyWith(longPressSpeed: 2),
      custom.copyWith(dragStartDistance: 12),
      custom.copyWith(dragSeekRange: Duration.zero),
      custom.copyWith(volumeBrightnessInline: false),
      custom.copyWith(swipeToToggleFullscreen: true),
      custom.copyWith(swipeFullscreenThreshold: 0.2),
      custom.copyWith(pinchToZoom: true),
      custom.copyWith(speeds: const [1]),
      custom.copyWith(nextCountdown: Duration.zero),
      custom.copyWith(debugLogs: false),
    ];
    for (final variant in variants) {
      expect(variant, isNot(custom));
    }
  });
}
