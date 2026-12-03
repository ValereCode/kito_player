import 'package:flutter/services.dart';
import 'package:kito_player/src/subtitles/subtitle_io_stub.dart'
    if (dart.library.io) 'package:kito_player/src/subtitles/subtitle_io.dart';
import 'package:kito_player/src/subtitles/subtitle_track.dart';

/// Reads the text of [track], whatever its origin.
///
/// Throws when the text cannot be read: missing asset or file, network
/// failure, or an HTTP error status.
Future<String> loadSubtitleText(SubtitleTrack track) => switch (track) {
  NetworkSubtitleTrack(:final url, :final headers) => fetchSubtitleText(
    url,
    headers,
  ),
  AssetSubtitleTrack(:final name, :final package) => rootBundle.loadString(
    package == null ? name : 'packages/$package/$name',
  ),
  FileSubtitleTrack(:final path) => readSubtitleFile(path),
  MemorySubtitleTrack(:final text) => Future<String>.syncValue(text),
};
