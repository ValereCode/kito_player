import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeEngineFactory engines;
  late KitoPlayerController controller;
  late List<String> drags;

  setUp(() {
    engines = FakeEngineFactory();
    drags = <String>[];
  });

  Future<Rect> pumpBar(
    WidgetTester tester, {
    VideoSource source = testSource,
    KitoThumbnailBuilder? thumbnailBuilder,
  }) async {
    controller = fakeController(engines, source: source);
    await controller.initialize();
    await tester.pumpApp(
      Center(
        child: KitoSeekBar(
          controller: controller,
          onDragStart: () => drags.add('start'),
          onDragEnd: () => drags.add('end'),
          thumbnailBuilder: thumbnailBuilder,
        ),
      ),
    );
    return tester.getRect(find.byType(KitoSeekBar));
  }

  group('bulle d’aperçu', () {
    const chapters = VideoSource.network(
      'https://example.com/video.mp4',
      chapters: [
        Chapter(title: 'Intro', start: Duration.zero),
        Chapter(title: 'La forêt', start: Duration(minutes: 1)),
      ],
    );

    Widget preview(BuildContext context, Duration position) =>
        Text('aperçu ${position.inSeconds}');

    testWidgets('pendant le glisser, montre l’aperçu, le temps et le chapitre, '
        'puis disparaît', (tester) async {
      final rect = await pumpBar(
        tester,
        source: chapters,
        thumbnailBuilder: preview,
      );

      // Un peu après le milieu des 2 min : dans le second chapitre.
      final gesture = await tester.startGesture(rect.center);
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(find.textContaining('aperçu 7'), findsOneWidget);
      expect(find.text('La forêt'), findsOneWidget);
      expect(find.textContaining('1:1'), findsOneWidget);

      await gesture.up();
      await tester.pump();
      expect(find.textContaining('aperçu'), findsNothing);
    });

    testWidgets('avec un sprite, le précharge et en montre la vignette', (
      tester,
    ) async {
      const sprite = ThumbnailSprite(
        url: 'https://example.com/sprite.png',
        columns: 10,
        interval: Duration(seconds: 5),
      );
      final image = await tester.runAsync(
        () => createTestImage(width: 1600, height: 270),
      );
      var loads = 0;
      imageCache.putIfAbsent(sprite.image(), () {
        loads++;
        return OneFrameImageStreamCompleter(
          SynchronousFuture(ImageInfo(image: image!)),
        );
      });
      addTearDown(imageCache.clear);
      final rect = await pumpBar(
        tester,
        source: const VideoSource.network(
          'https://example.com/video.mp4',
          thumbnails: sprite,
        ),
      );

      final gesture = await tester.startGesture(rect.center);
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();

      expect(find.byType(KitoThumbnail), findsOneWidget);
      expect(loads, 1);
      await gesture.up();
      await tester.pump();
    });

    testWidgets('sans aperçu, la bulle montre le temps seul, au-dessus de la '
        'barre et dans ses bords', (tester) async {
      final rect = await pumpBar(tester);

      final gesture = await tester.startGesture(rect.center);
      await gesture.moveTo(Offset(rect.left + 1, rect.center.dy));
      await tester.pump();
      final bubble = tester.getRect(find.text('0:00'));
      expect(bubble.bottom, lessThan(rect.center.dy));
      expect(bubble.left, greaterThanOrEqualTo(rect.left));
      expect(find.byType(KitoThumbnail), findsNothing);

      await gesture.moveTo(Offset(rect.right - 1, rect.center.dy));
      await tester.pump();
      expect(
        tester.getRect(find.text('2:00')).right,
        lessThanOrEqualTo(rect.right),
      );
      await gesture.up();
      await tester.pump();
    });
  });

  testWidgets('le glisser suit le doigt, le seek part au relâchement', (
    tester,
  ) async {
    final rect = await pumpBar(tester);

    final gesture = await tester.startGesture(rect.center);
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveTo(Offset(rect.right - 1, rect.center.dy));
    await tester.pump();
    expect(engines.last.seekTargets, isEmpty);
    expect(drags, ['start']);

    await gesture.up();
    await tester.pump();

    expect(engines.last.seekTargets, [const Duration(minutes: 2)]);
    expect(drags, ['start', 'end']);
  });

  testWidgets('un toucher déplace la lecture au point touché', (tester) async {
    final rect = await pumpBar(tester);

    await tester.tapAt(rect.center);

    expect(engines.last.seekTargets, [const Duration(minutes: 1)]);
    expect(drags, isEmpty);
  });

  testWidgets('s’annonce comme un curseur réglable de 10 s en 10 s', (
    tester,
  ) async {
    await pumpBar(tester);
    engines.last.emitPosition(const Duration(seconds: 30));
    await tester.pump();

    final semantics = tester
        .widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && (widget.properties.slider ?? false),
          ),
        )
        .properties;
    expect(semantics.label, 'Video progress');
    expect(semantics.value, '0:30');
    semantics.onIncrease!();
    semantics.onDecrease!();

    // +10 s depuis 0:30, puis −10 s depuis la nouvelle position, 0:40.
    expect(engines.last.seekTargets, [
      const Duration(seconds: 40),
      const Duration(seconds: 30),
    ]);
  });

  testWidgets('ne se reconstruit que si elle bouge d’un pixel ou si la seconde '
      'change', (tester) async {
    // 382 px de piste (400 moins le curseur) à 3 pixels par point : environ
    // 9,5 pixels par seconde d'une vidéo de 2 min.
    await pumpBar(tester);
    final slider = find.byWidgetPredicate(
      (widget) => widget is Semantics && (widget.properties.slider ?? false),
    );
    Semantics semantics() => tester.widget<Semantics>(slider);
    engines.last.emitPosition(const Duration(seconds: 30));
    await tester.pump();
    final atThirty = semantics();

    // Moins d'un demi-pixel, même seconde : rien ne bouge.
    engines.last.emitPosition(const Duration(milliseconds: 30040));
    await tester.pump();
    expect(semantics(), same(atThirty));

    // Deux pixels plus loin, même seconde : la barre suit.
    engines.last.emitPosition(const Duration(milliseconds: 30200));
    await tester.pump();
    final moved = semantics();
    expect(moved, isNot(same(atThirty)));
    expect(moved.properties.value, '0:30');

    engines.last.emitPosition(const Duration(seconds: 31));
    await tester.pump();
    expect(semantics().properties.value, '0:31');
  });
}
