/// Downloads the subtitles at [url]: not available on this platform.
Future<String> fetchSubtitleText(String url, Map<String, String> headers) =>
    Future<String>.error(
      UnsupportedError('Network subtitles need dart:io on this platform.'),
    );

/// Reads the subtitle file at [path]: not available on this platform.
Future<String> readSubtitleFile(String path) => Future<String>.error(
  UnsupportedError('File subtitles need dart:io on this platform.'),
);
