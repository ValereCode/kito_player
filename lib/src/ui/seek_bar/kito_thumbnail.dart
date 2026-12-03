import 'dart:ui' as ui;

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/video_source.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Builds a preview image of the video at [position]: see
/// `KitoPlayer.thumbnailBuilder`.
///
/// ```dart
/// KitoPlayer(
///   controller: controller,
///   // One image every 10 seconds, served by your backend.
///   thumbnailBuilder: (context, position) => Image.network(
///     'https://example.com/thumbs/${position.inSeconds ~/ 10}.jpg',
///     fit: BoxFit.cover,
///   ),
/// );
/// ```
typedef KitoThumbnailBuilder = Widget Function(
  BuildContext context,
  Duration position,
);

/// Framed preview image of the video at [position]: from [builder] when
/// given, else the matching tile of the source's `thumbnails` sprite.
///
/// The progress bar shows it above the finger, and the seek swipe in the
/// middle of the video. It is [KitoPlayerTheme.thumbnailWidth] wide, with the
/// sprite's aspect ratio, or `KitoPlayerConfig.aspectRatio` for [builder].
///
/// ```dart
/// KitoThumbnail(controller: controller, position: const Duration(minutes: 2));
/// ```
class KitoThumbnail extends StatefulWidget {
  /// Shows the preview of [controller]'s video at [position].
  const new({
    required this.controller,
    required this.position,
    this.builder,
    super.key,
  });

  /// The controller whose video is previewed.
  final KitoPlayerController controller;

  /// Time of the video to preview.
  final Duration position;

  /// Builds the preview instead of the sprite, when set.
  final KitoThumbnailBuilder? builder;

  /// Whether [controller]'s video has previews, from [builder] or a sprite.
  static bool isAvailable(
    KitoPlayerController controller,
    KitoThumbnailBuilder? builder,
  ) => builder != null || controller.source.thumbnails != null;

  @override
  State<KitoThumbnail> createState() => _KitoThumbnailState();
}

class _KitoThumbnailState extends State<KitoThumbnail> {
  ImageStream? _stream;
  ImageInfo? _image;
  late final ImageStreamListener _listener = ImageStreamListener(
    _onImage,
    onError: _onError,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(KitoThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        (oldWidget.builder == null) != (widget.builder == null)) {
      _resolve();
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _image?.dispose();
    super.dispose();
  }

  void _resolve() {
    final source = widget.controller.source;
    final sprite = source.thumbnails;
    if (widget.builder != null || sprite == null) return;
    final headers = source is NetworkVideoSource
        ? source.headers
        : const <String, String>{};
    final stream = sprite
        .image(headers: headers)
        .resolve(createLocalImageConfiguration(context));
    if (_stream?.key != null && stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _onImage(ImageInfo info, bool synchronousCall) {
    final previous = _image;
    _image = info;
    previous?.dispose();
    // A cached image arrives during the build: no need to rebuild then.
    if (!synchronousCall && mounted) setState(() {});
  }

  void _onError(Object error, StackTrace? stackTrace) {
    // No sprite: the frame stays empty, the time alone tells the position.
  }

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final sprite = widget.controller.source.thumbnails;
    final builder = widget.builder;
    final image = _image?.image;
    final radius = BorderRadius.circular(theme.thumbnailRadius);
    final Widget content;
    if (builder != null) {
      content = builder(context, widget.position);
    } else if (sprite != null && image != null) {
      final imageSize = Size(image.width.toDouble(), image.height.toDouble());
      content = CustomPaint(
        painter: _TilePainter(
          image: image,
          tile: sprite.tileAt(widget.position, imageSize),
        ),
      );
    } else {
      content = const SizedBox.expand();
    }
    return SizedBox(
      width: theme.thumbnailWidth,
      child: AspectRatio(
        aspectRatio: builder == null && sprite != null
            ? sprite.aspectRatio
            : widget.controller.config.aspectRatio,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(
              color: theme.thumbnailBorderColor,
              width: theme.thumbnailBorderWidth,
            ),
            borderRadius: radius,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: ColoredBox(color: theme.backgroundColor, child: content),
          ),
        ),
      ),
    );
  }
}

/// Paints the [tile] of a sprite [image] over the whole canvas.
class _TilePainter extends CustomPainter {
  new({required this.image, required this.tile});

  final ui.Image image;
  final Rect tile;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      image,
      tile,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_TilePainter oldDelegate) =>
      !identical(oldDelegate.image, image) || oldDelegate.tile != tile;
}
