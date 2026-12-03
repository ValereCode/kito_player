import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  test('chaque erreur garde son message et sa cause', () {
    final cause = StateError('native');
    final errors = <KitoPlayerException, String>{
      KitoNetworkException('a', cause: cause): 'KitoNetworkException: a',
      KitoSourceNotFoundException('b', cause: cause):
          'KitoSourceNotFoundException: b',
      KitoUnsupportedFormatException('c', cause: cause):
          'KitoUnsupportedFormatException: c',
      KitoPlaybackException('d', cause: cause): 'KitoPlaybackException: d',
      KitoSubtitleException('e', cause: cause): 'KitoSubtitleException: e',
    };

    for (final MapEntry(key: error, value: description) in errors.entries) {
      expect(error, isA<Exception>());
      expect(error.cause, same(cause));
      expect(error.toString(), description);
      expect(description, endsWith(error.message));
    }
  });

  test('la cause est facultative', () {
    expect(const KitoPlaybackException('x').cause, isNull);
  });
}
