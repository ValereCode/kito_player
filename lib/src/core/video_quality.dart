import 'package:flutter/foundation.dart';

/// One version of a network video, at a given resolution or bitrate.
///
/// List the versions in `VideoSource.network(qualities: …)`. The source's
/// own URL stays the default choice, shown as « Auto »: for an HLS master
/// playlist, the player then adapts the quality to the connection.
///
/// ```dart
/// VideoSource.network(
///   'https://example.com/master.m3u8',
///   qualities: const [
///     VideoQuality(label: '1080p', url: 'https://example.com/1080.m3u8'),
///     VideoQuality(label: '480p', url: 'https://example.com/480.m3u8'),
///   ],
/// );
/// ```
///
/// Each version is requested with the source's headers.
@immutable
class VideoQuality {
  /// Creates a version of the video at [url], shown to users as [label].
  const new({required this.label, required this.url});

  /// Name shown in the quality menu, such as `1080p`.
  final String label;

  /// Address of this version of the video.
  final String url;

  @override
  bool operator ==(Object other) =>
      other is VideoQuality && other.label == label && other.url == url;

  @override
  int get hashCode => Object.hash(label, url);

  @override
  String toString() => 'VideoQuality($label)';
}
