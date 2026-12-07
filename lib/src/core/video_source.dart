import 'package:flutter/foundation.dart';
import 'package:kito_player/src/core/chapter.dart';
import 'package:kito_player/src/core/thumbnail_sprite.dart';
import 'package:kito_player/src/core/video_quality.dart';
import 'package:kito_player/src/subtitles/subtitle_track.dart';

/// Where a video comes from: the network, a file on the device, an asset, or
/// an Android content provider, with what goes along: subtitles, chapters and
/// preview images.
///
/// Create one with [VideoSource.network], [VideoSource.file],
/// [VideoSource.asset] or [VideoSource.contentUri], then hand it to a
/// `KitoPlayer` or a `KitoPlayerController`:
///
/// ```dart
/// KitoPlayer(source: VideoSource.network('https://example.com/video.m3u8'));
/// ```
///
/// Sources compare by value. A `KitoPlayer` reloads the video when it is
/// rebuilt with a source that is not equal to the previous one.
@immutable
sealed class VideoSource {
  const new _({
    this.title,
    this.id,
    this.subtitles = const <SubtitleTrack>[],
    this.chapters = const <Chapter>[],
    this.thumbnails,
  });

  /// A video streamed over HTTP(S): progressive MP4 or HLS (`.m3u8`).
  ///
  /// [headers] are sent with every request, for instance an `Authorization`
  /// token. Do not mutate the map after creating the source. [qualities]
  /// lists other versions of the video for the quality menu.
  const factory network(
    String url, {
    Map<String, String> headers,
    List<VideoQuality> qualities,
    List<SubtitleTrack> subtitles,
    List<Chapter> chapters,
    ThumbnailSprite? thumbnails,
    String? title,
    String? id,
  }) = NetworkVideoSource;

  /// A video file stored on the device, at [path].
  const factory file(
    String path, {
    List<SubtitleTrack> subtitles,
    List<Chapter> chapters,
    ThumbnailSprite? thumbnails,
    String? title,
    String? id,
  }) = FileVideoSource;

  /// A video bundled with the app as a Flutter asset, such as
  /// `assets/intro.mp4`.
  ///
  /// Set [package] when the asset comes from another package.
  const factory asset(
    String name, {
    String? package,
    List<SubtitleTrack> subtitles,
    List<Chapter> chapters,
    ThumbnailSprite? thumbnails,
    String? title,
    String? id,
  }) = AssetVideoSource;

  /// A video that an Android content provider serves at a `content://`
  /// [uri], such as a document picked with the Storage Access Framework or
  /// an entry of the MediaStore.
  ///
  /// Android only. The default `VideoPlayerEngine` reads it with
  /// `video_player`, which supports content URIs on Android alone; on other
  /// platforms, the web included, loading fails with a
  /// `KitoUnsupportedFormatException`.
  const factory contentUri(
    String uri, {
    List<SubtitleTrack> subtitles,
    List<Chapter> chapters,
    ThumbnailSprite? thumbnails,
    String? title,
    String? id,
  }) = ContentUriVideoSource;

  /// Title of the video, shown by the player.
  final String? title;

  /// Stable identifier of the video, used to remember its playback position.
  ///
  /// Set it when the location changes between sessions for the same video,
  /// for instance with signed URLs. See [resumeKey].
  final String? id;

  /// Subtitle tracks users can pick, none selected at first.
  final List<SubtitleTrack> subtitles;

  /// Chapters of the video, sorted by start.
  final List<Chapter> chapters;

  /// Preview images shown while seeking, if any.
  final ThumbnailSprite? thumbnails;

  /// Other versions of the video for the quality menu. Only network videos
  /// have some.
  List<VideoQuality> get qualities => const <VideoQuality>[];

  /// Key under which a `KitoPositionStore` saves the position of this video:
  /// [id] when set, the location of the video otherwise.
  String get resumeKey;

  bool _sameExtras(VideoSource other) =>
      other.title == title &&
      other.id == id &&
      listEquals(other.subtitles, subtitles) &&
      listEquals(other.chapters, chapters) &&
      other.thumbnails == thumbnails;

  int get _extrasHash => Object.hash(
    title,
    id,
    Object.hashAll(subtitles),
    Object.hashAll(chapters),
    thumbnails,
  );
}

/// A [VideoSource] streamed over HTTP(S). See [VideoSource.network].
///
/// ```dart
/// final source = VideoSource.network(
///   'https://example.com/courses/42/index.m3u8',
///   headers: {'Authorization': 'Bearer $token'},
///   title: 'Lesson 42',
/// );
/// ```
final class NetworkVideoSource extends VideoSource {
  /// Creates a source for the video at [url].
  const new(
    this.url, {
    this.headers = const <String, String>{},
    this.qualities = const <VideoQuality>[],
    super.subtitles,
    super.chapters,
    super.thumbnails,
    super.title,
    super.id,
  }) : super._();

  /// Address of the video, `https://…/video.mp4` or `https://…/index.m3u8`.
  final String url;

  /// HTTP headers sent with every request for this video.
  final Map<String, String> headers;

  @override
  final List<VideoQuality> qualities;

  @override
  String get resumeKey => id ?? url;

  @override
  bool operator ==(Object other) =>
      other is NetworkVideoSource &&
      other.url == url &&
      mapEquals(other.headers, headers) &&
      listEquals(other.qualities, qualities) &&
      _sameExtras(other);

  @override
  int get hashCode => Object.hash(
    url,
    Object.hashAllUnordered(
      headers.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    Object.hashAll(qualities),
    _extrasHash,
  );

  // Headers are left out on purpose: they often carry secrets.
  @override
  String toString() => 'VideoSource.network($url)';
}

/// A [VideoSource] read from a file on the device. See [VideoSource.file].
///
/// ```dart
/// // A video the app downloaded earlier.
/// final source = VideoSource.file(download.path, title: download.title);
/// ```
final class FileVideoSource extends VideoSource {
  /// Creates a source for the video file at [path].
  const new(
    this.path, {
    super.subtitles,
    super.chapters,
    super.thumbnails,
    super.title,
    super.id,
  }) : super._();

  /// Absolute path of the video file.
  final String path;

  @override
  String get resumeKey => id ?? path;

  @override
  bool operator ==(Object other) =>
      other is FileVideoSource && other.path == path && _sameExtras(other);

  @override
  int get hashCode => Object.hash(path, _extrasHash);

  @override
  String toString() => 'VideoSource.file($path)';
}

/// A [VideoSource] bundled as a Flutter asset. See [VideoSource.asset].
///
/// ```dart
/// // Declared under flutter: assets: in pubspec.yaml.
/// const source = VideoSource.asset('assets/videos/onboarding.mp4');
/// ```
final class AssetVideoSource extends VideoSource {
  /// Creates a source for the asset [name], optionally from [package].
  const new(
    this.name, {
    this.package,
    super.subtitles,
    super.chapters,
    super.thumbnails,
    super.title,
    super.id,
  }) : super._();

  /// Asset key, as declared in `pubspec.yaml`.
  final String name;

  /// Package that bundles the asset, or `null` for the app's own assets.
  final String? package;

  @override
  String get resumeKey =>
      id ?? (package == null ? 'asset:$name' : 'asset:$package/$name');

  @override
  bool operator ==(Object other) =>
      other is AssetVideoSource &&
      other.name == name &&
      other.package == package &&
      _sameExtras(other);

  @override
  int get hashCode => Object.hash(name, package, _extrasHash);

  @override
  String toString() => package == null
      ? 'VideoSource.asset($name)'
      : 'VideoSource.asset($name, package: $package)';
}

/// A [VideoSource] that an Android content provider serves. See
/// [VideoSource.contentUri].
///
/// ```dart
/// // A status the user picked with the Storage Access Framework.
/// final source = VideoSource.contentUri(document.uri, title: 'Status');
/// ```
final class ContentUriVideoSource extends VideoSource {
  /// Creates a source for the video at the content [uri].
  const new(
    this.uri, {
    super.subtitles,
    super.chapters,
    super.thumbnails,
    super.title,
    super.id,
  }) : super._();

  /// The `content://` URI of the video.
  final String uri;

  @override
  String get resumeKey => id ?? uri;

  @override
  bool operator ==(Object other) =>
      other is ContentUriVideoSource && other.uri == uri && _sameExtras(other);

  @override
  int get hashCode => Object.hash(uri, _extrasHash);

  // Only the scheme and the provider: the rest of the URI names the user's
  // documents.
  @override
  String toString() {
    final parsed = Uri.tryParse(uri);
    final shape = parsed == null || !parsed.hasScheme || parsed.host.isEmpty
        ? '...'
        : '${parsed.scheme}://${parsed.host}/...';
    return 'VideoSource.contentUri($shape)';
  }
}
