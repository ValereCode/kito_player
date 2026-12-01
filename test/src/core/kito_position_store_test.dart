import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  test('KitoMemoryPositionStore lit, écrit et oublie par clé', () async {
    final store = KitoMemoryPositionStore();

    expect(await store.read('a'), isNull);
    await store.write('a', const Duration(seconds: 12));
    await store.write('b', const Duration(seconds: 3));
    expect(await store.read('a'), const Duration(seconds: 12));
    await store.remove('a');

    expect(await store.read('a'), isNull);
    expect(store.positions, {'b': const Duration(seconds: 3)});
  });

  test('positions ne se modifie pas de l’extérieur', () {
    final store = KitoMemoryPositionStore();

    expect(() => store.positions['x'] = Duration.zero, throwsUnsupportedError);
  });
}
