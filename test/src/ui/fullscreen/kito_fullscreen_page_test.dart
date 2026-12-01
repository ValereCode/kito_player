import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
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
}
