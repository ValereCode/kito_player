import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/engine/video_player_error_classifier.dart';

const _network = VideoSource.network('https://a.test/v.mp4');
const _file = VideoSource.file('/data/v.mp4');
const _asset = VideoSource.asset('assets/v.mp4');

void main() {
  const androidSourceError =
      'Video player had error androidx.media3.exoplayer.ExoPlaybackException: '
      'Source error';

  test('une erreur de source Android dépend du type de source', () {
    expect(
      classifyVideoPlayerError(androidSourceError, _network),
      isA<KitoNetworkException>(),
    );
    expect(
      classifyVideoPlayerError(androidSourceError, _file),
      isA<KitoSourceNotFoundException>(),
    );
    expect(
      classifyVideoPlayerError(androidSourceError, _asset),
      isA<KitoSourceNotFoundException>(),
    );
  });

  test('une URI de contenu en erreur de source est introuvable, pas un '
      'souci de réseau', () {
    const contentUri = VideoSource.contentUri(
      'content://media/external/video/media/42',
    );

    expect(
      classifyVideoPlayerError(androidSourceError, contentUri),
      isA<KitoSourceNotFoundException>(),
    );
  });

  test('reconnaît les messages connus d’Android et d’iOS', () {
    const expectations = <String, Type>{
      'Video player had error androidx.media3.exoplayer.ExoPlaybackException: '
              'MediaCodecVideoRenderer error, index=0, '
              'format_supported=NO_UNSUPPORTED_TYPE':
          KitoUnsupportedFormatException,
      'Failed to load video: Cannot Open: This media format is not supported.':
          KitoUnsupportedFormatException,
      'Failed to load video: The requested URL was not found on this server.':
          KitoSourceNotFoundException,
      'Failed to load video: The operation couldn’t be completed. '
              '(CoreMediaErrorDomain error -12938 - HTTP 404: File Not Found)':
          KitoSourceNotFoundException,
      'Failed to load video: The Internet connection appears to be offline.':
          KitoNetworkException,
      'Failed to load video: A server with the specified hostname could not '
              'be found.':
          KitoNetworkException,
      'Failed to load video: The request timed out.': KitoNetworkException,
      'Video player had error androidx.media3.exoplayer.ExoPlaybackException: '
              'Unexpected runtime error':
          KitoPlaybackException,
    };

    for (final MapEntry(key: message, value: type) in expectations.entries) {
      final error = classifyVideoPlayerError(message, _network);
      expect(error.runtimeType, type, reason: message);
      expect(error.message, message);
    }
  });

  test('garde la cause et accepte un message absent', () {
    final cause = Exception('native');
    final error = classifyVideoPlayerError(null, _network, cause: cause);

    expect(error, isA<KitoPlaybackException>());
    expect(error.cause, same(cause));
    expect(error.message, isNotEmpty);
  });
}
