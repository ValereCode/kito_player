import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/src/core/kito_logger.dart';

void main() {
  test('désactivé, il ne construit même pas le message', () {
    final lines = <String>[];
    var built = false;
    KitoLogger(enabled: false, sink: lines.add).log(() {
      built = true;
      return 'message';
    });

    expect(built, isFalse);
    expect(lines, isEmpty);
  });

  test('activé, il transmet le message', () {
    final lines = <String>[];
    KitoLogger(enabled: true, sink: lines.add).log(() => 'chargement');

    expect(lines, ['chargement']);
  });

  test('écrit par défaut dans la console de débogage', () {
    expect(
      () => KitoLogger(enabled: true).log(() => 'console'),
      returnsNormally,
    );
  });
}
