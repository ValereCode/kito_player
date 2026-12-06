import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_drag.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/fake_system_controls.dart';
import '../../../helpers/pump_app.dart';

/// Page plein écran factice : enregistre ce que les glissements lui
/// demandent.
class _FakePage implements KitoFullscreenDrag {
  final List<double> offsets = <double>[];
  final List<bool> ends = <bool>[];

  @override
  void update(double offset) => offsets.add(offset);

  @override
  void end({required bool close}) => ends.add(close);
}

void main() {
  // 320 × 180 : un pixel horizontal vaut 90 s / 320, un pixel vertical
  // 1/180 du niveau de luminosité ou de volume.
  const size = Size(320, 180);
  const window = Duration(milliseconds: 600);
  // Un fondu de 200 ms ne se termine qu'à une frame qui le dépasse.
  const fadeOut = Duration(milliseconds: 250);
  const longPress = Duration(milliseconds: 550);

  late FakeEngineFactory engines;
  late FakeSystemControls system;
  late int taps;
  late int starts;

  setUp(() {
    engines = FakeEngineFactory();
    system = FakeSystemControls();
    taps = 0;
    starts = 0;
  });

  Future<KitoPlayerController> pumpLayer(
    WidgetTester tester, {
    KitoPlayerConfig config = const KitoPlayerConfig(),
    bool initialize = true,
    bool fullscreen = false,
    KitoFullscreenDrag? page,
    KitoThumbnailBuilder? thumbnailBuilder,
  }) async {
    final controller = fakeController(engines, config: config);
    if (initialize) await controller.initialize();
    if (fullscreen) controller.enterFullscreen();
    Widget layer = KitoGestureLayer(
      controller: controller,
      onTap: () => taps++,
      onGestureStart: () => starts++,
      thumbnailBuilder: thumbnailBuilder,
    );
    if (page != null) {
      layer = KitoFullscreenDragScope(drag: page, child: layer);
    }
    await tester.pumpApp(
      KitoPlayerScope(systemControls: system, child: layer),
      size: size,
    );
    return controller;
  }

  Rect area(WidgetTester tester) =>
      tester.getRect(find.byType(KitoGestureLayer));

  Offset leftHalf(WidgetTester tester) =>
      area(tester).centerLeft + const Offset(40, 0);

  Offset rightHalf(WidgetTester tester) =>
      area(tester).centerRight - const Offset(40, 0);

  Offset leftThird(WidgetTester tester) =>
      area(tester).centerLeft + const Offset(30, 0);

  Offset rightThird(WidgetTester tester) =>
      area(tester).centerRight - const Offset(30, 0);

  Future<void> doubleTap(WidgetTester tester, Offset position) async {
    await tester.tapAt(position);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(position);
    await tester.pump();
  }

  /// Pose un doigt en [from], franchit le seuil de départ (12 px) par un
  /// premier pas de 20 px, puis glisse de [by] : le geste mesure [by].
  Future<TestGesture> swipe(WidgetTester tester, Offset from, Offset by) async {
    final gesture = await tester.startGesture(from);
    await gesture.moveBy(by / by.distance * 20);
    await tester.pump();
    await gesture.moveBy(by);
    await tester.pump();
    return gesture;
  }

  /// Deux doigts écartés de [from] px, qui finissent à [to] px.
  Future<void> pinch(
    WidgetTester tester, {
    required double from,
    required double to,
  }) async {
    final center = area(tester).center;
    final first = await tester.startGesture(center - Offset(from / 2, 0));
    final second = await tester.startGesture(center + Offset(from / 2, 0));
    final change = (to - from) / 2;
    await first.moveBy(Offset(-change, 0));
    await second.moveBy(Offset(change, 0));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pump();
  }

  /// Laisse passer la fenêtre de cumul et le fondu de l'ondulation.
  Future<void> endWindow(WidgetTester tester) async {
    await tester.pump(window);
    await tester.pump(fadeOut);
  }

  group('tap simple et double-tap', () {
    testWidgets('un tap simple attend le délai du double-tap avant onTap', (
      tester,
    ) async {
      await pumpLayer(tester);

      await tester.tapAt(leftHalf(tester));
      await tester.pump();
      expect(taps, 0);
      await tester.pump(kDoubleTapTimeout);

      expect(taps, 1);
      expect(starts, 0);
      expect(engines.last.seekTargets, isEmpty);
    });

    testWidgets('un double-tap à droite avance de 10 s avec l’ondulation, '
        'sans tap simple', (tester) async {
      await pumpLayer(tester);

      await doubleTap(tester, rightHalf(tester));

      expect(engines.last.seekTargets, [const Duration(seconds: 10)]);
      expect(find.text('+10 s'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsNWidgets(3));
      expect(starts, 1);

      await endWindow(tester);
      expect(find.text('+10 s'), findsNothing);
      expect(taps, 0);
    });

    testWidgets('l’ondulation reste dans le lecteur, sans déborder dessus ni '
        'dessous', (tester) async {
      await pumpLayer(tester);

      await doubleTap(tester, rightHalf(tester));

      // L'ovale déborde exprès : le rectangle le plus proche le borne.
      final oval = find.descendant(
        of: find.byType(KitoGestureLayer),
        matching: find.byType(ClipPath),
      );
      final bound = tester.getRect(
        find.ancestor(of: oval, matching: find.byType(ClipRect)).first,
      );
      final player = area(tester);
      expect(bound.top, greaterThanOrEqualTo(player.top));
      expect(bound.bottom, lessThanOrEqualTo(player.bottom));
      expect(bound.left, greaterThanOrEqualTo(player.center.dx));

      await endWindow(tester);
    });

    testWidgets('les taps suivants se cumulent : −10 s, −20 s, −30 s', (
      tester,
    ) async {
      final controller = await pumpLayer(tester);
      engines.last.emitPosition(const Duration(seconds: 60));
      await tester.pump();

      await doubleTap(tester, leftHalf(tester));
      expect(find.text('−10 s'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tapAt(leftHalf(tester));
      await tester.pump();
      expect(find.text('−20 s'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(leftHalf(tester));
      await tester.pump();

      expect(find.text('−30 s'), findsOneWidget);
      expect(engines.last.seekTargets, const [
        Duration(seconds: 50),
        Duration(seconds: 40),
        Duration(seconds: 30),
      ]);
      expect(controller.value.position, const Duration(seconds: 30));
      expect(starts, 1);
      expect(taps, 0);
      await endWindow(tester);
    });

    testWidgets('changer de côté pendant le cumul repart de 10 s', (
      tester,
    ) async {
      await pumpLayer(tester);
      engines.last.emitPosition(const Duration(seconds: 60));
      await tester.pump();

      await doubleTap(tester, rightHalf(tester));
      await tester.tapAt(leftHalf(tester));
      await tester.pump();

      expect(find.text('−10 s'), findsOneWidget);
      expect(engines.last.seekTargets, const [
        Duration(seconds: 70),
        Duration(seconds: 60),
      ]);
      await endWindow(tester);
    });

    testWidgets('après la fenêtre de cumul, un tap redevient un tap simple', (
      tester,
    ) async {
      await pumpLayer(tester);
      await doubleTap(tester, rightHalf(tester));
      await endWindow(tester);

      await tester.tapAt(rightHalf(tester));
      await tester.pump(kDoubleTapTimeout);

      expect(taps, 1);
      expect(engines.last.seekTargets, hasLength(1));
    });

    testWidgets(
      'deux taps sur des moitiés différentes font deux taps simples',
      (tester) async {
        await pumpLayer(tester);

        await tester.tapAt(leftHalf(tester));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(rightHalf(tester));
        await tester.pump();
        expect(taps, 1);
        await tester.pump(kDoubleTapTimeout);

        expect(taps, 2);
        expect(engines.last.seekTargets, isEmpty);
      },
    );
  });

  group('appui long', () {
    testWidgets('en lecture : 2x avec pastille et vibration, puis la vitesse '
        'd’avant', (tester) async {
      final controller = await pumpLayer(tester);
      await controller.setSpeed(1.5);
      await controller.play();
      await tester.pump();

      final gesture = await tester.startGesture(area(tester).center);
      await tester.pump(longPress);
      expect(controller.value.speed, 2);
      expect(find.text('2x'), findsOneWidget);
      expect(system.haptics, 1);
      expect(starts, 1);

      await gesture.up();
      await tester.pump();
      expect(controller.value.speed, 1.5);
      await tester.pump(fadeOut);

      expect(find.text('2x'), findsNothing);
      expect(taps, 0);
    });

    testWidgets('en pause, l’appui long ne change rien', (tester) async {
      final controller = await pumpLayer(tester);

      final gesture = await tester.startGesture(area(tester).center);
      await tester.pump(longPress);
      await gesture.up();
      await tester.pump();

      expect(controller.value.speed, 1);
      expect(find.text('2x'), findsNothing);
      expect(system.haptics, 0);
      expect(taps, 0);
    });
  });

  group('glisser horizontal', () {
    testWidgets('l’aperçu montre aussi la vignette du temps cible', (
      tester,
    ) async {
      await pumpLayer(
        tester,
        thumbnailBuilder: (context, position) =>
            Text('vignette ${position.inSeconds}'),
      );
      engines.last.emitPosition(const Duration(seconds: 60));
      await tester.pump();

      final gesture = await swipe(
        tester,
        area(tester).center,
        const Offset(80, 0),
      );
      expect(find.text('vignette 82'), findsOneWidget);
      expect(find.byType(KitoThumbnail), findsOneWidget);

      await gesture.up();
      // La frame du relâchement lance le fondu, la suivante l'achève.
      await tester.pump();
      await tester.pump(fadeOut);
      expect(find.byType(KitoThumbnail), findsNothing);
    });

    testWidgets(
      'montre le temps cible et l’écart, puis cherche au relâchement',
      (tester) async {
        await pumpLayer(tester);
        engines.last.emitPosition(const Duration(seconds: 60));
        await tester.pump();

        final gesture = await swipe(
          tester,
          area(tester).center,
          const Offset(80, 0),
        );
        // 80 px sur 320 : un quart de dragSeekRange (90 s), soit 22,5 s.
        expect(find.text('1:22'), findsOneWidget);
        expect(find.text('+0:22'), findsOneWidget);
        expect(engines.last.seekTargets, isEmpty);
        expect(starts, 1);

        await gesture.up();
        await tester.pump();
        expect(engines.last.seekTargets, [const Duration(milliseconds: 82500)]);
        await tester.pump(fadeOut);

        expect(find.text('1:22'), findsNothing);
        expect(taps, 0);
      },
    );

    testWidgets('la cible ne passe pas sous zéro', (tester) async {
      await pumpLayer(tester);
      engines.last.emitPosition(const Duration(seconds: 5));
      await tester.pump();

      final gesture = await swipe(
        tester,
        area(tester).center,
        const Offset(-100, 0),
      );
      expect(find.text('0:00'), findsOneWidget);
      expect(find.text('−0:05'), findsOneWidget);
      await gesture.up();
      await tester.pump();

      expect(engines.last.seekTargets, [Duration.zero]);
    });

    testWidgets('ni au-delà de la durée', (tester) async {
      await pumpLayer(tester);
      engines.last.emitPosition(const Duration(seconds: 110));
      await tester.pump();

      final gesture = await swipe(
        tester,
        area(tester).center,
        const Offset(100, 0),
      );
      expect(find.text('2:00'), findsOneWidget);
      await gesture.up();
      await tester.pump();

      expect(engines.last.seekTargets, [const Duration(minutes: 2)]);
    });
  });

  group('glisser vertical', () {
    testWidgets('en plein écran : la luminosité à gauche, le volume à droite, '
        'avec une jauge', (tester) async {
      await pumpLayer(tester, fullscreen: true);

      var gesture = await swipe(
        tester,
        leftThird(tester),
        const Offset(0, -45),
      );
      // 45 px sur 180 : un quart de la plage, au-dessus de 0,5.
      expect(system.brightnessLevel, 0.75);
      expect(find.byIcon(Icons.brightness_high_rounded), findsOneWidget);
      expect(starts, 1);
      await gesture.up();
      await tester.pump();
      await tester.pump(fadeOut);
      expect(find.byIcon(Icons.brightness_high_rounded), findsNothing);

      gesture = await swipe(tester, rightThird(tester), const Offset(0, 90));
      expect(system.volumeLevel, 0);
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
      await gesture.up();
      await tester.pump();

      expect(system.calls, containsAll(['setBrightness', 'setVolume']));
      expect(taps, 0);
    });

    testWidgets('hors plein écran, glisser vers le haut entre en plein écran '
        'sans toucher à la luminosité', (tester) async {
      final controller = await pumpLayer(tester);

      final gesture = await swipe(
        tester,
        leftThird(tester),
        const Offset(0, -60),
      );
      await gesture.up();
      await tester.pump();

      expect(controller.value.isFullscreen, isTrue);
      expect(system.calls, isNot(contains('setBrightness')));
    });

    testWidgets('avec volumeBrightnessInline, la luminosité marche hors plein '
        'écran', (tester) async {
      final controller = await pumpLayer(
        tester,
        config: const KitoPlayerConfig(volumeBrightnessInline: true),
      );

      final gesture = await swipe(
        tester,
        leftThird(tester),
        const Offset(0, -45),
      );
      await gesture.up();
      await tester.pump();

      expect(system.brightnessLevel, 0.75);
      expect(controller.value.isFullscreen, isFalse);
    });

    testWidgets('en plein écran, glisser vers le bas entraîne la page puis la '
        'ferme', (tester) async {
      final page = _FakePage();
      await pumpLayer(tester, fullscreen: true, page: page);

      final gesture = await swipe(
        tester,
        area(tester).center,
        const Offset(0, 60),
      );
      expect(page.offsets.last, 60);
      await gesture.up();
      await tester.pump();

      expect(page.ends, [true]);
    });

    testWidgets('un glissement court remet la page en place', (tester) async {
      final page = _FakePage();
      final controller = await pumpLayer(tester, fullscreen: true, page: page);

      final gesture = await swipe(
        tester,
        area(tester).center,
        const Offset(0, 20),
      );
      await gesture.up();
      await tester.pump();

      expect(page.ends, [false]);
      expect(controller.value.isFullscreen, isTrue);
    });

    testWidgets('sans page plein écran, glisser vers le bas quitte le plein '
        'écran', (tester) async {
      final controller = await pumpLayer(tester, fullscreen: true);

      final gesture = await swipe(
        tester,
        area(tester).center,
        const Offset(0, 60),
      );
      await gesture.up();
      await tester.pump();

      expect(controller.value.isFullscreen, isFalse);
    });

    testWidgets(
      'swipeToToggleFullscreen à false : le glissement ne fait rien',
      (tester) async {
        final controller = await pumpLayer(
          tester,
          config: const KitoPlayerConfig(swipeToToggleFullscreen: false),
        );

        final gesture = await swipe(
          tester,
          area(tester).center,
          const Offset(0, -60),
        );
        await gesture.up();
        await tester.pump();

        expect(controller.value.isFullscreen, isFalse);
        expect(starts, 0);
      },
    );
  });

  group('pincer', () {
    testWidgets('en plein écran, écarter remplit l’écran et pincer revient, '
        'chaque fois avec un toast', (tester) async {
      final controller = await pumpLayer(tester, fullscreen: true);

      await pinch(tester, from: 60, to: 120);
      expect(controller.value.isZoomed, isTrue);
      expect(find.text('Zoomed to fill'), findsOneWidget);
      expect(starts, 1);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(fadeOut);
      expect(find.text('Zoomed to fill'), findsNothing);

      await pinch(tester, from: 120, to: 60);
      expect(controller.value.isZoomed, isFalse);
      expect(find.text('Original'), findsOneWidget);

      // Lever un doigt ne transforme pas l'autre en recherche.
      expect(engines.last.seekTargets, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(fadeOut);
    });

    testWidgets('le doigt qui reste après un pincement ne fait plus rien', (
      tester,
    ) async {
      await pumpLayer(tester, fullscreen: true);
      final center = area(tester).center;
      final first = await tester.startGesture(center - const Offset(30, 0));
      final second = await tester.startGesture(center + const Offset(30, 0));
      await first.moveBy(const Offset(-30, 0));
      await second.moveBy(const Offset(30, 0));
      await tester.pump();

      await first.up();
      await second.moveBy(const Offset(60, 0));
      await second.moveBy(const Offset(60, 0));
      await tester.pump();
      await second.up();
      await tester.pump();

      // Ni recherche, ni aperçu de temps cible.
      expect(engines.last.seekTargets, isEmpty);
      expect(find.textContaining(':'), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(fadeOut);
    });

    testWidgets('hors plein écran, le pincement ne fait rien', (tester) async {
      final controller = await pumpLayer(tester);

      await pinch(tester, from: 60, to: 120);

      expect(controller.value.isZoomed, isFalse);
      expect(starts, 0);
      expect(taps, 0);
    });
  });

  group('gestes désactivés', () {
    testWidgets('enableGestures à false : chaque tap appelle onTap aussitôt, '
        'et rien d’autre', (tester) async {
      final controller = await pumpLayer(
        tester,
        config: const KitoPlayerConfig(enableGestures: false),
      );

      await doubleTap(tester, rightHalf(tester));
      expect(taps, 2);
      final gesture = await swipe(
        tester,
        area(tester).center,
        const Offset(0, -60),
      );
      await gesture.up();
      await tester.pump();

      expect(engines.last.seekTargets, isEmpty);
      expect(controller.value.isFullscreen, isFalse);
      expect(starts, 0);
    });

    testWidgets('avant le chargement, un tap appelle onTap aussitôt', (
      tester,
    ) async {
      await pumpLayer(tester, initialize: false);

      await tester.tapAt(rightHalf(tester));
      await tester.pump();

      expect(taps, 1);
    });
  });

  group('cycle de vie', () {
    testWidgets('retirée, la couche rend la vitesse d’avant l’appui long et '
        'la luminosité du système', (tester) async {
      final controller = await pumpLayer(tester, fullscreen: true);
      await controller.play();
      await tester.pump();
      final brightness = await swipe(
        tester,
        leftThird(tester),
        const Offset(0, -45),
      );
      await brightness.up();
      await tester.pump();
      final press = await tester.startGesture(area(tester).center);
      await tester.pump(longPress);
      expect(controller.value.speed, 2);

      await tester.pumpWidget(const SizedBox());
      await press.up();

      expect(controller.value.speed, 1);
      expect(system.calls.last, 'resetBrightness');
    });

    testWidgets('changer de contrôleur pendant un appui long rend sa vitesse à '
        'l’ancien, sans toucher au nouveau', (tester) async {
      final first = await pumpLayer(tester);
      await first.play();
      await tester.pump();
      final press = await tester.startGesture(area(tester).center);
      await tester.pump(longPress);
      expect(first.value.speed, 2);

      final second = fakeController(engines);
      await second.initialize();
      await second.setSpeed(1.25);
      await tester.pumpApp(
        KitoPlayerScope(
          systemControls: system,
          child: KitoGestureLayer(controller: second),
        ),
        size: size,
      );
      await press.up();
      await tester.pump();

      expect(first.value.speed, 1);
      expect(second.value.speed, 1.25);
    });

    testWidgets('sans réglage de luminosité, elle ne touche pas au système', (
      tester,
    ) async {
      await pumpLayer(tester, fullscreen: true);
      await doubleTap(tester, rightHalf(tester));

      await tester.pumpWidget(const SizedBox());

      expect(system.calls, isNot(contains('resetBrightness')));
    });

    testWidgets('20 cycles de création et destruction au milieu des gestes, '
        'sans timer ni animation en attente', (tester) async {
      for (var cycle = 0; cycle < 20; cycle++) {
        final controller = await pumpLayer(tester, fullscreen: true);
        await controller.play();
        await tester.pump();
        // La fenêtre de cumul, les chevrons et l'ondulation restent ouverts.
        await doubleTap(tester, rightHalf(tester));
        final press = await tester.startGesture(area(tester).center);
        await tester.pump(longPress);
        await press.up();
        // Le toast du zoom aussi.
        await pinch(tester, from: 60, to: 120);

        await tester.pumpWidget(const SizedBox());

        expect(controller.value.speed, 1, reason: 'cycle $cycle');
        expect(
          tester.binding.transientCallbackCount,
          0,
          reason: 'cycle $cycle',
        );
      }
      // À la fin du test, le framework échoue si un timer reste en attente.
    });
  });
}
