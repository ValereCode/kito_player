import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_controller.dart';
import '../../helpers/fake_player_engine.dart';
import '../../helpers/pump_app.dart';

const _track = SubtitleTrack.memory(
  label: 'Français',
  text: '1\n00:00:01,000 --> 00:00:02,000\n<i>Bonjour</i>\n',
);

void main() {
  testWidgets('affiche le sous-titre en cours dans sa boîte, rien sinon', (
    tester,
  ) async {
    final engines = FakeEngineFactory();
    final controller = fakeController(engines);
    await controller.initialize();
    await controller.setSubtitle(_track);
    await tester.pumpApp(KitoSubtitleView(controller: controller));
    expect(find.byType(Text), findsNothing);

    engines.last.emitPosition(const Duration(milliseconds: 1500));
    await tester.pump();

    const theme = KitoPlayerTheme();
    final text = tester.widget<Text>(find.text('Bonjour'));
    expect(text.style, theme.subtitleTextStyle);
    // L'ancêtre le plus proche : la boîte du sous-titre.
    final box = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: find.text('Bonjour'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(
      (box.decoration as BoxDecoration).color,
      theme.subtitleBackgroundColor,
    );

    engines.last.emitPosition(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Bonjour'), findsNothing);
  });
}
