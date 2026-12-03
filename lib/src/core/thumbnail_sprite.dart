import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Preview images of a video, gathered in one image: a grid of tiles, one
/// every [interval], read row by row.
///
/// The progress bar and the seek swipe show the tile of the targeted time.
///
/// ```dart
/// VideoSource.network(
///   url,
///   thumbnails: const ThumbnailSprite(
///     url: 'https://example.com/sprite.jpg',
///     columns: 10,
///     interval: Duration(seconds: 5),
///   ),
/// );
/// ```
///
/// Each tile is `1 / columns` of the image wide, and [aspectRatio] gives
/// its height. For other kinds of previews, use `KitoPlayer.thumbnailBuilder`.
@immutable
class ThumbnailSprite {
  /// A sprite downloaded from [url], with the video source's headers.
  const new({
    required String this.url,
    required this.columns,
    required this.interval,
    this.aspectRatio = 16 / 9,
  }) : asset = null,
       package = null,
       assert(columns > 0, 'A sprite has at least one column'),
       assert(aspectRatio > 0, 'Tiles need a positive aspect ratio');

  /// A sprite bundled with the app as the asset [asset], from [package] if
  /// set.
  const new asset(
    String this.asset, {
    required this.columns,
    required this.interval,
    this.package,
    this.aspectRatio = 16 / 9,
  }) : url = null,
       assert(columns > 0, 'A sprite has at least one column'),
       assert(aspectRatio > 0, 'Tiles need a positive aspect ratio');

  /// Address of the sprite image, for a downloaded sprite.
  final String? url;

  /// Asset key of the sprite image, for a bundled sprite.
  final String? asset;

  /// Package that bundles [asset], or `null` for the app's own assets.
  final String? package;

  /// Number of tiles in each row of the image.
  final int columns;

  /// Time between two consecutive tiles.
  final Duration interval;

  /// Width divided by height of each tile.
  final double aspectRatio;

  /// The sprite image, requested with [headers] when it is downloaded.
  ImageProvider image({Map<String, String> headers = const {}}) {
    final url = this.url;
    if (url != null) return NetworkImage(url, headers: headers);
    return AssetImage(asset!, package: package);
  }

  /// Part of a sprite image of [imageSize] that previews [position].
  ///
  /// Positions before the first tile use the first one, positions after the
  /// last tile use the last one.
  Rect tileAt(Duration position, Size imageSize) {
    final width = imageSize.width / columns;
    final height = width / aspectRatio;
    final rows = height <= 0 ? 0 : (imageSize.height / height).floor();
    if (rows < 1 || interval <= Duration.zero) {
      return Rect.fromLTWH(0, 0, width, height);
    }
    final last = columns * rows - 1;
    final index = position <= Duration.zero
        ? 0
        : (position.inMicroseconds ~/ interval.inMicroseconds).clamp(0, last);
    return Rect.fromLTWH(
      (index % columns) * width,
      (index ~/ columns) * height,
      width,
      height,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ThumbnailSprite &&
      other.url == url &&
      other.asset == asset &&
      other.package == package &&
      other.columns == columns &&
      other.interval == interval &&
      other.aspectRatio == aspectRatio;

  @override
  int get hashCode =>
      Object.hash(url, asset, package, columns, interval, aspectRatio);

  @override
  String toString() => 'ThumbnailSprite(${url ?? asset}, $columns columns)';
}
