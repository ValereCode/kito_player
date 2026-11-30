import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player_example/main.dart';

void main() {
  testWidgets('l’accueil liste les démos à venir, toutes grisées', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const KitoPlayerExampleApp());

    expect(find.text('kito_player'), findsOneWidget);
    expect(find.text('Sources vidéo'), findsOneWidget);
    expect(find.text('bientôt'), findsWidgets);
    final tiles = tester.widgetList<ListTile>(find.byType(ListTile));
    expect(tiles.every((tile) => !tile.enabled), isTrue);

    await tester.scrollUntilVisible(find.text('Thème et traductions'), 200);
    expect(find.text('Thème et traductions'), findsOneWidget);
  });
}
