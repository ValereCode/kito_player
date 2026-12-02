import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_drag.dart';

class _FakePage implements KitoFullscreenDrag {
  @override
  void update(double offset) {}

  @override
  void end({required bool close}) {}
}

void main() {
  testWidgets('maybeOf trouve la page autour, sinon rien', (tester) async {
    final page = _FakePage();
    KitoFullscreenDrag? outside;
    KitoFullscreenDrag? inside;

    await tester.pumpWidget(
      Column(
        children: [
          Builder(
            builder: (context) {
              outside = KitoFullscreenDrag.maybeOf(context);
              return const SizedBox();
            },
          ),
          KitoFullscreenDragScope(
            drag: page,
            child: Builder(
              builder: (context) {
                inside = KitoFullscreenDrag.maybeOf(context);
                return const SizedBox();
              },
            ),
          ),
        ],
      ),
    );

    expect(outside, isNull);
    expect(inside, same(page));
  });

  test('le scope ne prévient ses dépendants que si la page change', () {
    final page = _FakePage();
    final scope = KitoFullscreenDragScope(drag: page, child: const SizedBox());

    expect(
      scope.updateShouldNotify(
        KitoFullscreenDragScope(drag: page, child: const SizedBox()),
      ),
      isFalse,
    );
    expect(
      scope.updateShouldNotify(
        KitoFullscreenDragScope(drag: _FakePage(), child: const SizedBox()),
      ),
      isTrue,
    );
  });
}
