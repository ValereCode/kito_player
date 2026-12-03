import 'dart:convert';
import 'dart:io';

/// Downloads the subtitles at [url], sending [headers].
Future<String> fetchSubtitleText(
  String url,
  Map<String, String> headers,
) async {
  final uri = Uri.parse(url);
  final client = HttpClient();
  try {
    final request = await client.getUrl(uri);
    headers.forEach(request.headers.set);
    final response = await request.close();
    final bytes = await response.fold<List<int>>(
      <int>[],
      (all, chunk) => all..addAll(chunk),
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw HttpException('HTTP ${response.statusCode}', uri: uri);
    }
    return utf8.decode(bytes, allowMalformed: true);
  } finally {
    client.close();
  }
}

/// Reads the subtitle file at [path].
Future<String> readSubtitleFile(String path) async =>
    utf8.decode(await File(path).readAsBytes(), allowMalformed: true);
