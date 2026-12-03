import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late int nexts;
  late int cancels;

  setUp(() {
    nexts = 0;
    cancels = 0;
  });

  Future<void> pumpCard(WidgetTester tester) async {
    // Compte à rebours par défaut : 5 s.
    final controller = fakeController(FakeEngineFactory());
    await tester.pumpApp(
      Material(
        type: MaterialType.transparency,
        child: Center(
          child: KitoUpNext(
            controller: controller,
            onNext: () => nexts++,
            onCancel: () => cancels++,
          ),
        ),
      ),
    );
  }

  testWidgets('appelle onNext au bout du compte à rebours, une fois', (
    tester,
  ) async {
    await pumpCard(tester);
    expect(find.text('Up next'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    expect(nexts, 0);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(nexts, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(nexts, 1);
  });

  testWidgets('toucher l’anneau lance la suite tout de suite', (tester) async {
    await pumpCard(tester);

    await tester.tap(find.byTooltip('Play next video'));
    await tester.pump(const Duration(seconds: 6));

    expect(nexts, 1);
  });

  testWidgets('Annuler arrête le compte à rebours', (tester) async {
    await pumpCard(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(seconds: 6));

    expect(cancels, 1);
    expect(nexts, 0);
  });

  testWidgets('retirée en cours de route, la carte n’appelle rien', (
    tester,
  ) async {
    await pumpCard(tester);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));

    expect(nexts, 0);
  });
}
