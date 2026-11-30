import 'package:flutter_test/flutter_test.dart';
// La bibliothèque publique n'exporte encore rien (J0) : l'analyseur signale
// donc tout import comme inutilisé. L'import différé vérifie qu'elle se
// charge ; retirer cet ignore dès qu'elle exporte un symbole (J1).
// ignore: unused_import
import 'package:kito_player/kito_player.dart' deferred as kito_player;

void main() {
  test('la bibliothèque publique se charge', () async {
    await expectLater(kito_player.loadLibrary(), completes);
  });
}
