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
  testWidgets('l’accueil ouvre « Sources vidéo », les autres démos attendent', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('kito_player'), findsOneWidget);
    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect(tiles.first.enabled, isTrue);
    expect(tiles.skip(1).every((tile) => !tile.enabled), isTrue);
    expect(find.text('bientôt'), findsWidgets);

    await tester.scrollUntilVisible(find.text('Thème et traductions'), 200);
    expect(find.text('Thème et traductions'), findsOneWidget);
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
