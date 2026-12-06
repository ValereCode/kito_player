import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_page.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_player_engine.dart';
import '../../helpers/fake_system_controls.dart';
import '../../helpers/pump_app.dart';

const _source = VideoSource.network('https://example.com/video.mp4');
const _other = VideoSource.network('https://example.com/other.m3u8');

void main() {
  late FakeEngineFactory engines;
  late FakeSystemControls system;

  setUp(() {
    engines = FakeEngineFactory();
    system = FakeSystemControls();
  });

  Widget player({
    VideoSource source = _source,
    KitoPlayerConfig config = const KitoPlayerConfig(),
    KitoPlayerWidgetBuilder? loadingBuilder,
    KitoPlayerWidgetBuilder? errorBuilder,
    KitoPlayerWidgetBuilder? endScreenBuilder,
    KitoPlayerTheme? theme,
    KitoPlayerStrings? strings,
    VoidCallback? onNext,
    List<Widget> sideActions = const <Widget>[],
    Widget? sideInfo,
    KitoFullscreenBuilder? fullscreenBuilder,
  }) => KitoPlayer(
    source: source,
    config: config,
    engineFactory: engines.create,
    loadingBuilder: loadingBuilder,
    errorBuilder: errorBuilder,
    endScreenBuilder: endScreenBuilder,
    theme: theme,
    strings: strings,
    onNext: onNext,
    sideActions: sideActions,
    sideInfo: sideInfo,
    fullscreenBuilder: fullscreenBuilder,
    systemControls: system,
  );

  const autoPlay = KitoPlayerConfig(autoPlay: true);

  group('affichage', () {
    testWidgets('un spinner pendant le chargement, puis la vidéo', (
      tester,
    ) async {
      final gate = Completer<void>();
      engines = FakeEngineFactory(configure: (e) => e.openGate = gate);
      await tester.pumpApp(player());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byKey(FakePlayerEngine.viewKey), findsNothing);

      gate.complete();
      await tester.pump();

      expect(find.byKey(FakePlayerEngine.viewKey), findsOneWidget);
      expect(find.byType(KitoControls), findsOneWidget);
      expect(find.byTooltip('Play'), findsOneWidget);
    });

    testWidgets('le bouton central lance puis met en pause la lecture', (
      tester,
    ) async {
      await tester.pumpApp(player());
      await tester.pump();

      await tester.tap(find.byTooltip('Play'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(engines.last.calls, contains('play'));
      expect(find.byTooltip('Pause'), findsOneWidget);

      await tester.tap(find.byTooltip('Pause'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byTooltip('Play'), findsOneWidget);
    });

    testWidgets('affiche l’erreur, et Réessayer recharge la vidéo', (
      tester,
    ) async {
      var attempt = 0;
      engines = FakeEngineFactory(
        configure: (e) {
          if (attempt++ == 0) {
            e.openError = const KitoNetworkException('offline');
          }
        },
      );
      await tester.pumpApp(player());
      await tester.pump();

      expect(find.text(KitoPlayerStrings.en.networkError), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(engines.engines, hasLength(2));
      expect(engines.first.disposeCount, 1);
      expect(find.byTooltip('Play'), findsOneWidget);
    });

    testWidgets('loadingBuilder et errorBuilder remplacent ces états', (
      tester,
    ) async {
      final gate = Completer<void>();
      engines = FakeEngineFactory(
        configure: (e) => e
          ..openGate = gate
          ..openError = const KitoSourceNotFoundException('missing'),
      );
      await tester.pumpApp(
        player(
          loadingBuilder: (context, controller) => const Text('chargement'),
          errorBuilder: (context, controller) =>
              Text('erreur : ${controller.value.error?.message}'),
        ),
      );
      expect(find.text('chargement'), findsOneWidget);

      gate.complete();
      await tester.pump();

      expect(find.text('erreur : missing'), findsOneWidget);
    });

    testWidgets('prend le thème et les textes fournis, ou ceux du scope', (
      tester,
    ) async {
      await tester.pumpApp(
        KitoPlayerScope(
          strings: const KitoPlayerStrings(play: 'Lecture'),
          child: player(theme: const KitoPlayerTheme(centerIconSize: 64)),
        ),
      );
      await tester.pump();

      final playButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('Lecture'),
          matching: find.byType(IconButton),
        ),
      );
      expect(playButton.iconSize, 64);
    });

    testWidgets('prend une hauteur 16:9 quand le parent ne la borne pas', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(width: 320, child: Column(children: [player()])),
          ),
        ),
      );
      await tester.pump();

      expect(tester.getSize(find.byType(KitoPlayer)), const Size(320, 180));
      expect(tester.takeException(), isNull);
    });
  });

  group('contrôleur', () {
    testWidgets('recharge la vidéo quand la source change', (tester) async {
      await tester.pumpApp(player());
      await tester.pumpApp(player());
      expect(engines.engines, hasLength(1));

      await tester.pumpApp(player(source: _other));
      await tester.pump();

      expect(engines.engines, hasLength(2));
      expect(engines.first.disposeCount, 1);
      expect(engines.last.openedSource, _other);
    });

    testWidgets('ne libère pas un contrôleur fourni par l’app', (tester) async {
      final controller = KitoPlayerController(
        source: _source,
        engineFactory: engines.create,
      );
      addTearDown(controller.dispose);

      await tester.pumpApp(
        KitoPlayer(controller: controller, systemControls: system),
      );
      await tester.pump();
      expect(controller.value.status, KitoPlayerStatus.ready);
      await tester.pumpWidget(const SizedBox());

      expect(engines.last.disposeCount, 0);
      await controller.play();
      expect(controller.value.status, KitoPlayerStatus.playing);
    });

    test('refuse une source et un contrôleur à la fois', () {
      final controller = KitoPlayerController(source: _source);
      addTearDown(controller.dispose);

      expect(
        () => KitoPlayer(source: _source, controller: controller),
        throwsAssertionError,
      );
      expect(KitoPlayer.new, throwsAssertionError);
    });
  });

  group('écran allumé', () {
    testWidgets('reste allumé pendant la lecture seulement', (tester) async {
      await tester.pumpApp(player());
      await tester.pump();

      await tester.tap(find.byTooltip('Play'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(system.screenKeptOn, isTrue);

      await tester.tap(find.byTooltip('Pause'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(system.screenKeptOn, isFalse);
    });

    testWidgets('est libéré quand le lecteur disparaît en pleine lecture', (
      tester,
    ) async {
      await tester.pumpApp(player(config: autoPlay));
      await tester.pump();
      expect(system.screenKeptOn, isTrue);

      await tester.pumpWidget(const SizedBox());

      expect(system.screenKeptOn, isFalse);
    });

    // Comme une vue en pages : on quitte une vidéo qui joue pour la suivante.
    testWidgets('deux lecteurs partagent l’écran allumé : celui qui part '
        'pendant que l’autre joue ne l’éteint pas', (tester) async {
      Iterable<String> screenCalls() =>
          system.calls.where((call) => call.startsWith('keepScreenOn'));
      Widget players({required bool withFirst}) => Column(
        children: [
          if (withFirst)
            Expanded(
              key: const ValueKey('first'),
              child: player(config: autoPlay),
            ),
          Expanded(
            key: const ValueKey('second'),
            child: player(source: _other, config: autoPlay),
          ),
        ],
      );

      await tester.pumpApp(players(withFirst: true));
      await tester.pump();
      expect(engines.engines.map((engine) => engine.current.isPlaying), [
        true,
        true,
      ]);
      expect(screenCalls(), ['keepScreenOn(true)']);

      await tester.pumpApp(players(withFirst: false));
      await tester.pump();
      expect(engines.first.disposeCount, 1);
      expect(screenCalls(), ['keepScreenOn(true)']);
      expect(system.screenKeptOn, isTrue);

      await tester.pumpWidget(const SizedBox());
      expect(screenCalls(), ['keepScreenOn(true)', 'keepScreenOn(false)']);
      expect(system.screenKeptOn, isFalse);
    });

    testWidgets('chaque KitoSystemControls compte ses lecteurs à part', (
      tester,
    ) async {
      final other = FakeSystemControls();
      await tester.pumpApp(
        Column(
          children: [
            Expanded(child: player(config: autoPlay)),
            Expanded(
              child: KitoPlayer(
                source: _other,
                config: autoPlay,
                engineFactory: engines.create,
                systemControls: other,
              ),
            ),
          ],
        ),
      );
      await tester.pump();
      expect(system.calls, contains('keepScreenOn(true)'));
      expect(other.calls, contains('keepScreenOn(true)'));

      await tester.pumpWidget(const SizedBox());
      expect(system.screenKeptOn, isFalse);
      expect(other.screenKeptOn, isFalse);
    });

    testWidgets('d’autres systemControls en pleine lecture reprennent '
        'l’écran allumé', (tester) async {
      final other = FakeSystemControls();
      Widget withControls(KitoSystemControls controls) => KitoPlayer(
        source: _source,
        config: autoPlay,
        engineFactory: engines.create,
        systemControls: controls,
      );

      await tester.pumpApp(withControls(system));
      await tester.pump();
      expect(system.screenKeptOn, isTrue);

      await tester.pumpApp(withControls(other));
      expect(engines.engines, hasLength(1));
      expect(system.calls.last, 'keepScreenOn(false)');
      expect(other.calls, ['keepScreenOn(true)']);

      await tester.pumpWidget(const SizedBox());
      expect(other.screenKeptOn, isFalse);
      expect(system.calls.where((call) => call == 'keepScreenOn(true)'), [
        'keepScreenOn(true)',
      ]);
    });

    testWidgets('keepScreenOn: false n’y touche jamais', (tester) async {
      await tester.pumpApp(
        player(
          config: const KitoPlayerConfig(autoPlay: true, keepScreenOn: false),
        ),
      );
      await tester.pump();

      expect(
        system.calls.where((call) => call.startsWith('keepScreenOn')),
        isEmpty,
      );
    });
  });

  group('arrière-plan', () {
    // Comme la plateforme : le binding en déduit les états intermédiaires.
    Future<void> lifecycle(WidgetTester tester, AppLifecycleState state) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.lifecycle.name,
        const StringCodec().encodeMessage(state.toString()),
        (_) {},
      );
      await tester.pump();
    }

    testWidgets('l’app en arrière-plan met la vidéo en pause, et elle y '
        'reste au retour', (tester) async {
      await tester.pumpApp(player(config: autoPlay));
      await tester.pump();
      expect(find.byTooltip('Pause'), findsOneWidget);

      await lifecycle(tester, AppLifecycleState.paused);
      expect(engines.last.calls.last, 'pause');

      await lifecycle(tester, AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 200));
      expect(engines.last.calls.last, 'pause');
      expect(find.byTooltip('Play'), findsOneWidget);
    });

    testWidgets('pauseInBackground: false laisse la vidéo jouer', (
      tester,
    ) async {
      await tester.pumpApp(
        player(
          config: const KitoPlayerConfig(
            autoPlay: true,
            pauseInBackground: false,
          ),
        ),
      );
      await tester.pump();

      await lifecycle(tester, AppLifecycleState.paused);
      await lifecycle(tester, AppLifecycleState.resumed);

      expect(engines.last.calls, isNot(contains('pause')));
    });
  });

  // La limite que documente KitoPlayerConfig.enableGestures.
  group('dans un PageView', () {
    Future<PageController> swipeUp(
      WidgetTester tester, {
      required bool gestures,
    }) async {
      final pages = PageController();
      addTearDown(pages.dispose);
      final config = KitoPlayerConfig(
        enableGestures: gestures,
        swipeToToggleFullscreen: false,
      );
      await tester.pumpApp(
        PageView(
          controller: pages,
          scrollDirection: Axis.vertical,
          children: [
            player(config: config),
            player(source: _other, config: config),
          ],
        ),
      );
      await tester.pump();
      // Sur la vidéo, loin des boutons du centre et des barres.
      final video = tester.getRect(find.byType(PageView));
      await tester.dragFrom(
        video.center - Offset(video.width / 4, 0),
        Offset(0, -video.height * 2 / 3),
      );
      await tester.pumpAndSettle();
      return pages;
    }

    testWidgets('avec les gestes, un glissement parti de la vidéo ne change '
        'pas de page, même quand aucun geste ne s’en sert', (tester) async {
      final pages = await swipeUp(tester, gestures: true);

      expect(pages.page, 0);
      expect(
        system.calls.where((call) => call.startsWith('enterFullscreen')),
        isEmpty,
      );
    });

    testWidgets('sans les gestes, il passe à la page suivante', (tester) async {
      final pages = await swipeUp(tester, gestures: false);

      expect(pages.page, 1);
    });
  });

  group('langue, presets et icônes', () {
    testWidgets('parle la langue de l’app, jusque dans le plein écran', (
      tester,
    ) async {
      await tester.pumpApp(
        Builder(
          builder: (context) => Localizations.override(
            context: context,
            locale: const Locale('fr'),
            child: player(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byTooltip('Lecture'), findsOneWidget);
      expect(find.byTooltip('Paramètres'), findsOneWidget);
      await tester.tap(find.byTooltip('Plein écran'));
      await tester.pumpAndSettle();

      expect(find.byType(KitoFullscreenPage), findsOneWidget);
      expect(find.byTooltip('Quitter le plein écran'), findsOneWidget);
    });

    testWidgets('sans boutons ±10 s, sauf avec showSeekButtons', (
      tester,
    ) async {
      await tester.pumpApp(player());
      await tester.pump();

      expect(find.byType(KitoPlayButton), findsOneWidget);
      expect(find.byType(KitoSeekButton), findsNothing);

      await tester.pumpApp(
        player(theme: const KitoPlayerTheme(showSeekButtons: true)),
      );
      await tester.pump();

      expect(find.byType(KitoSeekButton), findsNWidgets(2));
    });

    testWidgets('les icônes du thème remplacent celles par défaut', (
      tester,
    ) async {
      const icons = KitoIcons(
        fullscreen: Icons.open_in_full_rounded,
        settings: Icons.tune_rounded,
        seekForward10: Icons.redo_rounded,
      );
      await tester.pumpApp(
        player(
          theme: const KitoPlayerTheme(icons: icons, showSeekButtons: true),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.open_in_full_rounded), findsOneWidget);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
      expect(find.byIcon(Icons.redo_rounded), findsOneWidget);
      expect(find.byIcon(Icons.fullscreen_rounded), findsNothing);
      expect(find.byIcon(Icons.settings_outlined), findsNothing);
    });
  });

  group('plein écran', () {
    testWidgets('le bouton ouvre la page, tourne l’appareil, puis restaure', (
      tester,
    ) async {
      await tester.pumpApp(player());
      await tester.pump();

      await tester.tap(find.byTooltip('Full screen'));
      await tester.pumpAndSettle();
      expect(find.byType(KitoFullscreenPage), findsOneWidget);
      expect(find.byType(KitoVideoView), findsOneWidget);
      expect(system.calls, contains('enterFullscreen(paysage)'));

      await tester.tap(find.byTooltip('Exit full screen'));
      await tester.pumpAndSettle();

      expect(find.byType(KitoFullscreenPage), findsNothing);
      expect(system.calls.last, 'exitFullscreen(0, edgeToEdge)');
      expect(find.byTooltip('Full screen'), findsOneWidget);
    });

    testWidgets('le retour système quitte le plein écran', (tester) async {
      await tester.pumpApp(player());
      await tester.pump();
      await tester.tap(find.byTooltip('Full screen'));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(KitoFullscreenPage), findsNothing);
      expect(find.byTooltip('Full screen'), findsOneWidget);
      expect(system.calls.last, 'exitFullscreen(0, edgeToEdge)');
    });

    testWidgets('une vidéo verticale reste en portrait', (tester) async {
      engines = FakeEngineFactory(
        configure: (e) => e.size = const Size(1080, 1920),
      );
      await tester.pumpApp(player());
      await tester.pump();

      await tester.tap(find.byTooltip('Full screen'));
      await tester.pumpAndSettle();

      expect(system.calls, contains('enterFullscreen(portrait)'));
    });

    group('fullscreenBuilder', () {
      const wrapper = Key('wrapper');

      testWidgets('enveloppe la page plein écran, et elle seule', (
        tester,
      ) async {
        await tester.pumpApp(
          player(
            fullscreenBuilder: (context, page) =>
                KeyedSubtree(key: wrapper, child: page),
          ),
        );
        await tester.pump();
        expect(find.byKey(wrapper), findsNothing);

        await tester.tap(find.byTooltip('Full screen'));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(wrapper),
            matching: find.byType(KitoFullscreenPage),
          ),
          findsOneWidget,
        );
      });

      testWidgets('dans le Scaffold de l’enveloppe, les snack bars de l’app '
          's’affichent par-dessus le plein écran', (tester) async {
        late BuildContext appContext;
        await tester.pumpApp(
          Builder(
            builder: (context) {
              appContext = context;
              return player(
                fullscreenBuilder: (context, page) =>
                    Scaffold(key: wrapper, body: page),
              );
            },
          ),
        );
        await tester.pump();
        await tester.tap(find.byTooltip('Full screen'));
        await tester.pumpAndSettle();

        ScaffoldMessenger.of(
          appContext,
        ).showSnackBar(const SnackBar(content: Text('Saved to the gallery')));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(wrapper),
            matching: find.text('Saved to the gallery'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('reconstruire le lecteur avec une autre enveloppe met à '
          'jour la page ouverte', (tester) async {
        var key = const Key('first');
        await tester.pumpApp(
          StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                TextButton(
                  onPressed: () => setState(() => key = const Key('second')),
                  child: const Text('Changer'),
                ),
                Expanded(
                  child: player(
                    fullscreenBuilder: (context, page) =>
                        KeyedSubtree(key: key, child: page),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.byTooltip('Full screen'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('first')), findsOneWidget);

        // Le bouton est sous la page plein écran, hors champ : on le touche
        // par le code.
        tester
            .widget<TextButton>(find.byType(TextButton, skipOffstage: false))
            .onPressed!();
        await tester.pump();
        await tester.pump();

        expect(find.byKey(const Key('first')), findsNothing);
        expect(find.byKey(const Key('second')), findsOneWidget);
        expect(engines.engines, hasLength(1));
      });
    });

    group('vidéo verticale et actions latérales', () {
      setUp(
        () => engines = FakeEngineFactory(
          configure: (e) => e.size = const Size(1080, 1920),
        ),
      );

      Finder inFullscreen(Finder finder) => find.descendant(
        of: find.byType(KitoFullscreenPage),
        matching: finder,
      );

      testWidgets('elles s’affichent en plein écran, pas dans le lecteur 16:9 '
          'de la page', (tester) async {
        await tester.pumpApp(
          player(
            sideActions: [
              KitoSideAction(
                icon: const Icon(Icons.share),
                label: 'Share',
                onPressed: () {},
              ),
            ],
            sideInfo: const Text('@kito'),
          ),
        );
        await tester.pump();
        expect(find.byType(KitoSideAction), findsNothing);
        expect(find.text('@kito'), findsNothing);

        await tester.tap(find.byTooltip('Full screen'));
        await tester.pumpAndSettle();

        expect(inFullscreen(find.byTooltip('Share')), findsOneWidget);
        expect(inFullscreen(find.text('@kito')), findsOneWidget);
      });

      testWidgets('reconstruire le lecteur met à jour la page plein écran', (
        tester,
      ) async {
        var saved = false;
        await tester.pumpApp(
          StatefulBuilder(
            builder: (context, setState) => player(
              sideActions: [
                KitoSideAction(
                  icon: Icon(saved ? Icons.check : Icons.download),
                  label: saved ? 'Saved' : 'Download',
                  onPressed: () => setState(() => saved = true),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.byTooltip('Full screen'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Download'));
        // Le lecteur se reconstruit, puis la page, à la frame suivante.
        await tester.pump();
        await tester.pump();

        expect(inFullscreen(find.byTooltip('Saved')), findsOneWidget);
        expect(inFullscreen(find.byIcon(Icons.check)), findsOneWidget);
        expect(engines.engines, hasLength(1));
      });

      // pumpApp monte une MaterialApp de material_ui : avec celle du
      // framework, la snack bar resterait sous la page plein écran.
      testWidgets('dans une app material_ui, les snack bars de l’app '
          's’affichent par-dessus le plein écran', (tester) async {
        await tester.pumpApp(
          Builder(
            builder: (context) => player(
              sideActions: [
                KitoSideAction(
                  icon: const Icon(Icons.download),
                  label: 'Download',
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Saved to the gallery')),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.byTooltip('Full screen'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Download'));
        await tester.pumpAndSettle();

        expect(inFullscreen(find.text('Saved to the gallery')), findsOneWidget);
      });
    });

    testWidgets('fermer la page du lecteur en plein écran ferme tout', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('accueil'))),
      );
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      final playerPage = MaterialPageRoute<void>(
        builder: (context) => Scaffold(body: Center(child: player())),
      );
      navigator.push(playerPage);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Full screen'));
      await tester.pumpAndSettle();

      navigator.removeRoute(playerPage);
      await tester.pumpAndSettle();

      expect(find.byType(KitoFullscreenPage), findsNothing);
      expect(find.text('accueil'), findsOneWidget);
      expect(engines.last.disposeCount, 1);
      expect(system.calls.last, 'exitFullscreen(0, edgeToEdge)');
    });
  });

  group('fin de la vidéo', () {
    testWidgets('endScreenBuilder remplace les commandes jusqu’à la reprise', (
      tester,
    ) async {
      await tester.pumpApp(
        player(
          endScreenBuilder: (context, controller) => TextButton(
            onPressed: controller.play,
            child: const Text('Revoir la fin'),
          ),
        ),
      );
      await tester.pump();

      engines.last.emitCompleted();
      await tester.pump();
      expect(find.text('Revoir la fin'), findsOneWidget);
      expect(find.byType(KitoControls), findsNothing);

      await tester.tap(find.text('Revoir la fin'));
      await tester.pump();
      expect(find.byType(KitoControls), findsOneWidget);
    });

    testWidgets('onNext : la carte « Up next » le lance au bout du compte à '
        'rebours, plein écran compris', (tester) async {
      var nexts = 0;
      await tester.pumpApp(
        player(
          config: const KitoPlayerConfig(nextCountdown: Duration(seconds: 2)),
          onNext: () => nexts++,
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Full screen'));
      await tester.pumpAndSettle();

      engines.last.emitCompleted();
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(KitoFullscreenPage),
          matching: find.byType(KitoUpNext),
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 2100));

      expect(nexts, 1);
    });
  });

  group('gestes', () {
    testWidgets('glisser vers le haut ouvre le plein écran ; vers le bas, la '
        'vidéo suit le doigt puis le referme', (tester) async {
      await tester.pumpApp(player());
      await tester.pump();
      final inline = tester.getRect(find.byType(KitoPlayer));

      // En haut à gauche, loin des boutons.
      var gesture = await tester.startGesture(
        inline.topLeft + const Offset(40, 30),
      );
      await gesture.moveBy(const Offset(0, -20));
      await gesture.moveBy(const Offset(0, -60));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byType(KitoFullscreenPage), findsOneWidget);
      expect(system.calls, contains('enterFullscreen(paysage)'));

      final video = find.descendant(
        of: find.byType(KitoFullscreenPage),
        matching: find.byType(KitoVideoView),
      );
      final top = tester.getTopLeft(video).dy;
      gesture = await tester.startGesture(const Offset(180, 100));
      await gesture.moveBy(const Offset(0, 20));
      await gesture.moveBy(const Offset(0, 200));
      await tester.pump();
      expect(tester.getTopLeft(video).dy, top + 200);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byType(KitoFullscreenPage), findsNothing);
      expect(system.calls.last, 'exitFullscreen(0, edgeToEdge)');
    });

    testWidgets('en plein écran, la luminosité passe par les services du '
        'lecteur et revient au système à la sortie', (tester) async {
      await tester.pumpApp(player());
      await tester.pump();
      await tester.tap(find.byTooltip('Full screen'));
      await tester.pumpAndSettle();

      // Tiers gauche de l'écran, au-dessus des boutons du centre.
      final gesture = await tester.startGesture(const Offset(40, 100));
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump();
      await gesture.moveBy(const Offset(0, -64));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      // 64 px sur les 640 de l'écran : un dixième de la plage.
      expect(system.brightnessLevel, closeTo(0.6, 1e-9));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(KitoFullscreenPage), findsNothing);
      expect(system.calls, contains('resetBrightness'));
    });
  });

  group('performance et cycle de vie', () {
    testWidgets('un tick de position ne reconstruit ni le lecteur, ni les '
        'commandes, ni la vidéo', (tester) async {
      // Avec les boutons ±10 s, pour vérifier qu'eux non plus ne bougent pas.
      await tester.pumpApp(
        player(
          config: autoPlay,
          theme: const KitoPlayerTheme(showSeekButtons: true),
        ),
      );
      await tester.pump();
      final videoBuilds = engines.last.viewBuildCount;
      final rebuilt = <Type>{};
      debugOnRebuildDirtyWidget = (element, builtOnce) =>
          rebuilt.add(element.widget.runtimeType);
      addTearDown(() => debugOnRebuildDirtyWidget = null);

      for (var second = 1; second <= 5; second++) {
        engines.last.emitPosition(Duration(seconds: second));
        await tester.pump();
      }
      debugOnRebuildDirtyWidget = null;

      expect(engines.last.viewBuildCount, videoBuilds);
      expect(
        rebuilt,
        isNot(
          anyOf(
            contains(KitoPlayer),
            contains(KitoControls),
            contains(KitoPlayButton),
            contains(KitoSeekButton),
            contains(KitoFullscreenButton),
            contains(KitoVideoView),
            contains(KitoGestureLayer),
          ),
        ),
      );
      // La barre et le temps, eux, suivent la position.
      expect(find.text('0:05 / 2:00'), findsOneWidget);
    });

    testWidgets('20 cycles création/libération sans fuite ni timer', (
      tester,
    ) async {
      for (var i = 0; i < 20; i++) {
        await tester.pumpApp(player(config: autoPlay));
        await tester.pump();
        await tester.pumpWidget(const SizedBox());
      }

      expect(engines.engines, hasLength(20));
      for (final engine in engines.engines) {
        expect(engine.disposeCount, 1);
        expect(engine.listenerCount, 0);
      }
      expect(system.screenKeptOn, isFalse);
      // À la fin du test, le framework échoue si un timer reste en attente,
      // comme celui du masquage automatique des commandes.
    });
  });
}
