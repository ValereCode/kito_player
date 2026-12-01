import 'package:flutter/foundation.dart';

/// Where a video comes from: the network, a file on the device or an asset.
///
/// Create one with [VideoSource.network], [VideoSource.file] or
/// [VideoSource.asset], then hand it to a `KitoPlayer` or a
/// `KitoPlayerController`:
///
/// ```dart
/// KitoPlayer(source: VideoSource.network('https://example.com/video.m3u8'));
/// ```
///
/// Sources compare by value. A `KitoPlayer` reloads the video when it is
/// rebuilt with a source that is not equal to the previous one.
@immutable
sealed class VideoSource {
  const new _({this.title, this.id});

  /// A video streamed over HTTP(S): progressive MP4 or HLS (`.m3u8`).
  ///
  /// [headers] are sent with every request, for instance an `Authorization`
  /// token. Do not mutate the map after creating the source.
  const factory network(
    String url, {
    Map<String, String> headers,
    String? title,
    String? id,
  }) = NetworkVideoSource;

  /// A video file stored on the device, at [path].
  const factory file(String path, {String? title, String? id}) =
      FileVideoSource;

  /// A video bundled with the app as a Flutter asset, such as
  /// `assets/intro.mp4`.
  ///
  /// Set [package] when the asset comes from another package.
  const factory asset(
    String name, {
    String? package,
    String? title,
    String? id,
  }) = AssetVideoSource;

  /// Title of the video, shown by the player.
  final String? title;

  /// Stable identifier of the video, used to remember its playback position.
  ///
  /// Set it when the location changes between sessions for the same video,
  /// for instance with signed URLs. See [resumeKey].
  final String? id;

  /// Key under which a `KitoPositionStore` saves the position of this video:
  /// [id] when set, the location of the video otherwise.
  String get resumeKey;
}

/// A [VideoSource] streamed over HTTP(S). See [VideoSource.network].
final class NetworkVideoSource extends VideoSource {
  /// Creates a source for the video at [url].
  const new(
    this.url, {
    this.headers = const <String, String>{},
    super.title,
    super.id,
  }) : super._();

  /// Address of the video, `https://…/video.mp4` or `https://…/index.m3u8`.
  final String url;

  /// HTTP headers sent with every request for this video.
  final Map<String, String> headers;

  @override
  String get resumeKey => id ?? url;

  @override
  bool operator ==(Object other) =>
      other is NetworkVideoSource &&
      other.url == url &&
      mapEquals(other.headers, headers) &&
      other.title == title &&
      other.id == id;

  @override
  int get hashCode => Object.hash(
    url,
    Object.hashAllUnordered(
      headers.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    title,
    id,
  );

  // Headers are left out on purpose: they often carry secrets.
  @override
  String toString() => 'VideoSource.network($url)';
}

/// A [VideoSource] read from a file on the device. See [VideoSource.file].
final class FileVideoSource extends VideoSource {
  /// Creates a source for the video file at [path].
  const new(this.path, {super.title, super.id}) : super._();

  /// Absolute path of the video file.
  final String path;

  @override
  String get resumeKey => id ?? path;

  @override
  bool operator ==(Object other) =>
      other is FileVideoSource &&
      other.path == path &&
      other.title == title &&
      other.id == id;

  @override
  int get hashCode => Object.hash(path, title, id);

  @override
  String toString() => 'VideoSource.file($path)';
}

/// A [VideoSource] bundled as a Flutter asset. See [VideoSource.asset].
final class AssetVideoSource extends VideoSource {
  /// Creates a source for the asset [name], optionally from [package].
  const new(this.name, {this.package, super.title, super.id}) : super._();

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
      other.title == title &&
      other.id == id;

  @override
  int get hashCode => Object.hash(name, package, title, id);

  @override
  String toString() => package == null
      ? 'VideoSource.asset($name)'
      : 'VideoSource.asset($name, package: $package)';
}
