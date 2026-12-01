import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeEngineFactory engines;
  late KitoPlayerController controller;
  late List<String> drags;

  setUp(() {
    engines = FakeEngineFactory();
    drags = <String>[];
  });

  Future<Rect> pumpBar(WidgetTester tester) async {
    controller = fakeController(engines);
    await controller.initialize();
    await tester.pumpApp(
      Center(
        child: KitoSeekBar(
          controller: controller,
          onDragStart: () => drags.add('start'),
          onDragEnd: () => drags.add('end'),
        ),
      ),
    );
    return tester.getRect(find.byType(KitoSeekBar));
  }

  testWidgets('le glisser suit le doigt, le seek part au relâchement', (
    tester,
  ) async {
    final rect = await pumpBar(tester);

    final gesture = await tester.startGesture(rect.center);
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveTo(Offset(rect.right - 1, rect.center.dy));
    await tester.pump();
    expect(engines.last.seekTargets, isEmpty);
    expect(drags, ['start']);

    await gesture.up();
    await tester.pump();

    expect(engines.last.seekTargets, [const Duration(minutes: 2)]);
    expect(drags, ['start', 'end']);
  });

  testWidgets('un toucher déplace la lecture au point touché', (tester) async {
    final rect = await pumpBar(tester);

    await tester.tapAt(rect.center);

    expect(engines.last.seekTargets, [const Duration(minutes: 1)]);
    expect(drags, isEmpty);
  });

  testWidgets('s’annonce comme un curseur réglable de 10 s en 10 s', (
    tester,
  ) async {
    await pumpBar(tester);
    engines.last.emitPosition(const Duration(seconds: 30));
    await tester.pump();

    final semantics = tester
        .widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && (widget.properties.slider ?? false),
          ),
        )
        .properties;
    expect(semantics.label, 'Video progress');
    expect(semantics.value, '0:30');
    semantics.onIncrease!();
    semantics.onDecrease!();

    // +10 s depuis 0:30, puis −10 s depuis la nouvelle position, 0:40.
    expect(engines.last.seekTargets, [
      const Duration(seconds: 40),
      const Duration(seconds: 30),
    ]);
  });
}
