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
    trackColor: Color(0x55555555),
    bufferColor: Color(0x66666666),
    scrimGradient: LinearGradient(
      colors: [Color(0x11000000), Color(0x22000000)],
    ),
    iconSize: 20,
    centerIconSize: 64,
    seekIconSize: 40,
    trackHeight: 4,
    trackHeightActive: 8,
    thumbRadius: 5,
    thumbRadiusActive: 10,
    miniProgressHeight: 3,
    spinnerStrokeWidth: 2,
    spacing: 8,
    buttonPadding: EdgeInsets.all(4),
    barPadding: EdgeInsets.all(2),
    timeTextStyle: TextStyle(fontSize: 11),
    titleTextStyle: TextStyle(fontSize: 18),
    fadeDuration: Duration(milliseconds: 300),
    autoHideDelay: Duration(seconds: 5),
    curve: Curves.linear,
  );

  test('les valeurs par défaut suivent les standards UI du lecteur', () {
    const theme = KitoPlayerTheme();

    expect(theme.accent, const Color(0xFFFF0000));
    expect(theme.iconColor, const Color(0xFFFFFFFF));
    expect(theme.backgroundColor, const Color(0xFF000000));
    expect(theme.iconSize, 24);
    expect(theme.centerIconSize, 48);
    expect(theme.trackHeight, 3);
    expect(theme.trackHeightActive, 5);
    expect(theme.thumbRadius, 6);
    expect(theme.thumbRadiusActive, 9);
    expect(theme.fadeDuration, const Duration(milliseconds: 200));
    expect(theme.autoHideDelay, const Duration(seconds: 3));
    expect(theme.curve, Curves.easeOutCubic);
    expect(
      theme.timeTextStyle.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  test('copyWith remplace chaque champ', () {
    final copy = const KitoPlayerTheme().copyWith(
      accent: custom.accent,
      iconColor: custom.iconColor,
      textColor: custom.textColor,
      backgroundColor: custom.backgroundColor,
      centerButtonColor: custom.centerButtonColor,
      trackColor: custom.trackColor,
      bufferColor: custom.bufferColor,
      scrimGradient: custom.scrimGradient,
      iconSize: custom.iconSize,
      centerIconSize: custom.centerIconSize,
      seekIconSize: custom.seekIconSize,
      trackHeight: custom.trackHeight,
      trackHeightActive: custom.trackHeightActive,
      thumbRadius: custom.thumbRadius,
      thumbRadiusActive: custom.thumbRadiusActive,
      miniProgressHeight: custom.miniProgressHeight,
      spinnerStrokeWidth: custom.spinnerStrokeWidth,
      spacing: custom.spacing,
      buttonPadding: custom.buttonPadding,
      barPadding: custom.barPadding,
      timeTextStyle: custom.timeTextStyle,
      titleTextStyle: custom.titleTextStyle,
      fadeDuration: custom.fadeDuration,
      autoHideDelay: custom.autoHideDelay,
      curve: custom.curve,
    );

    expect(copy, custom);
    expect(copy.hashCode, custom.hashCode);
  });

  test('== tient compte de chaque champ', () {
    const color = Color(0xFF999999);
    final variants = [
      custom.copyWith(accent: color),
      custom.copyWith(iconColor: color),
      custom.copyWith(textColor: color),
      custom.copyWith(backgroundColor: color),
      custom.copyWith(centerButtonColor: color),
      custom.copyWith(trackColor: color),
      custom.copyWith(bufferColor: color),
      custom.copyWith(
        scrimGradient: const LinearGradient(colors: [color, color]),
      ),
      custom.copyWith(iconSize: 1),
      custom.copyWith(centerIconSize: 1),
      custom.copyWith(seekIconSize: 1),
      custom.copyWith(trackHeight: 1),
      custom.copyWith(trackHeightActive: 1),
      custom.copyWith(thumbRadius: 1),
      custom.copyWith(thumbRadiusActive: 1),
      custom.copyWith(miniProgressHeight: 1),
      custom.copyWith(spinnerStrokeWidth: 1),
      custom.copyWith(spacing: 1),
      custom.copyWith(buttonPadding: EdgeInsets.zero),
      custom.copyWith(barPadding: EdgeInsets.zero),
      custom.copyWith(timeTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(titleTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(fadeDuration: Duration.zero),
      custom.copyWith(autoHideDelay: Duration.zero),
      custom.copyWith(curve: Curves.easeIn),
    ];
    for (final variant in variants) {
      expect(variant, isNot(custom));
    }
  });

  test('lerp interpole les valeurs et bascule les durées à mi-chemin', () {
    const base = KitoPlayerTheme();

    expect(base.lerp(null, 0.5), same(base));
    expect(base.lerp(custom, 0), base);
    expect(base.lerp(custom, 1), custom);
    final middle = base.lerp(custom, 0.5);
    expect(middle.centerIconSize, 56);
    expect(middle.trackHeight, 3.5);
    expect(base.lerp(custom, 0.4).fadeDuration, base.fadeDuration);
    expect(middle.fadeDuration, custom.fadeDuration);
    expect(middle.curve, custom.curve);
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
