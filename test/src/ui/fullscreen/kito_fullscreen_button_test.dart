import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('entre et sort du plein écran, avec l’icône assortie', (
    tester,
  ) async {
    final controller = fakeController(FakeEngineFactory());
    await tester.pumpApp(
      Center(child: KitoFullscreenButton(controller: controller)),
    );
    expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('Full screen'));
    await tester.pump();
    expect(controller.value.isFullscreen, isTrue);
    expect(find.byIcon(Icons.fullscreen_exit_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('Exit full screen'));
    await tester.pump();
    expect(controller.value.isFullscreen, isFalse);
  });
}
