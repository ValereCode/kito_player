import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player_example/main.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpApp(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 1920)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(const KitoPlayerExampleApp());
}

void main() {
  testWidgets('l’accueil ouvre les démos prêtes, les autres attendent', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.text('kito_player'), findsOneWidget);

    // Dans l'ordre de la liste : on ne fait que descendre.
    const demos = [
      ('Sources vidéo', true),
      ('Overlay de contrôles', true),
      ('Gestes', false),
      ('Barre de progression', true),
      ('Menus', false),
      ('Plein écran', true),
      ('Sous-titres', false),
      ('Reprise et vidéo suivante', false),
      ('Thème et traductions', false),
    ];
    for (final (title, ready) in demos) {
      await tester.scrollUntilVisible(find.text(title), 100);
      final tile = tester.widget<ListTile>(
        find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
      );
      expect(tile.enabled, ready, reason: title);
    }
  });

  testWidgets('« Sources vidéo » liste un exemple par type de source', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Sources vidéo'));
    await tester.pumpAndSettle();

    for (final title in [
      'MP4 en réseau',
      'HLS en réseau',
      'MP4 avec en-têtes HTTP',
      'Asset de l’app',
      'Fichier local',
      'Erreur réseau',
    ]) {
      // La liste ne construit que les lignes proches de l'écran.
      await tester.scrollUntilVisible(find.text(title), 100);
      expect(find.text(title), findsOneWidget, reason: title);
    }
  });
}
