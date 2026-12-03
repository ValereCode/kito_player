import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  // 10 colonnes de 160 × 90 : une image de 1600 × 450 tient 5 rangées, soit
  // 50 vignettes, une toutes les 5 s.
  const sprite = ThumbnailSprite(
    url: 'https://example.com/sprite.jpg',
    columns: 10,
    interval: Duration(seconds: 5),
  );
  const image = Size(1600, 450);

  group('tileAt', () {
    test('lit les vignettes rangée par rangée', () {
      expect(
        sprite.tileAt(Duration.zero, image),
        const Rect.fromLTWH(0, 0, 160, 90),
      );
      expect(
        sprite.tileAt(const Duration(seconds: 12), image),
        const Rect.fromLTWH(320, 0, 160, 90),
      );
      expect(
        sprite.tileAt(const Duration(seconds: 57), image),
        const Rect.fromLTWH(160, 90, 160, 90),
      );
    });

    test('garde la première avant le début et la dernière après la fin', () {
      expect(
        sprite.tileAt(const Duration(seconds: -3), image),
        const Rect.fromLTWH(0, 0, 160, 90),
      );
      expect(
        sprite.tileAt(const Duration(hours: 1), image),
        const Rect.fromLTWH(1440, 360, 160, 90),
      );
    });

    test('suit le format des vignettes', () {
      const square = ThumbnailSprite(
        url: 'https://example.com/square.jpg',
        columns: 4,
        interval: Duration(seconds: 10),
        aspectRatio: 1,
      );

      expect(
        square.tileAt(const Duration(seconds: 50), const Size(400, 200)),
        const Rect.fromLTWH(100, 100, 100, 100),
      );
    });

    test('se contente de la première vignette dans une image trop basse', () {
      expect(
        sprite.tileAt(const Duration(seconds: 30), const Size(1600, 40)),
        const Rect.fromLTWH(0, 0, 160, 90),
      );
    });
  });

  test('image télécharge avec les en-têtes, ou lit l’asset', () {
    final network = sprite.image(headers: const {'Authorization': 'Bearer x'});
    expect(network, isA<NetworkImage>());
    expect((network as NetworkImage).url, sprite.url);
    expect(network.headers, {'Authorization': 'Bearer x'});

    const bundled = ThumbnailSprite.asset(
      'assets/sprite.png',
      package: 'demo',
      columns: 10,
      interval: Duration(seconds: 5),
    );
    final asset = bundled.image();
    expect(asset, isA<AssetImage>());
    expect((asset as AssetImage).assetName, 'assets/sprite.png');
    expect(asset.package, 'demo');
    expect(bundled.toString(), contains('assets/sprite.png'));
  });

  test('== et hashCode tiennent compte de chaque champ', () {
    const copy = ThumbnailSprite(
      url: 'https://example.com/sprite.jpg',
      columns: 10,
      interval: Duration(seconds: 5),
    );
    expect(copy, sprite);
    expect(copy.hashCode, sprite.hashCode);

    const variants = [
      ThumbnailSprite(
        url: 'https://example.com/other.jpg',
        columns: 10,
        interval: Duration(seconds: 5),
      ),
      ThumbnailSprite(
        url: 'https://example.com/sprite.jpg',
        columns: 9,
        interval: Duration(seconds: 5),
      ),
      ThumbnailSprite(
        url: 'https://example.com/sprite.jpg',
        columns: 10,
        interval: Duration(seconds: 4),
      ),
      ThumbnailSprite(
        url: 'https://example.com/sprite.jpg',
        columns: 10,
        interval: Duration(seconds: 5),
        aspectRatio: 1,
      ),
      ThumbnailSprite.asset(
        'https://example.com/sprite.jpg',
        columns: 10,
        interval: Duration(seconds: 5),
      ),
    ];
    for (final variant in variants) {
      expect(variant, isNot(sprite), reason: '$variant');
    }
  });
}
