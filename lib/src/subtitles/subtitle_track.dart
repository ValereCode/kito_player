import 'package:flutter/foundation.dart';

/// A subtitle track, SubRip (`.srt`) or WebVTT (`.vtt`), that users can
/// pick in the subtitles menu.
///
/// List the tracks in a `VideoSource`, then select one from the menu or
/// with `KitoPlayerController.setSubtitle`:
///
/// ```dart
/// VideoSource.network(
///   url,
///   subtitles: const [
///     SubtitleTrack.network(
///       label: 'Français',
///       language: 'fr',
///       url: 'https://example.com/fr.vtt',
///     ),
///     SubtitleTrack.asset(label: 'English', name: 'assets/en.srt'),
///   ],
/// );
/// ```
///
/// The format is recognized from the content. Tracks compare by value.
@immutable
sealed class SubtitleTrack {
  const new _({required this.label, this.language});

  /// Subtitles downloaded from [url], with [headers].
  const factory network({
    required String label,
    required String url,
    String? language,
    Map<String, String> headers,
  }) = NetworkSubtitleTrack;

  /// Subtitles bundled with the app as the asset [name], from [package] if
  /// set.
  const factory asset({
    required String label,
    required String name,
    String? language,
    String? package,
  }) = AssetSubtitleTrack;

  /// Subtitles read from the file at [path] on the device.
  const factory file({
    required String label,
    required String path,
    String? language,
  }) = FileSubtitleTrack;

  /// Subtitles already in memory, such as text your app downloaded itself.
  const factory memory({
    required String label,
    required String text,
    String? language,
  }) = MemorySubtitleTrack;

  /// Name shown in the subtitles menu, such as `Français`.
  final String label;

  /// Language code of the subtitles, such as `fr`, if known.
  final String? language;
}

/// A [SubtitleTrack] downloaded over HTTP(S). See [SubtitleTrack.network].
///
/// ```dart
/// const track = SubtitleTrack.network(
///   label: 'English',
///   language: 'en',
///   url: 'https://example.com/subtitles/en.vtt',
/// );
/// ```
final class NetworkSubtitleTrack extends SubtitleTrack {
  /// Creates a track downloaded from [url].
  const new({
    required super.label,
    required this.url,
    super.language,
    this.headers = const <String, String>{},
  }) : super._();

  /// Address of the subtitle file.
  final String url;

  /// HTTP headers sent with the request.
  final Map<String, String> headers;

  @override
  bool operator ==(Object other) =>
      other is NetworkSubtitleTrack &&
      other.label == label &&
      other.language == language &&
      other.url == url &&
      mapEquals(other.headers, headers);

  @override
  int get hashCode => Object.hash(
    label,
    language,
    url,
    Object.hashAllUnordered(
      headers.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );

  // Headers are left out on purpose: they often carry secrets.
  @override
  String toString() => 'SubtitleTrack.network($label, $url)';
}

/// A [SubtitleTrack] bundled as a Flutter asset. See [SubtitleTrack.asset].
///
/// ```dart
/// const track = SubtitleTrack.asset(
///   label: 'Français',
///   language: 'fr',
///   name: 'assets/subtitles/fr.srt',
/// );
/// ```
final class AssetSubtitleTrack extends SubtitleTrack {
  /// Creates a track read from the asset [name].
  const new({
    required super.label,
    required this.name,
    super.language,
    this.package,
  }) : super._();

  /// Asset key, as declared in `pubspec.yaml`.
  final String name;

  /// Package that bundles the asset, or `null` for the app's own assets.
  final String? package;

  @override
  bool operator ==(Object other) =>
      other is AssetSubtitleTrack &&
      other.label == label &&
      other.language == language &&
      other.name == name &&
      other.package == package;

  @override
  int get hashCode => Object.hash(label, language, name, package);

  @override
  String toString() => 'SubtitleTrack.asset($label, $name)';
}

/// A [SubtitleTrack] read from a file. See [SubtitleTrack.file].
///
/// ```dart
/// // Subtitles the app downloaded next to the video.
/// final track = SubtitleTrack.file(label: 'English', path: subtitles.path);
/// ```
final class FileSubtitleTrack extends SubtitleTrack {
  /// Creates a track read from the file at [path].
  const new({required super.label, required this.path, super.language})
    : super._();

  /// Absolute path of the subtitle file.
  final String path;

  @override
  bool operator ==(Object other) =>
      other is FileSubtitleTrack &&
      other.label == label &&
      other.language == language &&
      other.path == path;

  @override
  int get hashCode => Object.hash(label, language, path);

  @override
  String toString() => 'SubtitleTrack.file($label, $path)';
}

/// A [SubtitleTrack] whose text is already loaded. See
/// [SubtitleTrack.memory].
///
/// ```dart
/// // Subtitles returned by your API with the video.
/// final track = SubtitleTrack.memory(label: 'English', text: lesson.vtt);
/// ```
final class MemorySubtitleTrack extends SubtitleTrack {
  /// Creates a track from the subtitle [text].
  const new({required super.label, required this.text, super.language})
    : super._();

  /// The subtitles, in SubRip or WebVTT format.
  final String text;

  @override
  bool operator ==(Object other) =>
      other is MemorySubtitleTrack &&
      other.label == label &&
      other.language == language &&
      other.text == text;

  @override
  int get hashCode => Object.hash(label, language, text);

  @override
  String toString() => 'SubtitleTrack.memory($label)';
}
