import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/core/video_source.dart';

/// Turns an error message reported by `video_player` into a typed
/// [KitoPlayerException].
///
/// The native layers give little structure. Android reports
/// `Video player had error <PlaybackException>`, often just "Source error"
/// whatever went wrong; iOS reports `Failed to load video: <description>`.
/// The classification is therefore a best effort: keywords first, then the
/// kind of [source] for Android's generic source errors.
KitoPlayerException classifyVideoPlayerError(
  String? message,
  VideoSource source, {
  Object? cause,
}) {
  final description = message ?? 'Unknown video_player error';
  final text = description.toLowerCase();
  bool mentions(List<String> keywords) => keywords.any(text.contains);

  if (mentions(_formatKeywords)) {
    return KitoUnsupportedFormatException(description, cause: cause);
  }
  if (mentions(_notFoundKeywords)) {
    return KitoSourceNotFoundException(description, cause: cause);
  }
  if (mentions(_networkKeywords)) {
    return KitoNetworkException(description, cause: cause);
  }
  if (text.contains('source error')) {
    return switch (source) {
      NetworkVideoSource() => KitoNetworkException(description, cause: cause),
      // A content URI is a document on the device: removed, or its
      // permission revoked, it is gone rather than out of reach.
      FileVideoSource() || AssetVideoSource() || ContentUriVideoSource() =>
        KitoSourceNotFoundException(description, cause: cause),
    };
  }
  return KitoPlaybackException(description, cause: cause);
}

const _formatKeywords = <String>[
  // Android: renderer errors such as "MediaCodecVideoRenderer error, …,
  // format_supported=NO_UNSUPPORTED_TYPE".
  'format_supported',
  'mediacodec',
  'decoder',
  'unrecognizedinputformat',
  'parserexception',
  // iOS: "Cannot Open", "This media format is not supported."
  'cannot open',
  'not supported',
  'unsupported',
];

const _notFoundKeywords = <String>[
  'filenotfound',
  'no such file',
  // iOS: "The requested URL was not found on this server.",
  // "HTTP 404: File Not Found".
  'not found',
  'does not exist',
  'response code: 404',
  'response code: 410',
];

const _networkKeywords = <String>[
  // iOS: "The Internet connection appears to be offline.",
  // "A server with the specified hostname could not be found.",
  // "The request timed out.", "The network connection was lost."
  'offline',
  'internet connection',
  'could not be found',
  'timed out',
  'network',
  'connection',
  'nsurlerrordomain',
  // Android, when the cause is spelled out.
  'unknownhost',
  'unable to resolve host',
  'unable to connect',
  'timeout',
  'response code',
];
