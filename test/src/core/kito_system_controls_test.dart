import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

// keepScreenOn n'est pas testé ici : il appellerait le vrai wakelock_plus de
// la machine de test. Les tests du lecteur injectent FakeSystemControls.
// La luminosité et le volume passent par les canaux des plugins, simulés.
void main() {
  late List<MethodCall> calls;

  void mockPlatform(WidgetTester tester, {bool fail = false}) {
    calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls.add(call);
        if (fail) throw PlatformException(code: 'unavailable');
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
  }

  testWidgets('platform tourne l’appareil et masque les barres système', (
    tester,
  ) async {
    mockPlatform(tester);

    await KitoSystemControls.platform.enterFullscreen(landscape: true);
    await KitoSystemControls.platform.enterFullscreen(landscape: false);
    await KitoSystemControls.platform.exitFullscreen(
      orientations: const [],
      uiMode: SystemUiMode.edgeToEdge,
    );

    expect(calls.map((call) => call.method), [
      'SystemChrome.setPreferredOrientations',
      'SystemChrome.setEnabledSystemUIMode',
      'SystemChrome.setPreferredOrientations',
      'SystemChrome.setEnabledSystemUIMode',
      'SystemChrome.setPreferredOrientations',
      'SystemChrome.setEnabledSystemUIMode',
    ]);
    expect(calls[0].arguments, [
      'DeviceOrientation.landscapeLeft',
      'DeviceOrientation.landscapeRight',
    ]);
    expect(calls[1].arguments, 'SystemUiMode.immersiveSticky');
    expect(calls[2].arguments, [
      'DeviceOrientation.portraitUp',
      'DeviceOrientation.portraitDown',
    ]);
    expect(calls[4].arguments, isEmpty);
    expect(calls[5].arguments, 'SystemUiMode.edgeToEdge');
  });

  testWidgets('platform ignore les pannes de la plateforme', (tester) async {
    mockPlatform(tester, fail: true);

    await expectLater(
      KitoSystemControls.platform.enterFullscreen(landscape: true),
      completes,
    );
    await expectLater(
      KitoSystemControls.platform.exitFullscreen(
        orientations: const [],
        uiMode: SystemUiMode.edgeToEdge,
      ),
      completes,
    );
    await expectLater(KitoSystemControls.platform.hapticFeedback(), completes);
  });

  testWidgets('platform vibre légèrement pour accuser un geste', (
    tester,
  ) async {
    mockPlatform(tester);

    await KitoSystemControls.platform.hapticFeedback();

    expect(calls.single.method, 'HapticFeedback.vibrate');
    expect(calls.single.arguments, 'HapticFeedbackType.lightImpact');
  });

  group('luminosité et volume', () {
    const brightnessChannel = MethodChannel(
      'github.com/aaassseee/screen_brightness',
    );
    const volumeChannel = MethodChannel(
      'com.kurenai7968.volume_controller.method',
    );
    late List<MethodCall> brightnessCalls;
    late List<MethodCall> volumeCalls;

    void mockPlugins(WidgetTester tester, {bool fail = false}) {
      brightnessCalls = <MethodCall>[];
      volumeCalls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(brightnessChannel, (call) async {
          brightnessCalls.add(call);
          if (fail) throw PlatformException(code: '-10');
          return call.method == 'getApplicationScreenBrightness' ? 0.3 : null;
        })
        ..setMockMethodCallHandler(volumeChannel, (call) async {
          volumeCalls.add(call);
          if (fail) throw PlatformException(code: 'unavailable');
          return call.method == 'getVolume' ? 0.6 : null;
        });
      addTearDown(
        () => messenger
          ..setMockMethodCallHandler(brightnessChannel, null)
          ..setMockMethodCallHandler(volumeChannel, null),
      );
    }

    testWidgets('platform lit et règle la luminosité de l’app', (tester) async {
      mockPlugins(tester);
      const platform = KitoSystemControls.platform;

      expect(await platform.brightness(), 0.3);
      await platform.setBrightness(1.4);
      await platform.resetBrightness();

      expect(brightnessCalls.map((call) => call.method), [
        'getApplicationScreenBrightness',
        'setApplicationScreenBrightness',
        'resetApplicationScreenBrightness',
      ]);
      // Ramenée entre 0 et 1 : au-delà, le plugin lève une RangeError.
      expect(brightnessCalls[1].arguments, {'brightness': 1.0});
    });

    testWidgets('platform lit et règle le volume, sans le panneau système', (
      tester,
    ) async {
      mockPlugins(tester);
      const platform = KitoSystemControls.platform;

      expect(await platform.volume(), 0.6);
      await platform.setVolume(0.2);

      expect(volumeCalls.map((call) => call.method), [
        'getVolume',
        'setVolume',
      ]);
      expect(volumeCalls[1].arguments, {'volume': 0.2, 'showSystemUI': false});
    });

    testWidgets('platform ignore leurs pannes et suppose un niveau moyen', (
      tester,
    ) async {
      mockPlugins(tester, fail: true);
      const platform = KitoSystemControls.platform;

      expect(await platform.brightness(), 0.5);
      expect(await platform.volume(), 0.5);
      await expectLater(platform.setBrightness(0.8), completes);
      await expectLater(platform.resetBrightness(), completes);
      await expectLater(platform.setVolume(0.8), completes);
    });
  });
}
