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
    rippleColor: Color(0x77777777),
    sheetBackground: Color(0xFF101010),
    sheetBarrierColor: Color(0x40000000),
    sheetControlColor: Color(0xFF505050),
    sheetBorder: BorderSide(color: Color(0xFF777777), width: 2),
    subtitleBackgroundColor: Color(0x80000000),
    thumbnailBorderColor: Color(0xFFEEEEEE),
    sideActionBackground: Color(0x88888888),
    iconSize: 20,
    centerIconSize: 64,
    seekIconSize: 40,
    sideActionIconSize: 36,
    trackHeight: 4,
    trackHeightActive: 8,
    thumbRadius: 5,
    thumbRadiusActive: 10,
    miniProgressHeight: 3,
    gaugeLength: 160,
    gaugeThickness: 6,
    chapterGap: 4,
    sheetRadius: 24,
    sheetMaxWidth: 640,
    sheetHandleSize: Size(48, 6),
    sheetBlurSigma: 12,
    subtitleRadius: 8,
    thumbnailWidth: 200,
    thumbnailBorderWidth: 4,
    thumbnailRadius: 6,
    spinnerStrokeWidth: 2,
    spacing: 8,
    buttonPadding: EdgeInsets.all(4),
    barPadding: EdgeInsets.all(2),
    subtitlePadding: EdgeInsets.all(6),
    timeTextStyle: TextStyle(fontSize: 11),
    titleTextStyle: TextStyle(fontSize: 18),
    gestureLabelStyle: TextStyle(fontSize: 12),
    sheetTextStyle: TextStyle(fontSize: 17),
    sheetValueTextStyle: TextStyle(fontSize: 13),
    sheetHeadlineTextStyle: TextStyle(fontSize: 30),
    subtitleTextStyle: TextStyle(fontSize: 20),
    sideActionTextStyle: TextStyle(fontSize: 14),
    sideInfoTextStyle: TextStyle(fontSize: 18),
    fadeDuration: Duration(milliseconds: 300),
    autoHideDelay: Duration(seconds: 5),
    toastDuration: Duration(seconds: 2),
    curve: Curves.linear,
    showSeekButtons: true,
    icons: KitoIcons(play: Icons.play_circle_rounded),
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
    expect(theme.rippleColor, const Color(0x33FFFFFF));
    expect(theme.gaugeLength, 120);
    expect(theme.gaugeThickness, 4);
    expect(theme.toastDuration, const Duration(seconds: 1));
    expect(
      theme.gestureLabelStyle.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    // Menus et sous-titres : standards UI et spec.
    expect(theme.sheetRadius, 16);
    expect(theme.chapterGap, 2);
    expect(theme.subtitleBackgroundColor, const Color(0xBF000000));
    expect(theme.subtitleTextStyle.color, const Color(0xFFFFFFFF));
    // Rien de flouté ni de bordé, pas de boutons ±10 s (comme dans l'app
    // YouTube), icônes Material.
    expect(theme.sheetBlurSigma, 0);
    expect(theme.sheetBorder, BorderSide.none);
    expect(theme.showSeekButtons, isFalse);
    expect(theme.icons, const KitoIcons());
    // Actions latérales : le rond du bouton central, et des textes ombrés
    // pour rester lisibles sur une image claire.
    expect(theme.sideActionBackground, theme.centerButtonColor);
    expect(theme.sideActionIconSize, 28);
    expect(theme.sideActionTextStyle.color, const Color(0xFFFFFFFF));
    expect(theme.sideActionTextStyle.shadows, isNotEmpty);
    expect(theme.sideInfoTextStyle.color, const Color(0xFFFFFFFF));
    expect(theme.sideInfoTextStyle.shadows, isNotEmpty);
  });

  group('presets', () {
    test('youtube est le thème par défaut, avec l’accent choisi', () {
      expect(const KitoPlayerTheme.youtube(), const KitoPlayerTheme());
      expect(
        const KitoPlayerTheme.youtube(accent: Color(0xFF3EA6FF)),
        const KitoPlayerTheme(accent: Color(0xFF3EA6FF)),
      );
    });

    test('minimal : ni boutons ±10 s ni curseur au repos, barre fine', () {
      const youtube = KitoPlayerTheme.youtube();
      const theme = KitoPlayerTheme.minimal();

      expect(theme.showSeekButtons, isFalse);
      expect(theme.trackHeight, lessThan(youtube.trackHeight));
      expect(theme.trackHeightActive, lessThan(youtube.trackHeightActive));
      expect(theme.thumbRadius, 0);
      expect(theme.thumbRadiusActive, greaterThan(0));
      expect(theme.centerIconSize, lessThan(youtube.centerIconSize));
      expect(theme.sideActionIconSize, lessThan(youtube.sideActionIconSize));
      expect(theme.accent, const Color(0xFFFFFFFF));
      expect(
        const KitoPlayerTheme.minimal(accent: Color(0xFFFF0000)).accent,
        const Color(0xFFFF0000),
      );
    });

    test('cinematic : menus floutés, translucides et bordés, accent néon', () {
      const theme = KitoPlayerTheme.cinematic();

      expect(theme.sheetBlurSigma, greaterThan(0));
      expect(theme.sheetBackground.a, lessThan(1));
      expect(theme.sheetBorder.style, BorderStyle.solid);
      expect(theme.sheetBorder.width, greaterThan(0));
      expect(theme.accent, const Color(0xFF00E5FF));
      expect(theme.thumbnailBorderColor, theme.accent);
      expect(theme.showSeekButtons, isFalse);
      // Boutons latéraux translucides, comme le bouton central.
      expect(theme.sideActionBackground, theme.centerButtonColor);

      const pink = KitoPlayerTheme.cinematic(accent: Color(0xFFFF2BD6));
      expect(pink.accent, const Color(0xFFFF2BD6));
      expect(pink.thumbnailBorderColor, const Color(0xFFFF2BD6));
    });

    test('les trois presets sont distincts', () {
      expect({
        const KitoPlayerTheme.youtube(),
        const KitoPlayerTheme.minimal(),
        const KitoPlayerTheme.cinematic(),
      }, hasLength(3));
    });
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
      rippleColor: custom.rippleColor,
      sheetBackground: custom.sheetBackground,
      sheetBarrierColor: custom.sheetBarrierColor,
      sheetControlColor: custom.sheetControlColor,
      sheetBorder: custom.sheetBorder,
      subtitleBackgroundColor: custom.subtitleBackgroundColor,
      thumbnailBorderColor: custom.thumbnailBorderColor,
      sideActionBackground: custom.sideActionBackground,
      iconSize: custom.iconSize,
      centerIconSize: custom.centerIconSize,
      seekIconSize: custom.seekIconSize,
      sideActionIconSize: custom.sideActionIconSize,
      trackHeight: custom.trackHeight,
      trackHeightActive: custom.trackHeightActive,
      thumbRadius: custom.thumbRadius,
      thumbRadiusActive: custom.thumbRadiusActive,
      miniProgressHeight: custom.miniProgressHeight,
      gaugeLength: custom.gaugeLength,
      gaugeThickness: custom.gaugeThickness,
      chapterGap: custom.chapterGap,
      sheetRadius: custom.sheetRadius,
      sheetMaxWidth: custom.sheetMaxWidth,
      sheetHandleSize: custom.sheetHandleSize,
      sheetBlurSigma: custom.sheetBlurSigma,
      subtitleRadius: custom.subtitleRadius,
      thumbnailWidth: custom.thumbnailWidth,
      thumbnailBorderWidth: custom.thumbnailBorderWidth,
      thumbnailRadius: custom.thumbnailRadius,
      spinnerStrokeWidth: custom.spinnerStrokeWidth,
      spacing: custom.spacing,
      buttonPadding: custom.buttonPadding,
      barPadding: custom.barPadding,
      subtitlePadding: custom.subtitlePadding,
      timeTextStyle: custom.timeTextStyle,
      titleTextStyle: custom.titleTextStyle,
      gestureLabelStyle: custom.gestureLabelStyle,
      sheetTextStyle: custom.sheetTextStyle,
      sheetValueTextStyle: custom.sheetValueTextStyle,
      sheetHeadlineTextStyle: custom.sheetHeadlineTextStyle,
      subtitleTextStyle: custom.subtitleTextStyle,
      sideActionTextStyle: custom.sideActionTextStyle,
      sideInfoTextStyle: custom.sideInfoTextStyle,
      fadeDuration: custom.fadeDuration,
      autoHideDelay: custom.autoHideDelay,
      toastDuration: custom.toastDuration,
      curve: custom.curve,
      showSeekButtons: custom.showSeekButtons,
      icons: custom.icons,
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
      custom.copyWith(rippleColor: color),
      custom.copyWith(sheetBackground: color),
      custom.copyWith(sheetBarrierColor: color),
      custom.copyWith(sheetControlColor: color),
      custom.copyWith(sheetBorder: BorderSide.none),
      custom.copyWith(subtitleBackgroundColor: color),
      custom.copyWith(thumbnailBorderColor: color),
      custom.copyWith(sideActionBackground: color),
      custom.copyWith(iconSize: 1),
      custom.copyWith(centerIconSize: 1),
      custom.copyWith(seekIconSize: 1),
      custom.copyWith(sideActionIconSize: 1),
      custom.copyWith(trackHeight: 1),
      custom.copyWith(trackHeightActive: 1),
      custom.copyWith(thumbRadius: 1),
      custom.copyWith(thumbRadiusActive: 1),
      custom.copyWith(miniProgressHeight: 1),
      custom.copyWith(gaugeLength: 1),
      custom.copyWith(gaugeThickness: 1),
      custom.copyWith(chapterGap: 1),
      custom.copyWith(sheetRadius: 1),
      custom.copyWith(sheetMaxWidth: 1),
      custom.copyWith(sheetHandleSize: Size.zero),
      custom.copyWith(sheetBlurSigma: 1),
      custom.copyWith(subtitleRadius: 1),
      custom.copyWith(thumbnailWidth: 1),
      custom.copyWith(thumbnailBorderWidth: 1),
      custom.copyWith(thumbnailRadius: 1),
      custom.copyWith(spinnerStrokeWidth: 1),
      custom.copyWith(spacing: 1),
      custom.copyWith(buttonPadding: EdgeInsets.zero),
      custom.copyWith(barPadding: EdgeInsets.zero),
      custom.copyWith(subtitlePadding: EdgeInsets.zero),
      custom.copyWith(timeTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(titleTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(gestureLabelStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(sheetTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(sheetValueTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(sheetHeadlineTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(subtitleTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(sideActionTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(sideInfoTextStyle: const TextStyle(fontSize: 1)),
      custom.copyWith(fadeDuration: Duration.zero),
      custom.copyWith(autoHideDelay: Duration.zero),
      custom.copyWith(toastDuration: Duration.zero),
      custom.copyWith(curve: Curves.easeIn),
      custom.copyWith(showSeekButtons: false),
      custom.copyWith(icons: const KitoIcons()),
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
    expect(middle.gaugeLength, 140);
    expect(middle.gaugeThickness, 5);
    expect(middle.gestureLabelStyle.fontSize, 13);
    expect(middle.sheetRadius, 20);
    expect(middle.sheetHandleSize, const Size(42, 5));
    expect(middle.sheetHeadlineTextStyle.fontSize, 27);
    expect(middle.thumbnailWidth, 180);
    expect(middle.subtitleTextStyle.fontSize, 18);
    expect(middle.subtitlePadding, isNot(base.subtitlePadding));
    expect(middle.sideActionIconSize, 32);
    expect(middle.sideActionTextStyle.fontSize, 13);
    expect(middle.sideInfoTextStyle.fontSize, 16);
    expect(
      middle.sideActionBackground,
      Color.lerp(base.sideActionBackground, custom.sideActionBackground, 0.5),
    );
    expect(base.lerp(custom, 0.4).fadeDuration, base.fadeDuration);
    expect(base.lerp(custom, 0.4).toastDuration, base.toastDuration);
    expect(middle.fadeDuration, custom.fadeDuration);
    expect(middle.toastDuration, custom.toastDuration);
    expect(middle.curve, custom.curve);
    // Flou et bordure s'interpolent ; boutons et icônes basculent.
    expect(middle.sheetBlurSigma, 6);
    expect(middle.sheetBorder.width, 1);
    expect(base.lerp(custom, 0.4).showSeekButtons, isFalse);
    expect(base.lerp(custom, 0.4).icons, const KitoIcons());
    expect(middle.showSeekButtons, isTrue);
    expect(middle.icons, custom.icons);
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
