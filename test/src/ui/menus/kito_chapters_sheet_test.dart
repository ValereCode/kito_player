import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

const _source = VideoSource.network(
  'https://example.com/video.mp4',
  chapters: [
    Chapter(title: 'Intro', start: Duration.zero),
    Chapter(title: 'La forêt', start: Duration(seconds: 30)),
    Chapter(title: 'Le final', start: Duration(minutes: 1, seconds: 30)),
  ],
);

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  Future<KitoPlayerController> pumpLabel(
    WidgetTester tester, {
    VideoSource source = _source,
  }) async {
    final controller = fakeController(engines, source: source);
    await controller.initialize();
    await tester.pumpApp(
      Material(
        type: MaterialType.transparency,
        child: Center(child: KitoChapterLabel(controller: controller)),
      ),
    );
    return controller;
  }

  testWidgets('le libellé suit le chapitre en cours', (tester) async {
    await pumpLabel(tester);
    expect(find.text('•  Intro'), findsOneWidget);

    engines.last.emitPosition(const Duration(seconds: 40));
    await tester.pump();

    expect(find.text('•  La forêt'), findsOneWidget);
  });

  testWidgets('sans chapitres, le libellé ne montre rien', (tester) async {
    await pumpLabel(tester, source: testSource);

    expect(find.byType(InkWell), findsNothing);
    expect(find.textContaining('•'), findsNothing);
  });

  testWidgets('la liste montre chaque chapitre, le courant en couleur '
      'd’accent ; un choix y mène et la ferme', (tester) async {
    await pumpLabel(tester);
    engines.last.emitPosition(const Duration(seconds: 40));
    await tester.pump();

    await tester.tap(find.text('•  La forêt'));
    await tester.pumpAndSettle();
    expect(find.text('Chapters'), findsOneWidget);
    expect(find.text('0:30'), findsOneWidget);
    expect(find.text('1:30'), findsOneWidget);
    const accent = KitoPlayerTheme();
    expect(
      tester.widget<Text>(find.text('La forêt')).style?.color,
      accent.accent,
    );
    expect(
      tester.widget<Text>(find.text('Intro')).style?.color,
      isNot(accent.accent),
    );

    await tester.tap(find.text('Le final'));
    await tester.pumpAndSettle();

    expect(engines.last.seekTargets, [const Duration(minutes: 1, seconds: 30)]);
    expect(find.text('Chapters'), findsNothing);
  });
}
