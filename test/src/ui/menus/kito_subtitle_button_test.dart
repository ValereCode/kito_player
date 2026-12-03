import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

const _french = SubtitleTrack.memory(label: 'Français', text: 'WEBVTT\n');
const _english = SubtitleTrack.memory(label: 'English', text: 'WEBVTT\n\n');

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  Future<KitoPlayerController> pumpButton(
    WidgetTester tester,
    VideoSource source,
  ) async {
    final controller = fakeController(engines, source: source);
    await controller.initialize();
    await tester.pumpApp(
      Material(
        type: MaterialType.transparency,
        child: Center(child: KitoSubtitleButton(controller: controller)),
      ),
    );
    return controller;
  }

  testWidgets('sans sous-titres, pas de bouton', (tester) async {
    await pumpButton(tester, testSource);

    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('allume la première piste, éteint, puis rallume la dernière', (
    tester,
  ) async {
    final controller = await pumpButton(
      tester,
      const VideoSource.network(
        'https://example.com/video.mp4',
        subtitles: [_french, _english],
      ),
    );
    IconButton button() => tester.widget<IconButton>(find.byType(IconButton));
    expect(button().isSelected, isFalse);

    await tester.tap(find.byTooltip('Subtitles'));
    await tester.pumpAndSettle();
    expect(controller.value.subtitle, _french);
    expect(button().isSelected, isTrue);

    await controller.setSubtitle(_english);
    await tester.pump();
    await tester.tap(find.byTooltip('Subtitles'));
    await tester.pumpAndSettle();
    expect(controller.value.subtitle, isNull);

    await tester.tap(find.byTooltip('Subtitles'));
    await tester.pumpAndSettle();
    expect(controller.value.subtitle, _english);
  });
}
