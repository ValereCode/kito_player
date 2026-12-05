import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/src/ui/kito_pixel_steps.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('compte les pixels de l’appareil, avec un pas au minimum et '
      '1000 pas sans largeur connue', (tester) async {
    late int steps;
    late int tiny;
    late int unbounded;
    late int empty;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(devicePixelRatio: 3),
        child: Builder(
          builder: (context) {
            steps = kitoPixelSteps(context, 100);
            tiny = kitoPixelSteps(context, 0.1);
            unbounded = kitoPixelSteps(context, double.infinity);
            empty = kitoPixelSteps(context, 0);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(steps, 300);
    expect(tiny, 1);
    expect(unbounded, 1000);
    expect(empty, 1000);
  });
}
