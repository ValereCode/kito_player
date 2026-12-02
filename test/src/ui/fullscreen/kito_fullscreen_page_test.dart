import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_drag.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_page.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('montre la vidéo avec le thème et les textes du lecteur', (
    tester,
  ) async {
    final controller = fakeController(FakeEngineFactory());
    await controller.initialize();

    await tester.pumpApp(
      KitoFullscreenPage(
        controller: controller,
        theme: const KitoPlayerTheme(backgroundColor: Color(0xFF123456)),
        strings: const KitoPlayerStrings(play: 'Lecture'),
        topBarActions: const [Icon(Icons.share)],
      ),
      size: const Size(640, 360),
    );

    expect(find.byKey(FakePlayerEngine.viewKey), findsOneWidget);
    expect(find.byTooltip('Lecture'), findsOneWidget);
    expect(find.byIcon(Icons.share), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == const Color(0xFF123456),
      ),
      findsWidgets,
    );
  });

  testWidgets('la vidéo suit le doigt, revient en place, ou sort et ferme le '
      'plein écran', (tester) async {
    final controller = fakeController(FakeEngineFactory());
    await controller.initialize();
    controller.enterFullscreen();
    await tester.pumpApp(
      KitoFullscreenPage(
        controller: controller,
        theme: const KitoPlayerTheme(),
        strings: const KitoPlayerStrings(),
      ),
      size: const Size(640, 360),
    );
    final page = tester.state<State<KitoFullscreenPage>>(
      find.byType(KitoFullscreenPage),
    ) as KitoFullscreenDrag;
    double videoTop() =>
        tester.getTopLeft(find.byKey(FakePlayerEngine.viewKey)).dy;
    final top = videoTop();

    page.update(80);
    await tester.pump();
    expect(videoTop(), top + 80);

    // Relâchée trop tôt : elle remonte en fondu.
    page.end(close: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(videoTop(), inExclusiveRange(top, top + 80));
    await tester.pump(const Duration(milliseconds: 100));
    expect(videoTop(), top);
    expect(controller.value.isFullscreen, isTrue);

    // Assez loin : elle sort de l'écran, puis le plein écran se ferme.
    page
      ..update(80)
      ..end(close: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(videoTop(), greaterThan(top + 80));
    expect(controller.value.isFullscreen, isTrue);
    // L'animation de 200 ms ne se termine qu'à une frame qui la dépasse.
    await tester.pump(const Duration(milliseconds: 150));

    expect(controller.value.isFullscreen, isFalse);
  });

  testWidgets('un nouveau glissement rattrape la vidéo qui sort', (
    tester,
  ) async {
    final controller = fakeController(FakeEngineFactory());
    await controller.initialize();
    controller.enterFullscreen();
    await tester.pumpApp(
      KitoFullscreenPage(
        controller: controller,
        theme: const KitoPlayerTheme(),
        strings: const KitoPlayerStrings(),
      ),
    );
    final page =
        tester.state<State<KitoFullscreenPage>>(find.byType(KitoFullscreenPage))
              as KitoFullscreenDrag
          ..update(80)
          ..end(close: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    page.update(40);
    await tester.pump(const Duration(milliseconds: 300));

    expect(controller.value.isFullscreen, isTrue);
  });
}
