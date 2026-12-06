import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  Future<KitoPlayerController> pumpControls(
    WidgetTester tester, {
    KitoPlayerConfig config = const KitoPlayerConfig(),
    VideoSource source = testSource,
    List<Widget> topBarActions = const <Widget>[],
    Size size = const Size(400, 225),
    Widget Function(Widget controls)? wrap,
    VoidCallback? onNext,
  }) async {
    final controller = fakeController(engines, source: source, config: config);
    await controller.initialize();
    final controls = KitoControls(
      controller: controller,
      topBarActions: topBarActions,
      onNext: onNext,
    );
    await tester.pumpApp(wrap?.call(controls) ?? controls, size: size);
    return controller;
  }

  double opacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
        find.descendant(
          of: find.byType(KitoControls),
          matching: find.byType(AnimatedOpacity),
        ),
      )
      .opacity;

  Rect controlsRect(WidgetTester tester) =>
      tester.getRect(find.byType(KitoControls));

  const autoHide = Duration(seconds: 3);

  testWidgets('restent visibles en pause, s’effacent après 3 s de lecture', (
    tester,
  ) async {
    final controller = await pumpControls(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(opacity(tester), 1);

    await controller.play();
    await tester.pump();
    await tester.pump(autoHide);

    expect(opacity(tester), 0);
    expect(find.byType(KitoMiniProgressBar), findsOneWidget);
  });

  testWidgets('un toucher sur la vidéo les affiche ou les masque', (
    tester,
  ) async {
    await pumpControls(tester);
    final empty = controlsRect(tester).centerLeft + const Offset(20, 0);

    // Un tap simple attend qu'aucun double-tap ne suive.
    await tester.tapAt(empty);
    await tester.pump(kDoubleTapTimeout);
    expect(opacity(tester), 0);

    await tester.tapAt(empty);
    await tester.pump(kDoubleTapTimeout);
    expect(opacity(tester), 1);
  });

  testWidgets('un geste sur la vidéo les masque', (tester) async {
    final controller = await pumpControls(tester);
    final empty = controlsRect(tester).centerRight - const Offset(20, 0);

    await tester.tapAt(empty);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(empty);
    await tester.pump();

    expect(opacity(tester), 0);
    expect(controller.value.position, const Duration(seconds: 10));
  });

  testWidgets('avec un lecteur d’écran, un geste ne les masque pas', (
    tester,
  ) async {
    await pumpControls(
      tester,
      wrap: (controls) => Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
          child: controls,
        ),
      ),
    );
    final empty = controlsRect(tester).centerRight - const Offset(20, 0);

    await tester.tapAt(empty);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(empty);
    await tester.pump();

    expect(opacity(tester), 1);
  });

  testWidgets('le dégradé et les textes laissent passer les touchers', (
    tester,
  ) async {
    await pumpControls(
      tester,
      source: const VideoSource.network(
        'https://example.com/video.mp4',
        title: 'Épisode 1',
      ),
    );

    final title = tester.getCenter(find.text('Épisode 1'));
    final time = tester.getCenter(find.byType(KitoTimeLabel));

    // Contrôles visibles : le titre transmet le tap aux gestes, qui les
    // masquent.
    await tester.tapAt(title);
    await tester.pump(kDoubleTapTimeout);
    expect(opacity(tester), 0);
    await tester.tapAt(title);
    await tester.pump(kDoubleTapTimeout);
    expect(opacity(tester), 1);

    // De nouveau visibles : le temps fait de même.
    await tester.tapAt(time);
    await tester.pump(kDoubleTapTimeout);
    expect(opacity(tester), 0);
  });

  testWidgets('toucher un bouton relance le délai sans les masquer', (
    tester,
  ) async {
    // Le bouton +10 s ne change ni l'état ni la page : on l'affiche ici.
    final controller = await pumpControls(
      tester,
      wrap: (controls) => KitoPlayerScope(
        theme: const KitoPlayerTheme(showSeekButtons: true),
        child: controls,
      ),
    );
    await controller.play();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byTooltip('Fast forward'));
    await tester.pump(const Duration(seconds: 2));
    expect(opacity(tester), 1);

    await tester.pump(const Duration(milliseconds: 1100));
    expect(opacity(tester), 0);
  });

  testWidgets('restent visibles tant que le doigt glisse sur la barre', (
    tester,
  ) async {
    final controller = await pumpControls(tester);
    await controller.play();
    await tester.pump();
    final bar = tester.getRect(find.byType(KitoSeekBar));

    final gesture = await tester.startGesture(bar.center);
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump(const Duration(seconds: 5));
    expect(opacity(tester), 1);

    await gesture.up();
    await tester.pump();
    await tester.pump(autoHide);
    expect(opacity(tester), 0);
  });

  testWidgets('la pause les fait réapparaître', (tester) async {
    final controller = await pumpControls(tester);
    await controller.play();
    await tester.pump();
    await tester.pump(autoHide);
    expect(opacity(tester), 0);

    await controller.pause();
    await tester.pump();

    expect(opacity(tester), 1);
  });

  testWidgets('masquées, elles n’animent rien et laissent un spinner '
      'pendant l’attente', (tester) async {
    final controller = await pumpControls(tester);
    await controller.play();
    await tester.pump();
    await tester.pump(autoHide);

    final tickers = tester.widget<TickerMode>(
      find
          .descendant(
            of: find.byType(AnimatedOpacity),
            matching: find.byType(TickerMode),
          )
          .first,
    );
    expect(tickers.enabled, isFalse);

    engines.last.emitBuffering(buffering: true);
    await tester.pump();
    final outside = find.byWidgetPredicate(
      (widget) => widget is Center && widget.child is KitoLoadingIndicator,
    );
    expect(outside, findsOneWidget);
  });

  testWidgets('masquées, elles quittent l’arbre après le fondu ; un tick de '
      'position ne les reconstruit pas, un toucher les ramène à jour', (
    tester,
  ) async {
    final controller = await pumpControls(tester);
    await controller.play();
    await tester.pump();
    await tester.pump(autoHide);
    // Pendant le fondu, les boutons sont encore là.
    expect(find.byType(KitoSeekBar), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(KitoSeekBar), findsNothing);
    expect(find.byType(KitoTimeLabel), findsNothing);
    expect(find.byType(KitoPlayButton), findsNothing);
    expect(find.byType(KitoMiniProgressBar), findsOneWidget);

    final rebuilt = <Type>{};
    debugOnRebuildDirtyWidget = (element, builtOnce) =>
        rebuilt.add(element.widget.runtimeType);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    engines.last.emitPosition(const Duration(seconds: 30));
    await tester.pump();
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, isNot(contains(KitoControls)));

    await tester.tapAt(controlsRect(tester).centerLeft + const Offset(20, 0));
    await tester.pump(kDoubleTapTimeout);
    expect(opacity(tester), 1);
    expect(find.text('0:30 / 2:00'), findsOneWidget);
  });

  testWidgets('sans showMiniProgress, pas de ligne fine', (tester) async {
    final controller = await pumpControls(
      tester,
      config: const KitoPlayerConfig(showMiniProgress: false),
    );
    await controller.play();
    await tester.pump();
    await tester.pump(autoHide);

    expect(find.byType(KitoMiniProgressBar), findsNothing);
  });

  testWidgets('ne se masquent jamais avec un lecteur d’écran', (tester) async {
    final controller = await pumpControls(
      tester,
      wrap: (controls) => Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
          child: controls,
        ),
      ),
    );
    await controller.play();
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));

    expect(opacity(tester), 1);
  });

  testWidgets('affichent le titre et les actions du haut', (tester) async {
    await pumpControls(
      tester,
      source: const VideoSource.network(
        'https://example.com/video.mp4',
        title: 'Épisode 1',
      ),
      topBarActions: [
        IconButton(onPressed: () {}, icon: const Icon(Icons.share)),
      ],
    );

    expect(find.text('Épisode 1'), findsOneWidget);
    expect(find.byIcon(Icons.share), findsOneWidget);
    expect(find.byType(KitoPlayButton), findsOneWidget);
    expect(find.byType(KitoTimeLabel), findsOneWidget);
    expect(find.byType(KitoFullscreenButton), findsOneWidget);
  });

  group('menus et médias', () {
    const french = SubtitleTrack.memory(
      label: 'Français',
      text: '1\n00:00:00,000 --> 00:00:10,000\nBonjour\n',
    );
    const rich = VideoSource.network(
      'https://example.com/video.mp4',
      subtitles: [french],
      chapters: [Chapter(title: 'Intro', start: Duration.zero)],
    );

    testWidgets('en haut, le bouton des réglages ; celui des sous-titres '
        'seulement s’il y en a', (tester) async {
      await pumpControls(tester);
      expect(find.byTooltip('Settings'), findsOneWidget);
      expect(find.byTooltip('Subtitles'), findsNothing);

      await pumpControls(tester, source: rich);
      expect(find.byTooltip('Subtitles'), findsOneWidget);
    });

    testWidgets('le chapitre en cours suit le temps, en bas', (tester) async {
      await pumpControls(tester, source: rich);

      final time = tester.getRect(find.byType(KitoTimeLabel));
      final chapter = tester.getRect(find.text('•  Intro'));
      expect(chapter.left, greaterThan(time.right));
      expect(chapter.center.dy, closeTo(time.center.dy, 1));
    });

    testWidgets('les sous-titres passent au-dessus de la barre quand les '
        'commandes se montrent', (tester) async {
      final controller = await pumpControls(tester, source: rich);
      await controller.setSubtitle(french);
      await tester.pump();
      final shown = tester.getRect(find.text('Bonjour')).bottom;
      expect(shown, lessThan(tester.getRect(find.byType(KitoSeekBar)).top));

      await tester.tapAt(controlsRect(tester).centerLeft + const Offset(20, 0));
      await tester.pump(kDoubleTapTimeout);
      await tester.pump(const Duration(milliseconds: 250));

      expect(tester.getRect(find.text('Bonjour')).bottom, greaterThan(shown));
    });

    testWidgets('à la fin, avec onNext, la carte « Up next » remplace le '
        'bouton lecture ; l’annuler rend « Replay »', (tester) async {
      var nexts = 0;
      await pumpControls(tester, onNext: () => nexts++);

      engines.last.emitCompleted();
      await tester.pump();
      expect(find.byType(KitoUpNext), findsOneWidget);
      expect(find.byType(KitoPlayButton), findsNothing);

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(find.byType(KitoUpNext), findsNothing);
      expect(find.byTooltip('Replay'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      expect(nexts, 0);
    });

    testWidgets('sans onNext, la fin montre « Replay »', (tester) async {
      await pumpControls(tester);

      engines.last.emitCompleted();
      await tester.pump();

      expect(find.byType(KitoUpNext), findsNothing);
      expect(find.byTooltip('Replay'), findsOneWidget);
    });
  });

  testWidgets('se réduisent dans un petit lecteur sans déborder', (
    tester,
  ) async {
    await pumpControls(tester, size: const Size(200, 112));

    expect(tester.takeException(), isNull);
    expect(find.byType(KitoPlayButton), findsOneWidget);
  });
}
