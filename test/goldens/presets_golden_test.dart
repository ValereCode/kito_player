// Captures des trois presets de KitoPlayerTheme. Le rendu des polices varie
// selon l'OS : les références sont générées et comparées sur la CI Linux
// (workflow « Goldens »). En local : flutter test --exclude-tags golden.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_player_engine.dart';
import '../helpers/fake_system_controls.dart';

const _presets = {
  'youtube': KitoPlayerTheme.youtube(),
  'minimal': KitoPlayerTheme.minimal(),
  'cinematic': KitoPlayerTheme.cinematic(),
};

const _source = VideoSource.network(
  'https://example.com/big-buck-bunny.m3u8',
  title: 'Big Buck Bunny',
  qualities: [
    VideoQuality(label: '1080p', url: 'https://example.com/1080.m3u8'),
    VideoQuality(label: '720p', url: 'https://example.com/720.m3u8'),
  ],
  subtitles: [SubtitleTrack.memory(label: 'Français', text: 'WEBVTT\n')],
  chapters: [
    Chapter(title: 'Le réveil', start: Duration.zero),
    Chapter(title: 'La forêt', start: Duration(minutes: 2)),
    Chapter(title: 'La revanche', start: Duration(minutes: 6)),
  ],
);

/// Une image fixe à la place de la vidéo : ciel, soleil et colline, pour
/// voir les dégradés, le flou et les couleurs du thème par-dessus.
class _SceneEngine extends FakePlayerEngine {
  new() : super(duration: const Duration(minutes: 9, seconds: 56));

  @override
  Widget buildView(BuildContext context) => const _Scene();
}

class _Scene extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF4FA3D9),
            Color(0xFFB9E2F2),
            Color(0xFF6DBE45),
            Color(0xFF2F6E25),
          ],
          stops: [0, 0.6, 0.6, 1],
        ),
      ),
      child: Align(
        alignment: Alignment(0.55, -0.35),
        child: SizedBox.square(
          dimension: 90,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xFFFFD54F),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Les polices Material du SDK, rangées près de flutter_tester :
/// `bin/cache/artifacts/engine/<plateforme>/flutter_tester`. Un SDK cloné
/// avec git ne les a qu'après `flutter precache --universal`.
Future<void> _loadMaterialFonts() async {
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  final separator = Platform.pathSeparator;
  final fonts = '${artifacts.path}${separator}material_fonts$separator';
  if (!Directory(fonts).existsSync()) {
    throw StateError(
      'Polices Material absentes de $fonts : lancer '
      '« flutter precache --universal » avant les tests golden.',
    );
  }
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('$fonts$name').readAsBytes());
  // Les noms gardent leur casse : Linux, qui fait foi, la respecte.
  await (FontLoader('Roboto')
        ..addFont(read('Roboto-Regular.ttf'))
        ..addFont(read('Roboto-Medium.ttf'))
        ..addFont(read('Roboto-Bold.ttf')))
      .load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(read('MaterialIcons-Regular.otf'))).load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadMaterialFonts();
  });

  /// Le lecteur en pause à 3:25, en plein écran paysage de 640 × 360.
  Future<void> pumpPlayer(WidgetTester tester, KitoPlayerTheme theme) async {
    tester.view
      ..physicalSize = const Size(640, 360)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = _SceneEngine();
    final controller = KitoPlayerController(
      source: _source,
      engineFactory: () => engine,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    engine.emitPosition(
      const Duration(minutes: 3, seconds: 25),
      buffered: const Duration(minutes: 5, seconds: 10),
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Roboto'),
        home: Scaffold(
          backgroundColor: const Color(0xFF000000),
          body: KitoPlayer(
            controller: controller,
            theme: theme,
            systemControls: FakeSystemControls(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Une vidéo verticale en pause à 0:12, dans un lecteur haut de 360 × 640
  /// comme le plein écran portrait, avec ses actions latérales et son texte.
  Future<void> pumpVertical(WidgetTester tester, KitoPlayerTheme theme) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = _SceneEngine()..size = const Size(1080, 1920);
    final controller = KitoPlayerController(
      source: _source,
      engineFactory: () => engine,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    engine.emitPosition(
      const Duration(seconds: 12),
      buffered: const Duration(seconds: 40),
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Roboto'),
        home: Scaffold(
          backgroundColor: const Color(0xFF000000),
          body: KitoPlayer(
            controller: controller,
            theme: theme,
            systemControls: FakeSystemControls(),
            sideActions: [
              KitoSideAction(
                icon: const Icon(Icons.repeat_rounded),
                label: 'Repost',
                onPressed: () {},
              ),
              KitoSideAction(
                icon: const Icon(Icons.share_rounded),
                label: 'Share',
                onPressed: () {},
              ),
              KitoSideAction(
                icon: const Icon(Icons.download_rounded),
                label: 'Download',
                onPressed: () {},
              ),
            ],
            sideInfo: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('@kito', style: TextStyle(fontWeight: FontWeight.w600)),
                Text('Big Buck Bunny, filmed upright'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  for (final MapEntry(key: name, value: theme) in _presets.entries) {
    testWidgets('$name : commandes en pause', (tester) async {
      await pumpPlayer(tester, theme);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('controls_${name}_paused.png'),
      );
    });

    testWidgets('$name : menu de vitesse ouvert sur la vidéo', (tester) async {
      await pumpPlayer(tester, theme);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Playback speed'));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('sheet_${name}_speed.png'),
      );
    });

    testWidgets('$name : vidéo verticale avec actions latérales', (
      tester,
    ) async {
      await pumpVertical(tester, theme);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('side_${name}_vertical.png'),
      );
    });
  }
}
