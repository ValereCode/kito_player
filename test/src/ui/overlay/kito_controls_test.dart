import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_drag.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

/// Tient lieu de page plein écran : les commandes s'y savent en plein écran.
class _FullscreenPage implements KitoFullscreenDrag {
  @override
  void update(double offset) {}

  @override
  void end({required bool close}) {}
}

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  Future<KitoPlayerController> pumpControls(
    WidgetTester tester, {
    KitoPlayerConfig config = const KitoPlayerConfig(),
    VideoSource source = testSource,
    List<Widget> topBarActions = const <Widget>[],
    List<Widget> sideActions = const <Widget>[],
    Widget? sideInfo,
    Size size = const Size(400, 225),
    Widget Function(Widget controls)? wrap,
    VoidCallback? onNext,
  }) async {
    final controller = fakeController(engines, source: source, config: config);
    await controller.initialize();
    final controls = KitoControls(
      controller: controller,
      topBarActions: topBarActions,
      sideActions: sideActions,
      sideInfo: sideInfo,
      onNext: onNext,
    );
    await tester.pumpApp(wrap?.call(controls) ?? controls, size: size);
    return controller;
  }

  /// Opacité des commandes qui s'effacent : la première, avant celle des
  /// actions latérales.
  double opacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
        find
            .descendant(
              of: find.byType(KitoControls),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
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

  group('actions latérales', () {
    const tall = Size(225, 400);
    const author = '@kito · il y a 2 h';
    const info = Text(author);
    const vertical = Size(1080, 1920);

    List<Widget> actions({VoidCallback? onShare, int count = 2}) => [
      KitoSideAction(
        icon: const Icon(Icons.share),
        label: 'Partager',
        onPressed: onShare ?? () {},
      ),
      for (var i = 1; i < count; i++)
        KitoSideAction(
          icon: const Icon(Icons.repeat),
          label: 'Action $i',
          onPressed: () {},
        ),
    ];

    /// Opacité des actions latérales, qui s'effacent pendant la recherche.
    double sideOpacity(WidgetTester tester) => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byType(KitoSideAction).first,
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;

    testWidgets('dans un lecteur plus haut que large : les actions à droite, '
        'le texte à leur gauche, au-dessus de la barre du bas', (tester) async {
      await pumpControls(
        tester,
        size: tall,
        sideActions: actions(),
        sideInfo: info,
      );

      final player = controlsRect(tester);
      final share = tester.getRect(find.byIcon(Icons.share));
      final text = tester.getRect(find.text(author));
      final time = tester.getRect(find.byType(KitoTimeLabel));
      expect(share.center.dx, greaterThan(player.center.dx + player.width / 4));
      expect(text.left, lessThan(player.left + player.width / 8));
      expect(text.right, lessThan(share.left));
      expect(share.bottom, lessThan(time.top));
      expect(text.bottom, lessThan(time.top));
      expect(
        tester.renderObject<RenderParagraph>(find.text(author)).text.style,
        isA<TextStyle>().having(
          (style) => style.fontSize,
          'fontSize',
          const KitoPlayerTheme().sideInfoTextStyle.fontSize,
        ),
      );
    });

    testWidgets('dans un lecteur plus large que haut, ou trop petit, rien', (
      tester,
    ) async {
      await pumpControls(tester, sideActions: actions(), sideInfo: info);
      expect(find.byType(KitoSideAction), findsNothing);
      expect(find.text(author), findsNothing);

      // Plus haut que large, mais trop court pour des commandes en taille
      // réelle avec ce grand bouton central : elles rapetissent, sans les
      // actions latérales.
      await pumpControls(
        tester,
        size: const Size(225, 300),
        sideActions: actions(),
        sideInfo: info,
        wrap: (controls) => KitoPlayerScope(
          theme: const KitoPlayerTheme(centerIconSize: 200),
          child: controls,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(KitoSideAction), findsNothing);
    });

    testWidgets('un texte en Column reste en bas, à côté des actions ; trop '
        'haut, il est coupé sans erreur', (tester) async {
      // Une Column par défaut prend toute la hauteur qu'on lui donne.
      await pumpControls(
        tester,
        size: tall,
        sideActions: actions(),
        sideInfo: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(author), Text('Légende')],
        ),
      );
      expect(tester.takeException(), isNull);
      final caption = tester.getRect(find.text('Légende'));
      final lastAction = tester.getRect(find.byType(KitoSideAction).last);
      expect(caption.bottom, closeTo(lastAction.bottom, 1));
      expect(
        tester.getRect(find.text(author)).top,
        greaterThan(controlsRect(tester).center.dy),
      );

      await pumpControls(
        tester,
        size: tall,
        sideActions: actions(),
        sideInfo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (var i = 0; i < 40; i++) Text('Ligne $i')],
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('Ligne 39')).bottom,
        lessThan(tester.getRect(find.byType(KitoTimeLabel)).top),
      );
    });

    testWidgets('restent là et répondent quand les commandes s’effacent ; '
        'les toucher ne ramène pas les commandes', (tester) async {
      var shares = 0;
      final controller = await pumpControls(
        tester,
        size: tall,
        sideActions: actions(onShare: () => shares++),
        sideInfo: info,
      );
      final place = tester.getRect(find.byIcon(Icons.share));
      await controller.play();
      await tester.pump();
      await tester.pump(autoHide);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(KitoSeekBar), findsNothing);

      expect(find.text(author), findsOneWidget);
      expect(tester.getRect(find.byIcon(Icons.share)), place);
      await tester.tap(find.byIcon(Icons.share));
      await tester.pump(kDoubleTapTimeout);
      expect(shares, 1);
      expect(opacity(tester), 0);
    });

    testWidgets('les sous-titres passent au-dessus d’elles, et n’en bougent '
        'plus', (tester) async {
      const french = SubtitleTrack.memory(
        label: 'Français',
        text: '1\n00:00:00,000 --> 00:01:00,000\nBonjour\n',
      );
      final controller = await pumpControls(
        tester,
        size: tall,
        source: const VideoSource.network(
          'https://example.com/video.mp4',
          subtitles: [french],
        ),
        sideActions: actions(),
        sideInfo: info,
      );
      await controller.setSubtitle(french);
      await tester.pump();

      final subtitle = tester.getRect(find.text('Bonjour'));
      expect(subtitle.bottom, lessThan(tester.getRect(find.text(author)).top));
      expect(
        subtitle.bottom,
        lessThan(tester.getRect(find.byType(KitoSideAction).first).top),
      );

      await controller.play();
      await tester.pump();
      await tester.pump(autoHide);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getRect(find.text('Bonjour')), subtitle);
    });

    testWidgets('s’effacent pendant qu’on glisse sur la barre, pour laisser '
        'voir l’aperçu', (tester) async {
      var shares = 0;
      await pumpControls(
        tester,
        size: tall,
        sideActions: actions(onShare: () => shares++),
      );
      final bar = tester.getRect(find.byType(KitoSeekBar));

      final gesture = await tester.startGesture(bar.center);
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(sideOpacity(tester), 0);
      await tester.tap(find.byIcon(Icons.share), warnIfMissed: false);
      expect(shares, 0);

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(sideOpacity(tester), 1);
    });

    testWidgets('un libellé qui change ne déplace aucun bouton', (
      tester,
    ) async {
      final label = ValueNotifier('Télécharger');
      addTearDown(label.dispose);
      await pumpControls(
        tester,
        size: tall,
        sideActions: [
          // Un libellé court : seul celui qui change pourrait élargir la
          // colonne.
          KitoSideAction(
            icon: const Icon(Icons.share),
            label: 'Go',
            onPressed: () {},
          ),
          ValueListenableBuilder<String>(
            valueListenable: label,
            builder: (context, text, _) => KitoSideAction(
              icon: const Icon(Icons.download),
              label: text,
              onPressed: () {},
            ),
          ),
        ],
        sideInfo: info,
      );
      final share = tester.getRect(find.byIcon(Icons.share));
      final download = tester.getRect(find.byIcon(Icons.download));
      final text = tester.getRect(find.text(author));

      label.value = 'OK';
      await tester.pump();

      expect(tester.getRect(find.byIcon(Icons.share)), share);
      expect(tester.getRect(find.byIcon(Icons.download)), download);
      expect(tester.getRect(find.text(author)), text);
    });

    testWidgets('trop nombreuses pour la hauteur, elles rapetissent sans '
        'déborder ni couvrir la barre du haut', (tester) async {
      await pumpControls(tester, size: tall, sideActions: actions(count: 8));

      expect(tester.takeException(), isNull);
      expect(find.byType(KitoSideAction), findsNWidgets(8));
      final top = tester.getRect(find.byType(KitoSideAction).first).top;
      expect(
        top,
        greaterThanOrEqualTo(
          controlsRect(tester).top + kMinInteractiveDimension,
        ),
      );
    });

    testWidgets('en plein écran, elles suivent le format de la vidéo, pas '
        'celui d’un écran qui tourne encore', (tester) async {
      Widget fullscreen(Widget controls) =>
          KitoFullscreenDragScope(drag: _FullscreenPage(), child: controls);

      // Vidéo verticale, écran encore en paysage : elles sont là.
      engines = FakeEngineFactory(configure: (e) => e.size = vertical);
      await pumpControls(
        tester,
        sideActions: actions(),
        sideInfo: info,
        wrap: fullscreen,
      );
      expect(find.byType(KitoSideAction), findsNWidgets(2));
      expect(find.text(author), findsOneWidget);

      // Vidéo horizontale, écran encore en portrait : non.
      engines = FakeEngineFactory();
      await pumpControls(
        tester,
        size: tall,
        sideActions: actions(),
        sideInfo: info,
        wrap: fullscreen,
      );
      expect(find.byType(KitoSideAction), findsNothing);
    });
  });
}
