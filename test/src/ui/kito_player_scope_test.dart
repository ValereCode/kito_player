import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  testWidgets('maybeOf trouve le scope le plus proche', (tester) async {
    const outer = KitoPlayerTheme(centerIconSize: 40);
    const inner = KitoPlayerTheme(centerIconSize: 60);
    KitoPlayerScope? none;
    KitoPlayerScope? nearest;

    await tester.pumpWidget(
      Column(
        children: [
          Builder(
            builder: (context) {
              none = KitoPlayerScope.maybeOf(context);
              return const SizedBox();
            },
          ),
          KitoPlayerScope(
            theme: outer,
            child: KitoPlayerScope(
              theme: inner,
              child: Builder(
                builder: (context) {
                  nearest = KitoPlayerScope.maybeOf(context);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ],
      ),
    );

    expect(none, isNull);
    expect(nearest?.theme, inner);
  });

  test('ne prévient les dépendants que si le thème ou les textes changent', () {
    const child = SizedBox();
    const theme = KitoPlayerTheme();
    const strings = KitoPlayerStrings();
    const scope = KitoPlayerScope(theme: theme, strings: strings, child: child);

    expect(
      scope.updateShouldNotify(
        const KitoPlayerScope(theme: theme, strings: strings, child: child),
      ),
      isFalse,
    );
    expect(
      scope.updateShouldNotify(
        const KitoPlayerScope(
          theme: KitoPlayerTheme(iconSize: 30),
          strings: strings,
          child: child,
        ),
      ),
      isTrue,
    );
    expect(
      scope.updateShouldNotify(
        const KitoPlayerScope(
          theme: theme,
          strings: KitoPlayerStrings(play: 'Lecture'),
          child: child,
        ),
      ),
      isTrue,
    );
  });
}
