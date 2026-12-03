import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

const _sprite = VideoSource.network(
  'https://example.com/video.mp4',
  thumbnails: ThumbnailSprite.asset(
    'assets/absent.png',
    columns: 10,
    interval: Duration(seconds: 5),
  ),
);

Widget _preview(BuildContext context, Duration position) =>
    Text('à ${position.inSeconds} s');

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  test('isAvailable : un builder ou un sprite', () {
    expect(KitoThumbnail.isAvailable(fakeController(engines), null), isFalse);
    expect(
      KitoThumbnail.isAvailable(fakeController(engines), _preview),
      isTrue,
    );
    expect(
      KitoThumbnail.isAvailable(fakeController(engines, source: _sprite), null),
      isTrue,
    );
  });

  testWidgets('le builder reçoit la position, dans un cadre de '
      'thumbnailWidth au format du lecteur', (tester) async {
    await tester.pumpApp(
      Center(
        child: KitoThumbnail(
          controller: fakeController(engines),
          position: const Duration(seconds: 42),
          builder: _preview,
        ),
      ),
    );

    expect(find.text('à 42 s'), findsOneWidget);
    expect(tester.getSize(find.byType(KitoThumbnail)), const Size(160, 90));
  });

  testWidgets('dessine la vignette du sprite au temps demandé', (tester) async {
    // Un sprite de 2 vignettes de 160 × 90, une toutes les 5 s, déjà en
    // cache : la clé d'une image réseau est l'image elle-même.
    const sprite = ThumbnailSprite(
      url: 'https://example.com/sprite.png',
      columns: 2,
      interval: Duration(seconds: 5),
    );
    final image = await tester.runAsync(
      () => createTestImage(width: 320, height: 90),
    );
    imageCache.putIfAbsent(
      sprite.image(),
      () => OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: image!)),
      ),
    );
    addTearDown(imageCache.clear);
    final controller = fakeController(
      engines,
      source: const VideoSource.network(
        'https://example.com/video.mp4',
        thumbnails: sprite,
      ),
    );

    await tester.pumpApp(
      Center(
        child: KitoThumbnail(
          controller: controller,
          position: const Duration(seconds: 7),
        ),
      ),
    );

    expect(
      tester.renderObject(
        find.descendant(
          of: find.byType(KitoThumbnail),
          matching: find.byType(CustomPaint),
        ),
      ),
      paints..drawImageRect(
        source: const Rect.fromLTWH(160, 0, 160, 90),
        destination: const Rect.fromLTWH(0, 0, 160, 90),
      ),
    );
  });

  testWidgets('un sprite introuvable laisse le cadre vide, sans erreur', (
    tester,
  ) async {
    await tester.pumpApp(
      Center(
        child: KitoThumbnail(
          controller: fakeController(engines, source: _sprite),
          position: const Duration(seconds: 42),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(KitoThumbnail)), const Size(160, 90));
  });
}
