import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const custom = KitoPlayerTheme(
    accent: Color(0xFF00E5FF),
    iconColor: Color(0xFF111111),
    textColor: Color(0xFF222222),
    backgroundColor: Color(0xFF333333),
    centerButtonColor: Color(0x44444444),
    iconSize: 20,
    centerIconSize: 64,
    spinnerStrokeWidth: 2,
    spacing: 8,
  );

  test('les valeurs par défaut suivent le style YouTube', () {
    const theme = KitoPlayerTheme();

    expect(theme.accent, const Color(0xFFFF0000));
    expect(theme.iconColor, const Color(0xFFFFFFFF));
    expect(theme.textColor, const Color(0xFFFFFFFF));
    expect(theme.backgroundColor, const Color(0xFF000000));
    expect(theme.iconSize, 24);
    expect(theme.centerIconSize, 48);
  });

  test('copyWith remplace chaque champ', () {
    final copy = const KitoPlayerTheme().copyWith(
      accent: custom.accent,
      iconColor: custom.iconColor,
      textColor: custom.textColor,
      backgroundColor: custom.backgroundColor,
      centerButtonColor: custom.centerButtonColor,
      iconSize: custom.iconSize,
      centerIconSize: custom.centerIconSize,
      spinnerStrokeWidth: custom.spinnerStrokeWidth,
      spacing: custom.spacing,
    );

    expect(copy, custom);
    expect(copy.hashCode, custom.hashCode);
  });

  test('== tient compte de chaque champ', () {
    const other = Color(0xFF999999);
    final variants = [
      custom.copyWith(accent: other),
      custom.copyWith(iconColor: other),
      custom.copyWith(textColor: other),
      custom.copyWith(backgroundColor: other),
      custom.copyWith(centerButtonColor: other),
      custom.copyWith(iconSize: 1),
      custom.copyWith(centerIconSize: 1),
      custom.copyWith(spinnerStrokeWidth: 1),
      custom.copyWith(spacing: 1),
    ];
    for (final variant in variants) {
      expect(variant, isNot(custom));
    }
  });

  test('lerp interpole entre deux thèmes', () {
    const base = KitoPlayerTheme();

    expect(base.lerp(custom, 0), base);
    expect(base.lerp(custom, 1), custom);
    expect(base.lerp(null, 0.5), same(base));
    expect(base.lerp(custom, 0.5).centerIconSize, 56);
  });

  group('of', () {
    Future<KitoPlayerTheme> themeAt(
      WidgetTester tester,
      Widget Function(Widget) wrap,
    ) async {
      late KitoPlayerTheme theme;
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) {
              theme = KitoPlayerTheme.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return theme;
    }

    testWidgets('donne les valeurs par défaut sans autre réglage', (
      tester,
    ) async {
      final theme = await themeAt(tester, (child) => MaterialApp(home: child));

      expect(theme, const KitoPlayerTheme());
    });

    testWidgets('lit l’extension du thème de l’app', (tester) async {
      final theme = await themeAt(
        tester,
        (child) => MaterialApp(
          theme: ThemeData(extensions: const [custom]),
          home: child,
        ),
      );

      expect(theme, custom);
    });

    testWidgets('préfère le KitoPlayerScope à l’extension', (tester) async {
      const scoped = KitoPlayerTheme(centerIconSize: 72);
      final theme = await themeAt(
        tester,
        (child) => MaterialApp(
          theme: ThemeData(extensions: const [custom]),
          home: KitoPlayerScope(theme: scoped, child: child),
        ),
      );

      expect(theme, scoped);
    });
  });
}
