import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

const _hd = VideoQuality(label: '720p', url: 'https://example.com/720.m3u8');
const _sd = VideoQuality(label: '360p', url: 'https://example.com/360.m3u8');
const _french = SubtitleTrack.memory(label: 'Français', text: 'WEBVTT\n');
const _full = VideoSource.network(
  'https://example.com/master.m3u8',
  qualities: [_hd, _sd],
  subtitles: [_french],
);

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  Future<KitoPlayerController> pumpButton(
    WidgetTester tester, {
    VideoSource source = _full,
    KitoPlayerTheme? theme,
  }) async {
    final controller = fakeController(engines, source: source);
    await controller.initialize();
    await tester.pumpApp(
      KitoPlayerScope(
        theme: theme,
        child: Align(
          alignment: Alignment.topRight,
          child: KitoSettingsButton(controller: controller),
        ),
      ),
    );
    return controller;
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('le menu montre chaque réglage avec sa valeur actuelle', (
    tester,
  ) async {
    await pumpButton(tester);
    await open(tester);

    expect(find.text('Quality'), findsOneWidget);
    // Vidéo factice en 1920 × 1080.
    expect(find.text('Auto (1080p)'), findsOneWidget);
    expect(find.text('Playback speed'), findsOneWidget);
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Subtitles'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
  });

  testWidgets('le preset cinematic floute la vidéo derrière le menu et le '
      'borde ; par défaut, ni flou ni bordure', (tester) async {
    RoundedRectangleBorder cardShape() =>
        tester
                .widget<Material>(
                  find
                      .ancestor(
                        of: find.text('Quality'),
                        matching: find.byType(Material),
                      )
                      .first,
                )
                .shape!
            as RoundedRectangleBorder;

    await pumpButton(tester);
    await open(tester);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(cardShape().side, BorderSide.none);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    const cinematic = KitoPlayerTheme.cinematic();
    await pumpButton(tester, theme: cinematic);
    await open(tester);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(cardShape().side, cinematic.sheetBorder);
    expect(cardShape().borderRadius, BorderRadius.circular(24));

    // La pastille choisie reste lisible sur le menu translucide.
    await tester.tap(find.text('Playback speed'));
    await tester.pumpAndSettle();
    final selected = tester.widget<Text>(find.text('1.0'));
    expect(selected.style?.color?.a, 1);
  });

  testWidgets('sans qualités ni sous-titres, seule la vitesse reste', (
    tester,
  ) async {
    await pumpButton(tester, source: testSource);
    await open(tester);

    expect(find.text('Quality'), findsNothing);
    expect(find.text('Subtitles'), findsNothing);
    expect(find.text('Playback speed'), findsOneWidget);
  });

  testWidgets('choisir une qualité la change et ferme le menu', (tester) async {
    final controller = await pumpButton(tester);
    await open(tester);

    await tester.tap(find.text('Quality'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.text('Auto (1080p)'), findsOneWidget);
    await tester.tap(find.text('360p'));
    await tester.pumpAndSettle();

    expect(controller.value.quality, _sd);
    expect(engines.engines, hasLength(2));
    expect(find.text('360p'), findsNothing);
  });

  testWidgets('la vitesse, à la YouTube : en grand, − curseur +, et les '
      'raccourcis, « Normal » sous 1.0 ; le menu reste ouvert', (tester) async {
    final controller = await pumpButton(tester);
    await open(tester);

    await tester.tap(find.text('Playback speed'));
    await tester.pumpAndSettle();
    expect(find.text('1x'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    for (final chip in ['0.25', '1.0', '1.25', '1.5', '2.0']) {
      expect(find.text(chip), findsOneWidget, reason: chip);
    }
    final normal = tester.getRect(find.text('Normal'));
    final one = tester.getRect(find.text('1.0'));
    expect(normal.top, greaterThan(one.bottom));
    expect(normal.center.dx, closeTo(one.center.dx, 1));

    // Au milieu du curseur : 1,125, arrondi au pas de 0,05.
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    expect(controller.value.speed, closeTo(1.15, 1e-9));
    expect(find.text('1.15x'), findsOneWidget);

    await tester.tap(find.byTooltip('Faster'));
    await tester.pump();
    expect(controller.value.speed, closeTo(1.2, 1e-9));
    await tester.tap(find.byTooltip('Slower'));
    await tester.pump();
    await tester.tap(find.byTooltip('Slower'));
    await tester.pump();
    expect(controller.value.speed, closeTo(1.1, 1e-9));

    await tester.tap(find.text('1.5'));
    await tester.pumpAndSettle();
    expect(controller.value.speed, 1.5);
    expect(find.text('1.5x'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
  });

  testWidgets('aux bornes, « − » ou « + » s’éteint', (tester) async {
    await pumpButton(tester);
    await open(tester);
    await tester.tap(find.text('Playback speed'));
    await tester.pumpAndSettle();
    IconButton button(IconData icon) =>
        tester.widget<IconButton>(find.widgetWithIcon(IconButton, icon));

    await tester.tap(find.text('0.25'));
    await tester.pump();
    expect(button(Icons.remove_rounded).onPressed, isNull);
    expect(button(Icons.add_rounded).onPressed, isNotNull);

    await tester.tap(find.text('2.0'));
    await tester.pump();
    expect(button(Icons.add_rounded).onPressed, isNull);
  });

  testWidgets('tirer la poignée vers le bas ferme le menu ; un petit geste le '
      'remet en place', (tester) async {
    await pumpButton(tester);
    await open(tester);
    final handle = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is ShapeDecoration &&
          (widget.decoration as ShapeDecoration).shape is StadiumBorder,
    );
    final top = tester.getTopLeft(find.text('Quality')).dy;

    await tester.drag(handle, const Offset(0, 20));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Quality')).dy, top);

    await tester.drag(handle, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('Quality'), findsNothing);
  });

  testWidgets('choisir des sous-titres les affiche, Off les éteint', (
    tester,
  ) async {
    final controller = await pumpButton(tester);
    await open(tester);
    await tester.tap(find.text('Subtitles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Français'));
    await tester.pumpAndSettle();
    expect(controller.value.subtitle, _french);

    await open(tester);
    expect(find.text('Français'), findsOneWidget);
    await tester.tap(find.text('Subtitles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();
    expect(controller.value.subtitle, isNull);
  });

  testWidgets('le retour ramène au menu, toucher à côté le ferme', (
    tester,
  ) async {
    await pumpButton(tester);
    await open(tester);
    await tester.tap(find.text('Playback speed'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Quality'), findsOneWidget);
    expect(find.byType(Slider), findsNothing);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Quality'), findsNothing);
  });

  testWidgets('fonctionne sans localisations Material (ADR 0006)', (
    tester,
  ) async {
    final controller = fakeController(engines, source: _full);
    await controller.initialize();
    // Une app sans MaterialApp de material_ui : comme une app restée sur
    // package:flutter/material.dart, elle n'en fournit pas les
    // localisations.
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, child) => Navigator(
          onGenerateRoute: (settings) => PageRouteBuilder<void>(
            // Le Material du lecteur, posé par KitoPlayerBody.
            pageBuilder: (context, _, _) => Material(
              type: MaterialType.transparency,
              child: Center(child: KitoSettingsButton(controller: controller)),
            ),
          ),
        ),
      ),
    );

    await open(tester);
    await tester.tap(find.text('Playback speed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2.0'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(controller.value.speed, 2);
  });
}
