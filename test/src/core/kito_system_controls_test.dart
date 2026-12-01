import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

// keepScreenOn n'est pas testé ici : il appellerait le vrai wakelock_plus de
// la machine de test. Les tests du lecteur injectent FakeSystemControls.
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
  });
}
